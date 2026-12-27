use super::*;
use crate::testing::{Ground, frame};

/// A street closed across both sidewalks seven tiles along, and her pressed against it from the far side.
fn closed() -> (Ground, TurnBack, Vec2) {
    let mut ground = Ground::new();
    let across: Vec<Cell> = [(0, 0), (0, 1), (1, 0), (1, 1)]
        .iter()
        .map(|&(side, lane)| ground.tile(side, 7, lane))
        .collect();
    ground.close(&across);
    let tile = ground.tile(0, 8, 0);
    let at = ground.at(tile) - Vec2::new(4.0, 0.0);
    let mut watcher = TurnBack::default();
    ground.ask(|ask| watcher.begin_walk(ask));
    (ground, watcher, at)
}

fn press(ground: &mut Ground, watcher: &mut TurnBack, at: Vec2, heading: Vec2) -> bool {
    ground.ask(|ask| watcher.asks(ask, &frame(1, at, heading)))
}

#[test]
fn a_press_of_a_moment_brings_the_arrow_back_the_way_she_came() {
    let (mut ground, mut watcher, at) = closed();
    let steps = (PRESS_SECONDS / 0.1).ceil() as usize;
    for _ in 1..steps {
        assert!(
            !press(&mut ground, &mut watcher, at, Vec2::LEFT),
            "too early"
        );
    }
    assert!(press(&mut ground, &mut watcher, at, Vec2::LEFT));
    ground.ask(|ask| watcher.shown(ask));
    assert_eq!(ground.ask(|ask| watcher.way(ask)), Way::back(Cell::RIGHT));
    assert!(
        !press(&mut ground, &mut watcher, at, Vec2::LEFT),
        "once a press"
    );
    assert!(!ground.ask(|ask| watcher.is_over(ask, &frame(2, at, Vec2::LEFT))));
    assert!(
        !ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, at, Vec2::LEFT))),
        "held"
    );
}

#[test]
fn walking_away_makes_it_obsolete_and_arms_the_next_press() {
    let (mut ground, mut watcher, at) = closed();
    for _ in 0..30 {
        press(&mut ground, &mut watcher, at, Vec2::LEFT);
    }
    let away = at + Vec2::new(60.0, 0.0);
    assert!(!press(&mut ground, &mut watcher, away, Vec2::RIGHT));
    assert!(ground.ask(|ask| watcher.is_obsolete(ask, &frame(3, away, Vec2::RIGHT))));
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::LEFT)));
    assert!(watcher.pre_empts());
}

#[test]
fn walking_along_the_barrier_or_standing_still_presses_nothing() {
    let (mut ground, mut watcher, _) = closed();
    let at = ground.at(ground.tile(0, 8, 0));
    assert!(!(0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::ZERO)));
    assert!(!(0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::DOWN)));
}
