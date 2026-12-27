use super::*;
use crate::drawn_ground::{Ground, middle, tiles};
use base::{CellRect, Vec2};
use ports::goal_of;

/// A goal at the middle of a tile that a touch counts from only beside it.
fn goal(ground: &Ground, number: u32, x: i32, y: i32) -> (u32, Vec<Cell>) {
    goal_of(&ground.now(), number, middle(x, y), 0.0, &[])
}

/// A sweep of `goals` run to its end.
fn swept(ground: &Ground, goals: &[(u32, Vec<Cell>)]) -> SweptWalk {
    let mut walk = SweptWalk::default();
    walk.sweep(&ground.now(), goals);
    while !walk.is_done() {
        walk.advance(&ground.now(), 100);
    }
    walk
}

fn length(walk: &SweptWalk, x: i32, y: i32) -> Option<u32> {
    walk.length_at(Cell::new(x, y))
}

#[test]
fn a_goal_is_reached_from_the_tiles_within_a_tile_of_it() {
    let ground = Ground::yard(8, 3, &[]);
    let walk = swept(&ground, &[goal(&ground, 1, 3, 1)]);
    assert_eq!(length(&walk, 3, 1), Some(0));
    assert_eq!(length(&walk, 2, 1), Some(0));
    assert_eq!(length(&walk, 4, 1), Some(0));
    assert_eq!(length(&walk, 3, 0), Some(0));
    assert_eq!(length(&walk, 3, 2), Some(0));
    assert_eq!(length(&walk, 5, 1), Some(1), "two tiles away is a step");
    assert_eq!(length(&walk, 7, 1), Some(3));
    assert_eq!(
        length(&walk, 4, 0),
        Some(1),
        "corner to corner is not beside"
    );
}

#[test]
fn a_walk_is_a_tile_a_step_round_the_walls_and_none_where_nothing_leads() {
    // A wall down the fifth column but for its lowest tile, and a court in the far corner.
    let walls = [
        CellRect::new(4, 0, 1, 4),
        CellRect::new(8, 0, 1, 3),
        CellRect::new(8, 2, 3, 1),
    ];
    let ground = Ground::yard(11, 5, &walls);
    let walk = swept(&ground, &[goal(&ground, 1, 1, 0)]);
    // Beside the goal are the tiles (0..=2, 0) and (1, 1); (6, 0) is reached round the wall's end, a tile at a time.
    assert_eq!(length(&walk, 3, 0), Some(1));
    assert_eq!(length(&walk, 5, 4), Some(7));
    assert_eq!(length(&walk, 5, 0), Some(11));
    assert_eq!(length(&walk, 9, 0), None, "nothing leads into the court");
    assert_eq!(walk.nearest_at(Cell::new(9, 0)), None);
    assert_eq!(length(&walk, -1, 0), Some(1), "off the grid, beside a tile");
    assert_eq!(length(&walk, -2, 0), None);
    assert_eq!(length(&walk, 0, 5), Some(5));
}

#[test]
fn no_step_leads_off_the_end_of_a_row_onto_the_next() {
    let ground = Ground::yard(12, 3, &[]);
    let left = swept(&ground, &[goal(&ground, 1, 0, 1)]);
    assert_eq!(length(&left, 11, 0), Some(11));
    assert_eq!(left.length_at(Cell::new(12, 0)), Some(12));
    assert_eq!(left.length_at(Cell::new(13, 0)), None);
    let right = swept(&ground, &[goal(&ground, 1, 11, 1)]);
    assert_eq!(length(&right, 0, 2), Some(11));
}

#[test]
fn a_tile_she_presses_against_answers_through_its_best_neighbor() {
    let mut ground = Ground::yard(9, 3, &[]);
    ground.body(&tiles(4, 1, 1, 1));
    let walk = swept(&ground, &[goal(&ground, 5, 0, 1), goal(&ground, 9, 8, 1)]);
    // Left and right of the body are two steps from their goals; the left one is asked first.
    assert_eq!(length(&walk, 3, 1), Some(2));
    assert_eq!(length(&walk, 5, 1), Some(2));
    assert_eq!(length(&walk, 4, 1), Some(3), "one step on");
    assert_eq!(walk.nearest_at(Cell::new(4, 1)), Some(5));
    // The nearer neighbor wins over the one asked first.
    let walk = swept(&ground, &[goal(&ground, 5, 0, 1), goal(&ground, 9, 7, 1)]);
    assert_eq!(length(&walk, 4, 1), Some(2));
    assert_eq!(walk.nearest_at(Cell::new(4, 1)), Some(9));
}

#[test]
fn each_tile_is_the_goal_whose_wave_came_first_and_of_two_at_once_the_one_named_first() {
    let ground = Ground::yard(9, 1, &[]);
    let walk = swept(&ground, &[goal(&ground, 7, 0, 0), goal(&ground, 3, 8, 0)]);
    let nearest = |x| walk.nearest_at(Cell::new(x, 0));
    assert_eq!(nearest(2), Some(7));
    assert_eq!(nearest(6), Some(3));
    assert_eq!(nearest(4), Some(7), "as far from either");
    let walk = swept(&ground, &[goal(&ground, 3, 8, 0), goal(&ground, 7, 0, 0)]);
    assert_eq!(walk.nearest_at(Cell::new(4, 0)), Some(3));
}

#[test]
fn a_goal_covered_by_a_body_or_a_wall_is_swept_from_the_open_tiles_round_it() {
    let mut ground = Ground::yard(7, 3, &[CellRect::new(0, 0, 1, 3)]);
    ground.body(&tiles(1, 1, 1, 1));
    let walk = swept(&ground, &[goal(&ground, 1, 1, 1)]);
    assert_eq!(length(&walk, 2, 1), Some(0));
    assert_eq!(length(&walk, 1, 0), Some(0));
    assert_eq!(length(&walk, 0, 1), None);
    ground.body(&tiles(1, 0, 2, 3));
    let walk = swept(&ground, &[goal(&ground, 1, 1, 1)]);
    assert_eq!(
        length(&walk, 3, 1),
        None,
        "no tile it could be touched from"
    );
}

#[test]
fn the_first_slice_lays_the_sweep_out_and_each_after_it_takes_no_more_than_it_is_given() {
    let ground = Ground::yard(10, 10, &[]);
    let mut walk = SweptWalk::default();
    walk.sweep(&ground.now(), &[goal(&ground, 1, 0, 0)]);
    assert_eq!(walk.advance(&ground.now(), 7), 7, "laid out and seeded");
    assert!(!walk.is_done());
    assert_eq!(length(&walk, 0, 0), Some(0));
    assert_eq!(length(&walk, 5, 5), None, "nothing swept yet");
    let mut taken = 0;
    while !walk.is_done() {
        let used = walk.advance(&ground.now(), 7);
        assert!(used <= 7 && used > 0);
        taken += used;
    }
    assert_eq!(taken, 100, "each tile once");
    assert_eq!(walk.advance(&ground.now(), 7), 0);
    // Seeded from the tile itself and the two beside it, so 17 steps from the far corner and not 18.
    assert_eq!(length(&walk, 9, 9), Some(17));
}

#[test]
fn a_sweep_with_nowhere_to_begin_is_done_at_its_first_slice_after_the_layout() {
    let ground = Ground::yard(4, 4, &[CellRect::new(0, 0, 4, 4)]);
    let mut walk = SweptWalk::default();
    walk.sweep(&ground.now(), &[goal(&ground, 1, 1, 1)]);
    walk.advance(&ground.now(), 5);
    assert!(!walk.is_done());
    assert_eq!(walk.advance(&ground.now(), 5), 0);
    assert!(walk.is_done());
}

/// Whether asking for `goals` again keeps the finished sweep.
fn is_kept(ground: &Ground, walk: &SweptWalk, goals: &[(u32, Vec<Cell>)]) -> bool {
    let mut again = walk.clone();
    again.sweep(&ground.now(), goals);
    again.is_done()
}

#[test]
fn a_sweep_of_the_same_goals_over_the_same_ground_is_kept() {
    let mut ground = Ground::yard(12, 12, &[]);
    let goals = [goal(&ground, 1, 2, 2), goal(&ground, 2, 9, 9)];
    let walk = swept(&ground, &goals);
    assert!(is_kept(&ground, &walk, &goals));
    assert!(is_kept(
        &ground,
        &walk,
        &[goals[1].clone(), goals[0].clone()]
    ));
    // A goal that moves about on the tile it stood on is where it was.
    let nudged = goal_of(
        &ground.now(),
        1,
        middle(2, 2) + Vec2::new(8.0, -8.0),
        0.0,
        &[],
    );
    assert!(is_kept(&ground, &walk, &[nudged, goals[1].clone()]));
    for others in [
        vec![goal(&ground, 1, 3, 2), goals[1].clone()],
        vec![goal(&ground, 4, 2, 2), goals[1].clone()],
        vec![goals[0].clone()],
        vec![goals[0].clone(), goals[1].clone(), goal(&ground, 3, 5, 5)],
    ] {
        assert!(!is_kept(&ground, &walk, &others), "{others:?}");
    }
    let owner = ground.body(&tiles(6, 6, 1, 1));
    assert!(!is_kept(&ground, &walk, &goals), "a body stands since");
    let walk = swept(&ground, &goals);
    ground.today.release_obstruction(owner);
    assert!(!is_kept(&ground, &walk, &goals), "and is gone again");
    let walk = swept(&ground, &goals);
    ground.today.seal_soft_tile(Cell::new(6, 6));
    assert!(!is_kept(&ground, &walk, &goals), "a soft seal since");
}

#[test]
fn what_is_shut_to_her_is_not_walked_over() {
    let mut ground = Ground::yard(7, 3, &[]);
    ground.body(&tiles(3, 0, 1, 3));
    let walk = swept(&ground, &[goal(&ground, 1, 0, 1)]);
    assert_eq!(length(&walk, 2, 1), Some(1));
    assert_eq!(length(&walk, 5, 1), None);
}

/// The first tile of a goal is where it stands, which a goal that moves is told apart by; the walk is begun from the
/// rest.
#[test]
fn a_goal_is_swept_from_its_tiles_but_the_one_it_stands_on() {
    let ground = Ground::yard(8, 1, &[]);
    let walk = swept(&ground, &[(1, vec![Cell::new(0, 0), Cell::new(5, 0)])]);
    assert_eq!(length(&walk, 5, 0), Some(0));
    assert_eq!(length(&walk, 0, 0), Some(5));
}
