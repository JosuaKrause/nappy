//! What is read of a plan, and when it is read again.

use super::{Read, Reads};
use crate::drawn::{a_street, far_off};
use base::{BlockerRole, Rect, Vec2};

#[test]
fn a_plan_is_read_again_once_anything_a_rule_reads_of_it_is_another() {
    let street = a_street();
    let plan = street.plan("busker", street.tile(far_off(), 2, 1));
    let read = Read::new(1, &plan);
    assert!(read.is_of(&plan.clone()));
    let mut walled = plan.clone();
    walled.give_role(BlockerRole::Wall);
    assert!(!read.is_of(&walled), "its role");
    let mut moved = plan.clone();
    moved.came_at(plan.placed_at());
    assert!(
        moved.version() != plan.version(),
        "the case this asks about"
    );
    assert!(!read.is_of(&moved), "what it has lived through");
    let mut reads = Reads::default();
    reads.ask_among(None, &[&plan]);
    let first = reads.among().list;
    reads.ask_among(None, &[&plan.clone()]);
    assert_eq!(reads.among().list, first, "the same plans lent anew");
    reads.ask_among(None, &[&walled]);
    assert!(reads.among().list != first);
}

#[test]
fn what_the_day_placed_is_not_beside_the_rows_for_being_a_mast_or_part_of_the_place() {
    let street = a_street();
    let tile = street.tile(far_off(), 2, 1);
    let beside = |id: &str, mark: fn(&mut facts::EventPlan)| {
        let mut plan = street.plan(id, tile);
        mark(&mut plan);
        Read::new(1, &plan).stands_beside_the_rows()
    };
    assert!(beside("busker", facts::EventPlan::stand_as_a_seal));
    assert!(beside("busker", facts::EventPlan::stand_in_the_wall));
    assert!(!beside("playground", |_| {}), "it is there every day");
    assert!(!beside("loudspeaker", |plan| plan.stand_as_a_mast("m1")));
}

#[test]
fn a_wide_field_is_asked_about_from_further_off_than_the_spacing() {
    let street = a_street();
    let plan = street.plan("leaf_blower", street.tile(far_off(), 2, 1));
    let read = Read::new(1, &plan);
    let off = plan.bounds().end().x() + plan.field_reach() - 8.0;
    let area = Rect::at(Vec2::new(off, plan.placed_at().y()), Vec2::ZERO);
    assert!(read.may_matter_to(area, 16.0));
}

#[test]
fn a_plan_with_no_place_matters_to_nothing_and_a_moved_one_is_asked_where_it_stands_now() {
    let street = a_street();
    let plan = street.plan("busker", street.tile(far_off(), 2, 1));
    let area = plan.bounds();
    let nowhere = facts::EventPlan::new(plan.row(), Vec2::INF, &[]);
    assert!(!Read::new(1, &nowhere).may_matter_to(area, 64.0));
    let mut reads = Reads::default();
    let mut near = |plan: &facts::EventPlan| {
        reads.ask_among(None, &[plan]);
        reads.among().reads[0].may_matter_to(area, 64.0)
    };
    let mut moved = plan.clone();
    assert!(near(&moved));
    moved.came_at(plan.placed_at() + Vec2::new(900.0, 0.0));
    assert!(!near(&moved));
    moved.stand_where(&plan);
    assert!(near(&moved));
}
