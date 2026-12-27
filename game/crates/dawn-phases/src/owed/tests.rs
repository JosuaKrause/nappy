use super::{owe_the_moments, owe_the_one_shots, owe_the_run_lesson};
use crate::hand::{Day, ids};
use crate::{Given, Made};
use base::{EventKind, tuning};
use facts::EventPlan;
use rows::event_def::SpawnMode;
use rows::placement_density;

const ONE_SHOTS: [fn(&Given<'_>, &mut Made); 1] = [owe_the_one_shots];
const MOMENTS: [fn(&Given<'_>, &mut Made); 1] = [owe_the_moments];

/// The first day that owes a one-shot.
fn one_shot_day() -> Day {
    (1..=14)
        .map(Day::new)
        .find(|day| !ids(&day.after(&ONE_SHOTS)).is_empty())
        .expect("a day has a one-shot")
}

#[test]
fn every_one_shot_the_run_has_not_spent_is_owed_with_no_place() {
    let mut day = one_shot_day();
    let made = day.after(&ONE_SHOTS);
    assert!(
        made.events()
            .placements()
            .iter()
            .all(|plan| !plan.is_placed())
    );
    assert!(made.notes()[0].text.contains("owed to her walk"));
    assert_eq!(made.notes()[0].kind, "roll");
    let role = made.events().placements()[0].role();
    assert_ne!(
        role,
        base::BlockerRole::None,
        "her walk is owed it in a role"
    );
    let owed = ids(&made);
    day.spent = vec![owed[0].clone()];
    assert_eq!(ids(&day.after(&ONE_SHOTS)), owed[1..]);
}

#[test]
fn a_day_owes_as_many_moments_as_its_act_has_and_no_row_more_than_its_most() {
    for number in [1, 5, 9, 14] {
        let day = Day::new(number);
        let made = day.after(&MOMENTS);
        let plans = made.events().placements();
        let moments = placement_density::moments_on(number);
        assert_eq!(plans.len() as i64, moments, "day {number}");
        for plan in plans {
            let mode = plan.row().spawn_mode_on(number);
            assert!(
                mode != SpawnMode::Map || plan.row().is_sent_ahead(),
                "{}",
                plan.row_id()
            );
            let same = plans.iter().filter(|other| other.row_id() == plan.row_id());
            assert!(same.count() as i64 <= plan.row().most_in_a_day());
            assert!(!plan.is_placed());
        }
    }
}

#[test]
fn the_day_that_teaches_running_owes_her_a_pursuit_and_only_one() {
    let day = Day::new(tuning::RUN_TAUGHT_DAY);
    let made = day.after(&[owe_the_run_lesson]);
    let plans = made.events().placements();
    assert_eq!(plans.len(), 1);
    assert!(plans[0].row().pursues());
    assert_eq!(
        plans[0].row().spawn_mode_on(tuning::RUN_TAUGHT_DAY),
        SpawnMode::AheadOfPlayer
    );
    let twice = day.after(&[owe_the_run_lesson, owe_the_run_lesson]);
    assert_eq!(
        twice.events().placements().len(),
        1,
        "a pursuit is there already"
    );
    for other in [tuning::RUN_TAUGHT_DAY - 1, tuning::RUN_TAUGHT_DAY + 1] {
        assert!(
            Day::new(other)
                .after(&[owe_the_run_lesson])
                .events()
                .placements()
                .is_empty()
        );
    }
}

#[test]
fn the_same_seed_owes_the_same_moments_and_another_seed_others() {
    let of = |seed| {
        let mut day = Day::new(14);
        day.seed = seed;
        let made = day.after(&MOMENTS);
        let plans = made.events().placements().iter();
        plans.map(EventPlan::row_id).collect::<Vec<_>>()
    };
    assert_eq!(of(1), of(1));
    assert!((2..12).any(|seed| of(seed) != of(1)));
    assert!(
        !Day::new(14)
            .rows
            .of_kind(EventKind::Recurring, 14, 0)
            .is_empty()
    );
}

/// A row comes as often as its weight says against the others that day: over many days the first moment of each is
/// drawn in that share.
#[test]
fn a_moment_is_drawn_by_its_weight() {
    let mut day = Day::new(13);
    let mut first = base::OrderedMap::new();
    let mut weights = base::OrderedMap::new();
    let days = 3000;
    for seed in 0..days {
        day.seed = seed;
        let made = day.after(&MOMENTS);
        let row = made.events().placements()[0].row();
        let id = row.id().to_owned();
        let count = first.get(&id).copied().unwrap_or(0);
        first.insert(id.clone(), count + 1);
        weights.insert(id, row.drawn_as_often());
    }
    let total: f64 = weights.iter().map(|(_, weight)| *weight).sum();
    assert!(weights.len() > 2);
    for (id, weight) in weights.iter() {
        let share = f64::from(first[id]) / days as f64;
        assert!(
            (share - weight / total).abs() < 0.03,
            "{id}: {share} against {}",
            weight / total
        );
    }
}

/// What comes at her from ahead and what is sent ahead of her are both among the moments.
#[test]
fn a_thing_coming_at_her_and_a_thing_sent_ahead_are_among_the_moments() {
    let (mut comes_at_her, mut is_sent_ahead) = (false, false);
    for number in 1..=14 {
        let mut day = Day::new(number);
        for seed in 0..20 {
            day.seed = seed;
            let made = day.after(&MOMENTS);
            for plan in made.events().placements() {
                let mode = plan.row().spawn_mode_on(number);
                comes_at_her |= mode == SpawnMode::TowardPlayer;
                is_sent_ahead |= mode == SpawnMode::Map && plan.row().is_sent_ahead();
            }
        }
    }
    assert!(comes_at_her && is_sent_ahead);
}

/// Only the day that teaches the run adds a pursuit of its own.
#[test]
fn no_other_day_adds_the_run_lesson() {
    for number in (1..=14).filter(|&number| number != tuning::RUN_TAUGHT_DAY) {
        let made = Day::new(number).after(&[owe_the_run_lesson]);
        assert!(made.events().placements().is_empty(), "day {number}");
    }
}
