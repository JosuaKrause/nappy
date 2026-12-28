//! The keeper's rules, on bare streets with bodies that only write down what they are told: who is pulled back in a
//! queue, who goes into a junction, when a boom goes up, whom an event may take, and which cars are taken aside.

use super::*;
use crate::walkers::Kit;
use crate::{Arcs, Curbs};
use base::{CitySizes, GroundShape, HerGround, StreetId};
use facts::{CityDraft, GateState, Gates, Moves, Today, TrafficSignals};
use ports::ExcitementSources;
use ports::{
    AllThatLands, FakeCrowd, FakeLaneBody, FakePastHer, FakeWays, Gives, HerOnTheStreet, Landed,
    LaneNow, PastHer, PastHerAnswer, Pockets, RoadBefore,
};
use rows::EventCatalogue;

/// Sidewalks and roads round blocks of buildings.
pub(super) fn bare_streets() -> (StreetLattice, CityMap) {
    streets_of(&CitySizes::of_the_game(), false)
}

/// Streets of these sizes; `painted` lays a crosswalk where a road runs over the other street's sidewalk.
pub(super) fn streets_of(sizes: &CitySizes, painted: bool) -> (StreetLattice, CityMap) {
    let lattice = StreetLattice::new(sizes, None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let at = lattice.offsets_at(tile);
        let on_the_road_up = at.x >= 0 && lattice.up().is_road(i64::from(at.x));
        let on_the_road_across = at.y >= 0 && lattice.across().is_road(i64::from(at.y));
        let is_paint = painted && at.x >= 0 && at.y >= 0 && on_the_road_up != on_the_road_across;
        if is_paint {
            draft.set_tile(tile, TileType::Crossing);
        } else if on_the_road_up || on_the_road_across {
            draft.set_tile(tile, TileType::Road);
        } else if at.x >= 0 || at.y >= 0 {
            draft.set_tile(tile, TileType::Sidewalk);
        }
    }
    let map = draft.finish();
    (lattice, map)
}

struct Street {
    map: CityMap,
    today: Today,
    lights: TrafficSignals,
    gates: Gates,
    moves: Moves,
    huts: FakeCrowd,
    ways: FakeWays,
    turns: Arcs,
    past_her: Box<dyn PastHer>,
    focus: Option<Vec2>,
    camera: Option<a_shot::Camera>,
    view: ports::CrowdView,
    lands: Option<AllThatLands>,
    kit: Kit,
    keeper: Keeper,
}

/// What the keeper is lent, out of a street's own fields.
macro_rules! around {
    ($street:ident) => {
        AroundTheCrowd {
            city: CityNow {
                map: &$street.map,
                today: &$street.today,
            },
            lights: &mut $street.lights,
            gates: &mut $street.gates,
            moves: &mut $street.moves,
            huts: &mut $street.huts,
            ways: &$street.ways,
            turns: &$street.turns,
            past_her: &*$street.past_her,
            view: &$street.view,
            focus: $street.focus.as_ref(),
            shot: $street
                .camera
                .as_ref()
                .map(|camera| camera as &dyn CameraWay),
            lands: $street.lands.as_ref(),
            makes: &$street.kit,
        }
    };
}

mod a_shot;
mod aside;
mod brought;
mod car_places;
mod dark_spine;
mod day;
mod driving;
mod edges;
mod letting_go;
mod loudness;
mod morning;
mod she;
mod spy;
mod step;
mod still;
mod told;

impl Street {
    fn new() -> Self {
        let (lattice, map) = bare_streets();
        Self::on(lattice, map)
    }

    fn on(lattice: StreetLattice, map: CityMap) -> Self {
        let rows = EventCatalogue::new(
            &EventCatalogue::shipped_charger_timing(),
            &Rc::new(lattice.clone()),
        );
        let boom = rows.by_id("checkpoint_gate").expect("the gate's row");
        let kit = Kit::new(&map, &rows::PictureSizes::default());
        let keeper = Keeper::new(
            &map,
            boom,
            Curbs::new(&map, kit.curb_grounds()),
            Box::new(kit.places_of_cars()),
        );
        Self {
            today: Today::new(&map),
            lights: TrafficSignals::new(&map),
            gates: Gates::default(),
            moves: Moves::default(),
            huts: FakeCrowd::default(),
            ways: FakeWays::default(),
            turns: Arcs::new(&lattice),
            past_her: Box::new(FakePastHer::default()),
            focus: None,
            camera: None,
            view: ports::CrowdView::default(),
            lands: None,
            kit,
            keeper,
            map,
        }
    }

    fn body(&mut self, id: CrowdId, place: Vec2, heading: Vec2) -> FakeLaneBody {
        FakeLaneBody::standing(id, place, heading, &mut self.moves)
    }

    /// One of the real bodies of the crowd, as the keeper has it made.
    fn stands(&mut self, is_a_car: bool, place: Vec2, heading: Vec2, speed: f64) -> usize {
        let down = SetDown::Here {
            place,
            heading,
            speed: Some(speed),
        };
        let keeper = &mut self.keeper;
        let made = keeper.make(&mut around!(self), is_a_car, 1, down);
        keeper.bodies.push(made.expect("a lane takes it"));
        keeper.sort_by_kind();
        keeper.bodies.len() - 1
    }

    /// The bare streets' tiles, to be laid on further.
    fn draft_of_the_streets() -> CityDraft {
        let (lattice, bare) = bare_streets();
        let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
        let bare_day = Today::new(&bare);
        let laid = CityNow {
            map: &bare,
            today: &bare_day,
        };
        for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
            draft.set_tile(tile, laid.tile_at(tile));
        }
        draft
    }

    /// The same streets with the main road up corridor `corridor`, lit where it crosses.
    fn on_a_main_road(corridor: i64) -> Self {
        let lattice = bare_streets().0;
        let mut draft = Self::draft_of_the_streets();
        draft.lay_main_road(corridor);
        Self::on(lattice, draft.finish())
    }

    /// The line of the first lane of a street on foot, or of the lane in which cars go right, and the middle of a block of it.
    fn in_a_lane(&self, is_a_car: bool) -> Vec2 {
        let street = self.map.lattice().across();
        let line = if is_a_car {
            CrowdLanes::lane_center(street, 4, CrowdLanes::road_lane(street, 1.0))
        } else {
            let lanes = street.sidewalk_lanes();
            CrowdLanes::walker_lane_center(street, 4, lanes[0], lanes)
        };
        let up = self.map.lattice().up();
        Vec2::new((up.middle_px(3) + up.middle_px(4)) * 0.5, line)
    }

    fn push(&mut self, body: FakeLaneBody) {
        self.keeper.bodies.push(Box::new(body));
        self.keeper.sort_by_kind();
    }

    /// A car in a lane that runs across the picture, `along` it, going east.
    fn car(&mut self, number: u32, along: f64) -> FakeLaneBody {
        let id = CrowdId::Car(CarId(number));
        let mut car = self.body(id, Vec2::new(along, 1000.0), Vec2::RIGHT);
        car.now.along = along;
        car.lane.direction = 1.0;
        car
    }

    fn walker(&mut self, number: u32, place: Vec2) -> FakeLaneBody {
        self.body(CrowdId::Walker(WalkerId(number)), place, Vec2::DOWN)
    }

    /// The middle of the first tile of this kind across the row of blocks at `y`.
    fn spot(&self, kind: TileType, y: f64) -> Vec2 {
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        (0..400)
            .map(|step| Vec2::new(f64::from(step) * 16.0 + 8.0, y))
            .find(|at| city.tile_type_at_world(*at) == kind)
            .expect("a row of blocks has sidewalks and roads")
    }

    fn now(&self, line: usize) -> &LaneBodyNow {
        self.keeper.bodies[line].now()
    }

    /// What all the crowd's sources give at `at`, one after another.
    fn all_given(&self, at: Vec2) -> f64 {
        let world = CityNow {
            map: &self.map,
            today: &self.today,
        };
        let each = self.keeper.sources_at(&world, at);
        each.iter().fold(0.0, |sum, (_, gives)| sum + gives)
    }

    fn step_her(&mut self, her: &HerNow) -> (Vec<HerOrder>, Vec<Told>) {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        self.keeper
            .meet_her(&mut around!(self), her, &mut orders, &mut told);
        (orders, told)
    }
}

#[test]
fn a_car_too_near_the_one_ahead_is_moved_back_to_the_least_gap() {
    let mut street = Street::new();
    let least = street.keeper.car.least_gap(false);
    let (back, front, far) = (
        street.car(0, 500.0 - least * 0.5),
        street.car(1, 500.0),
        street.car(2, 500.0 - least * 3.0),
    );
    street.push(back);
    street.push(front);
    street.push(far);
    street.keeper.resolve_the_queues(&mut around!(street));
    assert_eq!(street.now(0).place.x(), f64::from((500.0 - least) as f32));
    assert_eq!(street.now(0).gap_ahead, least);
    assert_eq!(
        street.now(1).gap_ahead,
        f64::INFINITY,
        "nobody is ahead of it"
    );
    assert!(street.now(2).gap_ahead > least, "it was far enough");
}

/// Two cars come to one junction, the first from `near` px, the second from `far`, on arms that cross.
fn two_at_a_junction(near: f64, far: f64, turn_of_the_second: bool) -> (bool, bool) {
    let mut street = Street::new();
    let junction = Cell::new(2, 2);
    assert!(
        !street.lights.is_signalled(junction),
        "no light decides here"
    );
    let mut one = street.car(0, 100.0);
    one.now.junction_ahead = Some((junction, near));
    let mut two = street.car(1, 900.0);
    two.now.runs_up = true;
    two.now.street_runs_up = true;
    two.now.heading = Vec2::DOWN;
    two.now.junction_ahead = Some((junction, far));
    two.now.has_its_turn = turn_of_the_second;
    street.push(one);
    street.push(two);
    street.keeper.give_way_at_junctions(&mut around!(street));
    let goes = |line: usize| street.now(line).junction_hold == f64::INFINITY;
    (goes(0), goes(1))
}

#[test]
fn one_car_goes_into_a_junction_the_nearer_by_more_than_the_tie_first() {
    let tie = Keeper::CAR_JUNCTION_TIE;
    assert_eq!(
        two_at_a_junction(20.0, 21.0 + tie, false),
        (true, false),
        "nearer by more"
    );
    assert_eq!(two_at_a_junction(21.0 + tie, 20.0, false), (false, true));
    assert_eq!(
        two_at_a_junction(20.0, 21.0 + tie, true),
        (false, true),
        "one with its turn goes before a nearer one"
    );
}

#[test]
fn nobody_goes_into_a_box_the_crossing_arm_holds() {
    let mut street = Street::new();
    let junction = Cell::new(2, 2);
    let mut one = street.car(0, 100.0);
    one.now.junction_ahead = Some((junction, 20.0));
    let mut two = street.car(1, 900.0);
    two.now.box_held = Some((junction, facts::RoadShare::HELD_UP as u8));
    street.push(one);
    street.push(two);
    street.keeper.give_way_at_junctions(&mut around!(street));
    let stop = base::crowd_numbers::stop_line(20.0, tuning::CAR_STOP_LINE_SPARE);
    assert_eq!(street.now(0).junction_hold, maxf(0.0, stop));
}

#[test]
fn a_boom_stays_up_while_a_car_or_she_is_under_it() {
    let mut street = Street::new();
    let at = Vec2::new(600.0, 1000.0);
    let id = street.gates.add(GateState::new(at, true));
    street.gates.gate_to_move(id).set_boom_up(true);
    let reach = street.keeper.under_the_boom(at);
    let her = HerNow::standing(at + Vec2::new(0.0, reach - 1.0), Vec2::UP);
    street
        .keeper
        .stop_for_gates(&mut around!(street), Some(&her), 0.1);
    assert!(street.gates.gate(id).is_boom_up(), "she is under it");
    let her = HerNow::standing(at + Vec2::new(0.0, reach + 1.0), Vec2::UP);
    street
        .keeper
        .stop_for_gates(&mut around!(street), Some(&her), 0.1);
    assert!(!street.gates.gate(id).is_boom_up(), "she has gone");
}

#[test]
fn a_car_that_stands_long_enough_before_a_boom_has_it_lifted() {
    let mut street = Street::new();
    let at = Vec2::new(600.0, 1000.0);
    let id = street.gates.add(GateState::new(at, true));
    let setback = street.keeper.car.stop_line_setback(false);
    let car = street.car(0, at.x() - setback + 8.0);
    street.push(car);
    let steps = (Keeper::GATE_STOP_SECONDS / 0.5).ceil() as i64;
    for _ in 1..steps {
        street
            .keeper
            .stop_for_gates(&mut around!(street), None, 0.5);
        assert!(!street.gates.gate(id).is_boom_up());
    }
    assert_eq!(street.now(0).gate_hold, 0.0, "it stands where it is");
    street
        .keeper
        .stop_for_gates(&mut around!(street), None, 0.5);
    assert!(street.gates.gate(id).is_boom_up());
}

#[test]
fn a_car_is_held_at_a_boom_from_as_far_as_it_brakes_and_in_its_lane() {
    let at = Vec2::new(600.0, 1000.0);
    let speed = tuning::CAR_SPEED.x();
    let held = |short_of_the_line: f64, across: f64| {
        let mut street = Street::new();
        street.gates.add(GateState::new(at, true));
        let setback = street.keeper.car.stop_line_setback(false);
        let mut car = street.car(0, at.x() - setback - short_of_the_line);
        car.now.place = Vec2::new(car.now.place.x(), at.y() + across);
        car.now.speed = speed;
        street.push(car);
        street
            .keeper
            .stop_for_gates(&mut around!(street), None, 0.5);
        street.now(0).gate_hold
    };
    let braking = base::crowd_numbers::braking_distance(speed);
    assert_eq!(held(braking - 1.0, 0.0), braking - 1.0);
    assert_eq!(held(braking + 1.0, 0.0), f64::INFINITY, "not yet");
    let beside = Keeper::GATE_LANE_TOLERANCE;
    assert_eq!(held(8.0, beside), 8.0);
    assert_eq!(held(8.0, beside + 1.0), f64::INFINITY, "another lane's");
}

#[test]
fn an_event_is_given_the_nearest_walker_the_later_of_two_as_near_and_no_other_takes_him() {
    let mut street = Street::new();
    let at = street.spot(TileType::Road, 1000.0);
    for (number, off) in [30.0, 10.0, -10.0, 50.0].into_iter().enumerate() {
        let walker = street.walker(number as u32, at + Vec2::new(0.0, off));
        street.push(walker);
    }
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    let near = street.keeper.walker_still_near(city, at, 40.0);
    assert_eq!(near.map(|found| found.0), Some(WalkerId(2)));
    assert_eq!(
        street.keeper.walker_near(city, at, 40.0, Rect::default()),
        None,
        "one on the road is not chosen"
    );
    assert_eq!(street.keeper.walker_still_near(city, at, 9.0), None);
    let given = street
        .keeper
        .give_up_the_walker(city, WalkerId(2), &mut street.huts);
    assert_eq!(given.map(|found| found.0), Some(at + Vec2::new(0.0, -10.0)));
    let near = street.keeper.walker_still_near(city, at, 40.0);
    assert_eq!(near.map(|found| found.0), Some(WalkerId(1)));
    let again = street
        .keeper
        .give_up_the_walker(city, WalkerId(2), &mut street.huts);
    assert_eq!(again, None, "he is taken");
}

#[test]
fn a_bump_is_told_with_what_the_crowd_gives_her_once_he_is_startled() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let here = at - Vec2::new(4.0, 0.0);
    street.stands(false, at, Vec2::RIGHT, 60.0);
    // Somebody she does not touch, whom her baby hears all the same: the figure is all of them together.
    let other = street.stands(false, at + Vec2::new(20.0, 0.0), Vec2::RIGHT, 60.0);
    assert!(street.gives(other, here) > 0.0, "he is heard");
    let before = street.all_given(here);
    let (_, told) = street.step_her(&HerNow::standing(here, Vec2::UP));
    let after = street.all_given(here);
    assert!(after > before, "his start is heard: {before} and {after}");
    assert_eq!(told, [Told::CrowdBumped(here, Some(after))]);
}

#[test]
fn walking_into_somebody_shoves_her_once_and_him_out_of_her() {
    let mut street = Street::new();
    let here = Vec2::new(500.0, 1000.0);
    let walker = street.walker(0, here + Vec2::new(4.0, 0.0));
    street.push(walker);
    let her = HerNow::standing(here, Vec2::UP);
    let (orders, told) = street.step_her(&her);
    assert_eq!(told, [Told::CrowdBumped(here, Some(0.0))]);
    let shove = Vec2::LEFT * Keeper::BUMP_SHOVE_SPEED;
    assert!(orders.contains(&HerOrder::Shove(shove)));
    assert!(street.now(0).place.x() > here.x() + 4.0, "he is pushed off");
    let beside = street.now(0).place - Vec2::new(5.0, 0.0);
    let (orders, told) = street.step_her(&HerNow::standing(beside, Vec2::UP));
    assert!(
        orders
            .iter()
            .any(|order| matches!(order, HerOrder::Shove(_))),
        "they still overlap"
    );
    assert_eq!(told, [], "one touched already is bumped only once");
}

/// A car going east at `speed`, `ahead` px short of somebody at `here`.
fn run_at(speed: f64, ahead: f64, on_the_road: bool) -> (Option<CarId>, Vec<Told>) {
    let mut street = Street::new();
    let kind = if on_the_road {
        TileType::Road
    } else {
        TileType::Sidewalk
    };
    let here = street.spot(kind, 1000.0);
    let mut car = street.body(
        CrowdId::Car(CarId(3)),
        here + Vec2::new(-ahead, 0.0),
        Vec2::RIGHT,
    );
    car.now.speed = speed;
    car.lane.speed = speed;
    street.push(car);
    let (_, told) = street.step_her(&HerNow::standing(here, Vec2::UP));
    (street.keeper.car_that_struck_her(), told)
}

#[test]
fn a_car_kills_only_somebody_on_the_road_before_it_while_it_drives() {
    let least = tuning::CAR_STRIKE_MIN_SPEED;
    let hit = run_at(least, 20.0, true);
    assert_eq!(hit.0, Some(CarId(3)));
    let ends = [
        Told::CarStruck(0.0),
        Told::HardFail(Keeper::CAR_STRIKE.to_owned()),
    ];
    assert_eq!(hit.1, ends);
    assert_eq!(run_at(least - 1.0, 20.0, true).0, None, "it crawls");
    assert_eq!(run_at(least, -20.0, true).0, None, "it has passed");
    assert_eq!(run_at(least, 20.0, false).0, None, "she is off the road");
}

#[test]
fn the_whole_citys_hold_takes_the_unseen_cars_aside_and_they_come_in_one_by_one() {
    let mut street = Street::new();
    // The field has come to the second car since the three made their last step.
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street
        .keeper
        .grounds
        .field
        .center_on(city, Vec2::new(1500.0, 1000.0));
    for (number, along) in [300.0, 1500.0, 2700.0].into_iter().enumerate() {
        let car = street.car(number as u32, along);
        street.push(car);
    }
    let walker = street.walker(0, Vec2::new(500.0, 500.0));
    street.push(walker);
    street.keeper.hold_new_cars(&mut around!(street), None);
    assert_eq!(
        street.keeper.bodies().len(),
        2,
        "the seen car and the walker"
    );
    // A patch's hold changes nothing under the whole city's.
    let patch = ports::HeldGround {
        area: Rect::default(),
        drive: 0.0,
    };
    street
        .keeper
        .hold_new_cars(&mut around!(street), Some(patch));
    assert!(!street.keeper.is_a_patch_held);
    assert!(street.keeper.grounds.road.holds_every_entry());
    street.keeper.let_cars_in();
    let apart = Keeper::LET_IN_OVER / 2.0;
    street.keeper.let_the_parked_in(&mut around!(street), 0.01);
    assert_eq!(street.keeper.bodies().len(), 3);
    street
        .keeper
        .let_the_parked_in(&mut around!(street), apart - 0.01);
    assert_eq!(street.keeper.bodies().len(), 3, "the next is not due");
    street.keeper.let_the_parked_in(&mut around!(street), 0.02);
    assert_eq!(street.keeper.bodies().len(), 4);
    assert_eq!(
        street.now(3).id,
        CrowdId::Car(CarId(2)),
        "the first aside first"
    );
}

#[test]
fn parking_an_area_takes_the_cars_in_it_and_nobody_on_foot() {
    let mut street = Street::new();
    let inside = street.car(0, 100.0);
    let outside = street.car(1, 700.0);
    let walker = street.walker(0, Vec2::new(100.0, 1000.0));
    street.push(inside);
    street.push(outside);
    street.push(walker);
    let area = Rect::at(Vec2::new(0.0, 900.0), Vec2::new(200.0, 200.0));
    street.keeper.park_cars_in(&mut around!(street), area);
    let ids: Vec<CrowdId> = street.keeper.bodies().iter().map(|now| now.id).collect();
    assert_eq!(ids, [CrowdId::Car(CarId(1)), CrowdId::Walker(WalkerId(0))]);
}

#[test]
fn the_box_of_a_junction_with_every_street_shut_is_a_pocket() {
    let mut street = Street::new();
    let junction = Cell::new(2, 2);
    let mut pockets = CrowdPockets::default();
    let lattice = street.map.lattice();
    let whole = CellRect::at(Cell::ZERO, lattice.map_tiles());
    let in_the_box: Vec<Cell> = whole
        .cells()
        .filter(|tile| lattice.junction_at(*tile) == junction)
        .collect();
    let middle = in_the_box[in_the_box.len() / 2];
    for (from, runs_up) in [
        (junction, false),
        (junction, true),
        (junction + Cell::LEFT, false),
        (junction + Cell::UP, true),
    ] {
        let city = CityNow {
            map: &street.map,
            today: &street.today,
        };
        pockets.refresh(city);
        assert!(!pockets.holds(middle), "one street still leads out");
        let arm = StreetId {
            junction: from,
            runs_up,
        };
        street.today.hold_segment(arm, facts::HeldFor::Wall);
    }
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    pockets.refresh(city);
    assert!(pockets.holds(middle), "shut in");
    assert!(!pockets.holds(middle + Cell::new(40, 0)));
    let spot = city
        .tile_rect_to_world(CellRect::at(middle, Cell::ONE))
        .center();
    assert!(pockets.may_hold(spot));
    assert!(!pockets.may_hold(Vec2::new(8.0, 8.0)));
}

#[test]
fn a_hut_is_numbered_by_its_place_among_the_doors_that_hold_somebody() {
    assert_eq!(Keeper::huts_of(None), []);
}

#[test]
fn the_keepers_numbers_are_the_old_crowds() {
    assert_eq!(Keeper::CAR_JUNCTION_TIE, 60.0);
    assert_eq!(Keeper::CAR_WARNING_HOLD, 1.4);
    assert_eq!(Keeper::GATE_LANE_TOLERANCE, 40.0);
    assert_eq!(Keeper::GATE_STOP_SECONDS, 1.2);
    assert_eq!(Keeper::BUMP_SHOVE_SPEED, 55.0);
    assert_eq!(Keeper::BUMP_PLAYER_SHARE, 0.3);
    assert_eq!(Keeper::BUMP_RADIUS, 14.0);
    let bump = Keeper::BUMP;
    assert_eq!(
        (bump.intensity, bump.seconds, bump.inner, bump.outer),
        (18.0, 1.2, 30.0, 62.0)
    );
    assert_eq!(Keeper::MOST_ASKED, 4);
    assert_eq!(Keeper::PEOPLE_ASKED_EVERY, 3);
    assert_eq!(Keeper::WALKER_SEATS_PER_TICK, 6);
    assert_eq!(Keeper::LET_IN_OVER, 6.0);
    assert_eq!(Keeper::SHOT_CAR_LEADS, [0.0, 0.4, 0.8]);
}

#[test]
fn a_car_just_inside_the_least_gap_is_moved_and_one_under_a_raised_boom_holds_it_up() {
    let mut street = Street::new();
    let least = street.keeper.car.least_gap(false);
    let (back, front) = (street.car(0, 500.0 - least + 2.0), street.car(1, 500.0));
    street.push(back);
    street.push(front);
    street.keeper.resolve_the_queues(&mut around!(street));
    assert_eq!(street.now(0).place.x(), f64::from((500.0 - least) as f32));
    let (front_at, nose) = (street.now(1).place, street.now(1).nose);
    let nose = nose.max(8.0);
    street.keeper.bodies.clear();
    let mut car = street.car(2, front_at.x());
    car.now.nose = nose;
    street.push(car);
    for (off, stays_up) in [(2.0 * nose - 1.0, true), (2.0 * nose + 1.0, false)] {
        let at = street.now(0).place + Vec2::new(off, 0.0);
        let id = street.gates.add(GateState::new(at, true));
        street.gates.gate_to_move(id).set_boom_up(true);
        street
            .keeper
            .stop_for_gates(&mut around!(street), None, 0.1);
        assert_eq!(street.gates.gate(id).is_boom_up(), stays_up, "{off}");
    }
}
