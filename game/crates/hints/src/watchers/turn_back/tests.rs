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

#[test]
fn a_new_walk_forgets_the_street_she_came_by() {
    for (new_walk, arrow) in [(false, Cell::LEFT), (true, Cell::ZERO)] {
        let mut ground = Ground::new();
        let across =
            [(0, 0), (0, 1), (1, 0), (1, 1)].map(|(side, lane)| ground.tile(side, 0, lane));
        ground.close(&across);
        let came_by = ground.at(ground.tile(0, 0, 0) - Cell::new(10, 0));
        let at =
            ground.at(ground.tile(0, 0, 0)) - Vec2::new(16.5 + tuning::PLAYER_BODY_RADIUS, 0.0);
        let mut watcher = TurnBack::default();
        press(&mut ground, &mut watcher, came_by, Vec2::ZERO);
        if new_walk {
            ground.ask(|ask| watcher.begin_walk(ask));
        }
        assert!((0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::RIGHT)));
        ground.ask(|ask| watcher.shown(ask));
        assert_eq!(ground.ask(|ask| watcher.way(ask)), Way::back(arrow));
    }
}

#[test]
fn a_new_walk_and_a_break_in_the_press_count_it_afresh() {
    let (mut ground, mut watcher, at) = closed();
    for _ in 0..30 {
        press(&mut ground, &mut watcher, at, Vec2::LEFT);
    }
    ground.ask(|ask| watcher.shown(ask));
    ground.ask(|ask| watcher.begin_walk(ask));
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::LEFT)));
    ground.ask(|ask| watcher.shown(ask));
    let away = at + Vec2::new(60.0, 0.0);
    press(&mut ground, &mut watcher, away, Vec2::RIGHT);
    assert!(
        !press(&mut ground, &mut watcher, at, Vec2::LEFT),
        "not at once"
    );
    assert!(
        (0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::LEFT)),
        "armed again"
    );
}

#[test]
fn a_shut_parks_fence_is_the_picture_of_its_press() {
    let (mut ground, mut watcher, at) = closed();
    for _ in 0..30 {
        press(&mut ground, &mut watcher, at, Vec2::LEFT);
    }
    assert_eq!(watcher.subject(), None, "a closed street's barrier");
    ground.fenced = ground.closed.clone();
    ground.close(&[]);
    for _ in 0..30 {
        press(&mut ground, &mut watcher, at, Vec2::LEFT);
    }
    assert_eq!(watcher.subject(), Some(Subject::ParksFence));
    ground.fenced.clear();
    ground.close(&[]);
    for _ in 0..30 {
        press(&mut ground, &mut watcher, at, Vec2::LEFT);
    }
    assert_eq!(watcher.subject(), None, "the next closed street's barrier");
}

#[test]
fn a_second_press_under_the_standing_cloud_is_the_one_the_cloud_follows() {
    let (mut ground, mut watcher, at) = closed();
    // Pressed from the side, down against the barrier: no arrow.
    let side = ground.at(ground.tile(0, 7, 0)) - Vec2::new(0.0, 30.0);
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, side, Vec2::DOWN)));
    ground.ask(|ask| watcher.shown(ask));
    assert!(!ground.ask(|ask| watcher.is_over(ask, &frame(2, side, Vec2::DOWN))));
    press(
        &mut ground,
        &mut watcher,
        at + Vec2::new(60.0, 0.0),
        Vec2::RIGHT,
    );
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::LEFT)));
    assert_eq!(ground.ask(|ask| watcher.way(ask)), Way::back(Cell::RIGHT));
    assert!(watcher.stands_again());
    assert!(!ground.ask(|ask| watcher.is_over(ask, &frame(3, at, Vec2::LEFT))));
    ground.close(&[ground.tile(0, 9, 0), ground.tile(0, 9, 1)]);
    assert!(
        ground.ask(|ask| watcher.is_over(ask, &frame(3, at, Vec2::LEFT))),
        "the way it carries is shut"
    );
}

/// A soft seal's body on a street shut farther on, and the row it is of.
fn sealed_body() -> (Ground, Vec2, facts::EventId) {
    let mut ground = Ground::new();
    let far: Vec<Cell> = [(0, 0), (0, 1), (1, 0), (1, 1)]
        .iter()
        .map(|&(side, lane)| ground.tile(side, 9, lane))
        .collect();
    ground.close(&far);
    let tile = ground.tile(0, 4, 0);
    ground.today.seal_soft_tile(tile);
    let at = ground.at(tile);
    let stance_of = |row: &std::rc::Rc<rows::EventDef>| {
        facts::BodyStance::new(row, at, false, false, Vec2::RIGHT, None, None)
    };
    let row = std::rc::Rc::clone(
        ground
            .rows
            .all()
            .iter()
            .find(|row| !row.detains_again() && !stance_of(row).pieces().is_empty())
            .expect("a row with a body"),
    );
    let id = ground.stand(&row, at, 200.0);
    ground.events.stances.push((id, stance_of(&row)));
    (ground, at, id)
}

#[test]
fn a_body_that_shuts_its_street_is_pressed_by_her_or_by_the_pram() {
    let (mut ground, body, id) = sealed_body();
    let mut found = [None, None];
    for dx in (0..120).rev() {
        for dy in 0..60 {
            let at = body - Vec2::new(f64::from(dx), f64::from(dy));
            let around = ground.around();
            let her = around.holds_off(id, at + Vec2::new(SLACK, 0.0), tuning::PLAYER_BODY_RADIUS);
            let pram = around.holds_off(
                id,
                at + Vec2::new(tuning::PLAYER_BODY_RADIUS + SLACK, 0.0),
                her_numbers::PRAM_BODY_RADIUS,
            );
            if her != pram {
                found[usize::from(pram)].get_or_insert(at);
            }
        }
    }
    for at in found {
        let at = at.expect("a place where only one of the two touches");
        let mut watcher = TurnBack::default();
        ground.ask(|ask| watcher.begin_walk(ask));
        assert!(
            (0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::RIGHT)),
            "{at:?}"
        );
        assert!(watcher.subject().is_some());
    }
    ground.today = facts::Today::new(&ground.map);
    let mut watcher = TurnBack::default();
    let near = found[0].expect("found");
    assert!(
        !(0..30).any(|_| press(&mut ground, &mut watcher, near, Vec2::RIGHT)),
        "no barrier on an open street"
    );
}

#[test]
fn a_quarter_tile_away_is_walked_away_and_a_press_from_beside_the_barrier_has_no_arrow() {
    let (mut ground, mut watcher, at) = closed();
    for _ in 0..30 {
        press(&mut ground, &mut watcher, at, Vec2::LEFT);
    }
    ground.ask(|ask| watcher.shown(ask));
    let away = at + Vec2::new(10.0, 0.0);
    press(&mut ground, &mut watcher, away, Vec2::RIGHT);
    assert!(ground.ask(|ask| watcher.is_obsolete(ask, &frame(3, away, Vec2::RIGHT))));

    let (mut ground, mut watcher, _) = closed();
    let over = ground.at(ground.tile(0, 7, 0)) + Vec2::new(22.0, 0.0);
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, over, Vec2::LEFT)));
    assert_eq!(ground.ask(|ask| watcher.way(ask)), Way::NONE);
}

/// A body of `row` standing at `at`, with its stance, under a box `solid` px wide.
fn body(
    ground: &mut Ground,
    row: &std::rc::Rc<rows::EventDef>,
    at: Vec2,
    vertical: bool,
    facing: Vec2,
    solid: f64,
) -> facts::EventId {
    let stance = facts::BodyStance::new(row, at, vertical, false, facing, None, None);
    let id = ground.stand(row, at, solid);
    ground.events.stances.push((id, stance));
    id
}

#[test]
fn a_body_that_closes_nothing_asks_nothing_and_hides_none_that_does() {
    let (mut ground, sealed, first) = sealed_body();
    let row = std::rc::Rc::clone(&ground.events.list[0].row);
    // Beside it on the same stretch, listed first, on a tile no seal takes.
    let cafe = sealed + Vec2::new(0.0, 20.0);
    ground.events = crate::testing::Events::default();
    body(&mut ground, &row, cafe, false, Vec2::RIGHT, 200.0);
    let at = (0..120)
        .rev()
        .map(|dx| cafe - Vec2::new(f64::from(dx), 10.0))
        .find(|at| {
            let around = ground.around();
            around.holds_off(
                first,
                *at + Vec2::new(SLACK, 0.0),
                tuning::PLAYER_BODY_RADIUS,
            )
        })
        .expect("a place where she touches it");
    let mut watcher = TurnBack::default();
    assert!(!(0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::RIGHT)));
    body(&mut ground, &row, sealed, false, Vec2::RIGHT, 200.0);
    assert!(
        (0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::RIGHT)),
        "the seal's body beside it"
    );
}

#[test]
fn a_body_three_tiles_ahead_is_not_pressed() {
    let (mut ground, sealed, _) = sealed_body();
    let at = sealed - Vec2::new(96.0, 0.0);
    let mut watcher = TurnBack::default();
    assert!(!(0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::RIGHT)));
}

#[test]
fn a_long_body_beside_her_line_is_not_in_front_of_her() {
    let (mut ground, ..) = sealed_body();
    ground.events = crate::testing::Events::default();
    let row = ground.row(|row| {
        row.ground_shape().is_some_and(|shape| {
            !shape.is_rect() && shape.spine_half_length() >= 20.0 && shape.rounding_radius() <= 24.0
        }) && !row.detains_again()
            && !row.body().spans_a_street()
    });
    let van = ground.at(ground.tile(0, 4, 0));
    ground.today.seal_soft_tile(ground.tile(0, 4, 0));
    let id = body(&mut ground, &row, van, true, Vec2::DOWN, 200.0);
    let piece_axis = ground.events.stances[0].1.pieces()[0].axis();
    assert_eq!(piece_axis.x(), 0.0, "it lies down the screen: {id:?}");
    let her = van + Vec2::new(-52.0, 51.0);
    let mut watcher = TurnBack::default();
    assert!(!(0..30).any(|_| press(&mut ground, &mut watcher, her, Vec2::UP)));
    let shape = row.ground_shape().expect("a shape");
    let end = shape.spine_half_length() + shape.rounding_radius();
    let in_front = van + Vec2::new(0.0, end + tuning::PLAYER_BODY_RADIUS + 2.0);
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, in_front, Vec2::UP)));
}

#[test]
fn a_press_that_changes_while_it_is_held_is_judged_where_it_ends() {
    for head_on_last in [true, false] {
        let (mut ground, mut watcher, at) = closed();
        let side = ground.at(ground.tile(0, 7, 0)) - Vec2::new(0.0, 30.0);
        let ends = [(side, Vec2::DOWN), (at, Vec2::LEFT)];
        let [first, last] = if head_on_last {
            ends
        } else {
            [ends[1], ends[0]]
        };
        for _ in 0..2 {
            assert!(!press(&mut ground, &mut watcher, first.0, first.1));
        }
        assert!((0..30).any(|_| press(&mut ground, &mut watcher, last.0, last.1)));
        ground.ask(|ask| watcher.shown(ask));
        assert!(!ground.ask(|ask| watcher.is_over(ask, &frame(2, last.0, last.1))));
        let way = if head_on_last {
            Way::back(Cell::RIGHT)
        } else {
            Way::NONE
        };
        assert_eq!(ground.ask(|ask| watcher.way(ask)), way);
    }
}

#[test]
fn a_body_pressed_from_its_side_far_from_its_middle_has_no_arrow() {
    let (mut ground, sealed, _) = sealed_body();
    ground.events = crate::testing::Events::default();
    let row = ground.row(|row| {
        row.ground_shape()
            .is_some_and(|shape| !shape.is_rect() && shape.spine_half_length() >= 30.0)
            && !row.detains_again()
            && !row.body().spans_a_street()
    });
    body(&mut ground, &row, sealed, false, Vec2::RIGHT, 200.0);
    let shape = row.ground_shape().expect("a shape");
    // Head-on against its end the arrow is there to be had.
    let end = shape.spine_half_length() + shape.rounding_radius() + tuning::PLAYER_BODY_RADIUS;
    let mut watcher = TurnBack::default();
    let head_on = sealed - Vec2::new(end + 1.0, 0.0);
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, head_on, Vec2::RIGHT)));
    assert_eq!(ground.ask(|ask| watcher.way(ask)), Way::back(Cell::LEFT));

    let beside = shape.rounding_radius() + tuning::PLAYER_BODY_RADIUS + 1.0;
    let at = sealed + Vec2::new(-HEAD_ON_PIXELS - 2.0, beside);
    let mut watcher = TurnBack::default();
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::UP)));
    assert_eq!(ground.ask(|ask| watcher.way(ask)), Way::NONE);
}

#[test]
fn sliding_along_the_barrier_still_pressed_is_not_walking_away() {
    let (mut ground, mut watcher, at) = closed();
    assert!((0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::LEFT)));
    ground.ask(|ask| watcher.shown(ask));
    let along = at + Vec2::new(0.0, WALKED_AWAY_PIXELS + 1.0);
    press(&mut ground, &mut watcher, along, Vec2::LEFT);
    assert!(!ground.ask(|ask| watcher.is_obsolete(ask, &frame(2, along, Vec2::LEFT))));
}

#[test]
fn from_a_junctions_box_it_ends_when_she_walks_away_in_any_direction() {
    for away in [Vec2::UP, Vec2::DOWN, Vec2::LEFT] {
        let mut ground = Ground::new();
        let across: Vec<Cell> = [(0, 0), (0, 1), (1, 0), (1, 1)]
            .iter()
            .map(|&(side, lane)| ground.tile(side, 0, lane))
            .collect();
        ground.close(&across);
        // In the box, a few px short of the barrier.
        let at =
            ground.at(ground.tile(0, 0, 0)) - Vec2::new(16.5 + tuning::PLAYER_BODY_RADIUS, 0.0);
        let mut watcher = TurnBack::default();
        assert!((0..30).any(|_| press(&mut ground, &mut watcher, at, Vec2::RIGHT)));
        ground.ask(|ask| watcher.shown(ask));
        for (far, gone) in [
            (WALKED_AWAY_PIXELS - 1.0, false),
            (WALKED_AWAY_PIXELS, true),
        ] {
            let there = at + away * far;
            press(&mut ground, &mut watcher, there, away);
            let is = ground.ask(|ask| watcher.is_obsolete(ask, &frame(3, there, away)));
            assert_eq!(is, gone, "{away:?} by {far}");
        }
    }
}
