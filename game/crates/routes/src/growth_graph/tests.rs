//! What each search is let onto, on streets drawn by hand with one park and the main road beside it.

use super::*;
use crate::drawn::{key, lay_a_park, on, painted, streets};
use facts::Mover;

/// Whether a step leads onto the sidewalk beside the park, the main road's sidewalk, the park's ground and a junction's box,
/// with `what` let in and the street beside the park the destination's or not.
fn steps_onto(what: LetIn, is_the_destinations: bool) -> [bool; 4] {
    let park = CellRect::new(7, 7, 1, 1);
    let mut draft = streets(4, Cell::new(5, 5));
    lay_a_park(&mut draft, park);
    let map = draft.finish();
    let today = painted(&map, 3, &[]);
    let grid = Rc::new(ReachabilityGrid::build(
        on(&map, &today),
        Some(Mover::ground()),
    ));
    let count = grid.node_count() as usize;
    let mut graph = GrowthGraph::new(on(&map, &today), grid, vec![false; count], false);
    let street = |of| {
        map.street_network()
            .by_key(of)
            .expect("a street")
            .tile_rect()
    };
    let (beside, main_road) = (street(key(7, 7, false)), street(key(4, 7, true)));
    let ground = map.lattice().block_rect(park.position);
    let mut is_ground = vec![false; count];
    for node in graph.nodes_in(ground) {
        is_ground[node] = true;
    }
    graph.keep_off_a_park(&is_ground, &[beside]);
    if is_the_destinations {
        graph.set_the_destinations_streets(&[beside]);
    }
    graph.let_in(what);
    let ways = graph.ways();
    let is_reached = |tile: Cell| {
        !ways
            .onto(graph.node_at(tile).expect("open ground"))
            .is_empty()
    };
    let a_box = map.lattice().box_rect(Cell::new(7, 7));
    [
        beside.position,
        main_road.position,
        ground.position,
        a_box.position,
    ]
    .map(is_reached)
}

#[test]
fn a_parks_street_is_let_in_before_the_main_road_and_its_ground_never() {
    assert_eq!(
        steps_onto(LetIn::Nothing, false),
        [false, false, false, true]
    );
    assert_eq!(
        steps_onto(LetIn::TheStreetsBesideParks, false),
        [true, false, false, true]
    );
    assert_eq!(
        steps_onto(LetIn::TheMainRoadToo, false),
        [true, true, false, true]
    );
}

/// A court may lie over a junction of the lattice, with its archway opening straight into the box, which is then among
/// the area's ground. A box is out for no park, so the routes still step onto it, while the same ground on a sidewalk is
/// kept off.
#[test]
fn a_junctions_box_is_stepped_on_though_it_is_a_parks_ground() {
    let map = streets(4, Cell::new(5, 5)).finish();
    let today = painted(&map, 3, &[]);
    let grid = Rc::new(ReachabilityGrid::build(
        on(&map, &today),
        Some(Mover::ground()),
    ));
    let count = grid.node_count() as usize;
    let mut graph = GrowthGraph::new(on(&map, &today), grid, vec![false; count], false);
    let a_box = map.lattice().box_rect(Cell::new(7, 7));
    let a_sidewalk = map
        .street_network()
        .by_key(key(7, 7, false))
        .expect("a street")
        .tile_rect()
        .position;
    let a_sidewalk = graph.node_at(a_sidewalk).expect("open ground");
    let mut is_ground = vec![false; count];
    for node in graph.nodes_in(a_box).chain([a_sidewalk]) {
        is_ground[node] = true;
    }
    graph.keep_off_a_park(&is_ground, &[]);
    let ways = graph.ways();
    for node in graph.nodes_in(a_box) {
        assert!(!ways.onto(node).is_empty(), "{node}");
    }
    assert!(ways.onto(a_sidewalk).is_empty());
}

#[test]
fn the_street_a_destination_stands_on_is_open_to_it_from_the_start() {
    assert_eq!(steps_onto(LetIn::Nothing, true), [true, false, false, true]);
}

/// A calm area she used up is shut for the day, and no search steps onto its ground, though it is nobody's park to keep
/// off any more.
#[test]
fn no_step_leads_onto_ground_the_day_has_shut() {
    let park = Cell::new(7, 7);
    // Three parks, since a dawn shuts none that would leave her fewer than two.
    let mut draft = streets(4, Cell::new(5, 5));
    for of in [park, Cell::new(1, 1), Cell::new(8, 1)] {
        lay_a_park(&mut draft, CellRect::at(of, Cell::new(1, 1)));
    }
    let map = draft.finish();
    let ground = map.lattice().block_rect(park);
    for (spent, is_open) in [(&[][..], true), (&[park][..], false)] {
        let today = painted(&map, 3, spent);
        let grid = Rc::new(ReachabilityGrid::build(
            on(&map, &today),
            Some(Mover::ground()),
        ));
        let count = grid.node_count() as usize;
        let mut graph = GrowthGraph::new(on(&map, &today), grid, vec![false; count], false);
        let ways = graph.ways();
        let reached = graph
            .nodes_in(ground)
            .filter(|node| !ways.onto(*node).is_empty())
            .count();
        assert_eq!(reached > 0, is_open, "{spent:?}");
    }
}

/// A precinct is paved from front to front, so its middle is no carriageway and a route may walk it, as it may not walk
/// the middle of a road between two junctions.
#[test]
fn a_paved_street_is_no_carriageway() {
    for (is_paved, is_open) in [(false, false), (true, true)] {
        let mut draft = streets(4, Cell::new(5, 5));
        let street = draft.laid().street_network().by_key(key(7, 7, false));
        let rect = street.expect("a street").tile_rect();
        if is_paved {
            draft.fill_rect(rect, TileType::Sidewalk);
        }
        let map = draft.finish();
        let today = painted(&map, 3, &[]);
        let grid = Rc::new(ReachabilityGrid::build(
            on(&map, &today),
            Some(Mover::ground()),
        ));
        let count = grid.node_count() as usize;
        let mut graph = GrowthGraph::new(on(&map, &today), grid, vec![false; count], false);
        let middle = graph.node_at(rect.center()).expect("open ground");
        assert_eq!(!graph.ways().onto(middle).is_empty(), is_open);
    }
}
