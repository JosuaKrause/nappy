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
    /// How much longer than 80 px its turns are.
    longer: f64,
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
            length: 80.0 + self.longer,
            covered: 0.0,
            radius: 50.0,
            room_behind: 0.0,
        })
    }
    fn along(&self, _turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        let left = 80.0 + self.longer - covered;
        (self.last - Vec2::new(left, 0.0), Vec2::ZERO)
    }
    fn places_of_a_long_turn(&self, _turn: &TurnNow) -> Vec<Vec2> {
        vec![self.begins, self.last]
    }
}

/// The map of the city the roads are asked of, in px.
fn map_size() -> Vec2 {
    let (map, today) = town(None);
    CityNow {
        map: &map,
        today: &today,
    }
    .world_size()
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
    // A quarter tile at a time, so that a place 813 px off is found at 816 and the road kept from 808.
    let odd = a_stop(paving_ends + 813.0);
    let found = roads(&map, &today, &odd, &refused);
    assert_eq!(found[0][1], odd.0[0].at - Vec2::new(808.0 - car, 0.0));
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

/// What a road round one corner is asked and laid, to the px, for a stop in a street running either way. The city's
/// streets running up are 288 px wide and 320 apart, the ones across 240 wide and 384 apart; a lane of the road runs
/// 112 or 176 px into a street running up, 96 or 144 into one across.
struct Corner {
    /// The stop, and the way its road leads from it.
    at: Vec2,
    out: Vec2,
    /// The junction asked about.
    junction: Cell,
    /// Where the vehicle is as each of the two turns is asked, from the far end of the crossing street, and the way it
    /// heads there.
    far: [(Vec2, Vec2); 2],
    /// The line of the lane it comes out in, across the stop's street, and the box's edge it leaves by, along it.
    lane: f64,
    edge: f64,
}

/// The four stops: a street running up with its road above the stop and below it, and one across with its road left
/// of the stop and right of it.
fn corners() -> [Corner; 4] {
    let at = Vec2::new;
    let size = map_size();
    let (east, south) = (size.x() - 16.0, size.y() - 16.0);
    let up = at(752.0, 3500.0);
    let across = at(3000.0, 744.0);
    [
        Corner {
            at: up,
            out: Vec2::UP,
            junction: Cell::new(1, 5),
            far: [
                (at(east, 3216.0), Vec2::LEFT),
                (at(16.0, 3264.0), Vec2::RIGHT),
            ],
            lane: 720.0,
            edge: 3360.0,
        },
        Corner {
            at: up,
            out: Vec2::DOWN,
            junction: Cell::new(1, 6),
            far: [
                (at(16.0, 3888.0), Vec2::RIGHT),
                (at(east, 3840.0), Vec2::LEFT),
            ],
            lane: 784.0,
            edge: 3744.0,
        },
        Corner {
            at: across,
            out: Vec2::LEFT,
            junction: Cell::new(4, 1),
            far: [
                (at(2544.0, 16.0), Vec2::DOWN),
                (at(2608.0, south), Vec2::UP),
            ],
            lane: 768.0,
            edge: 2720.0,
        },
        Corner {
            at: across,
            out: Vec2::RIGHT,
            junction: Cell::new(5, 1),
            far: [
                (at(3216.0, south), Vec2::UP),
                (at(3152.0, 16.0), Vec2::DOWN),
            ],
            lane: 720.0,
            edge: 3040.0,
        },
    ]
}

impl Corner {
    fn runs_up(&self) -> bool {
        self.out.x() == 0.0
    }

    /// A place from what it is across the stop's street and along it.
    fn place(&self, across: f64, along: f64) -> Vec2 {
        if self.runs_up() {
            Vec2::new(across, along)
        } else {
            Vec2::new(along, across)
        }
    }

    fn stop(&self, at: Vec2, furthest: Vec2) -> FrontStop {
        FrontStop(vec![StopOnAWay {
            out: self.out,
            at,
            furthest,
        }])
    }

    /// Where the road straight up the stop's street ends.
    fn end_of_the_street(&self) -> Vec2 {
        let size = map_size();
        let across = if self.runs_up() {
            self.at.x()
        } else {
            self.at.y()
        };
        let along = if self.out.x() + self.out.y() < 0.0 {
            16.0
        } else if self.runs_up() {
            size.y() - 16.0
        } else {
            size.x() - 16.0
        };
        self.place(across, along)
    }
}

#[test]
fn a_corner_is_asked_and_laid_to_the_px_from_either_side_of_any_stop() {
    let (map, today) = town(None);
    for corner in corners() {
        // Its arc's places come to an end a lane's width short of nowhere in particular.
        let turns = Corners {
            begins: Vec2::new(700.0, 300.0),
            last: Vec2::new(900.0, 950.0),
            ..Corners::default()
        };
        let found = roads(&map, &today, &corner.stop(corner.at, corner.at), &turns);
        let asked = turns.asked.borrow().clone();
        for (asked, (far, heading)) in asked.iter().zip(corner.far) {
            assert_eq!((asked.at, asked.heading), (far, heading));
            assert_eq!(asked.junction, corner.junction);
            let travel = -corner.out;
            assert_eq!(asked.out, Cell::new(travel.x() as i32, travel.y() as i32));
            assert_eq!(asked.vehicle, VehicleFootprint::of("crowd_car"));
        }
        assert_eq!(asked.len(), 2);
        assert_eq!(found.len(), 3);
        assert_eq!(found[0], [corner.at, corner.end_of_the_street()]);
        for (road, (far, heading)) in found[1..].iter().zip(corner.far) {
            let begins = if heading.y() == 0.0 {
                Vec2::new(700.0, far.y())
            } else {
                Vec2::new(far.x(), 300.0)
            };
            let lands = corner.place(corner.lane, if corner.runs_up() { 950.0 } else { 900.0 });
            assert_eq!(
                road,
                &[
                    corner.at,
                    corner.place(corner.lane, corner.edge),
                    lands,
                    Vec2::new(880.0, 950.0),
                    Vec2::new(860.0, 950.0),
                    Vec2::new(840.0, 950.0),
                    begins,
                    far,
                ]
            );
        }
    }
}

#[test]
fn a_road_round_a_corner_may_come_in_at_the_farthest_stop_and_no_further() {
    let (map, today) = town(None);
    for corner in corners() {
        let turns = Corners::default();
        let cross = if corner.runs_up() {
            corner.at.x()
        } else {
            corner.at.y()
        };
        let comes_out = corner.place(cross, corner.edge);
        let just_short = comes_out + corner.out * 0.5;
        let at_it = roads(&map, &today, &corner.stop(corner.at, comes_out), &turns);
        assert_eq!(at_it.len(), 3);
        let short_of_it = roads(&map, &today, &corner.stop(corner.at, just_short), &turns);
        assert_eq!(short_of_it.len(), 1);
        // A stop just where the road comes in is its own end, and no place is added for it.
        let there = roads(&map, &today, &corner.stop(comes_out, comes_out), &turns);
        assert_eq!(there[1].len(), 7);
        assert_eq!(there[1][0], corner.place(corner.lane, corner.edge));
        let past = comes_out - corner.out * 0.5;
        let beyond = roads(&map, &today, &corner.stop(past, past), &turns);
        assert_eq!(beyond[1].len(), 8);
        assert_eq!(beyond[1][0], past);
    }
}

#[test]
fn a_long_vehicle_leaves_its_turn_for_the_box_edge_of_any_street() {
    let (map, today) = town(None);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let engine = VehicleFootprint::of("fire_truck");
    for corner in corners() {
        let onward = -corner.out;
        for (short_by, goes_on) in [(60.0, true), (0.0, false), (-40.0, false)] {
            let last = corner.place(corner.lane, corner.edge) - onward * short_by;
            let turns = Corners {
                begins: Vec2::new(16.0, 300.0),
                last,
                ..Corners::default()
            };
            let beyond = corner.at - corner.out * 5000.0;
            let stop = corner.stop(corner.at, beyond);
            let found = roads_to_a_stop(now, &stop, false, &engine, &turns);
            let (far, _) = corner.far[0];
            // From where it stands back to the far end; a stop it has passed is not gone back to.
            let mut want = Vec::new();
            let leaves = corner.place(corner.lane, corner.edge);
            let out = if goes_on { leaves } else { last };
            if (corner.at - out).dot(onward) > 0.0 {
                want.push(corner.at);
            }
            if goes_on {
                want.push(leaves);
            }
            want.extend([last, Vec2::new(16.0, 300.0), far]);
            assert_eq!(found[1], want, "{short_by} short");
        }
    }
}

#[test]
fn no_corner_is_asked_for_a_stop_in_no_street_or_before_the_first_one() {
    let (map, today) = town(None);
    let turns = Corners::default();
    // In a block, and above the map.
    for at in [Vec2::new(1000.0, 3500.0), Vec2::new(752.0, -100.0)] {
        let stop = FrontStop(vec![StopOnAWay {
            out: Vec2::UP,
            at,
            furthest: at,
        }]);
        roads(&map, &today, &stop, &turns);
        assert!(turns.asked.borrow().is_empty(), "{at:?}");
    }
}

#[test]
fn the_last_street_of_the_map_is_a_crossing_though_the_map_is_longer_one_way() {
    let (map, today) = town(None);
    let size = map_size();
    assert!(
        size.y() > size.x(),
        "the map of the game is longer than wide"
    );
    let turns = Corners::default();
    let at = Vec2::new(752.0, size.y() - 500.0);
    let stop = FrontStop(vec![StopOnAWay {
        out: Vec2::DOWN,
        at,
        furthest: Vec2::new(752.0, 0.0),
    }]);
    roads(&map, &today, &stop, &turns);
    assert_eq!(turns.asked.borrow().len(), 2);
}

/// Where the paving of the city of [`town`] ends on the second street across, coming from the west.
fn paving_ends(map: &CityMap) -> f64 {
    let row = map.grid().tile_at(Vec2::new(0.0, street_line())).y;
    let paved_up_to = (0..100)
        .rev()
        .find(|x| !map.is_driveable_at(false, Cell::new(*x, row)))
        .expect("a paved tile");
    map.grid().start_of(Cell::new(paved_up_to + 1, row)).x()
}

#[test]
fn a_road_round_a_corner_is_cut_short_of_paving_along_all_its_legs() {
    let (map, today) = town(Some((1, 0, 0)));
    let paving_ends = paving_ends(&map);
    let stop = a_stop(lattice().up().start_px(3) + 500.0);
    // The arc ends on the paving, far from the stop.
    let turns = Corners {
        begins: Vec2::new(700.0, 300.0),
        last: Vec2::new(paving_ends - 200.0, street_line()),
        ..Corners::default()
    };
    let car = VehicleFootprint::of("crowd_car").half_length(false);
    let found = roads(&map, &today, &stop, &turns);
    assert_eq!(found.len(), 3);
    for road in &found {
        // Cut a quarter tile and the car's reach short of the first place on paving.
        let end = road[road.len() - 1].x();
        assert!(
            end >= paving_ends + car - 1.0 && end <= paving_ends + car + 9.0,
            "{road:?} ends at {end}, the paving at {paving_ends}"
        );
    }
}

#[test]
fn each_way_up_to_a_stop_has_its_own_place_and_the_vehicle_its_own_reach() {
    let (map, today) = town(Some((1, 0, 0)));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let way = |out: Vec2, x: f64| {
        let at = Vec2::new(x, street_line());
        StopOnAWay {
            out,
            at,
            furthest: at,
        }
    };
    let west = way(Vec2::LEFT, paving_ends(&map) + 800.0);
    let east = way(Vec2::RIGHT, paving_ends(&map) + 900.0);
    let stop = FrontStop(vec![west, east]);
    let refused = Corners {
        refused: true,
        ..Corners::default()
    };
    for name in ["crowd_car", "fire_truck"] {
        let vehicle = VehicleFootprint::of(name);
        let found = roads_to_a_stop(now, &stop, false, &vehicle, &refused);
        let kept = 800.0 - vehicle.half_length(false);
        let end = west.at - Vec2::new(kept, 0.0);
        assert_eq!(found[0], [west.at, end], "{name}");
        assert_eq!(found[1][0], east.at, "{name}");
    }
}

#[test]
fn a_turn_is_gone_round_by_quarters_of_its_own_length() {
    let (map, today) = town(None);
    let stop = a_stop(1000.0);
    let turns = Corners {
        begins: Vec2::new(700.0, 300.0),
        last: Vec2::new(900.0, street_line()),
        longer: 40.0,
        ..Corners::default()
    };
    let found = roads(&map, &today, &stop, &turns);
    let places: Vec<f64> = found[1][3..6].iter().map(|place| place.x()).collect();
    assert_eq!(places, [870.0, 840.0, 810.0]);
    assert_eq!(
        found[1][2].x(),
        900.0,
        "and it lands where the whole of it ends"
    );
}
