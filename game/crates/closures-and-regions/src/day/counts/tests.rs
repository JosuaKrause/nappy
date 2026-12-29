//! How many streets a day closes and with what, over many cities: the old `tests/test_closure_draw.gd`.

use super::*;
use base::tuning::{ACT_START_DAYS, RUN_LENGTH_DAYS};
use std::collections::BTreeSet;

const SEEDS: i64 = 200;

fn days_of(act: i64) -> std::ops::RangeInclusive<i64> {
    let span = act_days(act);
    i64::from(span.x)..=i64::from(span.y)
}

/// What a day plans before the bag: the quota, and half of it, rounded away from zero, where the wall stands.
fn share_of(day: i64) -> i64 {
    let quota = closures_for_day(day);
    if is_walled(day) {
        (quota + 1) / 2
    } else {
        quota
    }
}

#[test]
fn an_act_plans_its_share_of_the_quota_in_every_city() {
    for seed in 0..SEEDS {
        for (_, act) in ACT_START_DAYS.iter().zip(1..) {
            let planned: i64 = days_of(act).map(|day| count_on(day, seed)).sum();
            let owed: i64 = days_of(act).map(share_of).sum();
            assert_eq!(planned, owed, "seed {seed} act {act}");
        }
    }
}

#[test]
fn a_day_is_at_most_one_off_its_share_and_a_walled_day_closes_fewer_than_the_quota() {
    let mut moved = 0;
    for seed in 0..SEEDS {
        for day in 1..=RUN_LENGTH_DAYS {
            let count = count_on(day, seed);
            assert!((count - share_of(day)).abs() <= 1, "seed {seed} day {day}");
            assert!(share_of(day) < 1 || count >= 1, "seed {seed} day {day}");
            if is_walled(day) {
                assert!(count < closures_for_day(day), "seed {seed} day {day}");
            }
            moved += i64::from(count != share_of(day));
        }
    }
    assert!(moved > 0, "no city moved a street between two days");
}

#[test]
fn the_days_of_an_act_do_not_always_come_in_one_order() {
    for act in [2, 4] {
        let orders: BTreeSet<Vec<i64>> = (0..SEEDS)
            .map(|seed| days_of(act).map(|day| count_on(day, seed)).collect())
            .collect();
        assert!(orders.len() > 1, "act {act}");
    }
}

#[test]
fn an_act_deals_its_causes_from_one_bag_and_a_day_as_many_as_it_closes() {
    let mut orders = BTreeSet::new();
    for (_, act) in ACT_START_DAYS.iter().zip(1..) {
        let first = i64::from(act_days(act).x);
        let mut weights: OrderedMap<ClosureKind, f64> = OrderedMap::new();
        for kind in RoadClosure::kinds_on(first) {
            if !RoadClosure::offered_by_street(kind) {
                weights.insert(kind, weight_of(kind));
            }
        }
        let held = in_proportion(&weights, MARBLES_PER_WEIGHT, &OrderedMap::new());
        for seed in 0..SEEDS {
            let mut dealt = Vec::new();
            for day in days_of(act) {
                let hand = kinds_for(day, seed);
                assert_eq!(
                    hand.len() as i64,
                    count_on(day, seed),
                    "seed {seed} day {day}"
                );
                dealt.extend(hand);
            }
            assert!(dealt.len() <= held.len(), "act {act} empties its bag");
            for kind in &dealt {
                assert!(
                    !RoadClosure::offered_by_street(*kind),
                    "{kind:?} is no marble"
                );
                let of_it = |list: &[ClosureKind]| list.iter().filter(|&k| k == kind).count();
                assert!(
                    of_it(&dealt) <= of_it(&held),
                    "seed {seed} act {act} {kind:?}"
                );
            }
            if act == 1 {
                orders.insert(format!("{dealt:?}"));
            }
        }
    }
    assert!(orders.len() > 1, "every city is dealt the same causes");
}

#[test]
fn a_causes_weight_is_a_whole_number_of_marbles() {
    for row in &CLOSURE_KINDS {
        if row.kind != ClosureKind::Park && !RoadClosure::offered_by_street(row.kind) {
            let marbles = row.weight * MARBLES_PER_WEIGHT;
            assert_eq!(marbles, marbles.round(), "{:?}", row.kind);
        }
    }
}
