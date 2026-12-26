use super::{level_with_her, roads_to_a_stop, way_down_a_road};
use crate::{FrontStop, LaneKey, StopOnAWay, TurnAsk, TurnNow, Turns};
use base::{Cell, CitySizes, GroundRule, StreetLattice, Vec2, VehicleFootprint};
use facts::{CityDraft, CityMap, CityNow, LaneRun, PrecinctSpan, Today, WorldMap};
use std::cell::RefCell;

/// From the stop 100 px east, then 200 px south.
fn a_road_round_a_corner() -> [Vec2; 3] {
    [
        Vec2::new(0.0, 0.0),
        Vec2::new(100.0, 0.0),
        Vec2::new(100.0, 200.0),
    ]
}

#[test]
fn the_road_is_level_with_her_at_its_nearest_point_counted_from_the_stop() {
    let road = a_road_round_a_corner();
    assert_eq!(level_with_her(&road, Vec2::new(40.0, -30.0)), 40.0);
    assert_eq!(level_with_her(&road, Vec2::new(160.0, 50.0)), 150.0);
    assert_eq!(level_with_her(&road, Vec2::new(-80.0, 0.0)), 0.0);
    assert_eq!(level_with_her(&road, Vec2::new(100.0, 900.0)), 300.0);
    // As near to both legs: the first one stands.
    assert_eq!(level_with_her(&road, Vec2::new(80.0, 20.0)), 80.0);
}

#[test]
fn the_way_down_a_road_starts_that_far_up_it_and_takes_the_points_it_passes() {
    let road = a_road_round_a_corner();
    assert_eq!(
        way_down_a_road(&road, 60.0),
        [Vec2::new(60.0, 0.0), road[0]]
    );
    assert_eq!(way_down_a_road(&road, 100.0), [road[1], road[0]]);
    assert_eq!(
        way_down_a_road(&road, 130.0),
        [Vec2::new(100.0, 30.0), road[1], road[0]]
    );
    assert_eq!(
        way_down_a_road(&road, 900.0),
        [road[2], road[1], road[0]],
        "no further than its end"
    );
}

/// The turns of a test: a turn begins 60 px before the point it is asked from and is 80 px long, its arc's places
/// stepping east; a long vehicle's goes through two places. What was asked is written down.
#[derive(Default)]
struct Corners {
    refused: bool,
    begins: Vec2,
    last: Vec2,
    asked: RefCell<Vec<TurnAsk>>,
}

impl Turns for Corners {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        self.asked.borrow_mut().push(*asked);
        let lane = LaneRun {
            vertical: true,
            corridor: 0,
            offset: 0,
            direction: 1.0,
        };
        (!self.refused).then(|| TurnNow {
            junction: asked.junction,
            entry: self.begins,
            entry_heading: asked.heading,
            exit: Vec2::ZERO,
            exit_heading: Vec2::ZERO,
            exit_lane: LaneKey::of(lane),
            exit_corridor: 0,
            length: 80.0,
            covered: 0.0,
            room_behind: 0.0,
        })
    }
    fn along(&self, _turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        (self.last + Vec2::new(covered - 80.0, 0.0), Vec2::ZERO)
    }
    fn places_of_a_long_turn(&self, _turn: &TurnNow) -> Vec<Vec2> {
        vec![self.begins, self.last]
    }
}

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// A city with nothing on it, and with a pedestrian street where `paved` says: across the screen, over these blocks.
fn town(paved: Option<(i64, i64, i64)>) -> (CityMap, Today) {
    let lattice = lattice();
    let mut draft = CityDraft::new(&lattice, GroundRule::shipped());
    if let Some((corridor, from_block, to_block)) = paved {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor,
            from_block,
            to_block,
        });
    }
    let map = draft.laid().clone();
    let today = Today::new(&map);
    (map, today)
}

/// A stop in the second street across, at `x`, whose road comes from the west.
fn a_stop(x: f64) -> FrontStop {
    let at = Vec2::new(x, street_line());
    FrontStop(vec![StopOnAWay {
        out: Vec2::LEFT,
        at,
        furthest: at,
    }])
}

fn street_line() -> f64 {
    lattice().across().middle_px(1)
}

fn roads(map: &CityMap, today: &Today, stop: &FrontStop, turns: &Corners) -> Vec<Vec<Vec2>> {
    let car = VehicleFootprint::of("crowd_car");
    roads_to_a_stop(CityNow { map, today }, stop, false, &car, turns)
}

#[test]
fn the_road_straight_up_the_street_ends_half_a_tile_inside_the_map() {
    let (map, today) = town(None);
    let refused = Corners {
        refused: true,
        ..Corners::default()
    };
    let stop = a_stop(1000.0);
    let found = roads(&map, &today, &stop, &refused);
    assert_eq!(found, [[stop.0[0].at, Vec2::new(16.0, street_line())]]);
    // And the corner was asked from either end of the crossing street, out along the way to the stop.
    let asked = refused.asked.borrow();
    let ways: Vec<Vec2> = asked.iter().map(|one| one.heading).collect();
    assert_eq!(ways, [Vec2::DOWN, Vec2::UP]);
    assert!(asked.iter().all(|one| one.out == Cell::new(1, 0)));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert_eq!(asked[0].at.y(), 16.0);
    assert_eq!(asked[1].at.y(), now.world_size().y() - 16.0);
}

#[test]
fn a_road_is_cut_a_step_and_the_cars_reach_short_of_paving_and_dropped_where_none_is_left() {
    // Paving from the third street's west side on, so a road up to the west of the stop meets it.
    let (map, today) = town(Some((1, 0, 0)));
    let refused = Corners {
        refused: true,
        ..Corners::default()
    };
    let car = VehicleFootprint::of("crowd_car").half_length(false);
    let row = map.grid().tile_at(Vec2::new(0.0, street_line())).y;
    let paved_up_to = (0..100)
        .rev()
        .find(|x| !map.is_driveable_at(false, Cell::new(*x, row)))
        .expect("a paved tile");
    let paving_ends = map.grid().start_of(Cell::new(paved_up_to + 1, row)).x();
    let stop = a_stop(paving_ends + 800.0);
    let found = roads(&map, &today, &stop, &refused);
    assert_eq!(found.len(), 1);
    // The first place on paving, walked a quarter tile at a time from the stop, less a step and the car's reach.
    let first_paved = ((800.0_f64 / 8.0).floor() + 1.0) * 8.0;
    let kept = first_paved - 8.0 - car;
    assert_eq!(
        found[0],
        [stop.0[0].at, stop.0[0].at - Vec2::new(kept, 0.0)]
    );
    let near = a_stop(paving_ends + car);
    assert!(roads(&map, &today, &near, &refused).is_empty());
}

#[test]
fn a_road_round_a_corner_goes_through_the_arc_and_ends_at_the_stop() {
    let (map, today) = town(None);
    let stop = a_stop(1000.0);
    let turns = Corners {
        begins: Vec2::new(700.0, 300.0),
        last: Vec2::new(900.0, street_line()),
        ..Corners::default()
    };
    let found = roads(&map, &today, &stop, &turns);
    assert_eq!(found.len(), 3, "straight, and the corner from either side");
    let from_below = &found[1];
    let far = turns.asked.borrow()[0].at;
    let road = lattice();
    let joins = road.up().middle_px(1);
    assert!(far.x() < joins + 80.0 && far.x() > joins - 80.0);
    // From the stop back: the stop, the box's edge, the lane, the arc's three places, where it begins, the far end.
    let line = street_line();
    let edge = lattice().up().end_px(1);
    assert_eq!(from_below[0], stop.0[0].at);
    assert_eq!(from_below[1].x(), edge);
    assert_eq!(from_below[2].y(), from_below[1].y());
    assert_eq!(
        &from_below[3..6],
        [
            Vec2::new(880.0, line),
            Vec2::new(860.0, line),
            Vec2::new(840.0, line)
        ]
    );
    assert_eq!(from_below[6], Vec2::new(far.x(), 300.0));
    assert_eq!(from_below[7], far);
    assert_eq!(from_below.len(), 8);
}

#[test]
fn a_corner_that_comes_out_beyond_the_farthest_stop_is_no_road() {
    let (map, today) = town(None);
    let mut stop = a_stop(1000.0);
    stop.0[0].furthest = Vec2::new(0.0, street_line());
    let turns = Corners {
        begins: Vec2::new(700.0, 300.0),
        last: Vec2::new(900.0, street_line()),
        ..Corners::default()
    };
    assert_eq!(
        roads(&map, &today, &stop, &turns).len(),
        1,
        "the straight one"
    );
}

/// A stop at `x` whose road comes from the east, or from both sides, the west first.
fn a_stop_from(x: f64, ways: &[Vec2]) -> FrontStop {
    let at = Vec2::new(x, street_line());
    let one = |out: &Vec2| StopOnAWay {
        out: *out,
        at,
        furthest: at,
    };
    FrontStop(ways.iter().map(one).collect())
}

#[test]
fn the_days_coin_says_which_way_up_the_street_comes_first_and_each_runs_to_its_own_edge() {
    let (map, today) = town(None);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let refused = Corners {
        refused: true,
        ..Corners::default()
    };
    let stop = a_stop_from(1000.0, &[Vec2::LEFT, Vec2::RIGHT]);
    let car = VehicleFootprint::of("crowd_car");
    let ends = |other: bool| -> Vec<f64> {
        let found = roads_to_a_stop(now, &stop, other, &car, &refused);
        found.iter().map(|road| road[1].x()).collect()
    };
    let east = now.world_size().x() - 16.0;
    assert_eq!(ends(false), [16.0, east]);
    assert_eq!(ends(true), [east, 16.0]);
}

#[test]
fn no_corner_is_asked_where_no_crossing_is_left_on_the_map() {
    let (map, today) = town(None);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let refused = Corners {
        refused: true,
        ..Corners::default()
    };
    // The box ahead of a stop past the last street would lie past the map's edge.
    let stop = a_stop_from(now.world_size().x() + 100.0, &[Vec2::RIGHT]);
    let found = roads(&map, &today, &stop, &refused);
    assert_eq!(found.len(), 1);
    assert!(refused.asked.borrow().is_empty());
}

#[test]
fn a_corner_that_comes_out_past_the_stop_ends_there_and_not_back_at_it() {
    let (map, today) = town(None);
    let mut stop = a_stop(1000.0);
    stop.0[0].furthest = Vec2::new(5000.0, street_line());
    stop.0[0].at = Vec2::new(150.0, street_line());
    let turns = Corners {
        begins: Vec2::new(700.0, 300.0),
        last: Vec2::new(900.0, street_line()),
        ..Corners::default()
    };
    let found = roads(&map, &today, &stop, &turns);
    let edge = found[1][0];
    assert!(edge.x() > 150.0, "{edge:?}");
    assert_ne!(found[1][1], stop.0[0].at);
}

#[test]
fn a_long_vehicle_goes_through_its_turns_places_and_on_to_the_edge_it_has_not_passed() {
    let (map, today) = town(None);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let engine = VehicleFootprint::of("fire_truck");
    let corner_from_below = |last: f64| {
        let turns = Corners {
            begins: Vec2::new(16.0, 300.0),
            last: Vec2::new(last, street_line()),
            ..Corners::default()
        };
        let stop = a_stop(3000.0);
        let found = roads_to_a_stop(now, &stop, false, &engine, &turns);
        assert!(found.len() > 1);
        found[1].clone()
    };
    // Its places end before the box's edge: the leg goes on to it.
    let short = corner_from_below(20.0);
    let far = short[short.len() - 1];
    assert_eq!(short[short.len() - 2], Vec2::new(16.0, 300.0));
    assert_eq!(short[short.len() - 3], Vec2::new(20.0, street_line()));
    assert!(
        short[1].x() > 20.0 && short[2] == Vec2::new(20.0, street_line()),
        "{short:?} {far:?}"
    );
    // And past it, where the last of them stands, nothing is added.
    let passed = corner_from_below(2900.0);
    assert_eq!(passed[1], Vec2::new(2900.0, street_line()));
    assert_eq!(passed.len(), short.len() - 1);
}
