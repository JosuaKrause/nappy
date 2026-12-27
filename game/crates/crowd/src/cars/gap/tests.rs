use super::*;
use crate::cars::tests::a_crosswalk::{car, streets, walker};
use crate::cars::tests::bare_streets;
use ports::LaneBodyNow;

fn is_there(cars: &[LaneBodyNow], over: &WalkOver) -> bool {
    let streets = streets();
    let cars: Vec<_> = cars
        .iter()
        .map(|car| CarOnTheStreet::new(car, &streets))
        .collect();
    let lights = TrafficSignals::new(&bare_streets());
    let mut gap = GapInTheTraffic::default();
    gap.is_there(over, &cars, &streets, &lights, &RoadShare::default())
}

#[test]
fn a_car_that_can_still_stand_calmly_waits_for_him() {
    let streets = streets();
    let over = walker(&streets, 60.0, 50.0);
    assert!(is_there(&[], &over));
    let mut comes = car(&streets, 200.0, 100.0);
    assert!(is_there(&[comes.clone()], &over));
    // It has the turn, since it stood longer than he has.
    comes.has_its_turn = true;
    comes.has_stood = 1.0;
    assert!(!is_there(&[comes.clone()], &over));
    let patient = WalkOver {
        has_waited: 1.0,
        ..over
    };
    assert!(is_there(&[comes.clone()], &patient));
    assert!(
        is_there(&[comes.clone()], &WalkOver { pace: 60.0, ..over }),
        "it comes after one who is quicker over its lane"
    );
    comes.has_its_turn = false;
    comes.junction_ahead = Some((over.junction, 10.0));
    assert!(!is_there(&[comes], &over), "too near to stand");
    assert!(!is_there(&[], &WalkOver { pace: 0.0, ..over }));
}

#[test]
fn a_car_that_is_past_before_he_comes_to_its_lane_is_let_by() {
    let streets = streets();
    let far = walker(&streets, 200.0, 40.0);
    let mut passes = car(&streets, 30.0, 150.0);
    assert!(is_there(&[passes.clone()], &far));
    assert!(!is_there(&[passes.clone()], &walker(&streets, 50.0, 40.0)));
    // Nothing on its way may keep it there.
    passes.junction_hold = 80.0;
    assert!(!is_there(&[passes.clone()], &far));
    passes.junction_hold = f64::INFINITY;
    passes.gate_hold = 80.0;
    assert!(!is_there(&[passes.clone()], &far));
    passes.gate_hold = f64::INFINITY;
    passes.gap_ahead = 100.0;
    assert!(!is_there(&[passes], &far), "it stands behind the next one");
}

#[test]
fn a_car_in_a_queue_that_has_no_room_beyond_him_cannot_come() {
    let streets = streets();
    let over = walker(&streets, 60.0, 50.0);
    let mut creeps = car(&streets, 90.0, 10.0);
    creeps.cruise = 150.0;
    creeps.has_its_turn = true;
    creeps.has_stood = 1.0;
    creeps.gap_ahead = 120.0;
    assert!(is_there(&[creeps.clone()], &over));
    creeps.leader_speed = CRAWLS_AT;
    assert!(!is_there(&[creeps.clone()], &over), "the queue moves on");
    creeps.leader_speed = 0.0;
    creeps.gap_ahead = 400.0;
    assert!(!is_there(&[creeps], &over), "it has room beyond him");
}

#[test]
fn the_cars_near_a_junction_are_gathered_every_third_step() {
    let streets = streets();
    let lights = TrafficSignals::new(&bare_streets());
    let mut comes = car(&streets, 200.0, 100.0);
    comes.has_its_turn = true;
    comes.has_stood = 1.0;
    let comes = [CarOnTheStreet::new(&comes, &streets)];
    let over = walker(&streets, 60.0, 50.0);
    let road = RoadShare::default();
    let mut gap = GapInTheTraffic::default();
    assert!(gap.is_there(&over, &[], &streets, &lights, &road));
    for _ in 0..2 {
        gap.a_step_goes_by();
        assert!(gap.is_there(&over, &comes, &streets, &lights, &road));
    }
    gap.a_step_goes_by();
    assert!(!gap.is_there(&over, &comes, &streets, &lights, &road));
    gap.empty();
    assert!(gap.is_there(&over, &[], &streets, &lights, &road));
}
