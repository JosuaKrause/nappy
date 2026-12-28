//! The room among what is placed, a wall by its beat, and a question taken in steps.

use super::Judge;
use crate::drawn::{a_street, a_street_with, far_off};
use crate::rules::{QuietGround, Rule};
use base::{BlockerRole, Vec2};
use facts::{EventPlan, WorldMap};
use ports::{RoomOnTheStreet, RulesAsk};
use rows::event_rules::{EVENT_SPACING_SAME, leaves_no_line_along_a_sidewalk};

#[test]
fn the_nearest_of_its_like_is_the_room_there_is() {
    let street = a_street();
    let near = street.plan("busker", street.tile(far_off(), 1, 1));
    let further = street.plan("busker", street.tile(far_off(), 9, 1));
    let asked = street.plan("busker", street.tile(far_off(), 4, 1));
    let left = street.left(&asked, &RulesAsk::default(), &[&near, &further]);
    assert!(asked.gap_to(&near) < asked.gap_to(&further));
    assert_eq!(left.room, asked.gap_to(&near));
}

#[test]
fn what_ends_the_day_wants_its_whole_field_empty_past_the_spacing() {
    let street = a_street();
    let row = street
        .rows
        .all()
        .iter()
        .find(|row| {
            let mut plan = EventPlan::new(row, Vec2::ZERO, &[]);
            plan.give_role(BlockerRole::Friction);
            !row.moves() && plan.keeps_its_field_clear() && plan.field_reach() > 300.0
        })
        .expect("a wide row that ends the day");
    let at = street.city().tile_to_world(street.tile(far_off(), 1, 1));
    let mut deadly = EventPlan::new(row, at, &[]);
    deadly.give_role(BlockerRole::Friction);
    let off = deadly
        .field_reach()
        .min(EVENT_SPACING_SAME.max(200.0) + 60.0);
    let far = EventPlan::new(&street.row("busker"), at + Vec2::new(off, 0.0), &[]);
    let gap = deadly.gap_to(&far);
    assert!(gap > 200.0 && gap < deadly.field_reach());
    let left = street.left(&deadly, &RulesAsk::default(), &[&far]);
    assert_eq!(left.room, f64::NEG_INFINITY);
}

#[test]
fn a_man_who_stands_is_no_wall_however_wide_his_field() {
    let street = a_street_with(|_| {});
    let row = street
        .rows
        .all()
        .iter()
        .find(|row| !row.moves() && leaves_no_line_along_a_sidewalk(row))
        .expect("a field no line passes");
    let at = street.city().tile_to_world(street.tile(far_off(), 4, 1));
    let plan = EventPlan::new(row, at, &[]);
    let judge = street.judge(&RulesAsk::default());
    let role = judge.role_it_takes(street.city(), &plan, BlockerRole::Friction);
    assert_eq!(role, BlockerRole::Friction);
}

#[test]
fn a_question_taken_in_steps_begins_anew_among_other_plans() {
    let street = a_street();
    let tile = street.tile(far_off(), 4, 1);
    let plan = street.plan("busker", tile);
    let mut seal = plan.clone();
    seal.stand_as_a_seal();
    let mut judge = street.judge(&street.routes());
    let mut ask = |among: &[&EventPlan]| {
        judge.go_on_with_room(street.city(), &plan, BlockerRole::Friction, tile, among)
    };
    for _ in 0..6 {
        assert_eq!(ask(&[]), None, "there are rules left");
    }
    let answer = (0..100).find_map(|_| ask(&[&seal])).expect("an end");
    assert_eq!(answer.room, f64::NEG_INFINITY);
}

#[test]
fn the_plans_round_a_candidate_are_those_it_could_be_too_near() {
    let street = a_street();
    let busker = |along| street.plan("busker", street.tile(far_off(), along, 1));
    let (asked, near, far) = (busker(4), busker(6), busker(40));
    let among = [&far, &near];
    let judge = street.judge(&RulesAsk::default());
    assert_eq!(judge.round(&asked, &among), [1]);
    let unsited = EventPlan::new(&street.row("busker"), Vec2::INF, &[]);
    assert_eq!(judge.round(&unsited, &among), [0, 1]);
}

#[test]
fn the_plans_round_what_ends_the_day_reach_as_far_as_its_field() {
    let street = a_street();
    let row = street
        .rows
        .all()
        .iter()
        .find(|row| {
            let mut plan = EventPlan::new(row, Vec2::ZERO, &[]);
            plan.give_role(BlockerRole::Friction);
            !row.moves() && plan.keeps_its_field_clear() && plan.field_reach() > 300.0
        })
        .expect("a wide row that ends the day");
    let at = street.city().tile_to_world(street.tile(far_off(), 4, 1));
    let mut deadly = EventPlan::new(row, at, &[]);
    deadly.give_role(BlockerRole::Friction);
    let far = EventPlan::new(&street.row("busker"), at + Vec2::new(300.0, 0.0), &[]);
    let judge = street.judge(&RulesAsk::default());
    assert_eq!(judge.round(&deadly, &[&far]), [0]);
    let mut walled = deadly.clone();
    walled.give_role(BlockerRole::Wall);
    assert_eq!(judge.round(&walled, &[&far]), Vec::<usize>::new());
}

/// The ground kept quiet is asked about last and reads no plan: the room is still measured among the plans of this question
/// and not of the one before.
#[test]
fn the_room_is_measured_among_the_plans_asked_whatever_the_last_rule_reads() {
    let street = a_street();
    let near = street.plan("busker", street.tile(far_off(), 1, 1));
    let tile = street.tile(far_off(), 4, 1);
    let asked = street.plan("busker", tile);
    let rules: Vec<Box<dyn Rule>> = vec![Box::new(QuietGround(Vec::new()))];
    let mut judge = Judge::new(None, rules);
    for (among, room) in [
        (vec![], f64::INFINITY),
        (vec![&near], asked.gap_to(&near)),
        (vec![], f64::INFINITY),
    ] {
        let left = judge.room(street.city(), &asked, BlockerRole::Friction, tile, &among);
        assert_eq!(left.room, room);
    }
}
