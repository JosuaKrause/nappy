use super::*;
use base::{Cell, CellRect, CitySizes, StreetLattice, Vec2};

#[test]
fn a_gate_that_holds_cars_starts_down_and_one_that_does_not_starts_up() {
    let door = GateState::new(Vec2::new(64.0, 32.0), true);
    let main = GateState::new(Vec2::ZERO, false);
    assert!(!door.is_boom_up() && door.holds_cars());
    assert!(main.is_boom_up() && !main.holds_cars());
    assert_eq!(door.ground_point(), Vec2::new(64.0, 32.0));
}

#[test]
fn the_time_a_car_is_held_adds_up_until_nobody_is_held() {
    let mut gate = GateState::new(Vec2::ZERO, true);
    gate.hold_for(0.5);
    gate.hold_for(0.25);
    assert!((gate.held_for() - 0.75).abs() < 1e-12);
    gate.release_hold();
    assert!(gate.held_for() == 0.0);
    gate.set_boom_up(true);
    assert!(gate.is_boom_up());
}

#[test]
fn a_new_day_has_no_wall_and_no_door() {
    let plan = RegionPlan::new();
    assert!(plan.wall_segments().is_empty() && plan.door_segments().is_empty());
    assert!(plan.walled_alleys().is_empty() && plan.lights_taken_down().is_empty());
    assert!(plan.wall_plans().is_empty() && plan.door_plans().is_empty());
}

#[test]
fn what_is_added_is_kept_in_the_order_it_was_added() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let first = Segment::new(&lattice, Cell::new(1, 1), true);
    let second = Segment::new(&lattice, Cell::new(2, 1), false);
    let mut plan = RegionPlan::new();
    plan.add_wall(first);
    plan.add_wall(second);
    plan.add_door(second);
    plan.add_walled_alley(CellRect::new(3, 4, 2, 5));
    plan.take_down_lights(&[Vec2::new(1.0, 2.0)]);
    plan.take_down_lights(&[Vec2::new(3.0, 4.0)]);
    assert_eq!(plan.wall_segments(), &[first, second]);
    assert_eq!(plan.door_segments(), &[second]);
    assert_eq!(plan.walled_alleys(), &[CellRect::new(3, 4, 2, 5)]);
    assert_eq!(
        plan.lights_taken_down(),
        &[Vec2::new(1.0, 2.0), Vec2::new(3.0, 4.0)]
    );
}
