//! Which of several places the arrow points at, over sweeps whose answers are written.

use super::*;
use crate::tasks::Lent;
use crate::tasks::lending::Bench;
use crate::testing::{Stage, town};

/// Two places far apart, and which of them there still are.
struct Two {
    there: Vec<u32>,
    lets_it: bool,
}

fn mast(number: u32) -> Target {
    Target::Mast(PlanId(number))
}

impl PointedAt for Two {
    fn places(&self, _: &mut Lent<'_, '_, '_>) -> Vec<Place> {
        let one = |number: &u32| Place {
            target: mast(*number),
            at: Vec2::new(200.0 * f64::from(*number), 200.0),
            reach: 10.0,
            beat: Vec::new(),
        };
        self.there.iter().map(one).collect()
    }
    fn own(&self) -> Option<Target> {
        Some(mast(1))
    }
    fn is_there(&self, target: Target, _: &Lent<'_, '_, '_>) -> bool {
        self.there.iter().any(|&number| mast(number) == target)
    }
    fn may_point_at(&mut self, _: &Place, _: &mut Lent<'_, '_, '_>) -> bool {
        self.lets_it
    }
    fn index(&self) -> i64 {
        12
    }
}

struct Walk {
    stage: Stage,
    bench: Bench,
    task: Two,
    arrow: Arrow,
}

impl Walk {
    /// The arrow on the first of the two. The nearest of all is always the second, `nearest` tiles off, and the first is
    /// `own` tiles off.
    fn with(nearest: u32, own: u32) -> Self {
        let mut bench = Bench::where_a_way(true);
        for sweep in &mut bench.sweeps[0] {
            sweep.says = Some((1, nearest));
            sweep.size = 1500;
        }
        for sweep in &mut bench.sweeps[1] {
            sweep.says = Some((0, own));
            sweep.size = 1500;
        }
        Self {
            stage: Stage::on(town()),
            bench,
            task: Two {
                there: vec![1, 2],
                lets_it: true,
            },
            arrow: Arrow::at(mast(1)),
        }
    }
    fn steps(&mut self, count: u32, delta: f64) {
        for _ in 0..count {
            let (arrow, task) = (&mut self.arrow, &mut self.task);
            self.bench.lend(&mut self.stage, |lent| {
                arrow.choose_in_time(delta, task, lent);
                arrow.sweep_on(task, lent);
            });
        }
    }
}

#[test]
fn it_stays_on_the_place_it_was_given_until_the_sweeps_are_done_and_then_goes_to_the_nearest() {
    let mut walk = Walk::with(10, 40);
    walk.steps(1, 0.5);
    // One step lays the ground out, two take the sweep of all 1,500 tiles and half of the other's.
    walk.steps(1, 0.01);
    assert_eq!(walk.arrow.at, Some(mast(1)));
    walk.steps(1, 0.01);
    assert_eq!(walk.arrow.at, Some(mast(2)));
    let line = "step 12: the red arrow moves to a closer target on foot";
    assert_eq!(walk.stage.said(), [line]);
}

#[test]
fn a_place_less_than_four_tiles_nearer_does_not_take_it_over() {
    for (own, goes) in [(43, false), (44, true)] {
        let mut walk = Walk::with(40, own);
        // The first choice is free, so it is made with the other place as far away as can be.
        walk.bench.sweeps[0]
            .iter_mut()
            .for_each(|all| all.says = Some((0, 9)));
        walk.steps(12, 0.25);
        assert_eq!(walk.arrow.at, Some(mast(1)));
        walk.bench.sweeps[0]
            .iter_mut()
            .for_each(|all| all.says = Some((1, 40)));
        walk.steps(2, 0.25);
        let expected = if goes { mast(2) } else { mast(1) };
        assert_eq!(walk.arrow.at, Some(expected), "{own}");
    }
}

#[test]
fn a_place_she_can_no_longer_walk_to_is_left_for_one_she_can() {
    let mut walk = Walk::with(40, 40);
    walk.bench.sweeps[0]
        .iter_mut()
        .for_each(|all| all.says = Some((0, 9)));
    walk.steps(12, 0.25);
    walk.bench.sweeps[0]
        .iter_mut()
        .for_each(|all| all.says = Some((1, 400)));
    walk.bench.sweeps[1]
        .iter_mut()
        .for_each(|own| own.says = None);
    walk.steps(2, 0.25);
    assert_eq!(walk.arrow.at, Some(mast(2)));
}

#[test]
fn it_chooses_twice_a_second_and_at_once_when_its_place_is_gone() {
    let mut walk = Walk::with(10, 40);
    walk.steps(1, 0.484375);
    assert!(
        walk.bench.sweeps[0][1].begun_from.is_empty(),
        "not yet time"
    );
    walk.steps(1, 0.015625);
    assert!(!walk.bench.sweeps[0][1].begun_from.is_empty());
    walk.steps(4, 0.01);
    assert_eq!(walk.arrow.at, Some(mast(2)));
    walk.task.there = vec![1];
    walk.steps(1, 0.01);
    assert_eq!(
        walk.arrow.at,
        Some(mast(1)),
        "the task's own, and no other is left"
    );
    walk.task.there.clear();
    walk.steps(1, 0.01);
    assert_eq!(walk.arrow.at, None);
}

#[test]
fn a_sweep_is_begun_anew_only_where_the_places_or_the_ground_changed() {
    let mut walk = Walk::with(10, 40);
    walk.bench.sweeps[0]
        .iter_mut()
        .for_each(|all| all.says = Some((0, 9)));
    let begun = |walk: &Walk| -> usize {
        let both = walk.bench.sweeps[0].iter();
        both.map(|sweep| {
            sweep
                .begun_from
                .iter()
                .filter(|from| !from.is_empty())
                .count()
        })
        .sum()
    };
    walk.steps(8, 0.5);
    assert_eq!(begun(&walk), 1);
    walk.task.there.push(3);
    walk.steps(8, 0.5);
    assert_eq!(begun(&walk), 2);
    walk.stage.city.today.seal_soft_tile(Cell::new(1, 1));
    walk.steps(8, 0.5);
    assert_eq!(begun(&walk), 3);
}

#[test]
fn it_stays_where_the_task_may_not_go() {
    let mut walk = Walk::with(10, 40);
    walk.task.lets_it = false;
    walk.steps(8, 0.5);
    assert_eq!(walk.arrow.at, Some(mast(1)));
    assert!(walk.stage.said().is_empty());
}
