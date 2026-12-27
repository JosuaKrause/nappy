use super::*;
use crate::testing::{Ground, frame, home_of};
use base::Vec2;

fn asks(ground: &mut Ground, watcher: &mut HeadHome, at: Vec2, asleep: bool) -> bool {
    let mut step = frame(1, at, Vec2::RIGHT);
    step.asleep = asleep;
    ground.ask(|ask| watcher.asks(ask, &step))
}

#[test]
fn it_speaks_when_the_baby_falls_asleep_but_not_on_the_doorstep() {
    let mut ground = Ground::new();
    let street = ground.walk(0, 3);
    let mut watcher = HeadHome::default();
    assert!(
        !asks(&mut ground, &mut watcher, street, false),
        "the first question"
    );
    assert!(!asks(&mut ground, &mut watcher, street, false), "awake");
    assert!(asks(&mut ground, &mut watcher, street, true));
    assert!(
        ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, street, Vec2::RIGHT))),
        "she wakes"
    );
    assert_eq!(
        (watcher.shows_a_run(), watcher.stays_through_a_lost_day()),
        (1, true)
    );
}

#[test]
fn on_her_own_doorstep_the_day_is_won_and_it_says_nothing() {
    let mut ground = Ground::with_a_home();
    let doorstep = ground.at(home_of(&ground.lattice));
    let street = ground.walk(0, 3);
    let mut watcher = HeadHome::default();
    asks(&mut ground, &mut watcher, street, false);
    assert!(!asks(&mut ground, &mut watcher, doorstep, true));
    assert!(asks(&mut ground, &mut watcher, street, true));
}

#[test]
fn a_walk_that_starts_asleep_says_nothing_until_the_next() {
    let mut ground = Ground::new();
    let street = ground.walk(0, 3);
    let mut watcher = HeadHome::default();
    assert!(!asks(&mut ground, &mut watcher, street, true));
    assert!(!asks(&mut ground, &mut watcher, street, true));
    ground.ask(|ask| watcher.begin_walk(ask));
    assert!(!asks(&mut ground, &mut watcher, street, false));
    assert!(asks(&mut ground, &mut watcher, street, true));
}
