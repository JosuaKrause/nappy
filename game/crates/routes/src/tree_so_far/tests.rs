//! Colors on a tree of a few nodes in a row of street, drawn by hand.

use super::*;
use crate::drawn::{on, painted, streets};
use facts::Mover;

/// A tree with node 0 as her street, over a grid whose cells nobody reads here.
fn tree() -> (TreeSoFar, ReachabilityGrid) {
    let map = streets(9, Cell::new(5, 5)).finish();
    let today = painted(&map, 3, &[]);
    let grid = ReachabilityGrid::build(on(&map, &today), Some(Mover::ground()));
    (TreeSoFar::new(12, &[0]), grid)
}

/// A color goes on home with every way that joins, so a second way of it finds no place to join there; another color does.
#[test]
fn a_way_joins_only_where_the_whole_way_home_is_without_its_color() {
    let (mut tree, grid) = tree();
    tree.adopt(&grid, &[3, 2, 1, 0], 0, true);
    assert!(tree.may_end_at(0, 0) && !tree.may_end_at(2, 0) && tree.may_end_at(2, 1));
    tree.adopt(&grid, &[5, 4, 2], 1, true);
    assert!([1, 2, 4, 5].iter().all(|node| tree.carries(*node, 1)));
    assert!(!tree.carries(3, 1));
    // The way home from 3 goes through ground the second color has taken since.
    assert!(!tree.may_end_at(3, 1) && tree.may_end_at(3, 2));
    assert!(!tree.may_end_at(4, 0));
    assert_eq!(tree.lowest_color_of(2), 0);
    assert_eq!(tree.lowest_color_of(5), 1);
}

#[test]
fn a_node_keeps_the_way_home_it_joined_with() {
    let (mut tree, grid) = tree();
    tree.adopt(&grid, &[3, 2, 1, 0], 0, true);
    tree.adopt(&grid, &[6, 2, 7, 0], 1, true);
    assert_eq!(tree.way_home_from(6).collect::<Vec<_>>(), [6, 2, 1, 0]);
    assert_eq!(tree.into_parts().parents.get(&2), Some(&1));
}

/// Only a branch ends at its first cell. A trunk or a spur runs through all it adds and leaves an end that was there an end.
#[test]
fn an_end_is_run_through_once_another_branch_walks_on_over_it() {
    let (mut tree, grid) = tree();
    tree.adopt(&grid, &[3, 2, 1, 0], 0, true);
    assert!(!tree.is_run_through(3) && tree.is_run_through(2));
    tree.adopt(&grid, &[8, 9, 3], 0, false);
    assert!(tree.is_run_through(8) && !tree.is_run_through(3));
    tree.adopt(&grid, &[5, 3], 1, true);
    assert!(tree.is_run_through(3) && !tree.is_run_through(5));
}
