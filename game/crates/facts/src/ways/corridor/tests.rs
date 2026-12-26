//! A corridor whose depths are set by hand, on a map of nothing but streets: the view a street and other ground is in, how
//! deep a tile is, and the sidewalks the routes are walked along. The hand-made case is a route east along the street from
//! junction (2, 2) to (4, 2).

use super::*;
use crate::map::today::drawn::{game_lattice, streets};

fn key(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

fn map() -> CityMap {
    streets(&game_lattice()).finish()
}

fn grid(map: &CityMap) -> Rc<ReachabilityGrid> {
    let today = Today::new(map);
    Rc::new(ReachabilityGrid::build(
        CityNow { map, today: &today },
        None,
    ))
}

fn street(map: &CityMap, key: StreetId) -> Segment {
    *map.street_network().by_key(key).expect("a street")
}

/// The case's route, with every other street a turning off, the nodes of `on_it` on the route and the box of junction
/// (5, 5) two steps off it.
fn corridor(map: &CityMap, on_it: &[CellRect]) -> Corridor {
    let grid = grid(map);
    let mut node_depth = vec![Corridor::DEEP as u8; grid.node_count() as usize];
    for tile in on_it.iter().flat_map(|ground| ground.cells()) {
        node_depth[grid.node_at(tile) as usize] = 0;
    }
    for tile in map.lattice().box_rect(Cell::new(5, 5)).cells() {
        node_depth[grid.node_at(tile) as usize] = 2;
    }
    let mut segment_depth: OrderedMap<StreetId, i64> = map
        .street_network()
        .segments()
        .iter()
        .map(|segment| (segment.key(), 1))
        .collect();
    segment_depth.insert(key(2, 2, false), 0);
    segment_depth.insert(key(3, 2, false), 0);
    segment_depth.insert(key(7, 7, false), 9);
    let found = FoundCorridor {
        node_depth,
        segment_depth,
        gaps: [key(3, 3, false)].into_iter().collect(),
        junctions: vec![Cell::new(2, 2), Cell::new(3, 2), Cell::new(4, 2)],
        home_street: Some(key(2, 2, true)),
    };
    Corridor::new(found, grid, map)
}

#[test]
fn each_street_is_in_one_of_the_three_views() {
    let map = map();
    let corridor = corridor(&map, &[]);
    let view = |x, y, runs_up| corridor.view_of(&street(&map, key(x, y, runs_up)));
    assert_eq!(view(2, 2, false), View::OnTheRoute);
    // South and north from a junction the route crosses, and on east past its end: by either of a street's two ends.
    for (x, y, runs_up) in [(3, 2, true), (3, 1, true), (4, 2, false), (1, 2, false)] {
        assert_eq!(
            view(x, y, runs_up),
            View::RouteAdjacent,
            "{x} {y} {runs_up}"
        );
    }
    assert_eq!(view(6, 6, false), View::OffTheRoute);
    assert_eq!(view(2, 3, true), View::OffTheRoute);
}

#[test]
fn a_corridor_of_no_routes_has_everything_away_from_them() {
    let map = map();
    let nothing = Corridor::new(FoundCorridor::default(), grid(&map), &map);
    let on = street(&map, key(2, 2, false));
    assert_eq!(nothing.view_of(&on), View::OffTheRoute);
    assert_eq!(nothing.depth(on.tile_rect().position), Corridor::DEEP);
    assert_eq!(nothing.view_of_ground(on.tile_rect()), View::OffTheRoute);
    assert!(!nothing.carries_a_route(on.tile_rect().position));
    assert!(nothing.walked_sidewalks().is_empty());
    assert!(nothing.route_junctions().is_empty());
    assert_eq!(nothing.street_it_starts_in(), None);
}

/// Ground beyond the streets is in the view of the nearest of its tiles to the routes.
#[test]
fn ground_beyond_the_streets_is_told_its_view() {
    let map = map();
    let corridor = corridor(&map, &[]);
    let two = |at: Cell| CellRect::at(at, Cell::new(2, 2));
    let middle = |x, y, runs_up| street(&map, key(x, y, runs_up)).tile_rect().center();
    assert_eq!(
        corridor.view_of_ground(two(middle(2, 2, false))),
        View::OnTheRoute
    );
    assert_eq!(
        corridor.view_of_ground(two(middle(3, 2, true))),
        View::RouteAdjacent
    );
    let inside = map.lattice().block_rect(Cell::new(6, 6)).position;
    assert_eq!(corridor.view_of_ground(two(inside)), View::OffTheRoute);
    // From inside a block over the edge of the route's street.
    let block = map.lattice().block_rect(Cell::new(2, 2));
    assert_eq!(
        corridor.view_of_ground(two(block.position + Cell::UP)),
        View::OnTheRoute
    );
    // From inside a block down onto the route's street: the nearest tile is not the first one.
    let above = map.lattice().block_rect(Cell::new(2, 1));
    let over_its_edge = Cell::new(above.position.x, above.end().y - 1);
    assert_eq!(
        corridor.view_of_ground(two(over_its_edge)),
        View::OnTheRoute
    );
    // Route-adjacent is one step off and no more.
    let two_off = map.lattice().box_rect(Cell::new(5, 5)).position;
    assert_eq!(corridor.depth(two_off), 2);
    assert_eq!(corridor.view_of_ground(two(two_off)), View::OffTheRoute);
    assert_eq!(
        corridor.view_of_ground(CellRect::default()),
        View::OffTheRoute
    );
}

#[test]
fn a_street_is_as_deep_as_a_whole_and_other_ground_as_its_own_cell() {
    let map = map();
    let rect = street(&map, key(2, 2, false)).tile_rect();
    let west_box = map.lattice().box_rect(Cell::new(2, 2));
    let cell = map
        .route_cells()
        .rect_of(map.route_cells().cell_of(west_box.position));
    let sidewalk = CellRect::new(rect.position.x, rect.position.y, rect.size.x, 1);
    let corridor = corridor(&map, &[sidewalk, cell]);
    for tile in rect.cells() {
        assert_eq!(corridor.depth(tile), 0);
    }
    assert!(corridor.carries_a_route(rect.position));
    assert!(!corridor.carries_a_route(rect.end() - Cell::ONE));
    assert_eq!(corridor.depth(cell.position), 0);
    assert_eq!(corridor.depth(west_box.end() - Cell::ONE), Corridor::DEEP);
    // Deeper ones count as deep, and so does what is off the map.
    let far = street(&map, key(7, 7, false)).tile_rect().position;
    assert_eq!(corridor.depth(far), 3);
    assert_eq!(corridor.depth(Cell::new(-4, 2)), 3);
    assert!(!corridor.carries_a_route(Cell::new(-4, 2)));
}

#[test]
fn a_gap_is_a_street_from_end_to_end() {
    let map = map();
    let corridor = corridor(&map, &[]);
    let rect = street(&map, key(3, 3, false)).tile_rect();
    assert!(rect.cells().all(|tile| corridor.is_in_a_gap(tile)));
    assert!(!corridor.is_in_a_gap(rect.position + Cell::LEFT));
    assert!(!corridor.is_in_a_gap(street(&map, key(3, 2, false)).tile_rect().position));
    assert!(!corridor.is_in_a_gap(map.lattice().block_rect(Cell::new(3, 3)).position));
    assert_eq!(corridor.street_it_starts_in(), Some(key(2, 2, true)));
}

#[test]
fn a_sidewalk_is_walked_where_a_route_stands_on_a_tile_of_it() {
    let map = map();
    let (one, other) = (key(2, 2, false), key(3, 2, false));
    let bands = |of| {
        map.lattice()
            .sidewalk_bands(street(&map, of).tile_rect(), true)
    };
    let last_tile = bands(one)[1].end() - Cell::ONE;
    let corridor = corridor(&map, &[CellRect::at(last_tile, Cell::ONE)]);
    let walked = |of, tiles| WalkedSidewalk {
        street: of,
        tiles,
        ground: map.grid().rect_of(tiles),
    };
    // No route is on a sidewalk of the second street, so all of it is to stay free.
    assert_eq!(
        corridor.walked_sidewalks(),
        [
            walked(one, bands(one)[1]),
            walked(other, street(&map, other).tile_rect())
        ]
    );
}
