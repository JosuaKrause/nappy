use super::*;
use crate::cars::tests::a_crosswalk::{JUNCTION, across, car, its_lane, line, streets, walker};
use base::Cell;

fn look(car: &ports::LaneBodyNow, over: &WalkOver) -> Option<CarOverALine> {
    let streets = streets();
    CarOverALine::look(&CarOnTheStreet::new(car, &streets), over, &streets)
}

#[test]
fn a_car_that_drives_straight_on_comes_over_his_line_where_its_lane_does() {
    let streets = streets();
    let over = walker(&streets, 60.0, 40.0);
    let found = look(&car(&streets, 200.0, 100.0), &over).expect("it comes to him");
    assert!((found.distance - 200.0).abs() < 0.01);
    assert!((ahead_to(&over, found.across) - 60.0).abs() < 0.01);
    let half = streets.car.half_length(true);
    assert!((found.room() - (200.0 - half - ROOM)).abs() < 0.01);
    assert!((found.clears() - (200.0 + half + ROOM)).abs() < 0.01);
    assert!(!found.is_on_it() && !found.swings_away);
    let on = look(&car(&streets, half - 1.0, 100.0), &over).expect("its nose is on it");
    assert!(on.is_on_it());
}

#[test]
fn a_car_is_nothing_to_a_line_it_has_left_and_to_another_road() {
    let streets = streets();
    let over = walker(&streets, 60.0, 40.0);
    let past = streets.car.half_length(true) + ROOM;
    assert!(look(&car(&streets, 1.0 - past, 100.0), &over).is_some());
    assert!(look(&car(&streets, -1.0 - past, 100.0), &over).is_none());
    let elsewhere = WalkOver { road: 2, ..over };
    assert!(look(&car(&streets, 200.0, 100.0), &elsewhere).is_none());
    let mut on_the_crossing_road = car(&streets, 200.0, 100.0);
    on_the_crossing_road.street_runs_up = false;
    assert!(look(&on_the_crossing_road, &over).is_none());
}

/// It turns off its road into the one that crosses it: over the line on that road on the side it turns to, and over none on
/// the other side or at another junction; and on its own road it swings out over its strip.
#[test]
fn a_car_that_turns_comes_over_the_line_on_the_road_it_turns_into() {
    let streets = streets();
    for turning in [-1.0, 1.0] {
        let turn = streets
            .lays()
            .into_an_arm(its_lane(&streets), across(&streets), 4, turning);
        let mut turns = car(&streets, 200.0, 60.0);
        turns.turn = Some(turn.now());
        turns.run_up = turn.entry_along() - turns.place.y();
        let up = streets.lattice.up();
        let beside = |side: f64| {
            let x = up.middle_px(3) + side * (up.road_px() * 0.5 + 16.0);
            WalkOver {
                road: 4,
                road_runs_up: false,
                line: x,
                place: Vec2::new(x, 0.0),
                going: Vec2::DOWN,
                ..walker(&streets, 0.0, 40.0)
            }
        };
        let found = look(&turns, &beside(turning)).expect("it comes out there");
        let least = turns.run_up + 0.5 * turn.length();
        assert!(found.distance > least, "{} of {least}", found.distance);
        assert!((found.across - turn.lands_at().y()).abs() < 0.01);
        let strip = streets.car.half_width(false) + BESIDE + SWINGS_OUT;
        assert_eq!(found.half_strip, strip);
        assert!(look(&turns, &beside(-turning)).is_none());
        let further_on = WalkOver {
            junction: JUNCTION + Cell::new(1, 0),
            ..beside(turning)
        };
        assert!(look(&turns, &further_on).is_none());
        let before = look(&turns, &walker(&streets, 60.0, 40.0)).expect("its own road's");
        let straight = look(&car(&streets, 200.0, 60.0), &walker(&streets, 60.0, 40.0));
        let straight = straight.expect("its own road's");
        assert_eq!(before.half_strip, straight.half_strip + SWINGS_OUT);
        assert_eq!(before.distance, straight.distance);
        // On its arc its tail is over the line it came over, which its body leaves sideways.
        let mut on_its_arc = turns.clone();
        let mut begun = turn;
        begun.travel_on(5.0);
        on_its_arc.place = begun.point_at(5.0);
        on_its_arc.heading = begun.heading_at(5.0);
        on_its_arc.turn = Some(begun.now());
        on_its_arc.run_up = 0.0;
        on_its_arc.is_in_the_arc = true;
        let tail = WalkOver {
            line: on_its_arc.place.y() - 20.0,
            ..walker(&streets, 60.0, 40.0)
        };
        let leaves = look(&on_its_arc, &tail).expect("its tail is on it");
        assert!(leaves.swings_away && leaves.is_on_it());
        let ahead = look(&on_its_arc, &beside(turning)).expect("it comes out there");
        assert!(ahead.distance < found.distance && ahead.half_strip > found.half_strip);
    }
}

/// It takes the line twice and all the ground between its two lanes, and is past it only once it has come back.
#[test]
fn a_car_that_turns_back_takes_both_lanes_of_the_line() {
    let streets = streets();
    let entry = its_lane(&streets);
    let at = line(&streets) - 10.0;
    let turn = streets.lays().about_face(entry, across(&streets), at, None);
    let mut turns = car(&streets, 200.0, 60.0);
    turns.turn = Some(turn.now());
    turns.run_up = turn.entry_along() - turns.place.y();
    let over = walker(&streets, 60.0, 40.0);
    let found = look(&turns, &over).expect("it comes over it");
    let straight = look(&car(&streets, 200.0, 60.0), &over).expect("it comes over it");
    assert_eq!(found.distance, straight.distance);
    let lands = turn.lands_at().x();
    let middle = (across(&streets) + lands) * 0.5;
    assert!((found.across - middle).abs() < 0.01);
    let between = (across(&streets) - lands).abs() * 0.5;
    assert!((found.half_strip - straight.half_strip - between).abs() < 0.01);
    assert!(found.clears() > straight.clears() + turn.length() * 0.5);
    let beyond = WalkOver {
        line: over.line + 200.0,
        ..over
    };
    assert_eq!(look(&turns, &beyond).map(|_| ()), None);
}

/// A half turn comes back over a line it goes round or clips with its tail at its furthest, and over no other: not one
/// half its length past that, and not one behind where it begins.
#[test]
fn a_half_turn_takes_the_line_up_to_where_its_body_reaches() {
    let streets = streets();
    let at = line(&streets) - 10.0;
    let turn = streets
        .lays()
        .about_face(its_lane(&streets), across(&streets), at, None);
    let mut turns = car(&streets, 200.0, 60.0);
    turns.turn = Some(turn.now());
    turns.run_up = turn.entry_along() - turns.place.y();
    let half = streets.car.half_length(true);
    let furthest = turn.point_at(turn.length() * 0.5).y();
    let at_line = |y: f64| {
        let over = WalkOver {
            line: y,
            ..walker(&streets, 60.0, 40.0)
        };
        look(&turns, &over).map_or(0.0, |found| found.until_past)
    };
    let until_past = turns.run_up + turn.length() - (furthest - turns.place.y());
    assert!(at_line(furthest) > 0.0);
    assert!((at_line(furthest + half - 1.0) - (until_past - half + 1.0)).abs() < 0.01);
    assert_eq!(at_line(furthest + half + 1.0), 0.0);
    assert_eq!(at_line(turn.entry_along() - 1.0), 0.0);
}
