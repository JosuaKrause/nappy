use super::*;
use crate::cars::tests::a_crosswalk::{JUNCTION, car, streets, walker};
use crate::cars::tests::bare_streets;
use base::Rect;

/// A list from which a car has gone is gathered anew at once, since the lines of the old one name other cars. A car that
/// comes onto the street is seen with the next gathering, as in the old game.
#[test]
fn a_gap_is_asked_of_the_cars_that_are_there() {
    let streets = streets();
    let lights = TrafficSignals::new(&bare_streets());
    let share = RoadShare::default();
    let mut road = Road::new(&streets.lattice);
    let mut comes = car(&streets, 200.0, 100.0);
    comes.has_its_turn = true;
    comes.has_stood = 1.0;
    let mut leaves = car(&streets, -500.0, 100.0);
    leaves.id = CrowdId::Car(CarId(1));
    leaves.junction_ahead = None;
    let over = walker(&streets, 60.0, 50.0);
    road.rebuild(&[comes.clone(), leaves.clone()]);
    assert!(!road.has_a_gap(&over, &lights, &share));
    road.rebuild(&[leaves.clone()]);
    assert!(road.has_a_gap(&over, &lights, &share));
    road.rebuild(&[leaves, comes.clone()]);
    assert!(road.has_a_gap(&over, &lights, &share), "it has just come");
    road.a_car_is_gone();
    assert!(!road.has_a_gap(&over, &lights, &share));
    // A car told that it has no turn waits for him in the same step.
    comes.has_its_turn = false;
    road.sees(&comes);
    assert!(road.has_a_gap(&over, &lights, &share));
}

#[test]
fn a_car_is_told_of_who_is_on_the_road_before_it() {
    let streets = streets();
    let mut road = Road::new(&streets.lattice);
    road.rebuild(&[car(&streets, 180.0, 100.0)]);
    let over = walker(&streets, 30.0, 30.0);
    road.sets_out(&over);
    assert_eq!(road.walked_over(), [(JUNCTION, true)]);
    assert!(road.road_before(CarId(0)).room < f64::INFINITY);
    assert_eq!(road.road_before(CarId(5)), RoadBefore::EMPTY, "no such car");
    road.leaves(over.who);
    assert_eq!(road.road_before(CarId(0)), RoadBefore::EMPTY);
    road.sets_out(&over);
    road.empty();
    assert!(road.walked_over().is_empty());
}

#[test]
fn the_whole_citys_hold_stays_whatever_patch_is_named_meanwhile() {
    let at = Vec2::new(10.0, 10.0);
    let patch = Some(HeldGround {
        area: Rect::new(0.0, 0.0, 20.0, 20.0),
        drive: 0.0,
    });
    let mut road = Road::new(&streets().lattice);
    road.hold_entries(patch);
    assert!(road.holds_the_entry_at(at) && !road.holds_every_entry());
    road.hold_entries(None);
    assert!(!road.holds_the_entry_at(at) && road.holds_every_entry());
    road.hold_entries(patch);
    assert!(road.holds_every_entry());
    road.let_entries_in();
    assert!(!road.holds_the_entry_at(at) && !road.holds_every_entry());
}
