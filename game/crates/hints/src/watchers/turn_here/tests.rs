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
            stand_as_wide_as_it_is_drawn(&mut ground, &row, rect.center(), 80.0);
        }
    }
    let mut watcher = TurnHere::default();
    ground.ask(|ask| watcher.begin_walk(ask));
    (ground, watcher)
}

/// A solid square of `size` px that fills its own picture.
fn stand_as_wide_as_it_is_drawn(
    ground: &mut Ground,
    row: &std::rc::Rc<rows::EventDef>,
    at: Vec2,
    size: f64,
) {
    ground.stand(row, at, size);
    let event = ground.events.list.last_mut().expect("it stands");
    event.drawn = event.solid_box.expect("it is solid");
}

fn corner(ground: &Ground, side: i32) -> Vec2 {
    ground.at(ground
        .lattice
        .corner_rect(JUNCTION, Cell::new(0, side))
        .position)
}

/// Asks with the picture the game has on every screen, a phone held upright included: it is turned there and no larger.
fn asks_at(ground: &mut Ground, watcher: &mut TurnHere, at: Vec2, heading: Vec2) -> bool {
    ground.look_from(at);
    ground.ask(|ask| watcher.asks(ask, &frame(1, at, heading)))
}

/// Her place in the junction's box on sidewalk `side` of her street, `along` tiles in from the box's near side.
fn in_the_box(ground: &Ground, side: i32, along: i32) -> Vec2 {
    let last = ground.lattice.box_rect(JUNCTION).end().x - 1;
    let row = ground.lattice.corner_rect(JUNCTION, Cell::new(0, side));
    ground.at(Cell::new(last - along, row.position.y))
}

#[test]
fn it_asks_from_the_near_curb_on_and_on_either_far_corner() {
    for side in 0..2 {
        let (mut ground, mut watcher) = barred([true, true]);
        let curb = ground.lattice.corner_rect(JUNCTION, Cell::ZERO).size.x;
        let near = in_the_box(&ground, side, curb - 1);
        assert!(
            !asks_at(&mut ground, &mut watcher, near, Vec2::LEFT),
            "she has not stepped off the near curb"
        );
        let road = in_the_box(&ground, side, curb);
        assert!(asks_at(&mut ground, &mut watcher, road, Vec2::LEFT));
        assert_eq!(
            ground.ask(|ask| watcher.way(ask)),
            Way::turn(Cell::LEFT, Cell::UP),
            "the turn off the way she comes by"
        );
        let far = corner(&ground, side);
        assert!(asks_at(&mut ground, &mut watcher, far, Vec2::LEFT));
    }
}

#[test]
fn on_her_way_across_it_asks_only_while_she_heads_straight_on() {
    let (mut ground, mut watcher) = barred([true, true]);
    let curb = ground.lattice.corner_rect(JUNCTION, Cell::ZERO).size.x;
    let road = in_the_box(&ground, 0, curb);
    for other in [Vec2::UP, Vec2::DOWN, Vec2::RIGHT, Vec2::new(-1.0, -1.0)] {
        assert!(
            !asks_at(&mut ground, &mut watcher, road, other),
            "{other:?}"
        );
    }
    assert!(asks_at(&mut ground, &mut watcher, road, Vec2::LEFT));
}

#[test]
fn on_a_far_corner_it_asks_whichever_way_she_heads_but_the_routes() {
    for (heading, comes) in [
        (Vec2::LEFT, true),
        (Vec2::DOWN, true),
        (Vec2::RIGHT, true),
        (Vec2::UP, false),
    ] {
        let (mut ground, mut watcher) = barred([true, true]);
        let at = corner(&ground, 0);
        let answer = asks_at(&mut ground, &mut watcher, at, heading);
        assert_eq!(answer, comes, "{heading:?}");
    }
}

#[test]
fn it_asks_at_no_other_crossing_street_of_her_way() {
    let (mut ground, mut watcher) = barred([true, true]);
    let curb = ground.lattice.corner_rect(JUNCTION, Cell::ZERO).size.x;
    let before = ground.lattice.box_rect(JUNCTION + Cell::RIGHT).position
        - ground.lattice.box_rect(JUNCTION).position;
    let here = in_the_box(&ground, 0, curb);
    let there = here + ground.at(before) - ground.at(Cell::ZERO);
    ground.view.picture =
        base::Rect::at(here - Vec2::new(4000.0, 4000.0), Vec2::new(8000.0, 8000.0));
    for (at, comes) in [(here, true), (there, false)] {
        let answer = ground.ask(|ask| watcher.asks(ask, &frame(1, at, Vec2::LEFT)));
        assert_eq!(answer, comes);
    }
}

#[test]
fn both_sidewalks_must_be_barred() {
    for open in [[true, false], [false, true]] {
        for side in 0..2 {
            let (mut ground, mut watcher) = barred(open);
            let at = corner(&ground, side);
            assert!(
                !asks_at(&mut ground, &mut watcher, at, Vec2::LEFT),
                "{open:?} from sidewalk {side}"
            );
        }
    }
}

#[test]
fn half_of_the_block_on_her_side_must_be_in_the_picture_and_any_of_the_other() {
    let (mut ground, mut watcher) = barred([true, true]);
    let blocks: Vec<base::Rect> = ground.events.list.iter().map(|event| event.drawn).collect();
    let (top, bottom) = (blocks[0], blocks[1]);
    let upper = |seen: f64| top.end().y() - top.size.y() * seen;
    let lower = |seen: f64| bottom.position.y() + bottom.size.y() * seen;
    // Where the picture ends above and below, in shares of the upper and the lower block that are in it.
    for (side, of_the_upper, of_the_lower, comes) in [
        (0, 0.6, 0.1, true),
        (0, 0.4, 1.0, false),
        (0, 1.0, 0.0, false),
        (1, 0.1, 0.6, true),
        (1, 1.0, 0.4, false),
        (1, 0.0, 1.0, false),
    ] {
        let at = corner(&ground, side);
        let (from, to) = (upper(of_the_upper), lower(of_the_lower));
        ground.view.picture = base::Rect::new(at.x() - 600.0, from, 1200.0, to - from);
        let answer = ground.ask(|ask| watcher.asks(ask, &frame(1, at, Vec2::LEFT)));
        assert_eq!(
            answer, comes,
            "on sidewalk {side}: {of_the_upper} of the upper, {of_the_lower} of the lower"
        );
    }
}

#[test]
fn one_block_has_to_be_half_seen_and_not_two_together() {
    let (mut ground, mut watcher) = barred([true, true]);
    let row = ground.row(|row| !row.detains_again());
    let upper = ground.events.list[0].drawn;
    stand_as_wide_as_it_is_drawn(&mut ground, &row, upper.center(), 80.0);
    let at = corner(&ground, 0);
    let from = upper.end().y() - upper.size.y() * 0.3;
    ground.view.picture = base::Rect::new(at.x() - 600.0, from, 1200.0, 1200.0);
    assert!(!ground.ask(|ask| watcher.asks(ask, &frame(1, at, Vec2::LEFT))));
}

#[test]
fn a_body_inside_a_hut_is_not_seen_to_block() {
    let (mut ground, mut watcher) = barred([true, true]);
    let at = corner(&ground, 0);
    ground.events.list[1].is.inside = true;
    assert!(!asks_at(&mut ground, &mut watcher, at, Vec2::LEFT));
}

#[test]
fn what_blocks_a_sidewalk_farther_in_counts_once_it_is_in_the_picture() {
    let (mut ground, mut watcher) = barred([true, false]);
    let near = bend_of(&ground.around()).expect("a bend").ahead[1];
    let row = ground.row(|row| !row.detains_again());
    let farther_in = ground.now().tile_rect_to_world(near);
    let at = farther_in.center() - Vec2::new(farther_in.size.x(), 0.0);
    stand_as_wide_as_it_is_drawn(&mut ground, &row, at, 80.0);
    let her = corner(&ground, 0);
    for (to_the_left, comes) in [(at.x() + 40.0, false), (at.x(), true)] {
        ground.view.picture = base::Rect::new(to_the_left, her.y() - 600.0, 1200.0, 1200.0);
        let answer = ground.ask(|ask| watcher.asks(ask, &frame(1, her, Vec2::LEFT)));
        assert_eq!(answer, comes, "the picture begins at {to_the_left}");
    }
}

#[test]
fn the_barriers_of_a_shut_street_block_both_sidewalks() {
    for side in 0..2 {
        let (mut ground, mut watcher) = barred([false, false]);
        let curb = ground.lattice.corner_rect(JUNCTION, Cell::ZERO).size.x;
        let road = in_the_box(&ground, side, curb);
        assert!(
            !asks_at(&mut ground, &mut watcher, road, Vec2::LEFT),
            "open"
        );
        let ahead = bend_of(&ground.around()).expect("a bend").ahead.clone();
        let one_lane: Vec<Cell> = ahead
            .iter()
            .flat_map(|sidewalk| {
                sidewalk
                    .cells()
                    .filter(|tile| tile.y == sidewalk.position.y)
            })
            .collect();
        ground.close(&one_lane);
        assert!(
            !asks_at(&mut ground, &mut watcher, road, Vec2::LEFT),
            "a lane of each sidewalk is open"
        );
        let first: Vec<Cell> = ahead[0].cells().collect();
        ground.close(&first);
        assert!(
            !asks_at(&mut ground, &mut watcher, road, Vec2::LEFT),
            "one sidewalk is open"
        );
        let second: Vec<Cell> = ahead[1].cells().collect();
        ground.close(&second);
        assert!(asks_at(&mut ground, &mut watcher, road, Vec2::LEFT));
        ground.look_from(road + Vec2::new(4000.0, 0.0));
        let answer = ground.ask(|ask| watcher.asks(ask, &frame(1, road, Vec2::LEFT)));
        assert!(!answer, "out of the picture");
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
        stand_as_wide_as_it_is_drawn(&mut ground, &row, rect.center(), size);
    }
    let mut watcher = TurnHere::default();
    ground.ask(|ask| watcher.begin_walk(ask));
    (ground, watcher, looks)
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
