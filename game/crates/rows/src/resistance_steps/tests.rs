//! The rules the calendar of the resistance holds, carried over from `tests/test_resistance_steps.gd`.

use super::{
    Step, TargetKind, all, answers_at_several_places, by_index, for_day, narrow_target_on,
    sits_on_a_bare_point, stands_on_held_ground, swing_day, warning_step,
};
use base::tuning;

#[test]
fn the_steps_run_in_calendar_order_and_each_knows_where_it_goes() {
    let steps = all();
    assert!(!steps.is_empty());
    let (mut index, mut day) = (0, 0);
    let mut performs = 0;
    for step in &steps {
        assert_eq!(step.index, index + 1, "indices run consecutively");
        assert!(step.day >= day, "steps unlock in calendar order");
        assert!(!step.placement.is_empty() || sits_on_a_bare_point(step.clone()));
        if step.is_pickup {
            assert!(!step.grants_progress);
            assert_eq!(step.task_event_id, "");
            let perform = by_index(step.index + 1, &[]).expect("a mark unlocks a perform step");
            assert!(!perform.is_pickup && perform.day == step.day);
        } else if !step.needs_goal {
            assert!(!step.task_event_id.is_empty() || sits_on_a_bare_point(step.clone()));
            performs += 1;
        }
        (index, day) = (step.index, step.day);
    }
    assert!(performs > tuning::RESISTANCE_GOAL, "one task can be missed");
    let last = steps.last().expect("a calendar");
    assert!(last.needs_goal, "the finale is the last step");
    assert_eq!(last.day, tuning::RUN_LENGTH_DAYS);
}

/// Every rigged bag is 2 or 3 marbles (inbox #586), and day 11's mast is never laid just ahead of her.
#[test]
fn a_rigged_bag_is_two_or_three_and_the_mast_is_never_laid_just_ahead() {
    let rigging: Vec<Step> = all()
        .into_iter()
        .filter(|step| !step.is_pickup && step.rigs_within > 0)
        .collect();
    assert!(!rigging.is_empty());
    for step in rigging {
        assert!((2..=3).contains(&step.rigs_within), "day {}", step.day);
        if step.target_kind == TargetKind::Mast {
            assert!(!step.lays_its_rigged_row_just_ahead(), "day {}", step.day);
        }
    }
}

/// Day 8's mark is about as long as day 6's, and still says where the thing is and where to take it.
#[test]
fn day_eights_mark_is_short_and_says_where() {
    let six = by_index(1, &[]).expect("step 1").brief;
    let eight = by_index(5, &[]).expect("step 5").brief;
    assert!(
        2 * eight.chars().count() <= 3 * six.chars().count(),
        "{eight}"
    );
    assert!(eight.contains("burnt building") && eight.contains("stroller"));
    assert!(eight.matches('.').count() == 1 && eight.ends_with('.'));
}

#[test]
fn a_day_offers_its_mark_until_it_is_done_or_failed() {
    assert!(
        for_day(1, &[], &[], false, &[]).is_none(),
        "nothing before the resistance"
    );
    let first = for_day(6, &[], &[], false, &[]).expect("day 6 offers the first mark");
    assert!(first.index == 1 && first.is_pickup);
    // The perform half is never offered at dawn, only activated by its mark.
    assert!(for_day(6, &[1], &[], false, &[]).is_none());
    let second = for_day(7, &[1], &[], false, &[]).expect("day 7's mark");
    assert!(second.index == 3 && second.is_pickup);
    assert!(
        for_day(7, &[1], &[3], false, &[]).is_none(),
        "a failed mark is gone"
    );
    let later = for_day(8, &[1], &[3], false, &[]).expect("the run carries on");
    assert_eq!(later.index, 5);
}

#[test]
fn the_finale_needs_the_legwork() {
    let done: Vec<i64> = all()
        .iter()
        .filter(|step| !step.needs_goal)
        .map(|step| step.index)
        .collect();
    let last = tuning::RUN_LENGTH_DAYS;
    assert!(for_day(last, &done, &[], false, &[]).is_none());
    assert!(
        for_day(last, &done, &[], true, &[])
            .expect("the finale")
            .needs_goal
    );
}

#[test]
fn a_director_handed_a_calendar_asks_of_that_one() {
    let mark = Step {
        index: 40,
        day: 3,
        is_pickup: true,
        ..Step::default()
    };
    let calendar = [mark];
    assert_eq!(
        for_day(3, &[], &[], false, &calendar).map(|s| s.index),
        Some(40)
    );
    assert!(by_index(40, &calendar).is_some() && by_index(1, &calendar).is_none());
}

#[test]
fn the_narrow_targets_are_the_door_the_swing_and_the_front_door() {
    let narrow: Vec<TargetKind> = (1..=tuning::RUN_LENGTH_DAYS)
        .filter_map(narrow_target_on)
        .map(|step| step.target_kind)
        .collect();
    assert_eq!(
        narrow,
        [
            TargetKind::Door,
            TargetKind::ParkSwing,
            TargetKind::StationDoor
        ]
    );
    assert_eq!(swing_day(), 12);
    assert_eq!(
        warning_step().map(|step| step.day),
        Some(super::NEIGHBOR_DAY)
    );
}

#[test]
fn several_places_answer_the_look_alikes_and_the_masts_alone() {
    let several: Vec<i64> = all()
        .into_iter()
        .filter(|step| answers_at_several_places(step.clone()))
        .map(|step| step.index)
        .collect();
    assert_eq!(several, [2, 12, 16]);
    for step in all() {
        let door = matches!(step.target_kind, TargetKind::Door | TargetKind::StationDoor);
        assert_eq!(
            stands_on_held_ground(step.clone()),
            door,
            "step {}",
            step.index
        );
    }
}
