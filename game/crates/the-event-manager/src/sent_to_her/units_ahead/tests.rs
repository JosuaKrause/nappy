//! When ground is drawn round her, with units that need so many pieces of work each.

use super::*;
use crate::sent_to_her::testing::Street;
use base::Rect;
use ports::FakeUnit;

/// A street with units so many px to the right of her, and draws that reach 300 px ahead.
fn with_units(far: &[f64]) -> Street {
    let mut street = Street::new();
    let her = street.her.place;
    street.draw.draw_ahead = 300.0;
    street.draw.units = far
        .iter()
        .map(|px| FakeUnit {
            ground: Rect::at(her + Vec2::RIGHT * *px, Vec2::new(32.0, 32.0)),
            work: 3,
            done: 0,
            plans: Vec::new(),
            is_drawn: false,
        })
        .collect();
    street
}

fn drawn(street: &Street) -> Vec<bool> {
    street.draw.units.iter().map(|unit| unit.is_drawn).collect()
}

#[test]
fn everything_within_reach_of_the_world_is_drawn_at_once_and_farther_out_one_in_a_step() {
    let mut street = with_units(&[400.0, 800.0, 1000.0, 1100.0]);
    let mut ahead = UnitsAhead::default();
    ahead.step(&mut street.around());
    assert_eq!(drawn(&street), [true, true, false, false]);
    ahead.step(&mut street.around());
    assert_eq!(drawn(&street), [true, true, true, false]);
    ahead.step(&mut street.around());
    assert_eq!(drawn(&street), [true; 4]);
}

#[test]
fn what_is_farther_still_is_worked_out_and_not_drawn() {
    let mut street = with_units(&[1300.0, 1600.0]);
    UnitsAhead::default().step(&mut street.around());
    assert_eq!(drawn(&street), [false; 2]);
    let done: Vec<u32> = street.draw.units.iter().map(|unit| unit.done).collect();
    assert_eq!(done, [3, 0], "the second is out of reach of any work");
}

#[test]
fn a_step_whose_time_is_over_works_nothing_out() {
    let mut street = with_units(&[1300.0]);
    street.clock.a_look_takes = WORK_AHEAD_BUDGET_USEC;
    UnitsAhead::default().step(&mut street.around());
    assert_eq!(street.draw.units[0].done, 0);
}

#[test]
fn a_draw_that_was_not_ready_is_named_in_the_log() {
    let mut street = with_units(&[1000.0]);
    UnitsAhead::default().step(&mut street.around());
    let log = street.log();
    assert!(log[0].starts_with("unit 0 is drawn on a tick with its draw not begun"));
}

#[test]
fn what_has_a_place_already_is_not_owed_to_her_walk() {
    let mut street = Street::new();
    let row = street.row("poster_crew");
    let placed = street.plan("poster_crew", Vec2::new(100.0, 80.0));
    let waiting = street.plan("poster_crew", Vec2::INF);
    assert!(row.is_handed_to_her_walk());
    assert_eq!(for_her_walk(&[placed, waiting], &street.plans), [waiting]);
}

#[test]
fn what_is_not_handed_to_her_walk_is_left_where_it_was_drawn() {
    let mut street = Street::new();
    let waiting = street.plan("dog_walker", Vec2::INF);
    assert!(for_her_walk(&[waiting], &street.plans).is_empty());
}
