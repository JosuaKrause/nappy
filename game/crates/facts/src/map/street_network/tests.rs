//! The streets as a net: which streets there are, where each lies, and how many ways lead from the door to a calm area
//! (the old `test_street_network.gd`).

use super::*;

fn lattice() -> StreetLattice {
    StreetLattice::new(&base::CitySizes::of_the_game(), None)
}

fn network() -> StreetNetwork {
    StreetNetwork::new(&lattice())
}

/// The street from junction `(x, y)`, running up the screen where `up`.
fn street(x: i32, y: i32, up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up: up,
    }
}

fn across(x: i32, y: i32) -> StreetId {
    street(x, y, false)
}

/// Every street shut but `open`.
fn all_but(network: &StreetNetwork, open: &[StreetId]) -> StreetSet {
    network
        .segments()
        .iter()
        .map(Segment::key)
        .filter(|key| !open.contains(key))
        .collect()
}

fn routes(network: &StreetNetwork, to: StreetId, open: &[StreetId], cap: i64) -> i64 {
    let home = *network
        .by_key(street(0, 0, true))
        .expect("the corner street");
    let access = [*network.by_key(to).expect("a street of the lattice")];
    network.route_count(&home, &access, &all_but(network, open), cap)
}

#[test]
fn every_junction_has_a_street_to_each_neighbor_and_no_more() {
    let network = network();
    let count = StreetNetwork::junction_count();
    assert_eq!(count, tuning::CITY_BLOCKS + Cell::ONE);
    let across = (count.x - 1) * count.y;
    let up = count.x * (count.y - 1);
    assert_eq!(network.segments().len() as i32, across + up);
    assert_eq!(network.at_junction(Cell::ZERO).len(), 2);
    assert_eq!(network.at_junction(Cell::new(1, 0)).len(), 3);
    assert_eq!(network.at_junction(Cell::new(1, 1)).len(), 4);
    assert_eq!(network.by_key(across_key(count.x - 1, 0)), None);
    assert_eq!(network.by_key(street(0, count.y - 1, true)), None);
}

fn across_key(x: i32, y: i32) -> StreetId {
    street(x, y, false)
}

/// The order closures and regions read the streets in, and what a junction's four are told in.
#[test]
fn a_junctions_streets_come_east_west_south_north() {
    let found: Vec<StreetId> = network()
        .at_junction(Cell::new(2, 2))
        .iter()
        .map(Segment::key)
        .collect();
    assert_eq!(
        found,
        [
            across(2, 2),
            across(1, 2),
            street(2, 2, true),
            street(2, 1, true)
        ]
    );
}

#[test]
fn junctions_are_numbered_row_by_row() {
    let count = StreetNetwork::junction_count();
    assert_eq!(
        StreetNetwork::node_of(Cell::new(3, 2)),
        i64::from(2 * count.x + 3)
    );
    assert_eq!(StreetNetwork::node_total(), i64::from(count.x * count.y));
    assert!(StreetNetwork::in_bounds(Cell::ZERO));
    assert!(StreetNetwork::in_bounds(count - Cell::ONE));
    for outside in [
        Cell::new(-1, 0),
        Cell::new(0, -1),
        Cell::new(count.x, 0),
        Cell::new(0, count.y),
    ] {
        assert!(!StreetNetwork::in_bounds(outside), "{outside:?}");
    }
}

#[test]
fn a_block_has_a_street_along_each_side_and_a_rect_of_blocks_the_streets_round_it() {
    let network = network();
    let block = Cell::new(1, 1);
    let sides = [
        (BlockSide::North, across(1, 1)),
        (BlockSide::South, across(1, 2)),
        (BlockSide::West, street(1, 1, true)),
        (BlockSide::East, street(2, 1, true)),
    ];
    for (side, expected) in sides {
        let found = network.beside_block(block, side).map(Segment::key);
        assert_eq!(found, Some(expected), "{side:?}");
    }
    let around: Vec<StreetId> = network
        .around_blocks(CellRect::new(1, 1, 2, 1))
        .iter()
        .map(Segment::key)
        .collect();
    assert_eq!(
        around,
        [
            across(1, 1),
            across(1, 2),
            across(2, 1),
            across(2, 2),
            street(1, 1, true),
            street(3, 1, true),
        ]
    );
}

#[test]
fn a_tile_is_on_one_street_and_none_in_a_junction_or_a_block() {
    let lattice = lattice();
    let network = StreetNetwork::new(&lattice);
    let origin = lattice.box_origin(Cell::new(1, 1));
    let size = lattice.box_size();
    let found = |tile: Cell| network.segment_containing(tile).map(Segment::key);
    assert_eq!(found(origin), None, "a junction's corner");
    assert_eq!(found(origin + size), None, "inside a block");
    assert_eq!(found(origin + Cell::new(size.x, 0)), Some(across(1, 1)));
    assert_eq!(
        found(origin + Cell::new(0, size.y)),
        Some(street(1, 1, true))
    );
}

#[test]
fn a_street_lies_between_its_two_junction_boxes() {
    let lattice = lattice();
    let segment = Segment::new(&lattice, Cell::new(1, 1), true);
    assert_eq!(segment.a(), Cell::new(1, 1));
    assert_eq!(segment.b(), Cell::new(2, 1));
    assert_eq!(segment.other_end(segment.a()), segment.b());
    assert_eq!(segment.other_end(segment.b()), segment.a());
    let tiles = segment.tile_rect();
    assert_eq!(tiles.position.x, lattice.box_rect(segment.a()).end().x);
    assert_eq!(tiles.end().x, lattice.box_rect(segment.b()).position.x);
    assert_eq!(
        segment.run_rect(),
        lattice
            .box_rect(segment.a())
            .merge(lattice.box_rect(segment.b()))
    );
    let at_a = segment.mouth_rect(true);
    let at_b = segment.mouth_rect(false);
    assert_eq!(
        at_a,
        CellRect::new(tiles.position.x, tiles.position.y, 1, tiles.size.y)
    );
    assert_eq!(
        at_b,
        CellRect::new(tiles.end().x - 1, tiles.position.y, 1, tiles.size.y)
    );
    assert!(segment.is_horizontal());
    let up = Segment::new(&lattice, Cell::new(1, 1), false);
    assert!(!up.is_horizontal());
    assert_eq!(up.b(), Cell::new(1, 2));
    assert_eq!(
        up.mouth_rect(false).size,
        Cell::new(up.tile_rect().size.x, 1)
    );
}

/// A street running up is as wide as the streets that run up, and one across as wide as those across.
#[test]
fn a_street_is_as_wide_as_the_streets_running_its_way() {
    let lattice = lattice();
    let network = StreetNetwork::new(&lattice);
    let width = |key| {
        network
            .by_key(key)
            .expect("there")
            .section(&lattice)
            .width()
    };
    assert_eq!(width(street(1, 1, true)), lattice.up().width());
    assert_eq!(width(across(1, 1)), lattice.across().width());
    assert_ne!(lattice.up().width(), lattice.across().width());
}

#[test]
fn an_unbroken_chain_is_one_route_and_a_gap_in_it_is_none() {
    let network = network();
    let chain = [
        across(0, 0),
        across(1, 0),
        across(2, 0),
        across(3, 0),
        across(4, 0),
    ];
    let arrive = across(4, 0);
    assert_eq!(routes(&network, arrive, &chain, 2), 1);
    for gap in [across(0, 0), across(2, 0), across(3, 0)] {
        let open: Vec<StreetId> = chain.into_iter().filter(|&s| s != gap).collect();
        assert_eq!(routes(&network, arrive, &open, 2), 0, "{gap:?} shut");
    }
    assert_eq!(routes(&network, arrive, &[arrive], 2), 0);
}

/// Two ways that share a street are one route: the flow counts streets.
#[test]
fn two_routes_are_two_only_where_they_share_no_street() {
    let network = network();
    let arrive = across(2, 0);
    let open = [
        arrive,
        across(0, 0),
        across(1, 0),
        across(0, 1),
        across(1, 1),
        street(2, 0, true),
    ];
    assert_eq!(routes(&network, arrive, &open, 2), 2);
    let cut: Vec<StreetId> = open
        .into_iter()
        .filter(|&s| s != street(2, 0, true))
        .collect();
    assert_eq!(routes(&network, arrive, &cut, 2), 1);
    let shared: Vec<StreetId> = open.into_iter().filter(|&s| s != across(1, 0)).collect();
    assert_eq!(routes(&network, arrive, &shared, 2), 1);
    assert_eq!(routes(&network, arrive, &open, 0), 0);
    assert_eq!(routes(&network, arrive, &open, 1), 1);
    assert_eq!(routes(&network, arrive, &open, 3), 2);
}

#[test]
fn a_route_needs_a_street_of_the_calm_area_that_is_open() {
    let network = network();
    let home = *network.by_key(street(0, 0, true)).expect("there");
    let open = StreetSet::new();
    assert_eq!(network.route_count(&home, &[], &open, 2), 0);
    let access = [*network.by_key(across(1, 0)).expect("there")];
    let shut: StreetSet = [across(1, 0)].into_iter().collect();
    assert_eq!(network.route_count(&home, &access, &shut, 2), 0);
    assert_eq!(network.route_count(&home, &access, &open, 2), 2);
}
