//! How many streets a day closes and which causes close them, drawn once an act so that a week cannot come up all one
//! number or all one cause. Replaces `src/routes/closure_draw.gd`.
//!
//! Both are a day's place in a bag filled for its act from the city's seed, so a day asked twice answers the same and
//! nothing is kept between days.

use base::hash::hash_text;
use base::marble_bag::in_proportion;
use base::tuning::{self, act_days, act_for_day, closures_for_day};
use base::{MarbleBag, OrderedMap, floats};
use facts::{CLOSURE_KINDS, ClosureKind, RoadClosure};
use rows::DaySpec;

/// The share of the quota a walled day is planned at: the walls shut much of the city already.
const GATEHOUSE_DAY_CLOSURE_SHARE: f64 = 0.5;

/// Marbles for each whole point of a cause's weight.
const MARBLES_PER_WEIGHT: f64 = 5.0;

/// How many streets `day` closes in the city of `city_seed`.
pub(crate) fn count_on(day: i64, city_seed: i64) -> i64 {
    let act = act_for_day(day);
    let span = act_days(act);
    let planned = planned_for(day);
    let walled = is_walled(day);
    let peers: Vec<i64> = (i64::from(span.x)..=i64::from(span.y))
        .filter(|&other| planned_for(other) == planned && is_walled(other) == walled)
        .collect();
    let ceiling = if walled {
        closures_for_day(day) - 1
    } else {
        planned + 1
    };
    let mut bag = MarbleBag::new(
        &[],
        &count_marbles(planned, peers.len(), ceiling),
        hash_text(&format!(
            "closure-count:{city_seed}:{act}:{planned}:{walled}"
        )),
    );
    let before = peers.iter().position(|&other| other == day).unwrap_or(0);
    bag.skip(before as i64);
    bag.draw()
        .expect("a day is one of its own peers, so the bag holds a marble for it")
}

/// The causes of `day`'s closed streets, one a street: those the day has, in proportion to their weights, but for the
/// ones only a street's own features offer.
pub(crate) fn kinds_for(day: i64, city_seed: i64) -> Vec<ClosureKind> {
    let act = act_for_day(day);
    let first = i64::from(act_days(act).x);
    let mut weights: OrderedMap<ClosureKind, f64> = OrderedMap::new();
    for kind in RoadClosure::kinds_on(first) {
        if !RoadClosure::offered_by_street(kind) {
            weights.insert(kind, weight_of(kind));
        }
    }
    let mut bag = MarbleBag::new(
        &[],
        &in_proportion(&weights, MARBLES_PER_WEIGHT, &OrderedMap::new()),
        hash_text(&format!("closure-kinds:{city_seed}:{act}")),
    );
    let before: i64 = (first..day)
        .map(|earlier| count_on(earlier, city_seed))
        .sum();
    bag.skip(before);
    (0..count_on(day, city_seed))
        .map(|_| {
            bag.draw()
                .expect("an act has a cause, and the bag is filled again when it is empty")
        })
        .collect()
}

/// How often a cause comes up against the others.
pub(crate) fn weight_of(kind: ClosureKind) -> f64 {
    CLOSURE_KINDS
        .iter()
        .find(|row| row.kind == kind)
        .expect("every cause has a row")
        .weight
}

/// The day's quota, halved where the wall stands.
fn planned_for(day: i64) -> i64 {
    let quota = closures_for_day(day);
    if is_walled(day) {
        floats::roundi(quota as f64 * GATEHOUSE_DAY_CLOSURE_SHARE)
    } else {
        quota
    }
}

fn is_walled(day: i64) -> bool {
    DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS).region_wall_stands()
}

/// One marble a day of the act's peers, two of them moved one down and one up where the act is long enough and the day
/// has room for one more, so that the days differ and the act's sum stays.
fn count_marbles(planned: i64, days: usize, ceiling: i64) -> Vec<i64> {
    let mut marbles = vec![planned; days];
    if planned >= 2 && days >= 3 && planned < ceiling {
        marbles[0] = planned - 1;
        marbles[1] = planned + 1;
    }
    marbles
}

#[cfg(test)]
mod tests;
