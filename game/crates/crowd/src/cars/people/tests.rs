use super::*;
use crate::cars::tests::a_crosswalk::{JUNCTION, across, car, its_lane, line, streets, walker};
use base::Vec2;
use ports::CrowdId;

/// What the road before `car` is with `over` on it.
fn before(car: &LaneBodyNow, over: &WalkOver) -> (RoadBefore, PeopleOnTheRoad) {
    let streets = streets();
    let mut people = PeopleOnTheRoad::default();
    people.sets_out(over);
    let road = people.before(&CarOnTheStreet::new(car, &streets), &streets);
    (road, people)
}

#[test]
fn a_car_stands_for_somebody_who_would_still_be_in_its_lane() {
    let streets = streets();
    let (road, mut people) = before(&car(&streets, 180.0, 100.0), &walker(&streets, 30.0, 30.0));
    let room = 180.0 - streets.car.half_length(true) - ROOM;
    assert!((road.room - room).abs() < 0.01, "{}", road.room);
    assert!(road.waits_before_the_junction, "it can still stop there");
    assert!(people.told_to_stand().is_empty());
    // One that turns back in the street is let into no junction, so nothing would hold it there.
    let mut turns = car(&streets, 180.0, 100.0);
    let at = line(&streets) - 10.0;
    let entry = its_lane(&streets);
    let turn = streets.lays().about_face(entry, across(&streets), at, None);
    turns.turn = Some(turn.now());
    turns.run_up = turn.entry_along() - turns.place.y();
    let (road, _) = before(&turns, &walker(&streets, 30.0, 30.0));
    assert!(road.room < f64::INFINITY && !road.waits_before_the_junction);
}

#[test]
fn a_car_drives_on_for_somebody_past_its_lane_far_from_it_or_standing_beside_it() {
    let streets = streets();
    let fast = car(&streets, 180.0, 150.0);
    for (ahead, goes) in [(-26.0, 30.0), (150.0, 40.0), (30.0, 0.0)] {
        let (road, _) = before(&fast, &walker(&streets, ahead, goes));
        assert_eq!(road, RoadBefore::EMPTY, "{ahead} px off at {goes}");
    }
    let (road, _) = before(&fast, &walker(&streets, 10.0, 0.0));
    assert!(road.room < f64::INFINITY, "he stands in its lane");
}

#[test]
fn one_who_comes_too_late_for_the_car_stands_before_it_for_three_steps() {
    let streets = streets();
    let late = car(&streets, 50.0, 150.0);
    let (road, mut people) = before(&late, &walker(&streets, 30.0, 30.0));
    assert_eq!(road, RoadBefore::EMPTY);
    let who = WalkerId(7);
    assert_eq!(people.told_to_stand(), [who]);
    assert!(people.told_to_stand().is_empty(), "said once");
    for _ in 0..PeopleOnTheRoad::ASKED_EVERY {
        assert!(people.stands_before_a_car(who));
        people.a_step_goes_by();
    }
    assert!(!people.stands_before_a_car(who));
    // Farther than it stops short of anybody he walks on.
    let (_, mut people) = before(&late, &walker(&streets, 60.0, 30.0));
    assert!(people.told_to_stand().is_empty());
}

#[test]
fn a_car_that_stands_behind_another_or_far_off_is_asked_nothing() {
    let streets = streets();
    let over = walker(&streets, 10.0, 0.0);
    let mut behind = car(&streets, 180.0, 0.0);
    behind.cruise = 100.0;
    assert_ne!(before(&behind, &over).0, RoadBefore::EMPTY);
    let before_its_nose = 180.0 + 16.0 + 2.0 * behind.nose;
    behind.gap_ahead = before_its_nose + 1.0;
    assert_ne!(before(&behind, &over).0, RoadBefore::EMPTY);
    behind.gap_ahead = before_its_nose - 1.0;
    assert_eq!(before(&behind, &over).0, RoadBefore::EMPTY);
    behind.leader_speed = 80.0;
    assert_ne!(before(&behind, &over).0, RoadBefore::EMPTY);
    let far = car(&streets, tuning::CAR_JUNCTION_SIGHT + 1.0, 100.0);
    assert_eq!(before(&far, &over).0, RoadBefore::EMPTY);
}

#[test]
fn he_is_where_he_was_seen_last_until_he_leaves_the_road() {
    let streets = streets();
    let over = walker(&streets, 30.0, 30.0);
    let mut people = PeopleOnTheRoad::default();
    people.sets_out(&over);
    assert_eq!(people.where_they_are(), [(JUNCTION, true)]);
    let car = CarOnTheStreet::new(&car(&streets, 180.0, 100.0), &streets);
    assert!(people.before(&car, &streets).room < f64::INFINITY);
    let mut seen = LaneBodyNow::standing(
        CrowdId::Walker(over.who),
        Vec2::new(across(&streets) + 40.0, line(&streets)),
        Vec2::RIGHT,
    );
    seen.velocity = Vec2::RIGHT * 30.0;
    people.sees(over.who, &seen);
    assert_eq!(people.before(&car, &streets), RoadBefore::EMPTY, "past it");
    // Pushed back he gets on no further, and he is before its lane again.
    seen.place = over.place;
    seen.velocity = Vec2::LEFT * 30.0;
    people.sees(over.who, &seen);
    assert_eq!(people.before(&car, &streets), RoadBefore::EMPTY);
    people.leaves(WalkerId(8));
    assert_eq!(people.where_they_are().len(), 1);
    people.leaves(over.who);
    assert!(people.where_they_are().is_empty());
}

/// A tail that comes round toward somebody makes him stand though it already reaches him; a car that goes straight over his
/// line is past him by then.
#[test]
fn a_tail_that_comes_round_makes_him_stand() {
    let streets = streets();
    let over = walker(&streets, 20.0, 30.0);
    for (swings_away, is) in [(true, HeIs::ToStand), (false, HeIs::Nothing)] {
        let tail = CarOverALine {
            distance: 10.0,
            across: across(&streets),
            half_strip: 33.0,
            half_long: 44.0,
            until_past: 0.0,
            swings_away,
        };
        assert_eq!(what_he_is_to(&car(&streets, 10.0, 60.0), &tail, &over), is);
    }
}
