//! What an attempt spends and may get back (`src/run/attempt_spend_state.gd`, `resistance_run_state.gd`), the cases
//! of `tests/test_run_state.gd` and `tests/test_day_loop.gd` that are about one part.

use super::*;
use crate::record::record;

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

#[test]
fn a_scar_a_whole_pixel_away_is_another_and_one_recorded_nowhere_has_no_place() {
    let mut spend = AttemptSpendState::new();
    spend.record_scar("fire", Vec2 { x: 10.0, y: 20.0 }, 3);
    spend.record_scar("fire", Vec2 { x: 11.0, y: 20.0 }, 3);
    assert_eq!(spend.scars().len(), 2, "within a pixel is less than one");
    spend.record_scar("nowhere", Vec2::INF, 3);
    assert_eq!(spend.scar_position("nowhere"), None);
    assert!(!spend.has_scar("nowhere"));
}

#[test]
fn the_places_of_a_scar_come_in_the_order_they_were_recorded() {
    let mut spend = AttemptSpendState::new();
    let places = [
        Vec2 { x: 90.0, y: 0.0 },
        Vec2 { x: 10.0, y: 0.0 },
        Vec2 { x: 50.0, y: 0.0 },
    ];
    for place in places {
        spend.record_scar("fire", place, 1);
    }
    assert_eq!(spend.scar_positions("fire"), places);
}

fn through_a_file(data: &Json) -> Json {
    Json::parse(&data.write("", true)).expect("what was written is JSON")
}

#[test]
fn a_lost_day_gives_the_one_shots_and_the_scars_of_the_dawn_back() {
    let mut spend = AttemptSpendState::new();
    spend.consume_one_shot("before");
    spend.record_scar("fire", Vec2 { x: 1.0, y: 1.0 }, 2);
    spend.photograph();
    spend.consume_one_shot("after");
    spend.record_scar("crash", Vec2 { x: 2.0, y: 2.0 }, 3);
    let mut loaded = AttemptSpendState::new();
    loaded.restore(&through_a_file(&spend.to_data()));
    for spend in [&mut spend, &mut loaded] {
        spend.give_back();
        assert_eq!(spend.consumed_one_shots(), ["before".to_owned()]);
        assert!(spend.has_scar("fire") && !spend.has_scar("crash"));
    }
}

#[test]
fn a_reset_leaves_no_dawn_to_give_back() {
    let mut spend = AttemptSpendState::new();
    spend.consume_one_shot("spent");
    spend.record_scar("fire", Vec2 { x: 1.0, y: 1.0 }, 2);
    spend.photograph();
    spend.reset();
    assert_eq!(spend, AttemptSpendState::new());
    spend.give_back();
    assert!(spend.consumed_one_shots().is_empty() && spend.scars().is_empty());
}

#[test]
fn a_scar_a_save_holds_only_in_part_is_left_out() {
    let data = Json::parse(
        r#"{"scars":[{"id":"fire","x":1,"y":2},{"id":"crash","x":1,"y":2,"since_day":4}]}"#,
    )
    .expect("the text is JSON");
    let mut spend = AttemptSpendState::new();
    spend.restore(&data);
    assert_eq!(spend.scars().len(), 1);
    assert_eq!(spend.scars()[0].since_day, 4);
}

/// A file has no whole numbers, so the blocks of the dawn are cast to them as they are read.
#[test]
fn the_blocks_of_the_dawn_are_read_as_whole_numbers() {
    let data = Json::parse(
        r#"{"_dawn_city_state":{"arcs":[{"x":1.0,"y":2.0,"v":3.5},{"x":4.0,"y":5.0}]}}"#,
    )
    .expect("the text is JSON");
    let mut spend = AttemptSpendState::new();
    spend.restore(&data);
    let written = spend.to_data();
    assert_eq!(
        written
            .get("_dawn_city_state")
            .map(|dawn| dawn.write("", false)),
        Some(r#"{"arcs":[{"x":1,"y":2,"v":3},{"x":4,"y":5,"v":0}]}"#.to_owned())
    );
}

/// Each thing the resistance holds, changed alone since the dawn, is something to give back, and is given back,
/// after a save as before it.
#[test]
fn each_thing_the_resistance_holds_is_kept_at_the_dawn_and_given_back_on_its_own() {
    type Change = fn(&mut ResistanceRunState);
    let changes: [(&str, Change); 5] = [
        ("a step completed", |resistance| {
            resistance.complete(7, false);
        }),
        ("a step failed", |resistance| {
            resistance.fail(7);
        }),
        ("progress", |resistance| resistance.set_progress(9)),
        ("the sabotage", ResistanceRunState::record_the_sabotage),
        ("the package", ResistanceRunState::pick_up_package),
    ];
    for (what, change) in changes {
        let mut resistance = ResistanceRunState::new();
        resistance.complete(0, true);
        resistance.photograph();
        let dawn = resistance.clone();
        change(&mut resistance);
        assert!(resistance.differs_from_dawn(), "{what}");
        let mut loaded = ResistanceRunState::new();
        loaded.restore(&through_a_file(&resistance.to_data()));
        assert_eq!(loaded, resistance, "{what}: through a save");
        loaded.give_back();
        assert_eq!(loaded, dawn, "{what}: given back");
    }
}

#[test]
fn a_reset_forgets_the_dawn_too_and_the_package_is_put_down() {
    let mut resistance = ResistanceRunState::new();
    resistance.complete(1, true);
    resistance.photograph();
    resistance.reset();
    resistance.give_back();
    assert_eq!(resistance, ResistanceRunState::new(), "nothing comes back");
    resistance.pick_up_package();
    resistance.put_down_package();
    assert!(!resistance.is_carrying_package());
}

#[test]
fn a_save_that_holds_none_of_the_resistance_reads_as_a_new_run() {
    let mut resistance = ResistanceRunState::new();
    resistance.complete(1, true);
    resistance.record_the_sabotage();
    resistance.pick_up_package();
    resistance.photograph();
    resistance.restore(&record([]));
    assert_eq!(resistance, ResistanceRunState::new());
}
