use super::*;
use crate::testing::{Ground, JUNCTION, frame};
use base::Cell;

/// The lesson walk with its bend, and a body on each sidewalk past the far corner.
fn barred(bodies: [bool; 2]) -> (Ground, TurnHere) {
    let mut ground = Ground::new();
    ground.lay_route(true, false);
    let ahead = bend_of(&ground.around()).expect("a bend").ahead.clone();
    let row = ground.row(|row| !row.detains_again());
    for (side, stands) in ahead.iter().zip(bodies) {
        if stands {
            let rect = ground.now().tile_rect_to_world(*side);
            ground.stand(&row, rect.center(), 80.0);
        }
    }
    let mut watcher = TurnHere::default();
    ground.ask(|ask| watcher.begin_walk(ask));
    (ground, watcher)
}

fn corner(ground: &Ground, side: i32) -> Vec2 {
    ground.at(ground
        .lattice
        .corner_rect(JUNCTION, Cell::new(0, side))
        .position)
}

fn asks_at(ground: &mut Ground, watcher: &mut TurnHere, at: Vec2, heading: Vec2) -> bool {
    // A picture tall enough for both sidewalks of the street from either corner.
    ground.view.picture = base::Rect::at(at - Vec2::new(600.0, 600.0), Vec2::new(1200.0, 1200.0));
    ground.ask(|ask| watcher.asks(ask, &frame(1, at, heading)))
}

#[test]
fn it_asks_on_either_far_corner_and_not_before_the_crossing_street() {
    for side in 0..2 {
        let (mut ground, mut watcher) = barred([true, true]);
        let near = ground.at(ground
            .lattice
            .corner_rect(JUNCTION, Cell::new(1, side))
            .position);
        assert!(!asks_at(&mut ground, &mut watcher, near, Vec2::LEFT));
        let far = corner(&ground, side);
        assert!(asks_at(&mut ground, &mut watcher, far, Vec2::LEFT));
        assert_eq!(ground.ask(|ask| watcher.way(ask)), Way::walk(Cell::UP));
        assert!(watcher.subject().is_some());
    }
}

#[test]
fn both_sidewalks_must_be_barred_and_seen() {
    for open in [[true, false], [false, true]] {
        let (mut ground, mut watcher) = barred(open);
        let at = corner(&ground, 0);
        assert!(
            !asks_at(&mut ground, &mut watcher, at, Vec2::LEFT),
            "{open:?}"
        );
    }
    let (mut ground, mut watcher) = barred([true, true]);
    let at = corner(&ground, 0);
    ground.look_from(at + Vec2::new(4000.0, 0.0));
    let answer = ground.ask(|ask| watcher.asks(ask, &frame(1, at, Vec2::LEFT)));
    assert!(!answer, "out of the picture");
    let ahead = bend_of(&ground.around()).expect("a bend").ahead.clone();
    for seen in ahead {
        ground.view.picture = ground.now().tile_rect_to_world(seen);
        let answer = ground.ask(|ask| watcher.asks(ask, &frame(1, at, Vec2::LEFT)));
        assert!(!answer, "one barrier out of the picture");
    }
}

#[test]
fn it_is_silent_once_she_turns_asks_once_and_not_on_the_way_home() {
    let (mut ground, mut watcher) = barred([true, true]);
    let at = corner(&ground, 0);
    assert!(
        !asks_at(&mut ground, &mut watcher, at, Vec2::UP),
        "she already turns"
    );
    assert!(asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
    ground.ask(|ask| watcher.shown(ask));
    assert!(
        !asks_at(&mut ground, &mut watcher, at, Vec2::LEFT),
        "once a walk"
    );
    assert!(!ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, at, Vec2::LEFT))));
    assert!(ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, at, Vec2::UP))));
    let past = ground.at(ground
        .lattice
        .street_rect(JUNCTION + Cell::UP, false)
        .position);
    assert!(!ground.ask(|ask| watcher.is_over(ask, &frame(2, past, Vec2::UP))));
    let ahead = ground.walk(0, 0) - Vec2::new(600.0, 0.0);
    assert!(ground.ask(|ask| watcher.is_over(ask, &frame(2, ahead, Vec2::LEFT))));

    let (mut ground, mut watcher) = barred([true, true]);
    let at = corner(&ground, 0);
    asks_at(&mut ground, &mut watcher, past, Vec2::UP);
    assert!(
        !asks_at(&mut ground, &mut watcher, at, Vec2::LEFT),
        "she has taken the turn"
    );
}

/// The lesson walk with a body of its own picture on each sidewalk past the far corner, each as wide as `size`.
fn barred_by(size: [f64; 2]) -> (Ground, TurnHere, [rows::event_def::Look; 2]) {
    let mut ground = Ground::new();
    ground.lay_route(true, false);
    let ahead = bend_of(&ground.around()).expect("a bend").ahead.clone();
    let upper = ground.row(|row| !row.detains_again());
    let lower = ground.row(|row| !row.detains_again() && row.picture() != upper.picture());
    let looks = [upper.picture(), lower.picture()];
    for ((side, row), size) in ahead.iter().zip([upper, lower]).zip(size) {
        let rect = ground.now().tile_rect_to_world(*side);
        ground.stand(&row, rect.center(), size);
    }
    let mut watcher = TurnHere::default();
    ground.ask(|ask| watcher.begin_walk(ask));
    (ground, watcher, looks)
}

#[test]
fn its_picture_is_the_barrier_on_the_sidewalk_before_her() {
    for side in 0..2 {
        let (mut ground, mut watcher, looks) = barred_by([80.0, 80.0]);
        let at = corner(&ground, side);
        assert!(asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
        assert_eq!(
            watcher.subject(),
            Some(Subject::Badge(
                looks[usize::try_from(side).expect("0 or 1")]
            )),
            "from corner {side}"
        );
    }
}

#[test]
fn a_body_that_leaves_her_room_is_no_barrier() {
    for sizes in [[80.0, 8.0], [8.0, 80.0]] {
        let (mut ground, mut watcher, _) = barred_by(sizes);
        let at = corner(&ground, 0);
        assert!(
            !asks_at(&mut ground, &mut watcher, at, Vec2::LEFT),
            "{sizes:?}"
        );
    }
}

#[test]
fn it_comes_back_from_under_the_mark_only_while_it_would_still_be_said() {
    let (mut ground, mut watcher, _) = barred_by([80.0, 80.0]);
    let at = corner(&ground, 0);
    assert!(asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
    ground.ask(|ask| watcher.shown(ask));
    let back = |ground: &mut Ground, watcher: &mut TurnHere, heading| {
        ground.ask(|ask| watcher.comes_back(ask, &frame(2, at, heading)))
    };
    assert!(back(&mut ground, &mut watcher, Vec2::LEFT));
    assert!(!back(&mut ground, &mut watcher, Vec2::UP), "she has turned");
    ground.events.ids.clear();
    assert!(
        !back(&mut ground, &mut watcher, Vec2::LEFT),
        "the way is open"
    );
}

#[test]
fn a_walk_with_no_bend_says_nothing() {
    let (mut ground, mut watcher) = barred([true, true]);
    ground.lay_route(false, false);
    let at = corner(&ground, 0);
    assert!(!asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
}

#[test]
fn a_new_walk_and_a_show_given_back_let_it_speak_again() {
    let (mut ground, mut watcher) = barred([true, true]);
    let at = corner(&ground, 0);
    assert!(asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
    ground.ask(|ask| watcher.shown(ask));
    ground.ask(|ask| watcher.show_given_back(ask));
    assert!(asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
    ground.ask(|ask| watcher.shown(ask));
    ground.ask(|ask| watcher.begin_walk(ask));
    assert!(asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
}
