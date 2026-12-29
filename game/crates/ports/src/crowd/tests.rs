use super::{
    Berth, Curb, CurbLines, CurbPlace, FakeCrowd, FakeTraffic, HeldGround, HutLines, InLine,
    LaneKey,
};
use crate::WalkerId;
use base::vehicle_footprint::CROWD_CAR;
use base::{Rect, StreetLane, Vec2, VehicleFootprint};
use facts::{DrivenWay, GateId, LaneRun};

#[test]
fn the_hut_of_a_test_takes_one_at_a_time_and_frees_only_when_they_leave() {
    let (hut, first, second) = (
        GateId(0),
        InLine::Walker(WalkerId(1)),
        InLine::Walker(WalkerId(2)),
    );
    let mut street = FakeCrowd::default();
    street.join(hut, first);
    street.join(hut, second);
    assert!(!street.admit(hut, second), "the second in the line waits");
    assert!(street.admit(hut, first));
    assert_eq!(street.place_of(hut, second), Some(0));
    assert!(!street.admit(hut, second), "somebody is inside");
    assert_eq!(street.committed(hut), 2, "the one inside counts too");
    street.leave(hut, first);
    assert!(street.admit(hut, second));
}

#[test]
fn no_two_lanes_or_ways_of_one_share_a_number() {
    let mut met = Vec::new();
    for (corridor, lane) in [(0, 0), (0, 1), (1, 0), (11, 7)] {
        for (vertical, direction) in [(false, 1.0), (false, -1.0), (true, 1.0), (true, -1.0)] {
            let run = LaneRun {
                vertical,
                corridor,
                offset: lane,
                direction,
            };
            let key = LaneKey::of(run);
            assert!(!met.contains(&key), "{run:?}");
            met.push(key);
        }
    }
    // ((0 + 1) * 64 + 0 + 1) * 2 + 1, by four, and 2 for the way that grows: the old game's number.
    assert_eq!(met[2], LaneKey(131 * 4 + 2));
}

#[test]
fn a_curb_of_a_test_gives_the_own_file_first_and_no_place_he_is_already_past() {
    let at = Curb {
        runs_up: false,
        road: 1,
        street: 0,
        forward: true,
        first_lane: 0,
    };
    let mut street = FakeTraffic::default();
    let mut take = |who, within| street.take(WalkerId(who), at, 1, within);
    let place = |row, file| Some(CurbPlace { row, file });
    assert_eq!(take(0, 0.0), place(0, 1));
    assert_eq!(take(1, 0.0), place(0, 0));
    assert_eq!(take(2, 10.0), None, "the next row lies behind him");
    assert_eq!(take(2, 40.0), place(1, 1));
    assert_eq!(take(2, 0.0), place(1, 1), "it is his while he waits");
    let his = CurbPlace { row: 1, file: 1 };
    assert!(street.has_somebody_before(at, his) && !street.has_somebody_behind(at, his));
    street.give_back(WalkerId(0));
    assert!(!street.has_somebody_before(at, his) && street.has_somebody_in(at, 1));
}

fn berth(over: f64, slant: f64, keeps: f64) -> Berth {
    Berth { over, slant, keeps }
}

/// The way a berth lays, as (where it begins, how long it is) for each piece.
fn laid(on: &Berth, length: f64, side: f64, already: f64) -> Vec<(Vec2, f64)> {
    let mut way = DrivenWay::new(&VehicleFootprint::of(CROWD_CAR));
    if already > 0.0 {
        way.goes_straight(Vec2::ZERO, Vec2::RIGHT, already);
    }
    let skipped = way.pieces().len();
    on.lay(&mut way, Vec2::new(100.0, 200.0), Vec2::RIGHT, length, side);
    let pieces = way.pieces().iter().skip(skipped);
    pieces.map(|one| (one.place(0.0), one.length())).collect()
}

/// How far over it is after each of the first `count` times it drives 8 px, in two parts of 4, as a way keeps it.
fn every_eight(from: &Berth, count: usize) -> Vec<f64> {
    let mut ahead = *from;
    let mut found = vec![f64::from(ahead.over as f32)];
    for _ in 1..count {
        ahead.drives(4.0);
        ahead.drives(4.0);
        found.push(f64::from(ahead.over as f32));
    }
    found
}

fn near(a: f64, b: f64) -> bool {
    (a - b).abs() < 1e-12
}

#[test]
fn a_car_steers_over_a_little_further_with_every_px_it_goes() {
    let mut car = berth(0.0, 0.0, 10.0);
    car.drives(0.0);
    assert_eq!(car, berth(0.0, 0.0, 10.0), "one that stands never slides");
    car.drives(1.0);
    assert!(near(car.slant, 0.03) && near(car.over, 0.03));
    car.drives(2.0);
    assert!(near(car.slant, 0.09) && near(car.over, 0.21));
    let mut far = berth(0.0, 0.0, 100.0);
    far.drives(20.0);
    assert!(near(far.slant, 0.25), "never more than one in four");
    assert!(near(far.over, 5.0));
}

#[test]
fn it_straightens_from_three_px_off_what_it_keeps() {
    let mut close = berth(0.0, 0.25, 1.5);
    close.drives(10.0);
    assert!(near(close.slant, 0.125) && near(close.over, 1.25));
    let mut off = berth(0.0, 0.25, 3.0);
    off.drives(1.0);
    assert!(near(off.slant, 0.25), "three px off it still slants whole");
}

#[test]
fn near_enough_and_hardly_slanted_it_is_on_what_it_keeps() {
    let mut car = berth(4.96, 0.03, 5.0);
    car.drives(1.0);
    assert_eq!(car, berth(5.0, 0.0, 5.0));
    let mut too_slanted = berth(4.96, 0.031, 5.0);
    too_slanted.drives(0.0);
    assert_eq!(too_slanted, berth(4.96, 0.031, 5.0));
    let mut too_far = berth(0.0, 0.0, 0.05);
    too_far.drives(0.0);
    assert_eq!(
        too_far.over, 0.0,
        "a twentieth of a px off is not near enough"
    );
    let mut back = berth(5.04, -0.02, 5.0);
    back.drives(1.0);
    assert_eq!(back, berth(5.0, 0.0, 5.0), "from either side");
}

#[test]
fn it_is_never_over_on_the_curb_side_of_its_line() {
    let mut car = berth(0.2, -0.25, 0.0);
    car.drives(2.0);
    assert_eq!(car.over, 0.0);
}

#[test]
fn it_says_where_it_will_be_by_driving_there_in_eight_steps() {
    let car = berth(0.1, 0.0, 10.0);
    let mut ahead = car;
    for _ in 0..8 {
        ahead.drives(2.0);
    }
    assert_eq!(car.over_after(16.0), f64::from(ahead.over as f32));
    let mut at_once = car;
    at_once.drives(16.0);
    assert_ne!(car.over_after(16.0), f64::from(at_once.over as f32));
    assert_eq!(car.over_after(0.0), f64::from(0.1_f32), "kept in 32 bits");
    assert_eq!(car.over_after(-8.0), f64::from(0.1_f32));
    let there_soon = berth(0.0, 0.0, 0.1);
    assert_eq!(
        there_soon.over_after(40.0),
        f64::from(0.1_f32),
        "there before the end"
    );
    let keeping = berth(2.0, 0.0, 2.0);
    assert_eq!(keeping.over_after(100.0), 2.0);
}

#[test]
fn a_car_that_keeps_what_it_has_lays_one_line_toward_the_middle() {
    let car = berth(2.0, 0.0, 2.0);
    // It drives on the right: going east the middle of the road is north of its lane.
    assert_eq!(
        laid(&car, 20.0, 1.0, 0.0),
        [(Vec2::new(100.0, 198.0), 20.0)]
    );
    assert_eq!(
        laid(&car, 20.0, -1.0, 0.0),
        [(Vec2::new(100.0, 202.0), 20.0)]
    );
}

#[test]
fn a_car_that_comes_over_lays_a_piece_every_eight_px_on_the_line_nearer_the_curb() {
    let car = berth(0.0, 0.0, 10.0);
    let over = every_eight(&car, 4);
    let at =
        |on: f32, off: f64| Vec2::new(100.0, 200.0) + Vec2::RIGHT * f64::from(on) + Vec2::UP * off;
    assert_eq!(
        laid(&car, 20.0, 1.0, 0.0),
        [
            (at(0.0, over[0]), 8.0),
            (at(8.0, over[1]), 8.0),
            (at(16.0, over[2]), 4.0)
        ]
    );
    assert_eq!(
        laid(&car, 16.0, 1.0, 0.0),
        [
            (at(0.0, over[0]), 8.0),
            (at(8.0, over[1]), 8.0),
            (at(16.0, over[2]), 0.0)
        ],
        "a length of whole pieces ends in one of no length"
    );
    assert_eq!(
        laid(&car, 7.0, 1.0, 16.0),
        [(at(0.0, over[2]), 7.0)],
        "what is in the way already is how far on it begins"
    );
    let coming_back = berth(2.0, 0.0, 0.0);
    let back = every_eight(&coming_back, 2);
    assert_eq!(laid(&coming_back, 7.0, 1.0, 0.0), [(at(0.0, back[1]), 7.0)]);
}

#[test]
fn once_it_is_there_the_rest_of_the_way_is_one_piece() {
    let there_soon = berth(0.0, 0.0, 0.1);
    let pieces = laid(&there_soon, 400.0, 1.0, 0.0);
    let (from, length) = pieces[pieces.len() - 1];
    assert_eq!(from.y(), f64::from(200.0 - 0.1_f32));
    assert_eq!(length, 400.0 - 8.0 * (pieces.len() - 1) as f64);
    assert!(pieces.len() < 16);
    let never_there = berth(0.0, 0.0, 1000.0);
    let pieces = laid(&never_there, 1000.0, 1.0, 0.0);
    assert_eq!(
        pieces.len(),
        16,
        "it looks sixteen places far and no further"
    );
    assert_eq!(pieces[15].1, 880.0);
}

#[test]
fn a_lane_has_room_for_a_car_up_to_a_px_from_the_middle_of_the_road() {
    let lane = StreetLane::new(3, 16.0, 80.0, true, -1.0, false);
    assert!(near(Berth::spare_in(&lane, 23.2), 7.8));
    assert_eq!(Berth::spare_in(&lane, 31.0), 0.0);
    assert_eq!(Berth::spare_in(&lane, 40.0), 0.0, "one too wide has none");
}

/// Across and along are added up, as a car drives them: a corner of the area grown on every side is not on it.
#[test]
fn held_ground_reaches_as_far_as_a_car_drives_to_it_by_road() {
    let held = HeldGround {
        area: Rect::new(100.0, 200.0, 50.0, 80.0),
        drive: 40.0,
    };
    for (x, y) in [
        (120.0, 220.0),
        (60.0, 200.0),
        (190.0, 280.0),
        (150.0, 160.0),
        (100.0, 320.0),
        (80.0, 180.0),
        (170.0, 300.0),
    ] {
        assert!(held.covers(Vec2::new(x, y)), "{x} {y}");
    }
    for (x, y) in [
        (59.0, 200.0),
        (191.0, 280.0),
        (150.0, 159.0),
        (100.0, 321.0),
        (79.0, 180.0),
        (171.0, 300.0),
        (65.0, 165.0),
    ] {
        assert!(!held.covers(Vec2::new(x, y)), "{x} {y}");
    }
}
