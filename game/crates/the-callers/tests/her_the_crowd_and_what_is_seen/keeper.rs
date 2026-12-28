//! `crowd.gd`: the day's start, the step, the box rule, she and the bodies.
use base::{
    Cell, Color, OrderedMap, Rect, StreetId, Vec2, VehicleFootprint, crowd_numbers as numbers,
    tuning,
};
use facts::{CarOnTheRoad, CityNow, GateId, Moves, WorldMap as _};
use ports::*;
use rows::EventDef;
use std::rc::Rc;

pub struct Keeper {
    bodies: Vec<Box<dyn CrowdBody>>,
    parked: Vec<Box<dyn CrowdBody>>,
    given_up: Vec<usize>,
    traffic: Box<dyn Traffic>,
    curbs: Box<dyn CurbLines>,
    field: Box<dyn CrowdField>,
    clear: Box<dyn ClearRuns>,
    pockets: NoPockets,
    wish: CrosswalkWish,
    car: VehicleFootprint,
    asks_from: usize,
    asks_of_the_people: usize,
    struck: Option<CarId>,
    map: Rc<facts::CityMap>,
    /// The crosswalk cars are brought to, and the one that waits before it.
    brought_to: Option<(StreetId, Cell)>,
    waits: Option<CrowdId>,
}
pub struct NoPockets;
impl Pockets for NoPockets {
    fn may_hold(&self, _: Vec2) -> bool {
        false
    }
    fn holds(&self, _: Cell) -> bool {
        false
    }
}
macro_rules! streets {
    ($me:ident, $around:ident) => {
        Streets {
            traffic: &mut *$me.traffic,
            curbs: &mut *$me.curbs,
            huts: &mut *$around.huts,
            lights: &*$around.lights,
            past_her: $around.past_her,
            turns: $around.turns,
            ways: $around.ways,
            field: &*$me.field,
            pockets: &$me.pockets,
            clear: &*$me.clear,
            view: $around.view,
            city: $around.city,
            moves: &mut *$around.moves,
        }
    };
}
fn is_car(b: &dyn CrowdBody) -> bool {
    matches!(b.now().id, CrowdId::Car(_))
}

impl Keeper {
    pub fn step(
        &mut self,
        delta: f64,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        orders: &mut HerOrders,
        told: &mut Vec<Told>,
    ) {
        let gave = std::mem::take(&mut self.given_up);
        for which in gave {
            let mut s = streets!(self, around);
            self.bodies[which].be_given_up(&mut s);
        }
        let Moves {
            proposed, keepers, ..
        } = &mut *around.moves;
        keepers.gather(proposed);
        around.lights.advance(delta);
        self.curbs.a_step_goes_by(around.city, around.lights);
        self.traffic.a_step_goes_by();
        self.clear.refresh(around.city);
        let lanes = self.resolve(around);
        self.keep_room(&lanes);
        let all: Vec<LaneBodyNow> = self
            .bodies
            .iter()
            .filter(|b| is_car(&***b))
            .map(|b| b.now().clone())
            .collect();
        self.traffic.rebuild(&all);
        for car in &all {
            if let Some(turn) = car.turn {
                self.traffic
                    .claim(turn.exit_lane, turn.exit.dot(turn.exit_heading));
            }
        }
        if let Some(her) = her {
            self.tell_of_her(delta, around, her);
        }
        self.asks_of_the_people = (self.asks_of_the_people + 1) % 3;
        let mut n = 0usize;
        for body in &mut self.bodies {
            let CrowdId::Car(id) = body.now().id else {
                continue;
            };
            if n % 3 == self.asks_of_the_people {
                body.be_told_of_the_people(self.traffic.road_before(id));
            }
            n += 1;
        }
        for who in self.traffic.told_to_stand() {
            for body in &mut self.bodies {
                if body.now().id == CrowdId::Walker(who) {
                    body.end_the_plan();
                }
            }
        }
        self.give_way(around);
        self.gates(delta, her, around);
        if let Some(her) = her {
            self.field.center_on(around.city, her.place);
            self.meet_her(around, her, orders, told);
        }
        let inside = self.field.well_inside();
        for body in &mut self.bodies {
            let mut s = streets!(self, around);
            if !body.goes_on_quietly(&mut s, delta, inside) {
                body.step(&mut s, delta);
            }
            s.traffic.sees(body.now());
            body.mark(around.city, around.lands);
        }
    }
    fn resolve(&mut self, around: &mut AroundTheCrowd<'_>) -> OrderedMap<i32, Vec<usize>> {
        let mut lanes: OrderedMap<i32, Vec<usize>> = OrderedMap::default();
        for which in 0..self.bodies.len() {
            if !is_car(&*self.bodies[which]) {
                continue;
            }
            self.bodies[which].follow(None);
            let key = self.bodies[which].now().lane.0;
            let mut queue = lanes.get(&key).cloned().unwrap_or_default();
            queue.push(which);
            lanes.insert(key, queue);
        }
        let keys: Vec<i32> = lanes.keys().copied().collect();
        for key in keys {
            let queue = lanes.get(&key).cloned().unwrap_or_default();
            for i in (0..queue.len().saturating_sub(1)).rev() {
                let ahead = self.bodies[queue[i + 1]].now().clone();
                let least = self.car.least_gap(ahead.runs_up);
                let mut gap = ahead.along - self.bodies[queue[i]].now().along;
                if gap < least {
                    let mut s = streets!(self, around);
                    self.bodies[queue[i]].nudge_back(&mut s, least - gap);
                    gap = least;
                }
                self.bodies[queue[i]].follow(Some(Leader {
                    gap,
                    speed: ahead.speed,
                }));
            }
        }
        lanes
    }
    fn keep_room(&mut self, lanes: &OrderedMap<i32, Vec<usize>>) {
        for which in 0..self.bodies.len() {
            let me = self.bodies[which].now().clone();
            let Some(turn) = me.turn else { continue };
            if !(turn.junction.x < 0 || me.box_held.is_some_and(|(at, _)| at == turn.junction)) {
                continue;
            }
            let landing = turn.exit.dot(turn.exit_heading) - turn.room_behind;
            let mut best: Option<(usize, f64)> = None;
            for other in lanes.get(&turn.exit_lane.0).into_iter().flatten() {
                let behind = landing - self.bodies[*other].now().along;
                if behind > 0.0 && best.is_none_or(|(_, b)| behind < b) {
                    best = Some((*other, behind));
                }
            }
            if let Some((follower, closest)) = best
                && closest < self.bodies[follower].now().gap_ahead
            {
                self.bodies[follower].follow(Some(Leader {
                    gap: closest,
                    speed: 0.0,
                }));
            }
        }
    }
    fn tell_of_her(&mut self, delta: f64, around: &mut AroundTheCrowd<'_>, her: &HerNow) {
        self.wish.follow(delta, her, &around.city, around.lights);
        let on = self.wish.her_on_the_street(her, &around.city);
        for body in &mut self.bodies {
            if !is_car(&**body) {
                continue;
            }
            let s = streets!(self, around);
            let _ = body.be_told_of_her(&s, Some(&on));
        }
    }
    fn give_way(&mut self, around: &mut AroundTheCrowd<'_>) {
        let mut occupied: OrderedMap<Cell, u8> = OrderedMap::default();
        let mut coming: OrderedMap<Cell, Vec<(usize, f64)>> = OrderedMap::default();
        for which in 0..self.bodies.len() {
            if !is_car(&*self.bodies[which]) {
                continue;
            }
            self.bodies[which].hold_at_a_junction(f64::INFINITY);
            let now = self.bodies[which].now();
            if let Some((at, arms)) = now.box_held {
                let had = occupied.get(&at).copied().unwrap_or(0);
                occupied.insert(at, had | arms);
                continue;
            }
            if now.turn.is_some_and(|turn| turn.junction.x < 0) {
                continue;
            }
            let Some((junction, distance)) = now.junction_ahead else {
                continue;
            };
            let mut queue = coming.get(&junction).cloned().unwrap_or_default();
            queue.push((which, distance));
            coming.insert(junction, queue);
        }
        if around.moves.road.is_asked() {
            let cars: Vec<CarOnTheRoad> = self
                .bodies
                .iter()
                .filter(|b| is_car(&***b))
                .map(|b| {
                    CarOnTheRoad::new(
                        b.now().place,
                        b.now().heading,
                        self.car.half_extents(b.now().heading),
                    )
                })
                .collect();
            let _ = (
                cars,
                around.moves.road.boxes_taken(),
                around.moves.road.boxes_cleared(),
            );
        }
        let held: Vec<(Cell, u8)> = occupied.iter().map(|(a, b)| (*a, *b)).collect();
        self.traffic.rebuild_boxes(&held);
        for (junction, queue) in coming.iter() {
            for (which, distance) in queue {
                let up = self.bodies[*which].now().runs_up;
                let is_red = around.lights.is_red(*junction, up);
                let waits = self.bodies[*which].now().waits_for_people
                    && self.bodies[*which].now().has_stood < numbers::STANDS_FOR_PEOPLE;
                let needed = distance + self.car.least_gap(up);
                let road = self.bodies[*which]
                    .road_before_a_figure(around.moves, needed + self.bodies[*which].now().nose);
                let now = self.bodies[*which].now();
                let free = !is_red
                    && !waits
                    && !self.bodies[*which].past_her().holds_before_the_junction
                    && road >= needed
                    && numbers::has_room_past_a_box(up, *distance, now.gap_ahead, now.leader_speed);
                self.bodies[*which].be_told_of_the_junction(free, is_red);
                if free {
                    self.traffic.hold_box(*junction, if up { 1 } else { 2 });
                } else {
                    self.bodies[*which].hold_at_a_junction(
                        numbers::stop_line(*distance, tuning::CAR_STOP_LINE_SPARE).max(0.0),
                    );
                }
            }
        }
        for (at, _) in self.traffic.walked_over() {
            self.traffic.hold_box(at, 3);
        }
    }
    fn gates(&mut self, delta: f64, her: Option<&HerNow>, around: &mut AroundTheCrowd<'_>) {
        for body in &mut self.bodies {
            if is_car(&**body) {
                body.hold_at_a_gate(f64::INFINITY);
            }
        }
        let _ = (delta, her, around.gates.gate_to_move(GateId(0)));
    }
    fn meet_her(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: &HerNow,
        orders: &mut HerOrders,
        told: &mut Vec<Told>,
    ) {
        let mut shove = Vec2::default();
        for body in &mut self.bodies {
            let mut s = streets!(self, around);
            if is_car(&**body) {
                if self.struck.is_none()
                    && numbers::hits(
                        body.now().place,
                        body.now().heading,
                        body.now().speed,
                        her.place,
                    )
                    && let CrowdId::Car(id) = body.now().id
                {
                    self.struck = Some(id);
                    told.push(Told::HardFail("car_strike".into()));
                    return;
                }
                if body.sounds_its_horn_at(her.place, 1.0) && !body.is_startled() {
                    told.push(Told::CarNearMiss(her.place, 0.0));
                }
                continue;
            }
            body.make_way_for(&mut s, her.place, her.velocity);
            let away = body.now().place - her.place;
            let overlap = bump_overlap(away.length(), body.is_touched(), 14.0);
            if overlap == 0.0 {
                body.be_touched(false);
                continue;
            }
            let way = bump_direction(away, body.now().heading);
            body.be_pushed(&mut s, way * (overlap * 0.7));
            if !body.is_touched() {
                body.be_touched(true);
                body.startle(Burst {
                    intensity: 18.0,
                    seconds: 1.2,
                    inner: 30.0,
                    outer: 62.0,
                });
                told.push(Told::CrowdBumped(her.place, None));
            }
            body.step_aside(
                &mut s,
                way,
                tuning::BUMP_STEP_ASIDE,
                tuning::BUMP_STEP_ASIDE_TIME,
            );
            shove += -way * overlap;
        }
        if shove != Vec2::default() {
            orders.push(HerOrder::Shove(shove.normalized() * 55.0));
        }
    }
}

impl PassersBy for Keeper {
    fn walker_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
        inside: Rect,
    ) -> Option<(WalkerId, Vec2)> {
        let mut best: Option<(WalkerId, Vec2, f64)> = None;
        for body in &self.bodies {
            let CrowdId::Walker(id) = body.now().id else {
                continue;
            };
            if body.now().is_held_at_a_hut {
                continue;
            }
            let tile = city.world_to_tile(body.now().place);
            if !inside.encloses(body.picture_box())
                || city.is_carriageway(tile)
                || !city.is_street(tile)
            {
                continue;
            }
            let far = body.now().place.distance_to(at);
            if far <= best.map_or(reach, |b| b.2) {
                best = Some((id, body.now().place, far));
            }
        }
        best.map(|b| (b.0, b.1))
    }
    fn walker_still_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
    ) -> Option<(WalkerId, Vec2)> {
        None
    }
    fn give_up_the_walker(
        &mut self,
        city: CityNow<'_>,
        walker: WalkerId,
        huts: &mut dyn HutLines,
    ) -> Option<(Vec2, Color)> {
        let which = self
            .bodies
            .iter()
            .position(|b| b.now().id == CrowdId::Walker(walker))?;
        for hut in huts.huts().to_vec() {
            huts.leave(hut, InLine::Walker(walker));
        }
        self.given_up.push(which);
        Some((
            self.bodies[which].now().place,
            self.bodies[which].seen().coat,
        ))
    }
}
impl CarsMakeWay for Keeper {
    fn recycle_cars_on(&mut self, around: &mut AroundTheCrowd<'_>, tiles: &[Cell]) {
        for body in &mut self.bodies {
            let mut s = streets!(self, around);
            body.leave_if_unseen(&mut s);
        }
    }
    fn hold_new_cars(&mut self, around: &mut AroundTheCrowd<'_>, on: Option<HeldGround>) {
        self.traffic.hold_entries(on);
    }
    fn let_cars_in(&mut self) {
        self.traffic.let_entries_in();
        self.brought_to = None;
        self.waits = None;
    }
    // `Crowd.wait_with_a_car_at()` and the `_bring_a_car()` of the same step: where it is put down is the crowd's own
    // (`CarsComingBy`), here the middle of the street.
    fn wait_with_a_car_at(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        street: StreetId,
        junction: Cell,
    ) {
        self.brought_to = Some((street, junction));
        let Some(segment) = around.city.map.street_network().by_key(street) else {
            return;
        };
        let toward = junction - segment.other_end(junction);
        let down = SetDown::Here {
            place: around.city.grid().rect_of(segment.tile_rect()).center(),
            heading: Vec2::new(f64::from(toward.x), f64::from(toward.y)),
            speed: Some(tuning::CAR_SPEED.x()),
        };
        let id = CrowdId::Car(CarId(self.bodies.len() as u32));
        let made = {
            let mut s = streets!(self, around);
            around.makes.make(id, 0, down, &mut s)
        };
        if let Ok(mut car) = made {
            car.has_stood_its_time_already();
            self.waits = Some(id);
            self.bodies.push(car);
        }
    }
    fn send_cars_by(&mut self, another_follows: bool) {
        self.waits = None;
        if !another_follows {
            self.brought_to = None;
        }
    }
}
impl Crowd for Keeper {
    fn bodies(&self) -> Vec<&LaneBodyNow> {
        self.bodies.iter().map(|b| b.now()).collect()
    }
    fn car_that_struck_her(&self) -> Option<CarId> {
        self.struck
    }
    fn seen(&self) -> Vec<&CrowdSeen> {
        self.bodies.iter().map(|b| b.seen()).collect()
    }
}
impl ExcitementSources for Keeper {
    fn sources(&self) -> Vec<SourceId> {
        self.bodies
            .iter()
            .map(|b| SourceId::Crowd(b.now().id))
            .collect()
    }
    fn sources_at(&self, world: &dyn facts::WorldMap, at: Vec2) -> Vec<(SourceId, f64)> {
        self.bodies
            .iter()
            .map(|b| (SourceId::Crowd(b.now().id), b.gives_at(world, at, 0.0)))
            .filter(|p| p.1 > 0.0)
            .collect()
    }
    fn take_what_landed(&mut self, source: SourceId, points: f64, _: &mut Vec<Told>) {
        for b in &mut self.bodies {
            if SourceId::Crowd(b.now().id) == source {
                b.take_what_landed(points);
            }
        }
    }
    fn expected_impact(
        &self,
        source: SourceId,
        world: &dyn facts::WorldMap,
        at: Vec2,
        lands: Option<&AllThatLands>,
    ) -> f64 {
        let body = self
            .bodies
            .iter()
            .find(|b| SourceId::Crowd(b.now().id) == source)
            .expect("its own");
        expected_impact(&**body, at, lands, world)
    }
    fn landed(&self, source: SourceId) -> Landed {
        self.bodies
            .iter()
            .find(|b| SourceId::Crowd(b.now().id) == source)
            .map_or_else(Landed::default, |b| b.landed())
    }
    fn add_what_it_will_give(
        &self,
        source: SourceId,
        world: &dyn facts::WorldMap,
        her: &HerNow,
        series: &mut [f64],
    ) {
        for body in self
            .bodies
            .iter()
            .filter(|b| SourceId::Crowd(b.now().id) == source)
        {
            add_what_it_will_give(&**body, her, world, series);
        }
    }
    fn will_be_lethal(&self, source: SourceId, world: &dyn facts::WorldMap, her: &HerNow) -> bool {
        self.bodies
            .iter()
            .any(|b| SourceId::Crowd(b.now().id) == source && b.strikes(world, &her.ground))
    }
    fn row_of(&self, _: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}
