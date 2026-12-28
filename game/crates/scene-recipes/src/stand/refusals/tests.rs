use super::*;
use crate::tests::catalogue;

/// Each refusal by a row of the game that has what it speaks of, and one that has none of it.
#[test]
fn a_row_is_asked_only_for_what_it_can_do() {
    let rows = catalogue();
    let row = |id: &str| rows.by_id(id).unwrap_or_else(|| panic!("no row {id}"));
    assert_eq!(hold_refusal(&row("charging_dog")), None);
    assert_eq!(relentless_refusal(&row("charging_dog")), None);
    let posted = rows.heated(&row("roadblock"), base::tuning::RESISTANCE_GOAL);
    assert_eq!(charging_refusal(&posted), None);
    let still = row("leaf_blower");
    assert!(
        hold_refusal(&still)
            .is_some_and(|why| why.starts_with("does not pursue her, so it has no straight"))
    );
    assert!(relentless_refusal(&still).is_some_and(|why| why.ends_with("no chase to keep going")));
    assert!(charging_refusal(&still).is_some_and(|why| why.starts_with("does not wait for her")));
    assert!(hold_refusal(&posted).is_some_and(|why| why.starts_with("leaves a barrier standing")));
}
