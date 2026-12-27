//! What keeps a way from being taken: the day's doors, what stands at its start, and a field that is kept clear.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use base::Cell;

fn way() -> [Vec2; 2] {
    [at(Cell::new(20, 2)), at(Cell::new(40, 2))]
}

/// A row that ends the day and keeps its field to itself.
fn deadly(street: &Street) -> Rc<EventDef> {
    let mut rows = street.rows.all().iter();
    let keeps = |row: &&Rc<EventDef>| {
        EventPlan::new(row, Vec2::ZERO, &[]).keeps_its_field_clear() && !row.is_sent_ahead()
    };
    rows.find(keeps).expect("a row of the catalogue").clone()
}

fn patrol(street: &Street) -> Rc<EventDef> {
    street.row("police_patrol").as_sent_ahead()
}

#[test]
fn a_door_beside_the_way_stops_what_is_sent_and_what_goes_on() {
    let mut street = Street::new();
    let row = patrol(&street);
    let id = street.plan("checkpoint_hut", at(Cell::new(30, 1)));
    street.plans.plan_mut(id).stand_as_a_door();
    let ways = ClearWays::of_the_day(&street.plans);
    // The hut's own field is left out of it, so that the doors alone are asked.
    let nothing = ports::FakePlans::default();
    assert!(!ways.among_all().to_send(&way(), &row, &nothing));
    assert!(!ways.among_all().to_go_on(&way(), &row, &nothing));
    let far = [at(Cell::new(60, 2)), at(Cell::new(79, 2))];
    assert!(ways.among_all().to_send(&far, &row, &nothing));
}

#[test]
fn what_stands_at_its_start_counts_only_before_it_is_sent() {
    let mut street = Street::new();
    let row = patrol(&street);
    street.plan("dog_walker", way()[0]);
    let ways = ClearWays::default();
    assert!(!ways.among_all().to_send(&way(), &row, &street.plans));
    assert!(ways.among_all().to_go_on(&way(), &row, &street.plans));
}

#[test]
fn a_field_kept_clear_stops_it_until_its_event_is_over() {
    let mut street = Street::new();
    let row = patrol(&street);
    let deadly = deadly(&street);
    let plan = EventPlan::new(&deadly, at(Cell::new(30, 2)), &[]);
    let id = street.plans.add(plan);
    let ways = ClearWays::default();
    let sweep = Sweep::round(way()[0], &street.plans);
    assert!(!ways.among_all().to_go_on(&way(), &row, &street.plans));
    assert!(!ways.among(&sweep).to_go_on(&way(), &row, &street.plans));
    street.plans.today_mut(id).spend();
    assert!(ways.among_all().to_go_on(&way(), &row, &street.plans));
}

#[test]
fn a_way_that_leaves_the_sweep_is_judged_among_all() {
    let mut street = Street::new();
    let row = patrol(&street);
    let deadly = deadly(&street);
    let plan = EventPlan::new(&deadly, at(Cell::new(75, 2)), &[]);
    street.plans.add(plan);
    let sweep = Sweep::round(Vec2::new(-3000.0, 80.0), &street.plans);
    let past_it = [at(Cell::new(60, 2)), at(Cell::new(79, 2))];
    let ways = ClearWays::default();
    assert!(!ways.among(&sweep).to_go_on(&past_it, &row, &street.plans));
}

#[test]
fn a_thing_with_one_route_is_never_let_on() {
    let street = Street::new();
    let on = WhatStands {
        world: &street.ground,
        plans: &street.plans,
    };
    let ways = ClearWays::default();
    let may = |rule| {
        ways.among_all()
            .may_take(on, rule, &patrol(&street), &way())
    };
    assert!(!may(GoesOnBy::ItsRouteAlone));
    assert!(may(GoesOnBy::AnyWay) && may(GoesOnBy::TheDaysRule));
}

#[test]
fn what_is_no_door_of_the_day_is_not_kept_off_as_one() {
    let mut street = Street::new();
    let row = patrol(&street);
    street.plan("dog_walker", at(Cell::new(30, 1)));
    let ways = ClearWays::of_the_day(&street.plans);
    assert!(!ways.has_doors());
    let nothing = ports::FakePlans::default();
    assert!(ways.among_all().to_go_on(&way(), &row, &nothing));
}

#[test]
fn a_door_with_no_place_yet_is_none_to_keep_off() {
    let mut street = Street::new();
    let id = street.plan("checkpoint_hut", Vec2::INF);
    street.plans.plan_mut(id).stand_as_a_door();
    assert!(!ClearWays::of_the_day(&street.plans).has_doors());
}

/// Nothing is sent from right beside what stands there: two bodies' room is between them.
#[test]
fn what_stands_near_its_start_keeps_it_from_being_sent() {
    for (away, is_sent) in [(40.0, false), (100.0, true)] {
        let mut street = Street::new();
        let row = patrol(&street);
        street.plan("dog_walker", way()[0] - Vec2::RIGHT * away);
        let ways = ClearWays::default();
        let sends = ways.among_all().to_send(&way(), &row, &street.plans);
        assert_eq!(sends, is_sent, "{away} px off");
    }
}
