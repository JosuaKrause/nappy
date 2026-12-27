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

#[test]
fn a_new_walk_arms_it_again_and_forgets_that_she_stood_in_the_park() {
    let mut ground = Ground::new();
    let at = road(&ground, 7);
    let mut watcher = UseZebra::default();
    assert!(asks(&mut ground, &mut watcher, at, Vec2::DOWN));
    ground.ask(|ask| watcher.shown(ask));
    ground.ask(|ask| watcher.begin_walk(ask));
    assert!(asks(&mut ground, &mut watcher, at, Vec2::DOWN));
    ground.lay_route(false, false);
    let off = ground.at(ground
        .lattice
        .street_rect(JUNCTION + Cell::DOWN, true)
        .position
        + Cell::new(7, 3));
    let inside = ground.at(ground
        .lattice
        .block_rect(JUNCTION + Cell::new(0, -2))
        .position);
    asks(&mut ground, &mut watcher, inside, Vec2::DOWN);
    ground.ask(|ask| watcher.begin_walk(ask));
    assert!(!asks(&mut ground, &mut watcher, off, Vec2::DOWN));
}

#[test]
fn not_while_she_crosses_as_a_thought_sent_her() {
    let mut ground = Ground::new();
    let row = ground.row(|row| {
        row.thought().raises() && row.thought().may_be_crossed_for() && !row.detains_again()
    });
    let from = ground.walk(0, 2);
    ground.look_from(from);
    let id = ground.stand(&row, ground.walk(0, 6), 0.0);
    ground.noisy(id, 20.0, 70.0);
    let thing = ground.ask(|ask| {
        ask.things
            .look(ask.around, ask.crossings, &frame(7, from, Vec2::RIGHT));
        ask.things.nearest(ask.around)
    });
    let thing = thing.expect("to cross for");
    ground.things.give_leave(thing, from);
    let at = road(&ground, 4);
    assert!(!asks(&mut ground, &mut UseZebra::default(), at, Vec2::DOWN));
}

#[test]
fn on_a_street_down_the_screen_the_way_across_is_to_the_side() {
    let mut ground = Ground::new();
    let down = ground.lattice.street_rect(JUNCTION, false);
    let at = ground.at(down.position + Cell::new(down.size.x / 2, 8));
    let mut watcher = UseZebra::default();
    asks(&mut ground, &mut watcher, at, Vec2::RIGHT);
    assert_eq!(watcher.across_the_street(), Cell::RIGHT);
}

#[test]
fn stripes_five_tiles_ahead_are_too_far_to_be_headed_for() {
    let mut ground = Ground::new();
    for (tiles, speaks) in [(3, false), (4, true)] {
        let at = road(&ground, tiles);
        assert_eq!(
            asks(&mut ground, &mut UseZebra::default(), at, Vec2::LEFT),
            speaks,
            "{tiles}"
        );
    }
}
