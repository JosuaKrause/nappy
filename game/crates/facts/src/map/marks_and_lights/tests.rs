//! The chalk marks, the lights and the through roads (the old `test_chalk_marks.gd`, `test_traffic_signals.gd`,
//! `test_through_roads.gd`).

use super::*;
use crate::BodyOwner;
use crate::map::city_draft::CityDraft;
use crate::map::city_map::PrecinctSpan;
use base::CitySizes;

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

// ---------------------------------------------------------------------------------------------------- chalk marks ---

/// A through alley between two streets and a courtyard with its passage.
const ALLEY: CellRect = CellRect {
    position: Cell { x: 4, y: 11 },
    size: Cell { x: 2, y: 6 },
};
const PASSAGE: Cell = Cell { x: 12, y: 11 };

fn alleys() -> CityDraft {
    let rows = vec!["#".repeat(30); 30];
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice(), &rows).expect("it is well drawn");
    draft.fill_rect(CellRect::new(0, 10, 30, 1), TileType::Sidewalk);
    draft.fill_rect(CellRect::new(0, ALLEY.end().y, 30, 1), TileType::Sidewalk);
    draft.fill_rect(ALLEY, TileType::Alley);
    draft.add_alley(ALLEY);
    draft.set_tile(PASSAGE, TileType::Alley);
    draft.fill_rect(CellRect::new(11, 12, 3, 3), TileType::Courtyard);
    draft
}

#[test]
fn a_mark_stands_one_tile_in_from_each_mouth() {
    let draft = alleys();
    let marks = ChalkMarks::new(draft.laid());
    let by_hand: Vec<Cell> = [(4, 12), (5, 12), (12, 12), (4, 15), (5, 15)]
        .map(|(x, y)| Cell::new(x, y))
        .to_vec();
    assert_eq!(marks.tiles(), by_hand);
    assert!(marks.may_stand_on(Cell::new(4, 12)));
    assert!(!marks.may_stand_on(ALLEY.position), "not in its mouth");
    assert!(!marks.may_stand_on(Cell::new(4, 13)));
    assert!(marks.belongs_to(Cell::new(12, 12), PASSAGE));
    assert!(!marks.belongs_to(Cell::new(12, 12), Cell::new(12, 13)));
    assert!(!marks.belongs_to(Cell::new(4, 12), PASSAGE));
}

/// An alley that lies across the screen is entered from its sides.
#[test]
fn a_mouth_of_an_alley_lying_across_is_at_its_ends() {
    let rows = vec!["#".repeat(20); 6];
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice(), &rows).expect("it is well drawn");
    let alley = CellRect::new(4, 2, 6, 2);
    draft.fill_rect(alley, TileType::Alley);
    draft.add_alley(alley);
    let marks = ChalkMarks::new(draft.laid());
    let by_hand: Vec<Cell> = [(5, 2), (8, 2), (5, 3), (8, 3)]
        .map(|(x, y)| Cell::new(x, y))
        .to_vec();
    assert_eq!(marks.tiles(), by_hand);
}

#[test]
fn a_picture_over_any_part_of_a_mark_hides_it() {
    let draft = alleys();
    let map = draft.laid();
    let marks = ChalkMarks::new(map);
    assert_eq!(ChalkMarks::HALF_EXTENT, Vec2::new(16.0, 16.0));
    let mark = map.grid().middle_of(Cell::new(4, 12));
    let picture = |x: f64, y: f64| Rect {
        position: mark + Vec2::new(x, y),
        size: Vec2::new(30.0, 30.0),
    };
    assert!(marks.is_hidden_by(picture(15.0, 15.0)));
    assert!(
        !marks.is_hidden_by(picture(-16.0, 16.0)),
        "it ends at the edge"
    );
    assert!(!marks.is_hidden_by(picture(0.0, 500.0)));
}

/// The old game makes its marks again after a tile changes: a passage that is built over has none, and the marks of a
/// day are those of its ground, not of the ground as laid.
#[test]
fn the_marks_of_a_day_are_those_of_its_ground() {
    let laid = alleys();
    let mut built_over = alleys();
    built_over.set_tile(PASSAGE, TileType::Building);
    assert_eq!(ChalkMarks::new(built_over.laid()).tiles().len(), 4);
    let day = Today::new(built_over.laid());
    let now = CityNow {
        map: laid.laid(),
        today: &day,
    };
    assert_eq!(ChalkMarks::of(now).tiles().len(), 4);
    assert_eq!(ChalkMarks::new(laid.laid()).tiles().len(), 5);
}

// -------------------------------------------------------------------------------------------------------- streets ---

/// Streets drawn over the first `blocks` blocks each way, the main road the `main_road`th running up: road where a
/// street's road runs, sidewalk on the rest of it, buildings in the blocks. The last `short` tiles to the right are
/// left off.
fn streets(blocks: i32, main_road: i64, short: i32) -> CityDraft {
    let lattice = lattice();
    let size = lattice.box_origin(Cell::ONE * blocks) + lattice.box_size();
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x - short)
                .map(|x| {
                    let across = lattice.up().offset_at(i64::from(x));
                    let down = lattice.across().offset_at(i64::from(y));
                    let up_road = across >= 0 && lattice.up().is_road(across);
                    let road = down >= 0 && lattice.across().is_road(down);
                    if up_road || road {
                        '='
                    } else if across >= 0 || down >= 0 {
                        '.'
                    } else {
                        '#'
                    }
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &rows).expect("it is well drawn");
    draft.lay_main_road(main_road);
    draft
}

// -------------------------------------------------------------------------------------------------------- lights ---

const STEP: f64 = 0.05;

fn cycle(map: &CityMap) -> f64 {
    tuning::signal_cycle_seconds(map.lattice().across().period_px())
}

#[test]
fn every_junction_of_the_main_road_has_lights_and_no_other() {
    let city = streets(3, 2, 0);
    let signals = TrafficSignals::new(city.laid());
    for y in -2..14 {
        assert!(
            signals.has_lights(Cell::new(2, y)),
            "past the city's ends too: {y}"
        );
        assert!(!signals.has_lights(Cell::new(1, y)));
        assert!(!signals.has_lights(Cell::new(3, y)));
    }
    assert!(signals.main_arm_is_vertical(Cell::new(2, 0)));
}

#[test]
fn a_dark_junction_decides_nothing() {
    let city = streets(3, 2, 0);
    let mut signals = TrafficSignals::new(city.laid());
    let junction = Cell::new(2, 1);
    assert!(signals.is_powered() && signals.is_signalled(junction));
    let mut reds = 0;
    for _ in 0..24 {
        if signals.is_red(junction, true) {
            reds += 1;
        }
        signals.advance(cycle(city.laid()) / 24.0);
    }
    assert!(reds > 0 && reds < 24, "{reds}");
    signals.use_power(false);
    assert!(!signals.is_powered() && !signals.is_signalled(junction));
    assert!(signals.has_lights(junction), "its lights still stand");
    assert!(!signals.walk_is_open(junction));
    assert_eq!(signals.seconds_until_green(junction, true), f64::INFINITY);
    assert!(
        !signals.is_red(junction, true),
        "and nothing holds her there"
    );
    assert!(
        !signals.is_red(Cell::new(1, 1), true),
        "nor off the main road"
    );
}

#[test]
fn the_two_arms_are_never_green_together_and_each_shows_amber_before_its_red() {
    let city = streets(3, 2, 0);
    let mut signals = TrafficSignals::new(city.laid());
    let junction = Cell::new(2, 3);
    let amber = tuning::signal_amber_seconds(city.laid().lattice().across().width_px());
    let mut last_green = [f64::NEG_INFINITY; 2];
    let mut ambers = [0; 2];
    let mut now = 0.0;
    while now < 2.0 * cycle(city.laid()) {
        let green = [true, false].map(|arm| signals.green_for(junction, arm));
        let yellow = [true, false].map(|arm| signals.amber_for(junction, arm));
        assert!(!(green[0] && green[1]));
        assert!(!(yellow[0] && green[1]) && !(yellow[1] && green[0]));
        for arm in 0..2 {
            assert!(!(green[arm] && yellow[arm]));
            ambers[arm] += i32::from(yellow[arm]);
            if green[arm] {
                assert!(
                    now - last_green[1 - arm] >= amber - STEP,
                    "too soon at {now}"
                );
                last_green[arm] = now;
            }
        }
        signals.advance(STEP);
        now += STEP;
    }
    assert!(ambers[0] > 0 && ambers[1] > 0, "{ambers:?}");
}

/// The first junction of the spine begins its cycle when the day does: the main arm green, then its amber, the side
/// street's green and its amber, each from the very moment the one before is over.
#[test]
fn the_cycle_goes_main_green_amber_side_green_amber() {
    let city = streets(3, 2, 0);
    let across = city.laid().lattice().across();
    let apart = across.period_px();
    let bounds = across.width_px();
    let main = tuning::signal_main_green_seconds(apart, bounds);
    let amber = tuning::signal_amber_seconds(bounds);
    let side = tuning::SIGNAL_SIDE_GREEN_SECONDS;
    let junction = Cell::new(2, 0);
    let at = |seconds: f64| {
        let mut signals = TrafficSignals::new(city.laid());
        signals.advance(seconds);
        signals.phase_of(junction)
    };
    assert_eq!(at(0.0), SignalPhase::MainGreen);
    assert_eq!(at(main - 0.001), SignalPhase::MainGreen);
    assert_eq!(at(main), SignalPhase::MainAmber);
    assert_eq!(at(main + amber), SignalPhase::SideGreen);
    assert_eq!(at(main + amber + side), SignalPhase::SideAmber);
    assert_eq!(at(cycle(city.laid())), SignalPhase::MainGreen);
    let mut signals = TrafficSignals::new(city.laid());
    signals.advance(main + amber);
    signals.restart_cycle();
    assert_eq!(signals.phase_of(junction), SignalPhase::MainGreen);
}

/// A green wave down the spine: each junction a street further on is green as much later as a car takes to drive there.
#[test]
fn the_wave_runs_down_the_spine() {
    let city = streets(3, 2, 0);
    let apart = city.laid().lattice().across().period_px();
    let travel = tuning::signal_travel_seconds(apart);
    let signals = TrafficSignals::new(city.laid());
    let here = signals.offset(Cell::new(2, 0));
    let next = signals.offset(Cell::new(2, 1));
    assert_eq!(here, 0.0);
    assert_eq!(next, travel);
}

/// A car that joins the platoon as a junction turns green and holds the progression speed the way the wave runs meets a
/// green at every junction it comes to, whenever in the cycle it sets out.
#[test]
fn a_car_driven_down_the_green_wave_never_meets_a_red() {
    let city = streets(3, 2, 0);
    let apart = city.laid().lattice().across().period_px();
    let travel = tuning::signal_travel_seconds(apart);
    let (mut arrivals, mut greens) = (0, 0);
    for departure in 0..12 {
        let mut signals = TrafficSignals::new(city.laid());
        signals.advance(f64::from(departure) / 12.0 * cycle(city.laid()));
        for _ in 0..=(cycle(city.laid()) / 0.01) as u32 {
            if signals.green_for(Cell::new(2, 8), true) {
                break;
            }
            signals.advance(0.01);
        }
        for hop in 1..=6 {
            signals.advance(travel);
            arrivals += 1;
            greens += u32::from(signals.green_for(Cell::new(2, 8 - hop), true));
        }
    }
    assert_eq!(greens, arrivals, "of {arrivals} arrivals");
}

#[test]
fn the_walk_over_the_main_road_is_open_on_the_side_green() {
    let city = streets(3, 2, 0);
    let mut signals = TrafficSignals::new(city.laid());
    let junction = Cell::new(2, 1);
    let road = city.laid().lattice().up().road_px();
    let mut was_open = false;
    let mut shut_for = f64::INFINITY;
    let mut opened = 0;
    for _ in 0..2000 {
        let open = signals.walk_is_open(junction);
        assert_eq!(open, signals.green_for(junction, false));
        opened += i32::from(open && !was_open);
        shut_for = if open { 0.0 } else { shut_for + STEP };
        if signals.green_for(junction, true) {
            assert!(
                shut_for >= road / tuning::WALK_SPEED,
                "cars go on somebody still over"
            );
        }
        was_open = open;
        signals.advance(STEP);
    }
    assert!(opened >= 2, "{opened}");
    assert!(!signals.walk_is_open(Cell::new(3, 1)));
}

#[test]
fn the_seconds_to_a_green_are_those_until_it_comes() {
    let city = streets(3, 2, 0);
    for row in [0, 1, 3] {
        for vertical in [true, false] {
            let junction = Cell::new(2, row);
            let mut signals = TrafficSignals::new(city.laid());
            let mut said: Vec<f64> = Vec::new();
            for _ in 0..900 {
                let told = signals.seconds_until_green(junction, vertical);
                if signals.green_for(junction, vertical) {
                    assert_eq!(told, 0.0);
                    for (k, &then) in said.iter().enumerate() {
                        let left = (said.len() - k) as f64 * STEP;
                        assert!((then - left).abs() <= STEP + 0.001, "{then} for {left}");
                    }
                    said.clear();
                } else {
                    said.push(told);
                }
                signals.advance(STEP);
            }
        }
    }
}

#[test]
fn a_head_tells_its_junction_the_way_it_stops_and_its_place() {
    let head = SignalHead::new(Cell::new(2, 3), Vec2::LEFT, Vec2::new(40.0, 8.0));
    assert_eq!(head.junction(), Cell::new(2, 3));
    assert_eq!(head.heading(), Vec2::LEFT);
    assert_eq!(head.place(), Vec2::new(40.0, 8.0));
}

#[test]
fn a_head_stands_on_the_curb_tile_at_its_drivers_right() {
    let city = streets(3, 2, 0);
    let lattice = lattice();
    let junction = Cell::new(2, 1);
    let signals = TrafficSignals::new(city.laid());
    let box_rect = lattice.box_rect(junction);
    let (from, end) = (box_rect.position, box_rect.end());
    let expected = [
        (Vec2::UP, Cell::new(end.x - 2, end.y)),
        (Vec2::DOWN, Cell::new(from.x + 1, from.y - 1)),
        (Vec2::RIGHT, Cell::new(from.x - 1, end.y - 2)),
        (Vec2::LEFT, Cell::new(end.x, from.y + 1)),
    ];
    for (heading, tile) in expected {
        let head = signals
            .heads()
            .iter()
            .find(|head| head.junction() == junction && head.heading() == heading)
            .expect("a head to each way");
        assert_eq!(
            head.place(),
            city.laid().grid().middle_of(tile),
            "{heading:?}"
        );
    }
}

/// Junction by junction down the spine, a head to each way that has a sidewalk under it, in the order up, down, left,
/// right.
#[test]
fn the_main_roads_junctions_have_a_head_to_each_way_with_ground_under_it() {
    let city = streets(3, 2, 0);
    let mut signals = TrafficSignals::new(city.laid());
    signals.use_power(false);
    let told: Vec<(Cell, Vec2)> = signals
        .heads()
        .iter()
        .map(|head| (head.junction(), head.heading()))
        .collect();
    let at = |y: i32, heading: Vec2| (Cell::new(2, y), heading);
    let all = [Vec2::UP, Vec2::DOWN, Vec2::LEFT, Vec2::RIGHT];
    // The map ends at the junction row 3: no sidewalk above the first row's box nor below the last's.
    let mut expected: Vec<(Cell, Vec2)> = Vec::new();
    for y in 0..StreetNetwork::junction_count().y {
        for heading in all {
            let off_the_map =
                y > 3 || (y == 0 && heading == Vec2::DOWN) || (y == 3 && heading == Vec2::UP);
            if !off_the_map {
                expected.push(at(y, heading));
            }
        }
    }
    assert_eq!(told, expected);
}

// ------------------------------------------------------------------------------------------------- through roads ---

/// Every stretch of the three by three boxes, as the box it leaves and the way it goes.
fn stretches() -> Vec<(Cell, Cell)> {
    let mut all = Vec::new();
    for y in 0..3 {
        for x in 0..3 {
            if x < 2 {
                all.push((Cell::new(x, y), Cell::RIGHT));
            }
            if y < 2 {
                all.push((Cell::new(x, y), Cell::DOWN));
            }
        }
    }
    all
}

fn through(roads: &ThroughRoads) -> Vec<(Cell, Cell)> {
    stretches()
        .into_iter()
        .filter(|&(bounds, toward)| roads.goes_on(bounds, toward))
        .collect()
}

#[test]
fn a_whole_lattice_is_all_through_roads() {
    let city = streets(2, 0, 0);
    let roads = ThroughRoads::over(city.so_far(), Mover::vehicle(0.0));
    assert_eq!(through(&roads).len(), 12);
    assert!(roads.goes_on(Cell::new(1, 1), Cell::LEFT));
    assert!(roads.goes_on(Cell::new(0, 1), Cell::RIGHT));
    assert!(
        !roads.goes_on(Cell::new(2, 1), Cell::RIGHT),
        "no box past the last"
    );
}

#[test]
fn a_box_paved_whole_takes_its_four_stretches() {
    let mut city = streets(2, 0, 0);
    city.add_precinct(PrecinctSpan {
        runs_up: true,
        corridor: 1,
        from_block: 0,
        to_block: 1,
    });
    let roads = ThroughRoads::over(city.so_far(), Mover::vehicle(0.0));
    for toward in [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT] {
        assert!(!roads.goes_on(Cell::ONE, toward), "{toward:?}");
    }
    assert_eq!(through(&roads).len(), 8, "the ring round it");
}

/// A body on one lane takes the stretch, and the stub it leaves at a corner, with nowhere to go on to but back, goes with
/// it.
#[test]
fn a_shut_stretch_goes_and_the_stub_it_leaves_goes_with_it() {
    let lattice = lattice();
    let city = streets(2, 0, 0);
    let now = city.so_far();
    let mut today = now.today.clone();
    let lane = lattice.up().road_lanes()[1];
    let tile = Cell::new(lane as i32, lattice.across().start_of(1) as i32 - 3);
    today.obstruct_tiles(BodyOwner::Garbage(1), &[tile], false);
    let now = CityNow {
        map: now.map,
        today: &today,
    };
    let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
    assert!(!roads.goes_on(Cell::ZERO, Cell::DOWN), "the shut stretch");
    assert!(
        !roads.goes_on(Cell::ZERO, Cell::RIGHT),
        "the stub at the corner"
    );
    assert!(roads.goes_on(Cell::new(1, 0), Cell::RIGHT));
    assert!(roads.goes_on(Cell::new(0, 1), Cell::DOWN));
    let walker = ThroughRoads::over(now, Mover::ground());
    assert_eq!(
        through(&walker).len(),
        12,
        "a body stops no mover of the ground alone"
    );
}

/// A stretch is a car's only where all of it is carriageway on the map.
#[test]
fn a_stretch_broken_by_other_ground_or_by_the_end_of_the_map_is_none() {
    let lattice = lattice();
    let mut city = streets(2, 0, 0);
    let lane = lattice.up().road_lanes()[0];
    let tile = Cell::new(lane as i32, lattice.across().start_of(1) as i32 - 3);
    city.set_tile(tile, TileType::Sidewalk);
    let roads = ThroughRoads::over(city.so_far(), Mover::vehicle(0.0));
    assert!(!roads.goes_on(Cell::ZERO, Cell::DOWN));
    assert!(roads.goes_on(Cell::new(1, 0), Cell::DOWN));
    // Cut off before the road of the last column's boxes ends.
    let short = streets(2, 0, 4);
    let roads = ThroughRoads::over(short.so_far(), Mover::vehicle(0.0));
    assert!(!roads.goes_on(Cell::new(1, 0), Cell::RIGHT));
    assert!(!roads.goes_on(Cell::new(2, 0), Cell::DOWN));
    assert!(roads.goes_on(Cell::ZERO, Cell::RIGHT));
}

#[test]
fn a_single_street_has_none() {
    let lattice = lattice();
    let mut city = streets(2, 0, 0);
    let size = city.laid().size_in_tiles();
    for row in [1, 2] {
        let start = lattice.across().start_of(row) as i32;
        let width = lattice.across().width() as i32;
        city.fill_rect(CellRect::new(0, start, size.x, width), TileType::Building);
    }
    let roads = ThroughRoads::over(city.so_far(), Mover::vehicle(0.0));
    assert!(through(&roads).is_empty());
}

/// A lot as deep as it is wide is read as lying up the screen: its mouths are its top and bottom rows.
#[test]
fn a_square_alley_is_entered_from_above_and_below() {
    let rows = vec!["#".repeat(12); 8];
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice(), &rows).expect("it is well drawn");
    let alley = CellRect::new(4, 2, 3, 3);
    draft.fill_rect(alley, TileType::Alley);
    draft.add_alley(alley);
    let by_hand: Vec<Cell> = [(4, 3), (5, 3), (6, 3), (4, 3), (5, 3), (6, 3)]
        .map(|(x, y)| Cell::new(x, y))
        .to_vec();
    assert_eq!(ChalkMarks::new(draft.laid()).tiles(), by_hand);
}
