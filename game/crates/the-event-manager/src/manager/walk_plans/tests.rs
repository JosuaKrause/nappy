use super::*;
use base::{CitySizes, StreetLattice};
use rows::EventCatalogue;
use std::rc::Rc;

fn stall_at(places: &[Vec2]) -> Vec<EventPlan> {
    let timing = EventCatalogue::shipped_charger_timing();
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let row = EventCatalogue::new(&timing, &lattice).by_id("market_stall");
    let row = row.expect("the catalogue has the stall");
    let plan = |at: &Vec2| EventPlan::new(&row, *at, &[]);
    places.iter().map(plan).collect()
}

/// The order says who comes into the world first, and a number is asked for all day long.
#[test]
fn what_her_walk_adds_stands_behind_the_dawns_and_every_number_stays() {
    let [near, far, added] = [10.0, 500.0, 30.0].map(|x| Vec2::new(x, 0.0));
    let mut list = WalkPlans::of_the_dawn(&stall_at(&[near, far]));
    let id = list.add(stall_at(&[added]).remove(0));
    assert_eq!(list.ids(), [PlanId(0), PlanId(1), id]);
    assert_eq!(list.plan(PlanId(1)).placed_at(), far);
    assert_eq!(list.plan(id).placed_at(), added);
    assert_eq!(list.within(Vec2::ZERO, 30.0), [PlanId(0), id]);
}

#[test]
fn a_plan_that_is_laid_again_is_found_at_its_new_place() {
    let [here, there] = [10.0, 500.0].map(|x| Vec2::new(x, 0.0));
    let mut list = WalkPlans::of_the_dawn(&stall_at(&[here]));
    let sited = stall_at(&[there]).remove(0);
    list.stand_where(PlanId(0), &sited);
    assert_eq!(list.within(there, 1.0), [PlanId(0)]);
    assert!(list.within(here, 1.0).is_empty());
}

/// What the walk made of one plan is not another's.
#[test]
fn a_plan_that_is_spent_leaves_the_others_as_they_are() {
    let mut list = WalkPlans::of_the_dawn(&stall_at(&[Vec2::ZERO, Vec2::ZERO]));
    list.today_mut(PlanId(1)).spend();
    let spent = [0, 1].map(|id| list.today(PlanId(id)).is_spent());
    assert_eq!(spent, [false, true]);
}
