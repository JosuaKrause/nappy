//! One walker on a drawn street, with the cars, the lights and the places at a curb played by the fakes of `ports`: what
//! he does at a road, how whatever he holds there is given back, and how he meets ground that is shut and figures that
//! keep their course.

use super::super::super::tests::{bare_streets, streets_of};
use super::super::Body;
use crate::walkers::{ClearGround, Field, Huts, Kit, Walker};
use base::crowd_numbers;
use base::{Cell, Rect, Vec2};
use facts::{
    BodyOwner, CityMap, CityNow, CrowdLanes, GateId, MoveId, MoveProposal, Moves, Today,
    TrafficSignals, WorldMap,
};
use ports::{
    CarId, ClearRuns, CrowdBody, CrowdField, CrowdId, CrowdView, FakeField, FakePastHer,
    FakeTraffic, FakeWays, HeldGround, HutLines, InLine, LaneBodyNow, LaneKey, RoadBefore, SetDown,
    Streets, Traffic, WalkOver, WalkerId,
};
use std::rc::Rc;

pub(super) const STEP: f64 = 1.0 / 30.0;
/// How wide a figure of an event is, round: `EventInstance.FIGURE_RADIUS`.
const FIGURE: f64 = 9.0;
/// The road he comes to and the street he walks along, by their numbers.
const ROAD: i64 = 4;
const STREET: i64 = 4;
pub(super) const PACE: f64 = 60.0;

pub(super) struct Street {
    pub(super) map: CityMap,
    pub(super) today: Today,
    pub(super) kit: Kit,
    /// The cars, and the places at the curbs with their lights.
    pub(super) cars: FakeTraffic,
    pub(super) curbs: FakeTraffic,
    pub(super) huts: Huts,
    pub(super) field: Field,
    pub(super) clear: ClearGround,
    pub(super) moves: Moves,
    pub(super) lights: TrafficSignals,
    pub(super) is_seen: bool,
    pub(super) ways: FakeWays,
}

impl Street {
    pub(super) fn new() -> Self {
        Self::on(bare_streets())
    }
    pub(super) fn on(map: CityMap) -> Self {
        let today = Today::new(&map);
        let mut field = Field::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        field.center_on(city, Self::at(&map, 0.0));
        Self {
            kit: Kit::new(&map, &rows::PictureSizes::default()),
            huts: Huts::new(map.lattice()),
            lights: TrafficSignals::new(&map),
            map,
            today,
            field,
            cars: FakeTraffic::default(),
            curbs: FakeTraffic::default(),
            clear: ClearGround::default(),
            moves: Moves::default(),
            is_seen: true,
            ways: FakeWays::default(),
        }
    }
    /// The curb's edge, for somebody who goes right along the upper sidewalk's first lane, and so many px before it.
    pub(super) fn at(map: &CityMap, before: f64) -> Vec2 {
        Self::at_going(map, Vec2::RIGHT, before)
    }
    /// The same for somebody who goes `heading`, right or down: so many px before the road, on the first lane of the
    /// sidewalk of the street he walks along.
    pub(super) fn at_going(map: &CityMap, heading: Vec2, before: f64) -> Vec2 {
        let runs_up = heading.x() == 0.0;
        let (street, road) = (
            map.lattice().streets(runs_up),
            map.lattice().cross_streets(runs_up),
        );
        let lanes = street.sidewalk_lanes();
        let line = CrowdLanes::walker_lane_center(street, STREET, lanes[0], lanes);
        let along = road.middle_px(ROAD) - road.road_px() * 0.5 - before;
        if runs_up {
            Vec2::new(line, along)
        } else {
            Vec2::new(along, line)
        }
    }
    fn short_of_the_curb(&self, body: &Body) -> f64 {
        Self::at(&self.map, 0.0).x() - body.core.lane.place.x()
    }
    pub(super) fn with<T>(&mut self, act: impl FnOnce(&mut Streets<'_>) -> T) -> T {
        let mut cars = std::mem::take(&mut self.cars);
        let made = self.with_cars(&mut cars, act);
        self.cars = cars;
        made
    }
    fn with_cars<T>(
        &mut self,
        cars: &mut dyn Traffic,
        act: impl FnOnce(&mut Streets<'_>) -> T,
    ) -> T {
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        self.clear.refresh(city);
        self.moves.keepers.gather(&self.moves.proposed);
        let everything = Rect::at(Vec2::ZERO, city.world_size()).grow(1000.0);
        let nowhere = Rect::at(Vec2::new(-9000.0, -9000.0), Vec2::ONE);
        let view = CrowdView {
            drawn: if self.is_seen { everything } else { nowhere },
            ..CrowdView::default()
        };
        let past_her = FakePastHer::default();
        let pockets = FakeField(Rect::default());
        act(&mut Streets {
            traffic: cars,
            curbs: &mut self.curbs,
            huts: &mut self.huts,
            past_her: &past_her,
            turns: &past_her,
            ways: &self.ways,
            field: &self.field,
            pockets: &pockets,
            clear: &self.clear,
            view: &view,
            city,
            lights: &self.lights,
            moves: &mut self.moves,
        })
    }
    /// A walker so far before the curb who heeds a red light, or does not.
    pub(super) fn walker(&mut self, before: f64, heeds: bool) -> Body {
        self.walker_going(Vec2::RIGHT, before, heeds)
    }
    pub(super) fn walker_going(&mut self, heading: Vec2, before: f64, heeds: bool) -> Body {
        let place = Self::at_going(
            &self.map,
            Vec2::new(heading.x().abs(), heading.y().abs()),
            before,
        );
        self.walker_at(1, place, heading, heeds)
    }
    pub(super) fn walker_at(
        &mut self,
        number: u32,
        place: Vec2,
        heading: Vec2,
        heeds: bool,
    ) -> Body {
        self.walker_if_it_takes_him(number, place, heading, heeds)
            .expect("a sidewalk's lane takes him")
    }
    /// The same where the ground may take nobody, and why not.
    pub(super) fn walker_if_it_takes_him(
        &mut self,
        number: u32,
        place: Vec2,
        heading: Vec2,
        heeds: bool,
    ) -> Result<Body, &'static str> {
        let seed = (1..)
            .filter(|seed| {
                let share = (base::hash::hash_whole(*seed) % 1000) as f64 / 1000.0;
                (share < base::tuning::CROWD_WAITS_AT_RED) == heeds
            })
            .nth(number as usize - 1)
            .expect("some seed");
        let who = WalkerId(number);
        let kind = Box::new(Walker::new(who, self.kit.curb_grounds(), seed));
        let lattice = Rc::new(self.map.lattice().clone());
        let down = SetDown::Here {
            place,
            heading,
            speed: Some(PACE),
        };
        self.with(|streets| Body::new(CrowdId::Walker(who), kind, &lattice, seed, down, streets))
    }
    /// Somebody nobody sees, so far before the curb, who goes on by a plan.
    pub(super) fn on_a_plan(&mut self, before: f64) -> Body {
        self.is_seen = false;
        let mut body = self.walker(before, true);
        for _ in 0..30 {
            self.goes_for(&mut body, STEP);
            if body.core.plan.is_laid() {
                return body;
            }
        }
        panic!("he goes by no plan");
    }
    pub(super) fn goes_for(&mut self, body: &mut Body, seconds: f64) {
        for _ in 0..(seconds / STEP).round() as u32 {
            let inside = self.field.well_inside();
            self.with(|streets| {
                if !body.goes_on_quietly(streets, STEP, inside) {
                    body.step(streets, STEP);
                }
            });
        }
    }
    fn waits(&mut self, before: f64) -> Body {
        self.cars.is_full = true;
        let mut body = self.walker(before, true);
        self.goes_for(&mut body, 3.0);
        assert!(!self.curbs.waiting.is_empty(), "he has a place at the curb");
        body
    }
}

#[test]
fn he_stands_at_the_curb_while_no_gap_comes_and_goes_over_once_one_does() {
    let mut street = Street::new();
    let mut body = street.waits(60.0);
    let stood = body.now().place;
    assert_eq!(body.now().velocity, Vec2::ZERO);
    let short = street.short_of_the_curb(&body);
    assert!(short > 0.0 && short < 30.0, "{short} px before the curb");
    street.goes_for(&mut body, 5.0);
    assert_eq!(body.now().place, stood, "for as long as no gap comes");
    street.cars.is_full = false;
    let road = street.map.lattice().up().road_px();
    let mut slowest = f64::INFINITY;
    for _ in 0..300 {
        street.goes_for(&mut body, STEP);
        let short = street.short_of_the_curb(&body);
        if short < 0.0 && short > -road {
            slowest = slowest.min(body.now().velocity.x());
            assert!(
                street.curbs.waiting.is_empty(),
                "nobody on the road has a place"
            );
            assert!(
                !street.cars.on_the_road.is_empty(),
                "and the cars know of him"
            );
        }
    }
    assert_eq!(slowest, PACE, "he does not stop or slow down on the road");
    assert!(street.short_of_the_curb(&body) < -road);
    assert!(
        street.cars.on_the_road.is_empty(),
        "over it he is off the road"
    );
}

#[test]
fn a_red_light_keeps_who_heeds_it_and_nobody_else() {
    for heeds in [true, false] {
        let mut street = Street::new();
        street.curbs.is_red = true;
        let mut body = street.walker(60.0, heeds);
        street.goes_for(&mut body, 4.0);
        assert_eq!(street.short_of_the_curb(&body) > 0.0, heeds);
        street.curbs.is_red = false;
        street.goes_for(&mut body, 3.0);
        assert!(street.short_of_the_curb(&body) < 0.0, "on green he goes");
    }
}

#[test]
fn who_is_told_that_a_car_cannot_stop_stands_on_the_road_until_it_is_by() {
    let mut street = Street::new();
    let mut body = street.walker(40.0, true);
    while street.short_of_the_curb(&body) > -10.0 {
        street.goes_for(&mut body, STEP);
    }
    let at = body.now().place;
    street.cars.before_a_car = vec![WalkerId(1)];
    body.end_the_plan();
    street.with(|streets| body.hear_of_the_cars(streets));
    assert_eq!(body.now().velocity, Vec2::ZERO, "before his next step");
    street.goes_for(&mut body, 1.0);
    assert_eq!(body.now().place, at);
    street.cars.before_a_car.clear();
    street.with(|streets| body.hear_of_the_cars(streets));
    assert_eq!(body.now().velocity, Vec2::RIGHT * PACE, "at once again");
    street.goes_for(&mut body, 1.0);
    assert!(body.now().place.x() > at.x() + 0.9 * PACE);
}

/// Pushed onto the road while he steps aside he has taken no line over it, and no car holds him.
#[test]
fn who_has_no_line_over_the_road_walks_on_though_a_car_cannot_stop() {
    let mut street = Street::new();
    let mut body = street.walker(40.0, true);
    street.with(|streets| {
        body.step_aside(streets, Vec2::DOWN, 20.0, 2.0);
        body.be_pushed(streets, Vec2::RIGHT * 50.0);
    });
    street.goes_for(&mut body, STEP);
    assert!(
        street.short_of_the_curb(&body) < 0.0,
        "the case needs him on it"
    );
    street.cars.before_a_car = vec![WalkerId(1)];
    street.with(|streets| body.hear_of_the_cars(streets));
    assert!(body.now().velocity.x() > 0.0);
}

/// A place nobody gives back holds that curb for the rest of the day.
#[test]
fn every_way_out_gives_the_place_at_the_curb_back() {
    type Way = fn(&mut Body, &mut Streets<'_>);
    let ways: [(&str, Way); 4] = [
        ("given up", |body, streets| body.be_given_up(streets)),
        ("off the street", |body, streets| {
            body.go_off_the_street(streets)
        }),
        ("set down anew", |body, streets| {
            body.be_placed_anew(streets, 0.0)
        }),
        ("sent to an edge", |body, streets| {
            body.come_in_again(streets)
        }),
    ];
    for (what, way) in ways {
        let mut street = Street::new();
        let mut body = street.waits(50.0);
        street.with(|streets| way(&mut body, streets));
        assert!(street.curbs.waiting.is_empty(), "{what}");
    }
}

#[test]
fn who_steps_aside_at_the_curb_comes_back_to_his_place() {
    let mut street = Street::new();
    let mut body = street.waits(50.0);
    let stood = body.now().place;
    street.with(|streets| body.step_aside(streets, Vec2::DOWN, 20.0, 0.8));
    let mut farthest = 0.0;
    for _ in 0..120 {
        street.goes_for(&mut body, STEP);
        farthest = f64::max(farthest, (body.now().place.y() - stood.y()).abs());
    }
    assert!(farthest > 10.0, "he went {farthest} px to the side");
    assert!(
        body.now().place.distance_to(stood) < 0.01,
        "{:?}",
        body.now().place
    );
}

#[test]
fn he_goes_round_what_shuts_his_lane_and_turns_back_where_the_sidewalk_is_shut() {
    for is_whole in [false, true] {
        let mut street = Street::new();
        let mut body = street.walker(200.0, true);
        let lattice = street.map.lattice().clone();
        let start = body.now().place;
        let before = Vec2::new(start.x() + 96.0, start.y());
        let first = lattice.grid().tile_at(before);
        let rows = if is_whole {
            lattice.across().sidewalk_lanes().len() as i32 / 2
        } else {
            1
        };
        let shut: Vec<Cell> = (0..rows).map(|row| first + Cell::new(0, row)).collect();
        street
            .today
            .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
        let mut has_come_by = false;
        for _ in 0..120 {
            street.goes_for(&mut body, STEP);
            let tile = lattice.grid().tile_at(body.now().place);
            assert!(!shut.contains(&tile), "he stands in it at {tile:?}");
            has_come_by |= tile.x > first.x;
        }
        assert_eq!(has_come_by, !is_whole);
        assert_eq!(body.now().heading == Vec2::LEFT, is_whole);
    }
}

/// Off the picture he goes on by a plan; whatever is said to him ends it, or he walks on as if it had not been said.
#[test]
fn whatever_is_written_to_somebody_on_a_plan_ends_it() {
    type Write = fn(&mut Body, &mut Streets<'_>);
    let writes: [(&str, Write); 5] = [
        ("pushed", |body, streets| {
            body.be_pushed(streets, Vec2::new(0.0, 2.0))
        }),
        ("steps aside", |body, streets| {
            body.step_aside(streets, Vec2::DOWN, 20.0, 0.5)
        }),
        ("sees a hut", |body, _| {
            body.see_a_hut_ahead(Some((facts::GateId(0), 40.0)))
        }),
        ("set down anew", |body, streets| {
            body.be_placed_anew(streets, 1.0)
        }),
        ("told by the keeper", |body, _| body.end_the_plan()),
    ];
    for (what, write) in writes {
        let mut street = Street::new();
        let mut body = street.on_a_plan(200.0);
        street.with(|streets| write(&mut body, streets));
        assert!(!body.core.plan.is_laid(), "{what}");
    }
}

#[test]
fn a_picture_that_begins_anew_begins_at_once() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    street.goes_for(&mut body, 0.5);
    assert!(
        body.seen().travelled > 0.0,
        "his first steps count the way he faces"
    );
    street.with(|streets| body.be_given_up(streets));
    assert_eq!(body.seen().travelled, 0.0);
}

#[test]
fn who_is_pushed_stands_there_for_everybody_at_once() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let to = body.now().place + Vec2::new(3.0, 2.0);
    street.with(|streets| body.be_pushed(streets, Vec2::new(3.0, 2.0)));
    assert_eq!(body.now().place, to);
    assert_eq!(body.seen().place, to);
}

#[test]
fn who_is_pushed_against_shut_ground_stays_before_it() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let from = body.now().place;
    let push = Vec2::new(0.0, -street.ways.tile);
    let shut = (from + push) / street.ways.tile;
    street.ways.shut.push(shut.floor().to_cell());
    street.with(|streets| body.be_pushed(streets, push));
    assert_eq!(body.now().place.x(), from.x());
    let taken = from.y() - body.now().place.y();
    assert!((0.0..32.0).contains(&taken), "he was moved by {taken} px");
    let posts = facts::Mover::of(super::super::PUSHED).is_blocked_by(facts::Mover::POSTS);
    assert!(!posts, "the crowd walks between the posts of a precinct");
}

#[test]
fn who_stepped_aside_on_his_way_comes_back_to_his_line() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let line = body.now().place.y();
    street.with(|streets| body.step_aside(streets, Vec2::DOWN, 20.0, 0.5));
    street.goes_for(&mut body, 0.4);
    assert!(body.now().place.y() > line + 5.0);
    street.goes_for(&mut body, 1.5);
    assert_eq!(body.now().place.y(), line);
}

/// He has looked ahead from his tile already, so what is put down before him is met at the tile's edge.
#[test]
fn a_body_put_down_right_before_him_is_never_walked_into_and_between_two_he_turns_each_time() {
    for going in [Vec2::RIGHT, Vec2::DOWN] {
        let mut street = Street::new();
        let mut body = street.walker_going(going, 200.0, true);
        street.goes_for(&mut body, STEP);
        let grid = street.map.lattice().grid().clone();
        let here = grid.tile_at(body.now().place);
        let runs_up = going == Vec2::DOWN;
        let (on, beside) = if runs_up {
            (Cell::DOWN, Cell::RIGHT)
        } else {
            (Cell::RIGHT, Cell::DOWN)
        };
        let shut: Vec<Cell> = [-2, 1]
            .iter()
            .flat_map(|ahead| (0..2).map(move |row| here + on * *ahead + beside * row))
            .collect();
        street
            .today
            .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
        let along = |place: Vec2| if runs_up { place.y() } else { place.x() };
        let index = i64::from(if runs_up { here.y } else { here.x });
        let crossing = street.map.lattice().cross_streets(runs_up);
        let edge = crossing.px_of(index + 1);
        let (mut turns, mut way) = (0, body.now().heading);
        for _ in 0..600 {
            street.goes_for(&mut body, STEP);
            let place = body.now().place;
            assert!(
                !shut.contains(&grid.tile_at(place)),
                "he stands in it at {place:?}"
            );
            assert!(
                along(place) <= edge - 1.0,
                "a px short of it, not at {place:?} going {going:?}"
            );
            turns += u32::from(body.now().heading != way);
            way = body.now().heading;
        }
        assert!(turns > 3, "he turned {turns} times in 20 seconds");
    }
}

/// His first step is counted along the way his picture is turned, so it is turned as he is set down, seen or not.
#[test]
fn a_walker_is_turned_the_way_he_goes_as_soon_as_he_is_there() {
    for (going, seen) in [(Vec2::LEFT, true), (Vec2::UP, false), (Vec2::RIGHT, true)] {
        let mut street = Street::new();
        street.is_seen = seen;
        let body = street.walker_going(going, 200.0, true);
        let way = base::eight_direction::way(i64::from(body.seen().way));
        assert_eq!(way, going);
        assert!(!body.seen().is_standing);
    }
}

/// What a look at the traffic is told: for how long he has waited while the light has been his.
#[test]
fn he_has_waited_only_for_as_long_as_the_light_has_been_his() {
    let mut street = Street::new();
    let mut cars = Looks::default();
    street.curbs.is_red = true;
    let mut body = street.walker(60.0, false);
    let mut goes = |street: &mut Street, cars: &mut Looks, seconds: f64| {
        cars.waited.clear();
        for _ in 0..(seconds / STEP).round() as u32 {
            street.with_cars(cars, |streets| body.step(streets, STEP));
        }
        cars.waited.clone()
    };
    let at_red = goes(&mut street, &mut cars, 4.0);
    assert!(at_red.len() > 3, "who does not heed it looks at red too");
    assert!(at_red.iter().all(|waited| *waited == 0.0), "{at_red:?}");
    street.curbs.is_red = false;
    let at_green = goes(&mut street, &mut cars, 4.0);
    let longest = at_green.last().copied().unwrap_or(0.0);
    assert!((longest - 4.0).abs() < 0.3, "{at_green:?}");
    assert!(at_green.windows(2).all(|two| two[1] > two[0]));
    street.curbs.is_red = true;
    let again = goes(&mut street, &mut cars, 2.0);
    assert!(again.iter().all(|waited| *waited == 0.0), "{again:?}");
}

/// Cars that find nobody a gap and keep for how long each who looked for one had waited.
#[derive(Default)]
pub(super) struct Looks {
    pub(super) waited: Vec<f64>,
}

impl Traffic for Looks {
    fn rebuild(&mut self, _: &[LaneBodyNow]) {}
    fn sees(&mut self, _: &LaneBodyNow) {}
    fn a_step_goes_by(&mut self) {}
    fn empty(&mut self) {}
    fn room_ahead(&self, _: LaneKey, _: f64) -> Option<f64> {
        unreachable!("a walker asks for no lane of the cars")
    }
    fn has_room_at(&self, _: LaneKey, _: f64, _: f64) -> bool {
        unreachable!("a walker asks for no lane of the cars")
    }
    fn rearmost(&self, _: LaneKey) -> Option<f64> {
        unreachable!("a walker asks for no lane of the cars")
    }
    fn claim(&mut self, _: LaneKey, _: f64) {}
    fn give_back(&mut self, _: LaneKey, _: f64) {}
    fn rebuild_boxes(&mut self, _: &[(Cell, u8)]) {}
    fn hold_box(&mut self, _: Cell, _: u8) {}
    fn is_held_across(&self, _: Cell, _: u8) -> bool {
        unreachable!("a walker holds no box")
    }
    fn has_a_gap(&mut self, over: &WalkOver, _: &TrafficSignals, _: &facts::RoadShare) -> bool {
        self.waited.push(over.has_waited);
        false
    }
    fn sets_out(&mut self, _: &WalkOver) {}
    fn leaves(&mut self, _: WalkerId) {}
    fn walked_over(&self) -> Vec<(Cell, bool)> {
        Vec::new()
    }
    fn road_before(&mut self, _: CarId) -> RoadBefore {
        unreachable!("there is no car")
    }
    fn stands_before_a_car(&self, _: WalkerId) -> bool {
        false
    }
    fn told_to_stand(&mut self) -> Vec<WalkerId> {
        Vec::new()
    }
    fn hold_entries(&mut self, _: Option<HeldGround>) {}
    fn let_entries_in(&mut self) {}
    fn holds_every_entry(&self) -> bool {
        false
    }
    fn holds_the_entry_at(&self, _: Vec2) -> bool {
        false
    }
}

/// Nobody who goes on by a plan is asked about a hut, so none is laid while one is before him.
#[test]
fn no_plan_is_laid_while_a_hut_is_before_him() {
    let mut street = Street::new();
    let mut body = street.on_a_plan(400.0);
    body.see_a_hut_ahead(Some((facts::GateId(0), 500.0)));
    for _ in 0..30 {
        street.goes_for(&mut body, STEP);
        assert!(!body.core.plan.is_laid());
    }
    body.see_a_hut_ahead(None);
    let mut has_one = false;
    for _ in 0..3 {
        street.goes_for(&mut body, STEP);
        has_one |= body.core.plan.is_laid();
    }
    assert!(has_one, "with the hut gone he goes by plans again");
}

#[test]
fn who_is_seen_goes_by_no_plan_and_what_changes_no_step_leaves_one() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    street.goes_for(&mut body, 1.0);
    assert!(!body.core.plan.is_laid(), "he is in the picture");
    street.is_seen = false;
    street.goes_for(&mut body, 2.0 * STEP);
    assert!(body.core.plan.is_laid());
    body.be_touched(true);
    body.startle(ports::Burst {
        intensity: 1.0,
        seconds: 1.0,
        inner: 1.0,
        outer: 2.0,
    });
    body.see_a_hut_ahead(None);
    street.with(|streets| body.keep_in_the_huts_line(streets, STEP));
    assert!(body.core.plan.is_laid());
    street.is_seen = true;
    street.goes_for(&mut body, STEP);
    assert!(
        !body.core.plan.is_laid(),
        "over as he comes into the picture"
    );
}

/// A figure that keeps its course, `before` px before the road on his lane; one that is walked round is an object.
fn a_figure(street: &mut Street, before: f64, is_walked_round: bool) -> (MoveId, Vec2) {
    let at = Street::at(&street.map, before);
    let mut figure = MoveProposal::new(false);
    figure.use_body_radius(FIGURE);
    figure.be_walked_round(is_walked_round);
    (street.moves.proposed.join(figure, at), at)
}

/// How near the walker's middle comes to the figure's while he walks past it.
fn walks_at(street: &mut Street, body: &mut Body, at: Vec2) -> f64 {
    let mut closest = f64::INFINITY;
    let mut has_passed = false;
    for _ in 0..180 {
        street.goes_for(body, STEP);
        closest = closest.min(body.now().place.distance_to(at));
        has_passed |= body.now().place.x() >= at.x() + 32.0;
    }
    assert!(has_passed, "he gets past it");
    closest
}

#[test]
fn he_walks_round_a_standing_thing_and_through_somebody_who_came_to_stand() {
    // A thing that was stood there and never moved: a parked van, a stall.
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let (_, at) = a_figure(&mut street, 100.0, true);
    let touching = body.shape().reach() + FIGURE;
    let closest = walks_at(&mut street, &mut body, at);
    assert!(closest >= touching - 0.5, "{closest} of {touching}");
    // A person or an animal that walked there and has stood since.
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let (figure, at) = a_figure(&mut street, 100.0, false);
    let from = at - Vec2::new(0.0, 6.0);
    let place = |street: &mut Street, place: Vec2| {
        let the_move = street.moves.proposed.the_move_mut(figure);
        the_move.expect("it is listed").place(place);
    };
    place(&mut street, from);
    street.goes_for(&mut body, STEP);
    place(&mut street, at);
    let closest = walks_at(&mut street, &mut body, at);
    assert!(closest < touching - 1.0, "{closest} of {touching}");
}

/// Whoever goes on by a plan was asked nothing, so a figure that comes or changes near him ends it at once.
#[test]
fn a_figure_that_comes_near_one_on_a_plan_takes_him_off_it() {
    let mut street = Street::new();
    let mut body = street.on_a_plan(400.0);
    let inside = street.field.well_inside();
    let at = body.now().place;
    let mut figure = MoveProposal::new(false);
    figure.use_body_radius(FIGURE);
    figure.be_walked_round(true);
    street
        .moves
        .proposed
        .join(figure, at + Vec2::new(30.0, 0.0));
    let went = street.with(|streets| body.goes_on_quietly(streets, STEP, inside));
    assert!(!went, "he takes the whole step himself");
}

/// Two who wait at one curb stand apart from each other, and one makes room for her as she comes past.
#[test]
fn two_stand_apart_and_one_makes_room_for_her() {
    let mut street = Street::new();
    street.cars.is_full = true;
    let at = Street::at(&street.map, 60.0);
    let mut one = street.walker_at(1, at, Vec2::RIGHT, true);
    let mut other = street.walker_at(2, at - Vec2::new(40.0, 0.0), Vec2::RIGHT, true);
    for _ in 0..150 {
        street.goes_for(&mut one, STEP);
        street.goes_for(&mut other, STEP);
    }
    let apart = one.now().place.distance_to(other.now().place);
    assert!(
        apart >= one.shape().reach() + other.shape().reach(),
        "{apart}"
    );
    // She walks down the picture past him, along the curb.
    let stood = one.now().place;
    let mut her = stood - Vec2::new(0.0, 70.0);
    let mut farthest: f64 = 0.0;
    for _ in 0..60 {
        her += Vec2::new(0.0, 90.0 * STEP);
        street.with(|streets| one.make_way_for(streets, her, Vec2::new(0.0, 90.0)));
        street.goes_for(&mut one, STEP);
        farthest = farthest.max((one.now().place.x() - stood.x()).abs());
    }
    assert!(farthest >= 12.0, "he went {farthest} px out of her way");
    street.goes_for(&mut one, 3.0);
    assert!(one.now().place.distance_to(stood) < 1.0, "and back");
}

/// Her bump pushes him and has him step aside. A little over the curb he has not stepped onto the road and stands on;
/// far over it he has, and gives his place back.
#[test]
fn one_pushed_far_over_the_curb_is_on_the_road_and_one_pushed_a_little_is_not() {
    for (over, is_on_it) in [(10.0, false), (20.0, true)] {
        let mut street = Street::new();
        let mut body = street.waits(60.0);
        let by = street.short_of_the_curb(&body) + over;
        street.with(|streets| {
            body.be_pushed(streets, Vec2::new(by, 0.0));
            body.step_aside(streets, Vec2::DOWN, 20.0, 0.5);
        });
        street.goes_for(&mut body, 0.3);
        assert_eq!(street.cars.on_the_road.is_empty(), !is_on_it, "{over}");
        assert_eq!(street.curbs.waiting.is_empty(), is_on_it, "{over}");
    }
}

#[test]
fn one_waiting_who_is_bumped_from_behind_steps_to_the_side_and_not_onto_the_road() {
    let mut street = Street::new();
    let mut body = street.waits(60.0);
    let stood = body.now().place;
    street.with(|streets| body.step_aside(streets, Vec2::RIGHT, 20.0, 0.5));
    let mut farthest: f64 = 0.0;
    for _ in 0..90 {
        street.goes_for(&mut body, STEP);
        farthest = farthest.max((body.now().place.y() - stood.y()).abs());
        assert!(street.short_of_the_curb(&body) > 0.0);
    }
    assert!(farthest > 14.0, "he went {farthest} px to the side");
    assert!(body.now().place.distance_to(stood) < 0.01, "and comes back");
}

/// The gap was for one place and one time: pushed before he is on the road, he looks again.
#[test]
fn one_who_set_out_and_is_bumped_before_the_road_looks_again() {
    let mut street = Street::new();
    let mut body = street.waits(60.0);
    street.cars.is_full = false;
    while street.cars.on_the_road.is_empty() {
        street.goes_for(&mut body, STEP);
    }
    assert!(
        street.short_of_the_curb(&body) > 0.0,
        "the case needs him before it"
    );
    street.cars.is_full = true;
    street.with(|streets| body.step_aside(streets, Vec2::DOWN, 20.0, 0.5));
    assert!(street.cars.on_the_road.is_empty());
    street.goes_for(&mut body, 3.0);
    assert!(street.short_of_the_curb(&body) > 0.0, "and waits");
}

#[test]
fn one_told_to_make_way_on_the_road_keeps_his_pace() {
    let mut street = Street::new();
    let mut body = street.walker(10.0, true);
    while street.short_of_the_curb(&body) > -10.0 {
        street.goes_for(&mut body, STEP);
    }
    street.with(|streets| body.step_aside(streets, Vec2::LEFT, 20.0, 0.8));
    let at = body.now().place;
    street.goes_for(&mut body, 0.5);
    assert!(body.now().place.x() > at.x() + 0.4 * PACE);
}

#[test]
fn a_body_is_out_of_view_once_its_nose_is() {
    let field = FakeField(Rect::at(Vec2::ZERO, Vec2::ONE * 200.0));
    let is_out = |off: f64| {
        let at = field.center() + Vec2::new(base::tuning::OUT_OF_SIGHT + off, 0.0);
        crate::walkers::is_out_of_view(at, 44.0, &field, &CrowdView::default())
    };
    assert!(!is_out(43.0) && is_out(45.0));
}

/// A walker who goes right on the upper sidewalk's first lane, and the tile `ahead` tiles before him on a lane so far
/// beside his.
fn tiles_ahead(street: &Street, body: &Body, ahead: i32, beside: i32) -> Cell {
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    city.world_to_tile(body.now().place) + Cell::new(ahead, beside)
}

#[test]
fn a_van_that_narrows_a_sidewalk_across_the_picture_turns_him_rather_than_letting_him_by() {
    let mut street = Street::new();
    let mut body = street.walker(400.0, false);
    let (his, other) = (
        tiles_ahead(&street, &body, 5, 0),
        tiles_ahead(&street, &body, 5, 1),
    );
    let mut lanes = base::ShutLanes::new(street.map.lattice());
    lanes.shut_to_walkers(&[his]);
    street
        .today
        .obstruct_body(BodyOwner::Garbage(0), &[other], &lanes);
    let near_end = street.map.lattice().up().px_of(i64::from(his.x));
    for _ in 0..240 {
        street.goes_for(&mut body, STEP);
        assert!(body.now().place.x() < near_end);
    }
    assert_eq!(body.now().heading, Vec2::LEFT);
}

/// A crash takes the road and the lanes along the houses, and the lanes along the curbs stay open.
#[test]
fn he_passes_a_crash_on_the_lane_along_the_curb() {
    let mut street = Street::new();
    let mut body = street.walker(400.0, false);
    let house_lane = [
        tiles_ahead(&street, &body, 4, 0),
        tiles_ahead(&street, &body, 5, 0),
    ];
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &house_lane, false);
    let past = street
        .map
        .lattice()
        .up()
        .px_of(i64::from(house_lane[1].x) + 1);
    for _ in 0..240 {
        street.goes_for(&mut body, STEP);
        let tile = tiles_ahead(&street, &body, 0, 0);
        assert!(!house_lane.contains(&tile), "walks into it at {tile:?}");
    }
    assert!(body.now().place.x() > past, "he gets past");
}

#[test]
fn a_turn_round_the_corner_gives_the_place_at_the_curb_back() {
    let mut street = Street::new();
    street.cars.is_full = true;
    let mut body = street.walker(60.0, true);
    while street.curbs.waiting.is_empty() {
        street.goes_for(&mut body, STEP);
    }
    let lane = ports::InALane {
        runs_up: true,
        corridor: ROAD,
        lane: 0,
        direction: 1.0,
        speed: PACE,
    };
    let center = body.lane().place.x();
    ports::LaneBody::turn_into(&mut body.core, lane, center, STREET);
    street.goes_for(&mut body, 0.5);
    let old = |(_, curb, _): &(WalkerId, ports::Curb, ports::CurbPlace)| !curb.runs_up;
    assert!(!street.curbs.waiting.iter().any(old));
}

#[test]
fn who_is_placed_elsewhere_keeps_no_step_of_his_plan_in_his_picture() {
    let mut street = Street::new();
    let mut body = street.on_a_plan(400.0);
    street.goes_for(&mut body, 1.0);
    street.with(|streets| body.be_placed_anew(streets, 1.0));
    assert_eq!(body.seen().place_before, body.seen().place);
    street.is_seen = true;
    street.goes_for(&mut body, STEP);
    let travelled = body.seen().travelled;
    assert!(travelled.abs() < 1.5 * PACE * STEP, "{travelled}");
}

/// A car too near the one ahead is moved back before its step. Its picture glides on from where the last step left it, and
/// does not jump back first.
#[test]
fn who_is_moved_back_in_a_queue_is_drawn_from_where_the_last_step_left_it() {
    let mut street = Street::new();
    let mut body = street.walker(60.0, true);
    street.goes_for(&mut body, STEP);
    let was = body.seen().place;
    street.with(|streets| body.nudge_back(streets, 6.0));
    assert!(body.lane().place.distance_to(was) > 5.0);
    street.goes_for(&mut body, STEP);
    assert_eq!(body.seen().place_before, was);
    let was = body.seen().place;
    street.goes_for(&mut body, STEP);
    assert_eq!(body.seen().place_before, was);
}

/// She walks into him and he is pushed out of her way before his step, once or again: his picture glides on from where the
/// last step left him, and does not stand a push further at once.
#[test]
fn who_is_pushed_is_drawn_from_where_the_last_step_left_him() {
    let mut street = Street::new();
    let mut body = street.walker(60.0, true);
    street.goes_for(&mut body, STEP);
    let was = body.seen().place;
    street.with(|streets| body.be_pushed(streets, Vec2::new(6.0, 0.0)));
    street.with(|streets| body.be_pushed(streets, Vec2::new(2.0, 0.0)));
    assert!(body.lane().place.distance_to(was) > 7.0);
    street.goes_for(&mut body, STEP);
    assert_eq!(body.seen().place_before, was);
    let was = body.seen().place;
    street.goes_for(&mut body, STEP);
    assert_eq!(body.seen().place_before, was);
}

/// A standing thing pushes him aside, and there is no ground beside it: he stays before it and is not pressed into it.
#[test]
fn he_is_held_before_a_standing_thing_where_no_ground_is_beside_it() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    // As wide as a parked van, which leaves him no room in his own lane.
    let wide = 24.0;
    let (van, at) = a_figure(&mut street, 100.0, true);
    let the_move = street.moves.proposed.the_move_mut(van);
    the_move.expect("it is listed").use_body_radius(wide);
    let beside = street.map.lattice().grid().tile_at(at) + Cell::DOWN;
    let shut: Vec<Cell> = (-2..=2).map(|on| beside + Cell::RIGHT * on).collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
    let touching = body.shape().reach() + wide;
    for _ in 0..150 {
        street.goes_for(&mut body, STEP);
        let apart = body.now().place.distance_to(at);
        let place = body.now().place;
        assert!(place.x() < at.x(), "he pressed past it to {place:?}");
        assert!(apart > touching - 3.0, "{apart} of {touching}");
    }
}

/// On the road already, and every lane of the sidewalk on its far side is shut since: he turns round there.
#[test]
fn he_turns_round_on_the_road_before_a_far_side_that_is_shut() {
    let mut street = Street::new();
    let mut body = street.walker(40.0, true);
    while street.short_of_the_curb(&body) > -20.0 {
        street.goes_for(&mut body, STEP);
    }
    let road = street.map.lattice().up().road_px();
    let far = Street::at(&street.map, -road - 4.0);
    let first = street.map.lattice().grid().tile_at(far);
    let shut: Vec<Cell> = (-1..=2).map(|row| first + Cell::DOWN * row).collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
    let mut turned_at = None;
    for step in 0..120 {
        street.goes_for(&mut body, STEP);
        if body.now().heading == Vec2::LEFT {
            turned_at = turned_at.or(Some((step, street.short_of_the_curb(&body))));
        }
    }
    let (_, short) = turned_at.expect("he turns round");
    assert!(short < 0.0 && short > -road, "on the road, {short}");
}

/// With a tile of room between two bodies he turns no oftener than he takes a stride, seen or not; and held by one of
/// them he goes by no plan.
#[test]
fn between_two_bodies_he_takes_a_stride_before_he_turns_again() {
    for is_seen in [true, false] {
        let mut street = Street::new();
        let mut body = street.walker(200.0, true);
        street.is_seen = is_seen;
        let here = street.map.lattice().grid().tile_at(body.now().place);
        let shut: Vec<Cell> = [-1, 1]
            .iter()
            .flat_map(|on| (0..2).map(move |row| here + Cell::RIGHT * *on + Cell::DOWN * row))
            .collect();
        street
            .today
            .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
        let stride = body.kind.stride_length() / PACE;
        let (mut way, mut since) = (body.now().heading, Vec::new());
        let mut has_been_held = false;
        for step in 0..600 {
            street.goes_for(&mut body, STEP);
            if body.now().heading != way {
                since.push(f64::from(step) * STEP);
                way = body.now().heading;
            }
            let is_held = body.core.is_held_by_a_body;
            has_been_held |= is_held;
            assert!(!(is_held && body.core.plan.is_laid()), "at step {step}");
        }
        assert!(since.len() > 3 && has_been_held, "{since:?}");
        let soonest = since.windows(2).map(|two| two[1] - two[0]);
        let soonest = soonest.fold(f64::INFINITY, f64::min);
        assert!(soonest > stride - 2.0 * STEP, "{soonest} s of {stride}");
    }
}

/// The first of a line may leave it in his own step, behind the one who waits after him: that one goes on from then, and
/// what she hears of him before he steps again is of somebody who walks.
#[test]
fn who_waits_behind_another_goes_on_once_that_one_has_left_the_line() {
    let hut = GateId(0);
    let mut street = Street::new();
    let place = Street::at(&street.map, 200.0);
    let first = InLine::Walker(WalkerId(100));
    let mut body = (1..50)
        .find_map(|number| {
            let mut body = street.walker_at(number, place, Vec2::RIGHT, true);
            // As far off as the second of a line stands, and not the first.
            let ahead =
                crowd_numbers::WALKER_DOOR_STOP_DISTANCE + crowd_numbers::WALKER_DOOR_QUEUE_SPACING;
            street
                .huts
                .open_for_the_day(&[(hut, place + Vec2::new(ahead, 0.0))]);
            street.huts.join(hut, first);
            body.see_a_hut_ahead(Some((hut, ahead)));
            street.with(|streets| body.keep_in_the_huts_line(streets, STEP));
            body.is_kept().at_a_hut.then_some(body)
        })
        .expect("most of them are held there");
    street.with(|streets| body.hear_of_the_line(streets));
    assert_eq!(body.now().velocity, Vec2::ZERO);
    street.huts.leave(hut, first);
    street.with(|streets| body.hear_of_the_line(streets));
    assert_eq!(body.now().velocity, Vec2::RIGHT * PACE);
}

/// Three stand at a hut; who comes to it then goes another way.
#[test]
fn no_more_than_three_stand_at_a_hut() {
    let hut = GateId(0);
    let stands_in_line = |street: &mut Street, number: u32, before_him: u32| {
        let place = Street::at(&street.map, 200.0);
        let mut body = street.walker_at(number, place, Vec2::RIGHT, true);
        let at = place + Vec2::new(60.0, 0.0);
        street.huts.open_for_the_day(&[(hut, at)]);
        for other in 0..before_him {
            street.huts.join(hut, InLine::Walker(WalkerId(100 + other)));
        }
        body.see_a_hut_ahead(Some((hut, 60.0)));
        street.with(|streets| body.keep_in_the_huts_line(streets, STEP));
        let him = InLine::Walker(WalkerId(number));
        street.huts.place_of(hut, him).is_some()
    };
    let mut street = Street::new();
    let who = (1..50)
        .find(|number| stands_in_line(&mut street, *number, 0))
        .expect("most of them are held there");
    for (before_him, stands) in [(2, true), (3, false), (5, false)] {
        let does = stands_in_line(&mut street, who, before_him);
        assert_eq!(does, stands, "with {before_him} there");
    }
    // At the hut he waits, and what she gets of him later in that step is of somebody who stands.
    let place = Street::at(&street.map, 200.0);
    let mut body = street.walker_at(who, place, Vec2::RIGHT, true);
    street.huts.open_for_the_day(&[(hut, place)]);
    assert_eq!(body.now().velocity, Vec2::RIGHT * PACE);
    body.see_a_hut_ahead(Some((hut, 1.0)));
    street.with(|streets| body.keep_in_the_huts_line(streets, STEP));
    assert_eq!(body.now().velocity, Vec2::ZERO);
}

/// A walker who goes right on the lane at `offset` of the street, far before the road.
fn on_the_lane(street: &mut Street, offset: i64) -> Body {
    let across = street.map.lattice().across();
    let lanes = across.sidewalk_lanes();
    let line = CrowdLanes::walker_lane_center(across, STREET, offset, lanes);
    let place = Vec2::new(Street::at(&street.map, 400.0).x(), line);
    street.walker_at(1, place, Vec2::RIGHT, true)
}

/// Half a walker's picture.
const HALF_A_PICTURE: f64 = 9.0;

/// The houses stand where the street ends, on both of its sides.
#[test]
fn a_step_aside_toward_a_house_ends_half_his_picture_short_of_its_wall() {
    let mut street = Street::new();
    let across = street.map.lattice().across().clone();
    let walls = [
        (1, Vec2::UP, across.start_px(STREET)),
        (across.width() - 2, Vec2::DOWN, across.end_px(STREET)),
    ];
    for (lane, toward, wall) in walls {
        let mut body = on_the_lane(&mut street, lane);
        street.with(|streets| body.step_aside(streets, toward, 60.0, 1.5));
        let mut nearest = f64::INFINITY;
        for _ in 0..45 {
            street.goes_for(&mut body, STEP);
            nearest = nearest.min((body.now().place.y() - wall).abs());
        }
        assert!(
            (nearest - HALF_A_PICTURE).abs() < 0.01,
            "{nearest} px from the wall, going {toward:?}"
        );
    }
}

/// On sidewalk tiles of 32 px the line of the lane along the houses is 8 px from the wall, nearer than that: who goes
/// round a body by it ends where a step aside ends.
#[test]
fn going_round_a_body_ends_no_nearer_a_wall_than_a_step_aside() {
    let asked = [("streets-up", "64,96"), ("streets-across", "64,64")];
    let asked = asked.iter();
    let asked: base::OrderedMap<String, String> = asked
        .map(|(setting, said)| ((*setting).to_owned(), (*said).to_owned()))
        .collect();
    let mut street = Street::on(streets_of(&base::CitySizes::read(&asked), |_| {}));
    let mut body = on_the_lane(&mut street, 1);
    let wall = street.map.lattice().across().start_px(STREET);
    let first = tiles_ahead(&street, &body, 3, 0);
    let shut: Vec<Cell> = (0..8).map(|on| first + Cell::RIGHT * on).collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
    let beside_it = street.map.lattice().up().px_of(i64::from(first.x) + 2);
    for _ in 0..600 {
        street.goes_for(&mut body, STEP);
        if body.now().place.x() >= beside_it {
            break;
        }
    }
    let from_the_wall = body.now().place.y() - wall;
    assert!(
        (from_the_wall - HALF_A_PICTURE).abs() < 0.01,
        "{from_the_wall} px from the wall"
    );
}

/// The way his picture is turned, and that of somebody who goes right and down at once.
fn way(body: &Body) -> Vec2 {
    base::eight_direction::way(i64::from(body.seen().way))
}
fn right_and_down() -> Vec2 {
    Vec2::new(1.0, 1.0).normalized()
}

/// What he is drawn facing is the way he went: a step aside that ground he may not stand on stops turns him to neither
/// side.
#[test]
fn a_step_aside_that_is_stopped_turns_nobody() {
    let mut street = Street::new();
    let across = street.map.lattice().across().clone();
    let mut body = on_the_lane(&mut street, 0);
    let beside = tiles_ahead(&street, &body, -1, 1);
    let shut: Vec<Cell> = (0..12).map(|on| beside + Cell::RIGHT * on).collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
    let far_edge = across.start_px(STREET) + across.px_of(1) - 1.0;
    street.with(|streets| body.step_aside(streets, Vec2::DOWN, 40.0, 2.0));
    street.goes_for(&mut body, STEP);
    assert_eq!(way(&body), right_and_down(), "while he goes across");
    let mut held = 0;
    for _ in 0..40 {
        let was = body.now().place.y();
        street.goes_for(&mut body, STEP);
        if body.now().place.y() == was {
            assert_eq!(way(&body), Vec2::RIGHT, "held at {was}");
            held += 1;
        }
    }
    assert_eq!(body.now().place.y(), far_edge, "the case needs him held");
    assert!(held > 20, "{held}");
}

/// A shove that takes him farther back across than his step goes on: he is not drawn going where he did not.
#[test]
fn who_is_shoved_back_across_is_not_drawn_going_on() {
    let mut street = Street::new();
    let mut body = on_the_lane(&mut street, 0);
    street.with(|streets| body.step_aside(streets, Vec2::DOWN, 40.0, 2.0));
    street.goes_for(&mut body, STEP);
    assert_eq!(way(&body), right_and_down());
    let was = body.now().place.y();
    street.with(|streets| body.be_pushed(streets, Vec2::new(0.0, -6.0)));
    street.goes_for(&mut body, STEP);
    assert!(
        body.now().place.y() < was,
        "the case needs him further back"
    );
    assert_eq!(way(&body), Vec2::RIGHT);
}
