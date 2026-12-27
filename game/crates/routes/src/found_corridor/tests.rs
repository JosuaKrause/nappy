//! The ground round a tree of two straight ways on streets drawn by hand.

use super::*;
use crate::drawn::{key, on, painted, streets};
use base::CellRect;
use facts::{CityDraft, Mover};

/// Measures round a tree that runs along the lower sidewalk of both `rows` of streets, from the junction column 2 to the
/// column 5, and ends on nothing.
fn round_two_rows(draft: CityDraft, rows: [i32; 2], beside_parks: &[StreetId]) -> FoundCorridor {
    round_strands(draft, rows.map(|row| (row, 2, 5)), beside_parks)
}

/// The same for strands of a row each, from one junction column to another.
fn round_strands(
    draft: CityDraft,
    strands: [(i32, i32, i32); 2],
    beside_parks: &[StreetId],
) -> FoundCorridor {
    let map = draft.finish();
    let today = painted(&map, 3, &[]);
    let grid = ReachabilityGrid::build(on(&map, &today), Some(Mover::ground()));
    let mut tree = TreeSoFar::new(grid.node_count() as usize, &[]);
    for (row, from, to) in strands {
        let street = |x| {
            *map.street_network()
                .by_key(key(x, row, false))
                .expect("a street")
        };
        let (first, last) = (street(from).tile_rect(), street(to - 1).tile_rect());
        let line = CellRect::new(first.position.x, first.end().y - 1, 1, 1).position;
        let mut way: Vec<Node> = Vec::new();
        for x in line.x..last.end().x {
            let node = grid.node_at(Cell::new(x, line.y)) as Node;
            if way.last() != Some(&node) {
                way.push(node);
            }
        }
        tree.adopt(&grid, &way, 0, false);
    }
    let along = streets_run_along(&map, &grid, &tree);
    let expected: Vec<StreetId> = strands
        .iter()
        .flat_map(|(row, from, to)| (*from..*to).map(|x| key(x, *row, false)))
        .collect();
    assert_eq!(along.iter().copied().collect::<Vec<_>>(), expected);
    let beside_parks = beside_parks.iter().copied().collect();
    measure(
        on(&map, &today),
        &grid,
        &tree,
        &along,
        &beside_parks,
        key(5, 6, false),
    )
}

const HOME: Cell = Cell::new(5, 5);

/// Two strands one street apart are one broad way unless something stands in the street between, so each such street is a gap;
/// two streets apart the map keeps them apart.
#[test]
fn a_gap_is_one_street_between_two_strands() {
    let gaps = |rows| {
        round_two_rows(streets(9, HOME), rows, &[])
            .gaps
            .iter()
            .copied()
            .collect::<Vec<_>>()
    };
    assert_eq!(gaps([3, 4]), [2, 3, 4, 5].map(|x| key(x, 3, true)));
    assert_eq!(gaps([3, 5]), []);
}

#[test]
fn a_street_that_is_gone_or_beside_a_park_is_no_gap() {
    let mut draft = streets(9, HOME);
    draft.mark_street_absent(key(2, 3, true));
    let found = round_two_rows(draft, [3, 4], &[key(4, 3, true)]);
    assert_eq!(
        found.gaps.iter().copied().collect::<Vec<_>>(),
        [3, 5].map(|x| key(x, 3, true))
    );
}

#[test]
fn a_street_is_as_deep_as_its_turnings_from_the_tree_and_a_cell_no_deeper_than_three() {
    let found = round_two_rows(streets(9, HOME), [3, 4], &[]);
    let depth = |x, y, runs_up| found.segment_depth.get(&key(x, y, runs_up)).copied();
    assert_eq!(depth(3, 3, false), Some(0));
    assert_eq!(depth(3, 3, true), Some(1));
    assert_eq!(depth(5, 3, false), Some(1));
    assert_eq!(depth(6, 3, false), Some(2));
    assert_eq!(depth(9, 3, false), Some(5));
    let depths: OrderedSet<u8> = found.node_depth.iter().copied().collect();
    assert_eq!(depths.len(), 4);
    assert!((0..=3).all(|depth| depths.has(&depth)));
}

#[test]
fn the_junctions_are_the_ends_of_every_street_run_along() {
    let found = round_two_rows(streets(9, HOME), [3, 4], &[]);
    let expected: Vec<Cell> = [3, 4]
        .into_iter()
        .flat_map(|y| (2..6).map(move |x| Cell::new(x, y)))
        .collect();
    assert_eq!(found.junctions, expected);
    assert_eq!(found.home_street, Some(key(5, 6, false)));
}

/// A street in line with the tree at both its ends is one strand going on and not two beside each other.
#[test]
fn a_street_straight_on_from_the_tree_at_both_ends_is_no_gap() {
    let found = round_strands(streets(9, HOME), [(3, 2, 4), (3, 5, 7)], &[]);
    assert!(found.gaps.is_empty());
}

/// A route that comes over ground on no street crosses a junction none of the tree's streets names, and may still cross it
/// there.
#[test]
fn a_junction_the_tree_only_passes_is_one_she_might_cross() {
    let map = streets(9, Cell::new(5, 5)).finish();
    let today = painted(&map, 3, &[]);
    let grid = ReachabilityGrid::build(on(&map, &today), Some(Mover::ground()));
    let junction = Cell::new(3, 3);
    let node = grid.node_at(map.lattice().box_rect(junction).position) as Node;
    let mut tree = TreeSoFar::new(grid.node_count() as usize, &[]);
    tree.adopt(&grid, &[node], 0, false);
    let along = streets_run_along(&map, &grid, &tree);
    assert!(along.is_empty());
    assert_eq!(junctions_of(&map, &grid, &tree, &along), [junction]);
}
