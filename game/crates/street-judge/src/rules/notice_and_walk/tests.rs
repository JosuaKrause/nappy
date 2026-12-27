//! The escape's two rules.

use super::OneNotice;
use crate::drawn::{a_street, allows, far_off};

#[test]
fn only_what_the_day_placed_counts_as_one_who_waits_for_her() {
    let street = a_street();
    let near = street.plan("alley_robbery", street.tile(far_off(), 10, 0));
    let mut other = street.plan("alley_robbery", street.tile(far_off(), 7, 0));
    let said = |other: &facts::EventPlan| allows(&mut OneNotice, street.city(), &near, &[other]);
    assert!(!said(&other));
    other.stand_as_a_seal();
    assert!(said(&other), "what stands beside the rows is no guard");
}
