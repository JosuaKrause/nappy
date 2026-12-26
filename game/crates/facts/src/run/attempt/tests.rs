//! What an attempt spends and may get back (`src/run/attempt_spend_state.gd`, `resistance_run_state.gd`), the cases
//! of `tests/test_run_state.gd` and `tests/test_day_loop.gd` that are about one part.

use super::*;

#[test]
fn a_step_counts_once_and_only_a_task_counts_toward_the_goal() {
    let mut resistance = ResistanceRunState::new();
    assert!(resistance.complete(0, false));
    assert_eq!(
        resistance.progress(),
        0,
        "picking up a note is not the errand"
    );
    assert!(resistance.complete(1, true));
    assert!(!resistance.complete(1, true));
    assert_eq!(resistance.progress(), 1);
    assert_eq!(resistance.completed_steps(), [0, 1]);
    assert!(resistance.fail(2));
    assert!(!resistance.fail(2));
    assert_eq!(resistance.failed_steps(), [2]);
}

#[test]
fn a_lost_day_gives_every_field_of_the_resistance_back() {
    let mut resistance = ResistanceRunState::new();
    resistance.complete(0, true);
    resistance.photograph();
    assert!(!resistance.differs_from_dawn());
    resistance.complete(1, true);
    resistance.fail(2);
    resistance.record_the_sabotage();
    resistance.pick_up_package();
    assert!(resistance.differs_from_dawn());
    resistance.give_back();
    assert_eq!(resistance.completed_steps(), [0]);
    assert!(resistance.failed_steps().is_empty());
    assert_eq!(resistance.progress(), 1);
    assert!(!resistance.sabotage_went_through() && !resistance.is_carrying_package());
    assert!(!resistance.differs_from_dawn());
}

#[test]
fn a_fresh_run_has_nothing_to_give_back() {
    let mut resistance = ResistanceRunState::new();
    resistance.complete(1, true);
    resistance.pick_up_package();
    resistance.reset();
    assert!(!resistance.differs_from_dawn());
    assert_eq!(resistance.progress(), 0);
}

#[test]
fn a_scar_within_a_pixel_of_one_of_its_kind_is_the_same_scar() {
    let mut spend = AttemptSpendState::new();
    let at = Vec2 { x: 10.0, y: 20.0 };
    spend.record_scar("fire", at, 3);
    spend.record_scar("fire", Vec2 { x: 10.5, y: 20.0 }, 4);
    spend.record_scar("fire", Vec2 { x: 12.0, y: 20.0 }, 5);
    spend.record_scar("barricade", at, 5);
    assert_eq!(spend.scars().len(), 3);
    assert_eq!(spend.scar_position("fire"), Some(at), "the first one");
    assert_eq!(spend.scar_positions("fire").len(), 2);
    assert!(!spend.has_scar("crash"));
    assert_eq!(spend.scar_position("crash"), None);
}

#[test]
fn a_one_shot_is_used_once() {
    let mut spend = AttemptSpendState::new();
    spend.consume_one_shot("street_fire");
    spend.consume_one_shot("street_fire");
    assert_eq!(spend.consumed_one_shots(), ["street_fire".to_owned()]);
}
