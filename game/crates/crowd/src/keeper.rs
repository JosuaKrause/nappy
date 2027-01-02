//! The crowd's step and who is kept where. Replaces `src/crowd/crowd.gd`; the traffic lights are
//! `facts::TrafficSignals`, which the root owns and this advances.
//!
//! **The step** ([`Keeper::step`]) is `Crowd._tick_the_crowd()`, in this order: the figures of the events are gathered,
//! the lights go on, the curbs and the gaps take note of a step, the pockets and the clear runs are freshened, the first
//! day's start without cars, the queues are resolved, indexed and the turns booked, the cars are told of her, of the people
//! and of the junctions, the gates, the lines at the huts; then the field goes to where she is and the walkers a shot comes
//! to are seated; then she and those she touches; then every body's own step in the order of the list, a walker nobody
//! sees by its plan; then the cars held back are taken aside.

mod coming_in;
mod excitement;
mod pockets;
mod sources;
#[cfg(test)]
mod tests;

use crate::cars::{BroughtCars, CarFreeStart, CarsComingBy, Road, SaysOfCars};
use crate::walkers::{ClearGround, Curbs, Field, Places, is_out_of_view};
use base::floats::{maxf, minf};
use base::sort::sort_custom;
use base::vehicle_footprint::CROWD_CAR;
use base::{
    Cell, CellRect, Color, OrderedMap, Random, Rect, StreetId, StreetLattice, TileType, Vec2,
    VehicleFootprint, VehicleTouch, tuning,
};
use coming_in::StreetsComingIn;
use facts::{
    CarOnTheRoad, CityMap, CityNow, CrowdLanes, DayStreets, GateId, Segment, Tile, TutorialRoute,
    WorldMap,
};
use ports::{
    Alert, AlertSource, AroundTheCrowd, Burst, CameraWay, CarId, CarsMakeWay, ClearRuns,
    CrosswalkWish, Crowd, CrowdBody, CrowdField, CrowdId, CrowdSeen, CrowdView, CurbLines,
    HeldGround, HerNow, HerOrder, HutLines, InLine, InView as _, LaneBodyNow, LaneKey, LanePlaces,
    Leader, PanOverTheCity, PannedCar, PassersBy, Seat, SeenGround, SetDown, Streets, Told,
    Traffic, WalkerId,
};
use rows::EventDef;
use std::collections::VecDeque;
use std::rc::Rc;

pub use excitement::Excitement;
pub use pockets::CrowdPockets;

/// A car moved back by no more than this in a step only slows down to the eye, in px: a car brakes a little late, and what
/// it lacks of its gap then is less.
const SHOWS_AS_NO_JUMP: f64 = 4.0;

/// What a day's crowd is made from.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DayOfTheCrowd {
    pub day: i64,
    /// Where the field lies first; the middle of the city with `None`.
    pub focus: Option<Vec2>,
    /// Nobody is made, for a recipe that puts its own actors down.
    pub is_empty: bool,
    pub is_city_view: bool,
    pub walkers_uniformly: bool,
    /// So many times the day's number of walkers, and of cars.
    pub walkers_by: f64,
    pub cars_by: f64,
}

/// What the bodies ask of the street and the keeper holds, in a field of its own beside the bodies, so that one of them
/// can be changed while all of this is lent.
#[derive(Clone, Debug)]
pub struct Grounds {
    pub road: Road,
    pub curbs: Curbs,
    pub field: Field,
    pub pockets: CrowdPockets,
    pub clear: ClearGround,
}

impl Grounds {
    /// What a body is lent, out of this and of what the root lends the keeper. Made for each run of calls and gone with it.
    pub fn streets<'a>(&'a mut self, around: &'a mut AroundTheCrowd<'_>) -> Streets<'a> {
        Streets {
            traffic: &mut self.road,
            curbs: &mut self.curbs,
            huts: &mut *around.huts,
            past_her: around.past_her,
            turns: around.turns,
            ways: around.ways,
            field: &self.field,
            pockets: &self.pockets,
            clear: &self.clear,
            view: around.view,
            city: around.city,
            lights: &*around.lights,
            moves: &mut *around.moves,
        }
    }
}

/// The crowd of a day, and what goes on from step to step of it.
pub struct Keeper {
    /// Every body, in the crowd's own order; and the lines of it that are walkers and that are cars, each in that order.
    bodies: Vec<Box<dyn CrowdBody>>,
    walkers: Vec<usize>,
    cars: Vec<usize>,
    /// The next number of each kind.
    next_walker: u32,
    next_car: u32,
    grounds: Grounds,
    car: VehicleFootprint,
    boom: Rc<EventDef>,
    /// The cars of each lane, the rearmost first, and every car as it is now: made anew each step in what is there.
    queues: OrderedMap<LaneKey, Vec<usize>>,
    cars_now: Vec<LaneBodyNow>,
    /// Cars taken aside while new ones are held, and how they come in again.
    parked: Vec<Box<dyn CrowdBody>>,
    let_in_clock: f64,
    let_in_gap: f64,
    is_a_patch_held: bool,
    car_free_start: Option<CarFreeStart>,
    /// The cars brought to the second crossing while the others are held, and the places a car may be set down on.
    brought_cars: BroughtCars,
    car_places: Box<dyn LanePlaces>,
    // She.
    wish: CrosswalkWish,
    horn_seconds: f64,
    horn_watch: f64,
    asks_within: f64,
    /// Which car that stands is asked first in the next step, and which third of the cars is asked of the people.
    asks_from: usize,
    asks_of_the_people: u32,
    /// The line of the body the sums asked for last: they go through the list in its order, so the next line is tried first.
    last_asked: std::cell::Cell<usize>,
    car_that_struck_her: Option<CarId>,
    /// Walkers given up since the last step, each set down anew before anything else of it.
    given_up: Vec<WalkerId>,
    // An opening shot.
    shot_timetable: Option<Box<dyn PanOverTheCity>>,
    shot_draws: Option<Random>,
    /// Each car of the shot, and when it leaves the picture.
    shot_cars: OrderedMap<CarId, f64>,
    streets_coming_in: Option<StreetsComingIn>,
    seats_owed: VecDeque<Seat>,
    day_walkers: usize,
}

impl Keeper {
    /// She stands asked for of so many cars a step, those that drive counted first.
    pub const MOST_ASKED: u32 = 4;
    /// A car is told of the people on the road in every so many steps; one told to stand before it stands for as many.
    pub const PEOPLE_ASKED_EVERY: u32 = 3;
    pub const WALKER_SEATS_PER_TICK: usize = 6;
    pub const LET_IN_OVER: f64 = 6.0;
    pub const CAR_JUNCTION_TIE: f64 = 60.0;
    pub const CAR_WARNING_HOLD: f64 = 1.4;
    pub const GATE_LANE_TOLERANCE: f64 = 40.0;
    pub const GATE_STOP_SECONDS: f64 = 1.2;
    /// How hard one she walks into shoves her, in px a second, and the share of the overlap that is hers.
    pub const BUMP_SHOVE_SPEED: f64 = 55.0;
    pub const BUMP_PLAYER_SHARE: f64 = 0.3;
    pub const BUMP_RADIUS: f64 = 14.0;
    /// What a bump gives her baby.
    pub const BUMP: Burst = Burst {
        intensity: 18.0,
        seconds: 1.2,
        inner: 30.0,
        outer: 62.0,
    };
    pub const HORN: Burst = Burst {
        intensity: tuning::CAR_HORN_INTENSITY,
        seconds: tuning::CAR_HORN_DURATION,
        inner: tuning::CAR_HORN_INNER_RADIUS,
        outer: tuning::CAR_HORN_OUTER_RADIUS,
    };
    pub const CAR_STRIKE: &str = "car_strike";
    /// Seconds after a shot's car comes into the picture at which the picture is looked at for others.
    pub const SHOT_CAR_LEADS: [f64; 3] = [0.0, 0.4, 0.8];
    /// Both arms of a junction's box.
    const BOTH_ARMS: u8 = 3;
    /// No walker farther from her than this can touch her or be asked to make way.
    const BEYOND_CONTACT: f64 = tuning::CROWD_YIELD_DISTANCE + tuning::BUMP_CLEAR_RADIUS + 1.0;

    /// `boom` is the row of the checkpoint's gate, whose arm stays up while she stands under it; `car_places` say where
    /// a car may be set down along a lane.
    pub fn new(
        map: &CityMap,
        boom: Rc<EventDef>,
        curbs: Curbs,
        car_places: Box<dyn LanePlaces>,
    ) -> Self {
        let lattice = map.lattice();
        let car = VehicleFootprint::of(CROWD_CAR);
        Self {
            bodies: Vec::new(),
            walkers: Vec::new(),
            cars: Vec::new(),
            next_walker: 0,
            next_car: 0,
            grounds: Grounds {
                road: Road::new(lattice),
                curbs,
                field: Field::new(map),
                pockets: CrowdPockets::default(),
                clear: ClearGround::default(),
            },
            car,
            boom,
            queues: OrderedMap::new(),
            cars_now: Vec::new(),
            parked: Vec::new(),
            let_in_clock: 0.0,
            let_in_gap: 0.0,
            is_a_patch_held: false,
            car_free_start: None,
            brought_cars: BroughtCars::default(),
            car_places,
            wish: CrosswalkWish::default(),
            horn_seconds: 0.0,
            horn_watch: tuning::car_horn_watch(lattice.widest_road_px()),
            asks_within: tuning::CAR_JUNCTION_SIGHT + lattice.longest_period_px(),
            asks_from: 0,
            asks_of_the_people: 0,
            car_that_struck_her: None,
            last_asked: std::cell::Cell::new(0),
            given_up: Vec::new(),
            shot_timetable: None,
            shot_draws: None,
            shot_cars: OrderedMap::new(),
            streets_coming_in: None,
            seats_owed: VecDeque::new(),
            day_walkers: 0,
        }
    }

    // ---- the day
    /// So many steps went by before anybody was out. Which cars are asked of the people next goes on through them, as it does
    /// from one day to the next: **it is never set back**, so a car sees somebody on the road a step or two later or
    /// earlier for it.
    pub fn nobody_was_out_for(&mut self, steps: u32) {
        self.asks_of_the_people = (self.asks_of_the_people + steps) % Self::PEOPLE_ASKED_EVERY;
    }

    /// `streets` has the day's doors, whose huts get a line each.
    pub fn start_day(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        streets: Option<&DayStreets>,
        day: &DayOfTheCrowd,
        draws: &mut Random,
    ) {
        self.clear(around);
        self.car_that_struck_her = None;
        around.lights.restart_cycle();
        let city = around.city;
        self.grounds.field.use_city_view(day.is_city_view);
        self.grounds
            .field
            .use_uniform_walkers(day.walkers_uniformly);
        let middle = city
            .tile_rect_to_world(CellRect::at(Cell::ZERO, city.size_in_tiles()))
            .center();
        self.grounds
            .field
            .center_on(city, day.focus.unwrap_or(middle));
        around.huts.open_for_the_day(&Self::huts_of(streets));
        self.grounds.pockets.refresh(city);
        self.grounds.clear.refresh(city);
        if !day.is_empty {
            let act = tuning::act_for_day(day.day);
            let across_the_field = tuning::CROWD_FIELD_RADIUS * 2.0;
            let size = city.world_size();
            let by_area = if day.is_city_view {
                size.x() * size.y() / (across_the_field * across_the_field)
            } else {
                1.0
            };
            let walkers =
                whole_number(tuning::crowd_pedestrians(act) as f64 * by_area * day.walkers_by);
            if day.walkers_uniformly {
                self.populate_uniformly(around, walkers, draws);
            } else {
                self.populate(around, false, walkers, draws);
            }
            let cars = whole_number(tuning::crowd_cars(act) as f64 * by_area * day.cars_by);
            self.populate(around, true, cars, draws);
            if self.grounds.road.holds_every_entry() {
                self.park_all(around, |_| true);
            }
        }
        self.resolve_and_settle(around);
    }

    /// The huts of the day's doors that hold somebody, in the order of the doors: the number of one is its place there.
    fn huts_of(streets: Option<&DayStreets>) -> Vec<(GateId, Vec2)> {
        let Some(streets) = streets else {
            return Vec::new();
        };
        let doors = streets.region_plan().door_plans().iter();
        doors
            .filter(|door| door.detains_her())
            .map(|door| door.placed_at())
            .zip(0..)
            .map(|(at, number)| (GateId(number), at))
            .collect()
    }

    pub fn clear(&mut self, around: &mut AroundTheCrowd<'_>) {
        let streets = &mut self.grounds.streets(around);
        for body in &mut self.bodies {
            body.go_off_the_street(streets);
        }
        self.bodies.clear();
        self.parked.clear();
        self.walkers.clear();
        self.cars.clear();
        (self.next_walker, self.next_car) = (0, 0);
        self.given_up.clear();
        self.shot_cars.clear();
        self.end_the_shots_seating();
        self.brought_cars.end();
        self.streets_coming_in = None;
        self.seats_owed.clear();
        self.grounds.field.outrun_the_walkers(false);
        around.huts.open_for_the_day(&[]);
        self.grounds.curbs.empty();
        self.grounds.road.empty();
        self.grounds.road.rebuild(&[]);
        self.grounds.road.rebuild_boxes(&[]);
    }

    /// The first day begins without cars along its `route`; every other day is told `None`, which takes the start away.
    /// Either way the hold of the day before is over. Said before [`Keeper::start_day`]. With a title in front of the day `holds_now` is false and her first step holds
    /// the cars, so that the title keeps its traffic.
    pub fn use_car_free_start(
        &mut self,
        route: Option<&TutorialRoute>,
        map: &CityMap,
        holds_now: bool,
    ) {
        self.let_cars_in();
        self.car_free_start = route.map(|route| CarFreeStart::for_route(route, map.lattice()));
        if holds_now
            && let Some(start) = &mut self.car_free_start
            && start.hold_now().holds
        {
            self.is_a_patch_held = false;
            self.grounds.road.hold_entries(None);
        }
    }

    /// She has been put into the world, or taken out of it: what she was to the crosswalks and to the cars is forgotten.
    pub fn forget_her(&mut self, around: &mut AroundTheCrowd<'_>) {
        self.wish.forget();
        self.sort_by_kind();
        let streets = &mut self.grounds.streets(around);
        for &line in &self.cars {
            self.bodies[line].be_told_of_her(streets, None);
        }
    }

    /// Everybody, in the crowd's own order, for whoever writes a step down.
    pub fn everybody(&self) -> impl Iterator<Item = &dyn CrowdBody> {
        self.bodies.iter().map(|body| &**body)
    }

    /// Which crosswalks are hers, as the crowd follows it; the events' cars read the same answer.
    pub fn crosswalk_wish(&self) -> &CrosswalkWish {
        &self.wish
    }

    /// Every car standing in `area` is taken aside at once, seen or not: a cut of the view hides it.
    pub fn park_cars_in(&mut self, around: &mut AroundTheCrowd<'_>, area: Rect) {
        self.park_all(around, |now| area.has_point(now.place));
    }

    /// The field is the cut-out piece of the city there is.
    pub fn use_stretch(&mut self, city: CityNow<'_>) {
        self.grounds.field.use_stretch(city);
        for body in &mut self.bodies {
            body.end_the_plan();
        }
    }

    /// A body a recipe names, or why it may not stand there.
    pub fn add_an_actor(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        is_a_car: bool,
        place: Vec2,
        heading: Vec2,
        speed: Option<f64>,
        seed: i64,
    ) -> Result<CrowdId, &'static str> {
        let down = SetDown::Here {
            place,
            heading,
            speed,
        };
        let mut made = self.make(around, is_a_car, seed, down)?;
        if let Some(problem) = self.stands_in_another(&*made, place) {
            made.go_off_the_street(&mut self.grounds.streets(around));
            return Err(problem);
        }
        let id = made.now().id;
        self.bodies.push(made);
        self.resolve_and_settle(around);
        Ok(id)
    }

    /// Why `made` may not stand at `place` for the bodies that are there.
    fn stands_in_another(&self, made: &dyn CrowdBody, place: Vec2) -> Option<&'static str> {
        let now = made.now();
        let its_room = made.shape().rounding_radius();
        for other in &self.bodies {
            let there = other.now();
            match (now.id, there.id) {
                (CrowdId::Walker(_), CrowdId::Walker(_)) => {
                    if place.distance_to(there.place) < its_room + other.shape().rounding_radius() {
                        return Some("walker placement overlaps an existing walker");
                    }
                }
                (CrowdId::Car(_), CrowdId::Car(_)) => {
                    let least = self.car.least_gap(now.runs_up);
                    if now.lane == there.lane && (now.along - there.along).abs() < least {
                        return Some("car placement overlaps an existing traffic queue");
                    }
                }
                (CrowdId::Walker(_), CrowdId::Car(_)) | (CrowdId::Car(_), CrowdId::Walker(_)) => {}
            }
        }
        None
    }

    /// A body with the next number of its kind; it is on the street and in no list of the keeper's yet.
    fn make(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        is_a_car: bool,
        seed: i64,
        down: SetDown,
    ) -> Result<Box<dyn CrowdBody>, &'static str> {
        let id = if is_a_car {
            self.next_car += 1;
            CrowdId::Car(CarId(self.next_car - 1))
        } else {
            self.next_walker += 1;
            CrowdId::Walker(WalkerId(self.next_walker - 1))
        };
        let makes = around.makes;
        makes.make(id, seed, down, &mut self.grounds.streets(around))
    }

    fn populate(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        are_cars: bool,
        count: i64,
        draws: &mut Random,
    ) {
        for number in 0..count {
            let axis_roll = if number % 2 == 0 { 0.0 } else { 1.0 };
            let down = SetDown::SomewhereInTheField { axis_roll };
            let made = self.make(around, are_cars, draws.randi(), down);
            self.bodies
                .push(made.expect("only a body set down at one place is refused"));
        }
    }

    fn populate_uniformly(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        count: i64,
        draws: &mut Random,
    ) {
        let city = around.city;
        let lattice = city.map.lattice();
        let mut candidates = Vec::new();
        for runs_up in [false, true] {
            let street = lattice.streets(runs_up);
            let crossing = lattice.cross_streets(runs_up);
            let corridors = self.grounds.field.corridors(runs_up, None);
            let along = self.grounds.field.along_bounds(runs_up);
            // The old game keeps both ends in a place, of 32 bits.
            let along = (f64::from(along.0 as f32), f64::from(along.1 as f32));
            let mut first = crossing.coordinate_at(along.0);
            if crossing.px_of(first) < along.0 {
                first += 1;
            }
            for corridor in corridors.0..=corridors.1 {
                for &lane in street.sidewalk_lanes() {
                    for tile in first..crossing.coordinate_at(along.1) {
                        if crossing.offset_at(tile) >= 0 {
                            continue;
                        }
                        let offsets =
                            CrowdLanes::walkable_offsets(city.map, runs_up, corridor, tile);
                        if !offsets.contains(&lane) {
                            continue;
                        }
                        let across =
                            CrowdLanes::walker_lane_center(street, corridor, lane, offsets);
                        let distance = crossing.axis().middle_of(tile);
                        let forward = if draws.randf() < 0.5 { 1.0 } else { -1.0 };
                        let (place, heading) = if runs_up {
                            (Vec2::new(across, distance), Vec2::DOWN * forward)
                        } else {
                            (Vec2::new(distance, across), Vec2::RIGHT * forward)
                        };
                        let down = SetDown::Here {
                            place,
                            heading,
                            speed: None,
                        };
                        if let Ok(made) = self.make(around, false, draws.randi(), down) {
                            candidates.push(Some(made));
                        }
                    }
                }
            }
        }
        let there = candidates.len();
        let kept = usize::try_from(count).unwrap_or(0).min(there);
        for number in 0..kept {
            let which = ((number as f64 + 0.5) * there as f64 / kept as f64).floor() as usize;
            self.bodies.extend(candidates[which].take());
        }
        let streets = &mut self.grounds.streets(around);
        for mut left in candidates.into_iter().flatten() {
            left.go_off_the_street(streets);
        }
    }

    /// The cars are pulled apart and indexed before the first picture, and nobody slides there from anywhere.
    fn resolve_and_settle(&mut self, around: &mut AroundTheCrowd<'_>) {
        self.pull_the_queues_apart(around, Rect::default());
        self.index_the_queues();
        for body in &mut self.bodies {
            body.is_drawn_from_here();
        }
    }

    // ---- the step
    /// One step. `her` is `None` in a rig without her; what she is told goes on `orders`.
    pub fn step(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        delta: f64,
        orders: &mut Vec<HerOrder>,
        told: &mut Vec<Told>,
    ) {
        self.set_down_who_was_given_up(around);
        self.advance_the_world(around, her, delta);
        self.follow_the_focus(around);
        self.seat_the_walkers_coming_in(around, false);
        if let Some(her) = her {
            self.meet_her(around, her, orders, told);
        }
        self.step_the_bodies(around, delta);
    }

    fn follow_the_focus(&mut self, around: &AroundTheCrowd<'_>) {
        if let Some(focus) = around.focus {
            self.grounds.field.center_on(around.city, *focus);
        }
    }

    fn set_down_who_was_given_up(&mut self, around: &mut AroundTheCrowd<'_>) {
        let streets = &mut self.grounds.streets(around);
        for walker in self.given_up.drain(..) {
            let id = CrowdId::Walker(walker);
            if let Some(body) = self.bodies.iter_mut().find(|body| body.now().id == id) {
                body.be_given_up(streets);
            }
        }
    }

    fn advance_the_world(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        delta: f64,
    ) {
        around.moves.keepers.gather(&around.moves.proposed);
        around.lights.advance(delta);
        self.grounds
            .curbs
            .a_step_goes_by(around.city, around.lights);
        self.grounds.road.a_step_goes_by();
        for who in self.grounds.road.let_go() {
            self.tell_of_the_cars(around, who, false);
        }
        self.grounds.pockets.refresh(around.city);
        self.grounds.clear.refresh(around.city);
        if let (Some(start), Some(her)) = (&mut self.car_free_start, her) {
            let says = start.watch_her(her.place);
            self.do_as_the_start_says(around, says);
        }
        self.let_the_parked_in(around, delta);
        self.seat_the_shots_next_car(around);
        self.space_out_the_traffic(around, her, delta);
        self.hold_walkers_at_doors(around, delta);
    }

    fn do_as_the_start_says(&mut self, around: &mut AroundTheCrowd<'_>, says: SaysOfCars) {
        if says.holds {
            self.hold_new_cars(around, None);
        }
        if says.lets_in {
            self.let_cars_in();
        }
        if let Some((street, junction)) = says.waits_at {
            self.wait_with_a_car_at(around, street, junction);
        }
        if let Some(another_follows) = says.sends_by {
            self.send_cars_by(another_follows);
        }
    }

    fn space_out_the_traffic(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        delta: f64,
    ) {
        self.resolve_the_queues(around);
        self.keep_room_for_the_turning();
        self.index_the_queues();
        self.book_the_turns();
        if let Some(her) = her {
            self.tell_the_cars_of_her(around, her, delta);
        }
        self.tell_the_cars_of_the_people(around);
        self.give_way_at_junctions(around);
        self.stop_for_gates(around, her, delta);
    }

    fn step_the_bodies(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        let (city, lands) = (around.city, around.lands);
        let inside = self.grounds.field.well_inside();
        let streets = &mut self.grounds.streets(around);
        for body in &mut self.bodies {
            if !body.goes_on_quietly(streets, delta, inside) {
                body.step(streets, delta);
            }
            streets.traffic.sees(body.now());
        }
        // Whoever left a hut's line did so in his own step, behind some of those who wait in it.
        for body in &mut self.bodies {
            body.hear_of_the_line(streets);
        }
        for &line in &self.cars {
            self.bodies[line].mark(city, lands);
        }
        if self.grounds.road.holds_every_entry() {
            self.park_all(around, |car| car.is_held_back);
        } else if self.is_a_patch_held {
            self.park_the_cars_in_the_patch(around);
        }
    }

    /// Which lines of the list are walkers and which cars. Asked anew wherever the list has changed.
    fn sort_by_kind(&mut self) {
        self.walkers.clear();
        self.cars.clear();
        for (line, body) in self.bodies.iter().enumerate() {
            match body.now().id {
                CrowdId::Walker(_) => self.walkers.push(line),
                CrowdId::Car(_) => self.cars.push(line),
            }
        }
    }

    /// The cars pulled apart as far as nobody sees it.
    fn resolve_the_queues(&mut self, around: &mut AroundTheCrowd<'_>) {
        self.pull_the_queues_apart(around, around.view.drawn);
    }

    /// The cars by lane and place, moved apart from the front backwards; what is left is how far each is behind the one
    /// ahead. **None is moved where `seen` would show it**, `seen` having no size before there is a picture: it waits as
    /// near as it is until the one ahead has driven on, and what cannot be moved back holds up the one before it.
    fn pull_the_queues_apart(&mut self, around: &mut AroundTheCrowd<'_>, seen: Rect) {
        self.sort_by_kind();
        for (_, queue) in self.queues.iter_mut() {
            queue.clear();
        }
        for &line in &self.cars {
            let car = &mut self.bodies[line];
            car.follow(None);
            let lane = car.now().lane;
            self.queues.get_or_insert_with(lane, Vec::new).push(line);
        }
        let (car, bodies) = (&self.car, &mut self.bodies);
        let streets = &mut self.grounds.streets(around);
        for (_, queue) in self.queues.iter_mut() {
            if queue.len() < 2 {
                continue;
            }
            sort_custom(queue, |one, other| {
                bodies[*one].now().along < bodies[*other].now().along
            });
            // Of the way the lane runs, and not of the way its last car is turned: one in the arc of a turn lies across it.
            let least = car.least_gap(bodies[queue[0]].now().street_runs_up);
            for place in (0..queue.len() - 1).rev() {
                let (line, ahead) = (queue[place], queue[place + 1]);
                let mut gap = bodies[ahead].now().along - bodies[line].now().along;
                let lacks = least - gap;
                if lacks > 0.0 {
                    let by = if lacks <= SHOWS_AS_NO_JUMP {
                        lacks
                    } else {
                        minf(lacks, room_behind(car, bodies, &queue[..=place], seen))
                    };
                    bodies[line].nudge_back(streets, by);
                    gap = if by == lacks { least } else { gap + by };
                }
                let speed = bodies[ahead].now().speed;
                bodies[line].follow(Some(Leader { gap, speed }));
            }
        }
    }

    /// Who drives in the lane a turning car lands in keeps the landing free, as behind one that stands there.
    fn keep_room_for_the_turning(&mut self) {
        for &line in &self.cars {
            let now = self.bodies[line].now();
            let Some(turn) = now.turn else {
                continue;
            };
            let holds_its_box = now.box_held.is_some_and(|(held, _)| held == turn.junction);
            if turn.junction.x >= 0 && !holds_its_box {
                continue;
            }
            let landing = turn.landing() - turn.room_behind;
            let mut follower = None;
            let mut closest = f64::INFINITY;
            for &other in self.queues.get(&turn.exit_lane).into_iter().flatten() {
                let behind = landing - self.bodies[other].now().along;
                if behind > 0.0 && behind < closest {
                    closest = behind;
                    follower = Some(other);
                }
            }
            if let Some(follower) = follower
                && closest < self.bodies[follower].now().gap_ahead
            {
                self.bodies[follower].follow(Some(Leader {
                    gap: closest,
                    speed: 0.0,
                }));
            }
        }
    }

    fn index_the_queues(&mut self) {
        let bodies = &self.bodies;
        self.cars_now.clear();
        self.cars_now
            .extend(self.cars.iter().map(|line| bodies[*line].now().clone()));
        self.grounds.road.rebuild(&self.cars_now);
    }

    fn book_the_turns(&mut self) {
        for &line in &self.cars {
            if let Some(turn) = &self.bodies[line].now().turn {
                let road = &mut self.grounds.road;
                road.claim(turn.exit_lane, turn.landing());
            }
        }
    }

    /// Every car that drives is asked how it goes past her, and of those that stand the next few in turn.
    fn tell_the_cars_of_her(&mut self, around: &mut AroundTheCrowd<'_>, her: &HerNow, delta: f64) {
        let city = around.city;
        self.wish.follow(delta, her, &city, around.lights);
        let here = her.place;
        self.horn_seconds = tuning::car_horn_time(city.road_px_at(city.world_to_tile(here)));
        let her = self.wish.her_on_the_street(her, &city);
        let reach = self.asks_within * self.asks_within;
        let streets = &mut self.grounds.streets(around);
        let (mut asked, mut first) = (0, 0);
        let mut standing = Vec::new();
        for (number, &line) in self.cars.iter().enumerate() {
            let car = &mut self.bodies[line];
            if car.now().place.distance_squared_to(here) > reach {
                car.be_told_of_her(streets, None);
            } else if !VehicleTouch::moves(car.now().speed) {
                first += usize::from(number < self.asks_from);
                standing.push(number);
                continue;
            } else {
                asked += u32::from(car.be_told_of_her(streets, Some(&her)));
            }
            streets.traffic.sees(car.now());
        }
        let mut left = Self::MOST_ASKED.saturating_sub(asked).max(1);
        for turn in 0..standing.len() {
            let number = standing[(first + turn) % standing.len()];
            if left == 0 {
                self.asks_from = number;
                return;
            }
            let car = &mut self.bodies[self.cars[number]];
            left -= u32::from(car.be_told_of_her(streets, Some(&her)));
            streets.traffic.sees(car.now());
        }
    }

    /// Every third car a step is told who is on the road before it. Who has to stand for it stands for the next one too.
    fn tell_the_cars_of_the_people(&mut self, around: &mut AroundTheCrowd<'_>) {
        let every = Self::PEOPLE_ASKED_EVERY;
        self.asks_of_the_people = (self.asks_of_the_people + 1) % every;
        for number in (self.asks_of_the_people as usize..self.cars.len()).step_by(every as usize) {
            let (road, car) = (&mut self.grounds.road, &mut self.bodies[self.cars[number]]);
            if let CrowdId::Car(id) = car.now().id {
                let before = road.road_before(id);
                car.be_told_of_the_people(before);
                road.sees(car.now());
            }
            for who in self.grounds.road.told_to_stand() {
                self.tell_of_the_cars(around, who, true);
            }
        }
    }

    /// Somebody on the road stands before a car from now on, or no longer.
    fn tell_of_the_cars(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        who: WalkerId,
        is_to_stand: bool,
    ) {
        let id = CrowdId::Walker(who);
        let Some(body) = self.bodies.iter_mut().find(|body| body.now().id == id) else {
            return;
        };
        let streets = &mut self.grounds.streets(around);
        if is_to_stand {
            body.end_the_plan();
        }
        body.hear_of_the_cars(streets);
        streets.traffic.sees(body.now());
    }

    /// Whether the car on `line` has some of itself in the box it holds, and is not only too near to stop before it.
    fn stands_in_the_box(&self, lattice: &StreetLattice, line: usize) -> bool {
        let (now, lane) = (self.bodies[line].now(), self.bodies[line].lane());
        // In the arc of a turn at a junction; a half turn in the street holds no box of its own.
        if now.is_in_the_arc && now.turn.is_some_and(|turn| turn.junction.x >= 0) {
            return true;
        }
        let crossing = lattice.cross_streets(lane.runs_up);
        let is_in = |along: f64| crossing.offset_at(crossing.coordinate_at(along)) >= 0;
        is_in(lane.along() - now.nose) || is_in(lane.along() + now.nose)
    }

    /// Who goes into which junction: nobody into a box whose crossing arm is held, nobody who could not leave it, and of
    /// those left the one [`Keeper::goes_first`] names, where no light decides.
    fn give_way_at_junctions(&mut self, around: &mut AroundTheCrowd<'_>) {
        let lattice = around.city.map.lattice();
        let mut occupied: OrderedMap<Cell, i64> = OrderedMap::new();
        let mut in_the_box: OrderedMap<Cell, Vec<usize>> = OrderedMap::new();
        let mut approaching: OrderedMap<Cell, Vec<(usize, f64)>> = OrderedMap::new();
        for number in 0..self.cars.len() {
            let line = self.cars[number];
            self.bodies[line].hold_at_a_junction(f64::INFINITY);
            let now = self.bodies[line].now();
            if let Some((held, arms)) = now.box_held {
                *occupied.get_or_insert_with(held, || 0) |= i64::from(arms);
                if self.stands_in_the_box(lattice, line) {
                    in_the_box.get_or_insert_with(held, Vec::new).push(line);
                }
                continue;
            }
            if now.turn.is_some_and(|turn| turn.junction.x < 0) {
                continue;
            }
            if let Some((junction, distance)) = now.junction_ahead
                && distance <= tuning::CAR_JUNCTION_SIGHT
            {
                approaching
                    .get_or_insert_with(junction, Vec::new)
                    .push((line, distance));
            }
        }
        if around.moves.road.is_asked() {
            let there = self.cars.iter().map(|line| {
                let now = self.bodies[*line].now();
                CarOnTheRoad::new(now.place, now.heading, self.car.half_extents(now.heading))
            });
            let there: Vec<CarOnTheRoad> = there.collect();
            around.moves.road.tell(&there, &occupied);
        }
        let held: Vec<(Cell, u8)> = occupied
            .iter()
            .map(|(junction, arms)| (*junction, *arms as u8))
            .collect();
        self.grounds.road.rebuild_boxes(&held);
        for (junction, there) in in_the_box.iter() {
            if occupied.get(junction) == Some(&i64::from(Self::BOTH_ARMS)) {
                self.collide_in_the_box(there);
            }
        }
        for junction in around.moves.road.boxes_taken() {
            occupied.insert(junction, i64::from(Self::BOTH_ARMS));
            self.grounds.road.hold_box(junction, Self::BOTH_ARMS);
        }
        let cleared = around.moves.road.boxes_cleared();
        for (junction, queue) in approaching.iter() {
            let busy = occupied.get(junction).copied().unwrap_or(0);
            let cleared = cleared.get(junction).copied();
            self.let_into_a_junction(around, *junction, queue, busy, cleared);
        }
        for &line in &self.cars {
            self.grounds.road.sees(self.bodies[line].now());
        }
        for (junction, _) in self.grounds.road.walked_over() {
            self.grounds.road.hold_box(junction, Self::BOTH_ARMS);
        }
    }

    fn let_into_a_junction(
        &mut self,
        around: &AroundTheCrowd<'_>,
        junction: Cell,
        queue: &[(usize, f64)],
        busy: i64,
        cleared: Option<Vec2>,
    ) {
        let mut can_go = Vec::with_capacity(queue.len());
        let mut has_a_turn = Vec::with_capacity(queue.len());
        for &(line, distance) in queue {
            let now = self.bodies[line].now();
            let crossing_arm = if now.runs_up { 2 } else { 1 };
            let is_red = around.lights.is_red(junction, now.runs_up);
            let waits =
                now.waits_for_people && now.has_stood < base::crowd_numbers::STANDS_FOR_PEOPLE;
            let makes_way = cleared.is_some_and(|way| now.heading.dot(way) < 0.5);
            let mut is_free = !makes_way
                && !is_red
                && !waits
                && !now.holds_for_her
                && self.can_clear_the_box(around, line, distance);
            self.bodies[line].be_told_of_the_junction(is_free, is_red);
            let now = self.bodies[line].now();
            is_free = is_free && !now.waits_for_people;
            if let CrowdId::Car(car) = now.id {
                is_free = is_free && !self.brought_cars.holds_back(car);
            }
            can_go.push(is_free && busy & crossing_arm == 0);
            has_a_turn.push(is_free && now.has_its_turn);
        }
        let winner = if around.lights.is_signalled(junction) {
            None
        } else {
            self.first_through(queue, if busy == 0 { &can_go } else { &has_a_turn })
        };
        let winner_runs_up = winner.map(|line| self.bodies[line].now().runs_up);
        for (&(line, distance), can_go) in queue.iter().zip(can_go) {
            let runs_up = self.bodies[line].now().runs_up;
            if !can_go || winner_runs_up.is_some_and(|winner| winner != runs_up) {
                let stop = base::crowd_numbers::stop_line(distance, tuning::CAR_STOP_LINE_SPARE);
                self.bodies[line].hold_at_a_junction(maxf(0.0, stop));
            } else {
                let arm = if runs_up { 1 } else { 2 };
                self.grounds.road.hold_box(junction, arm);
            }
        }
    }

    fn collide_in_the_box(&mut self, there: &[usize]) {
        for (number, &one) in there.iter().enumerate() {
            for &two in &there[number + 1..] {
                let (first, second) = (self.bodies[one].now(), self.bodies[two].now());
                if first.runs_up == second.runs_up {
                    continue;
                }
                let apart = (first.place - second.place).abs();
                if apart.y() > self.car.half_length(true) + self.car.half_width(false)
                    || apart.x() > self.car.half_width(true) + self.car.half_length(false)
                {
                    continue;
                }
                self.bodies[one].be_crashed_into();
                self.bodies[two].be_crashed_into();
            }
        }
    }

    fn first_through(&self, queue: &[(usize, f64)], can_go: &[bool]) -> Option<usize> {
        let mut best: Option<(usize, f64)> = None;
        for (&one, can_go) in queue.iter().zip(can_go) {
            if *can_go && best.is_none_or(|best| self.goes_first(one, best)) {
                best = Some(one);
            }
        }
        best.map(|(line, _)| line)
    }

    /// The booms: each stays up while a car or she is under it, and goes up for the nearest car once that has stood
    /// before it for long enough.
    fn stop_for_gates(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        delta: f64,
    ) {
        for &line in &self.cars {
            self.bodies[line].hold_at_a_gate(f64::INFINITY);
        }
        for number in 0..around.gates.all().len() {
            let id = GateId(u32::try_from(number).expect("a day has few gates"));
            if !around.gates.gate(id).holds_cars() {
                continue;
            }
            let at = around.gates.gate(id).ground_point();
            let mut nearest: Option<usize> = None;
            let mut nearest_along = f64::INFINITY;
            let mut is_one_under_it = false;
            for &line in &self.cars {
                let now = self.bodies[line].now();
                let offset = at - now.place;
                let along = offset.dot(now.heading);
                if (offset - now.heading * along).length() > Self::GATE_LANE_TOLERANCE {
                    continue;
                }
                is_one_under_it |= along.abs() <= 2.0 * now.nose;
                if along > 0.0 && along <= tuning::CAR_JUNCTION_SIGHT && along < nearest_along {
                    nearest_along = along;
                    nearest = Some(line);
                }
            }
            let gate = around.gates.gate_to_move(id);
            if gate.is_boom_up() {
                let is_she_under =
                    her.is_some_and(|her| her.place.distance_to(at) <= self.under_the_boom(at));
                gate.set_boom_up(is_one_under_it || is_she_under);
                if !gate.is_boom_up() {
                    gate.release_hold();
                }
                continue;
            }
            let Some(line) = nearest else {
                gate.release_hold();
                continue;
            };
            let now = self.bodies[line].now();
            let (speed, setback) = (now.speed, self.car.stop_line_setback(now.runs_up));
            if nearest_along >= base::crowd_numbers::braking_distance(speed) + setback {
                gate.release_hold();
                continue;
            }
            self.bodies[line].hold_at_a_gate(maxf(0.0, nearest_along - setback));
            if speed < tuning::CAR_STOPPED_SPEED {
                gate.hold_for(delta);
                if gate.held_for() >= Self::GATE_STOP_SECONDS {
                    gate.set_boom_up(true);
                }
            }
        }
        for &line in &self.cars {
            self.grounds.road.sees(self.bodies[line].now());
        }
    }

    fn under_the_boom(&self, at: Vec2) -> f64 {
        self.boom.on_the_street_at(at).solid_reach()
            + tuning::PLAYER_BODY_RADIUS
            + base::her_numbers::PRAM_BODY_RADIUS
    }

    /// Each walker sees the nearest hut before him, the first of two as near, and keeps in its line.
    fn hold_walkers_at_doors(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        let huts = around.huts.huts().len();
        if huts == 0 {
            return;
        }
        let streets = &mut self.grounds.streets(around);
        for &line in &self.walkers {
            let (at, way) = (
                self.bodies[line].now().place,
                self.bodies[line].now().heading,
            );
            let mut ahead: Option<(GateId, f64)> = None;
            for number in 0..huts {
                let hut = streets.huts.huts()[number];
                let sees = streets.huts.seen_from(hut);
                if let Some(along) = streets.huts.in_front_of(hut, at, way, sees)
                    && ahead.is_none_or(|(_, nearest)| along < nearest)
                {
                    ahead = Some((hut, along));
                }
            }
            self.bodies[line].see_a_hut_ahead(ahead);
            self.bodies[line].keep_in_the_huts_line(streets, delta);
        }
    }

    /// There is room past the box for a whole car, and no figure of the events on the way there.
    fn can_clear_the_box(&self, around: &AroundTheCrowd<'_>, line: usize, distance: f64) -> bool {
        let car = &self.bodies[line];
        let now = car.now();
        let crossing = around.city.map.lattice().cross_streets(now.runs_up);
        let far_side = distance + crossing.width_px();
        let needed = far_side + self.car.least_gap(now.runs_up);
        car.road_before_a_figure(around.moves, needed + now.nose) >= needed
            && base::crowd_numbers::has_room_past_a_box(
                now.runs_up,
                far_side,
                now.gap_ahead,
                now.leader_speed,
            )
    }

    /// Who has waited long enough for the people goes first, then who is nearer by more than a car's length, then who
    /// comes from the right.
    fn goes_first(&self, one: (usize, f64), other: (usize, f64)) -> bool {
        let (first, second) = (self.bodies[one.0].now(), self.bodies[other.0].now());
        if first.has_its_turn != second.has_its_turn {
            return first.has_its_turn;
        }
        let difference = one.1 - other.1;
        if difference.abs() > Self::CAR_JUNCTION_TIE {
            return difference < 0.0;
        }
        let right = Vec2::new(-second.heading.y(), second.heading.x());
        (first.place - second.place).dot(right) > 0.0
    }

    // ---- she
    fn meet_her(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: &HerNow,
        orders: &mut Vec<HerOrder>,
        told: &mut Vec<Told>,
    ) {
        let here = her.place;
        let city = around.city;
        let is_on_the_road = Tile::is_road(city.tile_at(city.world_to_tile(here)));
        let going = if her.velocity.length() <= tuning::IDLE_SPEED_THRESHOLD {
            Vec2::ZERO
        } else {
            her.velocity
        };
        self.sort_by_kind();
        let mut shove = Vec2::ZERO;
        for number in 0..self.walkers.len() {
            let line = self.walkers[number];
            let away = self.bodies[line].now().place.distance_squared_to(here);
            if away > Self::BEYOND_CONTACT * Self::BEYOND_CONTACT {
                self.bodies[line].be_touched(false);
                continue;
            }
            let streets = &mut self.grounds.streets(around);
            self.bodies[line].make_way_for(streets, here, going);
            shove += self.bump(around, line, here, told);
        }
        let mut is_closing = false;
        if is_on_the_road {
            for number in 0..self.cars.len() {
                let line = self.cars[number];
                let distance = self.bodies[line].now().place.distance_to(here);
                if distance <= tuning::CAR_ZEBRA_SIGHT && self.strikes(line, here) {
                    if let CrowdId::Car(car) = self.bodies[line].now().id {
                        self.car_that_struck_her = Some(car);
                    }
                    told.push(Told::CarStruck(sources::given(&self.bodies, &city, here)));
                    told.push(Told::HardFail(Self::CAR_STRIKE.to_owned()));
                    return;
                }
                if distance <= self.horn_watch {
                    is_closing |= self.horn(&city, line, here, told);
                }
            }
        }
        if shove != Vec2::ZERO {
            orders.push(HerOrder::Shove(shove.normalized() * Self::BUMP_SHOVE_SPEED));
        }
        if is_closing {
            let (mark, source) = (Alert::Soon, AlertSource::Crowd);
            orders.push(HerOrder::Warn(mark, Self::CAR_WARNING_HOLD, source));
        } else if !is_on_the_road {
            orders.push(HerOrder::StandDown(AlertSource::Crowd));
        }
    }

    /// The shove she gets of this walker, who is moved out of her and steps aside.
    fn bump(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        line: usize,
        here: Vec2,
        told: &mut Vec<Told>,
    ) -> Vec2 {
        let walker = &mut self.bodies[line];
        let away = walker.now().place - here;
        let overlap = ports::bump_overlap(away.length(), walker.is_touched(), Self::BUMP_RADIUS);
        if overlap == 0.0 {
            walker.be_touched(false);
            return Vec2::ZERO;
        }
        let direction = ports::bump_direction(away, walker.now().heading);
        let streets = &mut self.grounds.streets(around);
        walker.be_pushed(
            streets,
            direction * overlap * (1.0 - Self::BUMP_PLAYER_SHARE),
        );
        if !walker.is_touched() {
            walker.be_touched(true);
            walker.startle(Self::BUMP);
            let given = sources::given(&self.bodies, &around.city, here);
            told.push(Told::CrowdBumped(here, Some(given)));
        }
        let walker = &mut self.bodies[line];
        let streets = &mut self.grounds.streets(around);
        let (aside, seconds) = (tuning::BUMP_STEP_ASIDE, tuning::BUMP_STEP_ASIDE_TIME);
        walker.step_aside(streets, direction, aside, seconds);
        -direction * overlap
    }

    fn strikes(&self, line: usize, here: Vec2) -> bool {
        let now = self.bodies[line].now();
        self.car_that_struck_her.is_none()
            && now.speed >= tuning::CAR_STRIKE_MIN_SPEED
            && self.car.front_covers(now.place, now.heading, here, 1.0)
    }

    fn horn(
        &mut self,
        world: &dyn WorldMap,
        line: usize,
        here: Vec2,
        told: &mut Vec<Told>,
    ) -> bool {
        let seconds = self.horn_seconds;
        if !self.bodies[line].sounds_its_horn_at(here, seconds) {
            return false;
        }
        if !self.bodies[line].is_startled() {
            told.push(Told::CarNearMiss(
                here,
                sources::given(&self.bodies, world, here),
            ));
        }
        let car = &mut self.bodies[line];
        car.startle(Self::HORN);
        true
    }

    // ---- an opening shot
    /// The timetable is made by `figures`; every draw of the shot is taken here, from its own stream.
    pub fn seat_cars_for_the_shot(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        way: &dyn CameraWay,
        mut timetable: Box<dyn PanOverTheCity>,
        places: &Places,
        mut draws: Random,
    ) {
        timetable.plan(around.city, way, places, self.shot_car_room(), &mut draws);
        self.shot_draws = Some(draws);
        let now = way.now();
        while let Some(car) = timetable.next(now) {
            if self.is_short_of_cars(&*timetable, &car, now) {
                self.put_down_a_shot_car(around, &car, now);
            }
        }
        self.shot_timetable = Some(timetable);
        self.resolve_and_settle(around);
    }

    pub fn let_go_of_the_shot_cars(&mut self, around: &mut AroundTheCrowd<'_>) {
        self.end_the_shots_seating();
        let all: Vec<CarId> = self.shot_cars.keys().copied().collect();
        for car in all {
            self.let_go_of_a_shot_car(around, car);
        }
    }

    /// The shot's camera stands for nobody knows how long, so the ground that was held for its way back is let go and the day's
    /// own cars come in again: its timetable stands with it and brings no other. Nothing while the whole city's are held.
    pub fn let_new_cars_in(&mut self) {
        if self.is_a_patch_held {
            self.let_cars_in();
        }
    }

    fn end_the_shots_seating(&mut self) {
        self.shot_timetable = None;
        self.shot_draws = None;
    }

    /// Every walker is rolled a place of the field anew.
    pub fn place_the_walkers_anew(&mut self, around: &mut AroundTheCrowd<'_>) {
        self.sort_by_kind();
        let streets = &mut self.grounds.streets(around);
        for (placed, &line) in self.walkers.iter().enumerate() {
            let axis_roll = if placed % 2 == 0 { 0.0 } else { 1.0 };
            self.bodies[line].be_placed_anew(streets, axis_roll);
        }
    }

    /// The streets round where the camera sets out get their people at once, and each street it comes to before it is seen.
    pub fn seat_walkers_for_the_shot(&mut self, around: &mut AroundTheCrowd<'_>, draws: Random) {
        self.follow_the_focus(around);
        self.sort_by_kind();
        self.day_walkers = self.walkers.len();
        self.grounds.field.outrun_the_walkers(true);
        self.streets_coming_in = Some(StreetsComingIn::new(self.day_walkers as i64, draws));
        self.seat_the_walkers_coming_in(around, true);
    }

    /// The walkers over the day's number go, the farthest first of those nobody sees.
    pub fn let_go_of_the_shot_walkers(&mut self, around: &mut AroundTheCrowd<'_>) {
        if self.streets_coming_in.take().is_none() {
            return;
        }
        self.seats_owed.clear();
        self.grounds.field.outrun_the_walkers(false);
        self.sort_by_kind();
        let over = self.walkers.len().saturating_sub(self.day_walkers);
        let middle = self.grounds.field.center();
        let view = around.view;
        let nows = self.walkers.iter().map(|line| self.bodies[*line].now());
        let mut unseen: Vec<(CrowdId, f64)> = nows
            .filter(|now| self.is_unseen(view, now))
            .map(|now| (now.id, now.place.distance_squared_to(middle)))
            .collect();
        sort_custom(&mut unseen, |one, other| one.1 > other.1);
        for (id, _) in unseen.into_iter().take(over) {
            self.take_off_the_street(around, id);
        }
    }

    fn seat_the_walkers_coming_in(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        is_under_a_cut: bool,
    ) {
        let Some(coming_in) = &mut self.streets_coming_in else {
            return;
        };
        self.seats_owed
            .extend(coming_in.owed(around.city, &self.grounds.field));
        if self.seats_owed.is_empty() {
            return;
        }
        let field = &self.grounds.field;
        let has_left =
            |now: &LaneBodyNow| matches!(now.id, CrowdId::Walker(_)) && field.has_left(now.place);
        let bodies = self.bodies.iter().enumerate();
        let mut left: Vec<usize> = bodies
            .filter(|(_, body)| has_left(body.now()))
            .map(|(line, _)| line)
            .collect();
        let most = if is_under_a_cut {
            self.seats_owed.len()
        } else {
            Self::WALKER_SEATS_PER_TICK.min(self.seats_owed.len())
        };
        for _ in 0..most {
            let Some(stretch) = self.seats_owed.pop_front() else {
                return;
            };
            let on = Seat {
                is_under_a_cut,
                ..stretch
            };
            let Some(&line) = left.last() else {
                self.seat_one_more_walker(around, on);
                continue;
            };
            if self.bodies[line].be_seated_on(&mut self.grounds.streets(around), on) {
                left.pop();
            }
        }
    }

    fn seat_one_more_walker(&mut self, around: &mut AroundTheCrowd<'_>, on: Seat) {
        let Some(coming_in) = &mut self.streets_coming_in else {
            return;
        };
        let seed = coming_in.roll_a_seed();
        let down = SetDown::SomewhereInTheField { axis_roll: 0.0 };
        let made = self.make(around, false, seed, down);
        let mut made = made.expect("only a body set down at one place is refused");
        let streets = &mut self.grounds.streets(around);
        if made.be_seated_on(streets, on) {
            self.bodies.push(made);
        } else {
            made.go_off_the_street(streets);
        }
    }

    /// One car of the shot a step: one comes whose moment it is, or one goes that has left the picture.
    fn seat_the_shots_next_car(&mut self, around: &mut AroundTheCrowd<'_>) {
        // A step without the camera leaves the timetable as it is: the shot's cars come once it goes on.
        let Some(way) = around.shot else {
            return;
        };
        let Some(mut timetable) = self.shot_timetable.take() else {
            return;
        };
        let now = way.now();
        let next = timetable.next(now);
        let is_seated = next.is_some_and(|car| {
            self.is_short_of_cars(&*timetable, &car, now)
                && timetable.is_unseen(place_of(&car, now), now)
                && self.put_down_a_shot_car(around, &car, now)
        });
        self.shot_timetable = Some(timetable);
        if is_seated {
            return;
        }
        let view = around.view;
        let gone = self.shot_cars.iter().find(|(car, leaves)| {
            now > **leaves
                && self
                    .find(CrowdId::Car(**car))
                    .is_some_and(|line| self.is_unseen(view, self.bodies[line].now()))
        });
        if let Some(car) = gone.map(|(car, _)| *car) {
            self.let_go_of_a_shot_car(around, car);
        }
    }

    fn is_short_of_cars(&self, timetable: &dyn PanOverTheCity, car: &PannedCar, now: f64) -> bool {
        for lead in Self::SHOT_CAR_LEADS {
            let moment = maxf(car.enters, now) + lead;
            if moment > car.leaves {
                break;
            }
            let picture = timetable.picture_at(moment);
            let shown = self.shot_cars.keys().filter(|car| {
                self.find(CrowdId::Car(**car)).is_some_and(|line| {
                    let there = self.bodies[line].now();
                    picture.has_point(there.place + there.velocity * (moment - now))
                })
            });
            if shown.count() < ports::CARS_IN_VIEW as usize {
                return true;
            }
        }
        false
    }

    fn shot_car_room(&self) -> f64 {
        2.0 * self.car.least_gap(false)
    }

    fn put_down_a_shot_car(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        car: &PannedCar,
        now: f64,
    ) -> bool {
        let (lane, along) = (
            LaneKey::of(car.lane),
            along_at(car, now) * car.lane.direction,
        );
        if !self.has_room_in_a_lane(lane, along) {
            return false;
        }
        let Some(draws) = &mut self.shot_draws else {
            return false;
        };
        let seed = draws.randi();
        let down = SetDown::Here {
            place: place_of(car, now),
            heading: car.lane.heading(),
            speed: Some(car.speed),
        };
        let Ok(mut made) = self.make(around, true, seed, down) else {
            return false;
        };
        if !self.takes_its_box(around, &mut *made) {
            return false;
        }
        made.is_drawn_from_here();
        if let CrowdId::Car(id) = made.now().id {
            self.shot_cars.insert(id, car.leaves);
        }
        self.bodies.push(made);
        true
    }

    /// Whether no car of the lane stands within the room a car put down takes of `along`.
    fn has_room_in_a_lane(&self, lane: LaneKey, along: f64) -> bool {
        let room = self.shot_car_room();
        let mut nows = self.bodies.iter().map(|body| body.now());
        !nows.any(|there| {
            matches!(there.id, CrowdId::Car(_))
                && there.lane == lane
                && (there.along - along).abs() < room
        })
    }

    /// A car just put down takes what it holds of a junction box, asked here since a body says it of itself: where the
    /// crossing arm holds the box it is taken off again, since nobody may cross it there.
    fn takes_its_box(&mut self, around: &mut AroundTheCrowd<'_>, made: &mut dyn CrowdBody) -> bool {
        let Some((junction, arms)) = made.now().box_held else {
            return true;
        };
        if self.grounds.road.is_held_across(junction, arms) {
            made.go_off_the_street(&mut self.grounds.streets(around));
            return false;
        }
        self.grounds.road.hold_box(junction, arms);
        true
    }

    fn let_go_of_a_shot_car(&mut self, around: &mut AroundTheCrowd<'_>, car: CarId) {
        self.shot_cars.erase(&car);
        self.take_off_the_street(around, CrowdId::Car(car));
    }

    // ---- cars held back
    fn find(&self, id: CrowdId) -> Option<usize> {
        self.bodies.iter().position(|body| body.now().id == id)
    }

    /// The body leaves the list and the street, with all it held.
    fn take_off_the_street(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        id: CrowdId,
    ) -> Option<Box<dyn CrowdBody>> {
        let line = self.find(id)?;
        let mut body = self.bodies.remove(line);
        body.go_off_the_street(&mut self.grounds.streets(around));
        if let CrowdId::Car(car) = id {
            self.brought_cars.is_gone(car);
            self.grounds.road.a_car_is_gone();
        }
        self.sort_by_kind();
        Some(body)
    }

    /// Takes the cars `these` names aside, to come in again later; a car of a shot goes for good.
    fn park_all(&mut self, around: &mut AroundTheCrowd<'_>, these: impl Fn(&LaneBodyNow) -> bool) {
        let nows = self.bodies.iter().map(|body| body.now());
        let cars: Vec<CarId> = nows
            .filter(|now| these(now))
            .filter_map(|now| match now.id {
                CrowdId::Car(car) => Some(car),
                CrowdId::Walker(_) => None,
            })
            .collect();
        for car in cars {
            if self.shot_cars.has(&car) {
                self.let_go_of_a_shot_car(around, car);
            } else {
                let parked = self.take_off_the_street(around, CrowdId::Car(car));
                self.parked.extend(parked);
            }
        }
    }

    /// Whether nobody sees this body as the view stands now: it may have moved since the body's own step.
    fn is_unseen(&self, view: &CrowdView, now: &LaneBodyNow) -> bool {
        is_out_of_view(now.place, now.nose, &self.grounds.field, view)
    }

    /// The cars nobody sees and that `are_meant` are taken aside.
    fn park_the_unseen(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        are_meant: impl Fn(&Road, Vec2) -> bool,
    ) {
        let nows = self.bodies.iter().map(|body| body.now());
        let there: Vec<CrowdId> = nows
            .filter(|now| {
                are_meant(&self.grounds.road, now.place) && self.is_unseen(around.view, now)
            })
            .map(|now| now.id)
            .collect();
        if !there.is_empty() {
            self.park_all(around, |now| there.contains(&now.id));
        }
    }

    fn park_the_cars_in_the_patch(&mut self, around: &mut AroundTheCrowd<'_>) {
        self.park_the_unseen(around, |road, at| road.holds_the_entry_at(at));
    }

    /// Puts a parked car down on its way to the crosswalk when one is wanted there and none is on its way. **The people
    /// at the curb let it go at once**: held for whoever steps out next, it would stand there until she is over the
    /// road, out of her sight.
    fn bring_a_car(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        let Some(way) = self.brought_cars.wanted() else {
            return;
        };
        if self.parked.is_empty()
            || self.is_one_on_its_way(&way)
            || !self.brought_cars.is_due(delta)
        {
            return;
        }
        let lane = way.lane();
        let Some(at) = way.place_for_one(
            around.city,
            &*self.car_places,
            self.grounds.field.looks_at(),
            tuning::OUT_OF_SIGHT + self.car.half_length(lane.vertical),
            self.grounds.field.half_extent(),
        ) else {
            return;
        };
        let key = LaneKey::of(lane);
        if !self.has_room_in_a_lane(key, at.dot(lane.heading())) {
            return;
        }
        // The slowest a car drives, so that she sees it come.
        let down = SetDown::Here {
            place: at,
            heading: lane.heading(),
            speed: Some(tuning::CAR_SPEED.x()),
        };
        let seed = self.brought_cars.seed(key);
        let Ok(mut made) = self.make(around, true, seed, down) else {
            self.next_car -= 1;
            return;
        };
        if !self.takes_its_box(around, &mut *made) {
            // A car that was never there takes no number.
            self.next_car -= 1;
            return;
        }
        made.has_stood_its_time_already();
        if let CrowdId::Car(car) = made.now().id {
            self.brought_cars.put_down(car);
        }
        made.is_drawn_from_here();
        self.bodies.push(made);
        // It is one of the day's own cars: a parked one goes for it.
        self.parked.pop();
    }

    /// Whether a car is in the lane that comes to that crosswalk, before it.
    fn is_one_on_its_way(&self, way: &CarsComingBy) -> bool {
        let lane = LaneKey::of(way.lane());
        let inside = self.grounds.field.well_inside();
        let mut nows = self.bodies.iter().map(|body| body.now());
        nows.any(|there| {
            matches!(there.id, CrowdId::Car(_))
                && there.lane == lane
                && inside.has_point(there.place)
                && way.before_the_crosswalk(there.place) > 0.0
        })
    }

    fn let_the_parked_in(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        self.bring_a_car(around, delta);
        if self.grounds.road.holds_every_entry() || self.parked.is_empty() {
            return;
        }
        self.let_in_clock -= delta;
        if self.let_in_clock > 0.0 {
            return;
        }
        self.let_in_clock = self.let_in_gap;
        let mut car = self.parked.remove(0);
        car.come_in_again(&mut self.grounds.streets(around));
        self.bodies.push(car);
    }

    /// The nearest walker within `reach` of `at` who stands on one of `kinds` and passes `is_right`; the later of two as
    /// near.
    fn passer_by_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
        kinds: &[TileType],
        is_right: impl Fn(&dyn CrowdBody) -> bool,
    ) -> Option<(WalkerId, Vec2)> {
        if self.grounds.field.has_stretch() {
            return None;
        }
        let mut found = None;
        let mut nearest = reach;
        for body in &self.bodies {
            let now = body.now();
            let CrowdId::Walker(id) = now.id else {
                continue;
            };
            let distance = now.place.distance_to(at);
            if now.is_held_at_a_hut || distance > nearest || self.given_up.contains(&id) {
                continue;
            }
            if kinds.contains(&city.tile_type_at_world(now.place)) && is_right(&**body) {
                found = Some((id, now.place));
                nearest = distance;
            }
        }
        found
    }
}

/// Godot's `roundi()` of a number of bodies.
fn whole_number(count: f64) -> i64 {
    count.round() as i64
}

/// How far the last car of `queue`, which goes from the back to the front, may be moved back with nobody seeing a car
/// move in `seen`: up to the edge of the picture, itself and each behind it that would have to make room.
fn room_behind(
    car: &VehicleFootprint,
    bodies: &[Box<dyn CrowdBody>],
    queue: &[usize],
    seen: Rect,
) -> f64 {
    if !seen.has_area() {
        return f64::INFINITY;
    }
    let seen = SeenGround {
        picture: seen,
        margin: 0.0,
        covered: None,
    };
    let mut room = f64::INFINITY;
    let mut spare = 0.0;
    let mut ahead: Option<&LaneBodyNow> = None;
    for &line in queue.iter().rev() {
        let now = bodies[line].now();
        if let Some(ahead) = ahead {
            spare += ahead.along - now.along - car.least_gap(now.street_runs_up);
        }
        let up = now.street_runs_up;
        let (long, wide) = (car.half_length(up), car.half_width(up));
        let (half, back) = if up {
            (Vec2::new(wide, long), Vec2::new(0.0, -now.direction))
        } else {
            (Vec2::new(long, wide), Vec2::new(-now.direction, 0.0))
        };
        let own = seen.comes_into_view_after(now.place, back, Rect::at(-half, half * 2.0));
        room = minf(room, maxf(0.0, own + spare));
        ahead = Some(now);
    }
    room
}

fn along_at(car: &PannedCar, moment: f64) -> f64 {
    car.along + car.lane.direction * car.speed * (moment - car.since)
}
fn place_of(car: &PannedCar, moment: f64) -> Vec2 {
    car.lane.point(along_at(car, moment), car.across)
}

impl PassersBy for Keeper {
    fn walker_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
        inside: Rect,
    ) -> Option<(WalkerId, Vec2)> {
        let kinds = [TileType::Sidewalk, TileType::Crossing];
        let is_in_view = |body: &dyn CrowdBody| inside.encloses(body.picture_box());
        self.passer_by_near(city, at, reach, &kinds, is_in_view)
    }
    fn walker_still_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
    ) -> Option<(WalkerId, Vec2)> {
        let kinds = [TileType::Sidewalk, TileType::Crossing, TileType::Road];
        self.passer_by_near(city, at, reach, &kinds, |_| true)
    }
    fn give_up_the_walker(
        &mut self,
        city: CityNow<'_>,
        walker: WalkerId,
        huts: &mut dyn HutLines,
    ) -> Option<(Vec2, Color)> {
        let kinds = [TileType::Sidewalk, TileType::Crossing, TileType::Road];
        let line = self.find(CrowdId::Walker(walker))?;
        let body = &self.bodies[line];
        let at = body.now().place;
        let is_there = !self.grounds.field.has_stretch()
            && !body.now().is_held_at_a_hut
            && !self.given_up.contains(&walker)
            && kinds.contains(&city.tile_type_at_world(at));
        if !is_there {
            return None;
        }
        for hut in huts.huts().to_vec() {
            huts.leave(hut, InLine::Walker(walker));
        }
        self.given_up.push(walker);
        Some((at, body.seen().coat))
    }
}

impl CarsMakeWay for Keeper {
    fn recycle_cars_on(&mut self, around: &mut AroundTheCrowd<'_>, tiles: &[Cell]) {
        if tiles.is_empty() {
            return;
        }
        let city = around.city;
        let grid = city.grid();
        let streets = &mut self.grounds.streets(around);
        for body in &mut self.bodies {
            let now = body.now();
            let is_on_them = matches!(now.id, CrowdId::Car(_)) && {
                let under = body.shape().tiles_under(grid, now.place, now.heading);
                under.iter().any(|tile| tiles.contains(tile))
            };
            if is_on_them {
                body.leave_if_unseen(streets);
            }
        }
    }
    fn hold_new_cars(&mut self, around: &mut AroundTheCrowd<'_>, on: Option<HeldGround>) {
        // The whole city's hold covers a patch's, which changes nothing while it stands.
        if on.is_some() && self.grounds.road.holds_every_entry() {
            return;
        }
        self.is_a_patch_held = on.is_some();
        self.grounds.road.hold_entries(on);
        if self.is_a_patch_held {
            self.park_the_cars_in_the_patch(around);
        } else {
            self.park_the_unseen(around, |_, _| true);
        }
    }
    fn let_cars_in(&mut self) {
        self.is_a_patch_held = false;
        self.grounds.road.let_entries_in();
        self.let_in_gap = Self::LET_IN_OVER / maxf(1.0, self.parked.len() as f64);
        self.let_in_clock = 0.0;
        self.brought_cars.end();
    }
    fn wait_with_a_car_at(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        street: StreetId,
        junction: Cell,
    ) {
        let lattice = around.city.map.lattice();
        let segment = Segment::new(lattice, street.junction, !street.runs_up);
        self.brought_cars
            .wait_at(CarsComingBy::new(lattice, &segment, junction));
    }
    fn send_cars_by(&mut self, another_follows: bool) {
        self.brought_cars.send_by(another_follows);
    }
}

impl Crowd for Keeper {
    fn bodies(&self) -> Vec<&LaneBodyNow> {
        self.bodies.iter().map(|body| body.now()).collect()
    }
    fn car_that_struck_her(&self) -> Option<CarId> {
        self.car_that_struck_her
    }
    fn seen(&self) -> Vec<&CrowdSeen> {
        self.bodies.iter().map(|body| body.seen()).collect()
    }
}
