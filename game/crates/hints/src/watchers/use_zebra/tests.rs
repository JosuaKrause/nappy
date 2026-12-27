use super::*;
use crate::testing::{Ground, JUNCTION, frame};

fn road(ground: &Ground, along: i32) -> Vec2 {
    (ground.walk(0, along) + ground.walk(1, along)) * 0.5
}

fn asks(ground: &mut Ground, watcher: &mut UseZebra, at: Vec2, heading: Vec2) -> bool {
    ground.ask(|ask| watcher.asks(ask, &frame(1, at, heading)))
}

#[test]
fn on_the_road_near_a_crosswalk_it_speaks_once_until_she_is_off_it() {
    let mut ground = Ground::new();
    let at = road(&ground, 7);
    let mut watcher = UseZebra::default();
    let (sidewalk, far) = (ground.walk(0, 7), ground.walk(1, 7));
    assert!(
        !asks(&mut ground, &mut watcher, sidewalk, Vec2::DOWN),
        "on the sidewalk"
    );
    assert!(asks(&mut ground, &mut watcher, at, Vec2::DOWN));
    assert_eq!(watcher.across_the_street(), Cell::DOWN);
    ground.ask(|ask| watcher.shown(ask));
    assert!(!asks(&mut ground, &mut watcher, at, Vec2::DOWN));
    asks(&mut ground, &mut watcher, far, Vec2::DOWN);
    assert!(
        asks(&mut ground, &mut watcher, at, Vec2::DOWN),
        "armed again"
    );
    assert!(watcher.pre_empts());
}

#[test]
fn not_while_she_heads_for_the_stripes_and_obsolete_when_she_does() {
    let mut ground = Ground::new();
    let at = road(&ground, 2);
    let mut watcher = UseZebra::default();
    // The box's stripes lie two tiles to the left.
    assert!(!asks(&mut ground, &mut watcher, at, Vec2::LEFT));
    assert!(ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, at, Vec2::LEFT))));
    assert!(!ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, at, Vec2::DOWN))));
    let sidewalk = ground.walk(1, 2);
    assert!(ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, sidewalk, Vec2::DOWN))));
}

#[test]
fn with_no_crosswalk_within_reach_it_is_silent() {
    let mut ground = Ground::without_crossings();
    let at = road(&ground, 7);
    assert!(!asks(&mut ground, &mut UseZebra::default(), at, Vec2::DOWN));
}

#[test]
fn off_the_lesson_route_before_the_park_the_wrong_way_hint_answers_instead() {
    let mut ground = Ground::new();
    ground.lay_route(false, false);
    let off = ground.at(ground
        .lattice
        .street_rect(JUNCTION + Cell::DOWN, true)
        .position
        + Cell::new(7, 3));
    let mut watcher = UseZebra::default();
    assert!(!asks(&mut ground, &mut watcher, off, Vec2::DOWN));
    let park = ground.lattice.block_rect(JUNCTION + Cell::new(0, -2));
    let inside = ground.at(park.position);
    asks(&mut ground, &mut watcher, inside, Vec2::DOWN);
    assert!(
        asks(&mut ground, &mut watcher, off, Vec2::DOWN),
        "she has stood in the park"
    );
}
