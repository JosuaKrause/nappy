//! A tree put together by hand on a map of nothing but streets: what it says of its streets and cells, what lies ahead of
//! her on it, and where the yellow curb to a courtyard ends.

use super::*;
use crate::map::today::drawn::{game_lattice, streets};

/// A finished tree of `routes`, each a branch of its own from its calm area to the doorstep: every cell but the first of
/// a route is run through. The corridor is not worked out, which is the part `routes`' to do, but for what `found` says.
fn tree_with(map: &CityMap, routes: &[Vec<Cell>], found: FoundCorridor) -> RouteTree {
    let today = Today::new(map);
    let now = CityNow { map, today: &today };
    let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
    // Of an archway's cell only the archway can be walked.
    let node_of = |cell: Cell| {
        let mut nodes = map
            .route_cells()
            .rect_of(cell)
            .cells()
            .map(|tile| grid.node_at(tile));
        nodes
            .find(|node| *node != ReachabilityGrid::NONE)
            .expect("a route is on ground")
    };
    let mut branches_of_node: OrderedMap<i64, Vec<i64>> = OrderedMap::new();
    let mut ends = CellSet::new();
    let mut run_through = CellSet::new();
    for (route, branch) in routes.iter().zip(0..) {
        for cell in route {
            let on_it = branches_of_node.get_or_insert_with(node_of(*cell), Vec::new);
            if !on_it.contains(&branch) {
                on_it.insert(0, branch);
            }
        }
        ends.insert(route[0]);
        run_through = run_through.iter().chain(&route[1..]).copied().collect();
    }
    let end_tiles = ends
        .iter()
        .filter(|cell| !run_through.has(cell))
        .flat_map(|cell| map.route_cells().rect_of(*cell).cells())
        .collect();
    let grown = GrownRoutes {
        branches: routes
            .iter()
            .map(|route| RouteBranch {
                area: Cell::ZERO,
                routes: vec![route.clone()],
            })
            .collect(),
        parents: OrderedMap::new(),
        branches_of_node,
        home_nodes: Vec::new(),
        home_street: found.home_street,
        streets: Vec::new(),
        adopted: routes.to_vec(),
        end_tiles,
    };
    let corridor = Corridor::new(found, Rc::clone(&grid), map);
    RouteTree::grown(grown, grid, corridor, map)
}

fn tree(map: &CityMap, routes: &[Vec<Cell>]) -> RouteTree {
    tree_with(map, routes, FoundCorridor::default())
}

/// The cells under `tiles`, each once, as a route holds them.
fn route(map: &CityMap, tiles: impl IntoIterator<Item = Cell>) -> Vec<Cell> {
    let mut cells: Vec<Cell> = Vec::new();
    for tile in tiles {
        let cell = map.route_cells().cell_of(tile);
        if cells.last() != Some(&cell) {
            cells.push(cell);
        }
    }
    cells
}

/// The tiles of row `y` from column `from` to column `to`, both included, in the order walked.
fn along_row(y: i32, from: i32, to: i32) -> Vec<Cell> {
    let step = if to >= from { 1 } else { -1 };
    (0..=(to - from).abs())
        .map(|n| Cell::new(from + n * step, y))
        .collect()
}

fn key(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

fn street(map: &CityMap, key: StreetId) -> Segment {
    *map.street_network().by_key(key).expect("a street")
}

// ------------------------------------------------------------------------------------ the streets of a tree ---

/// The south sidewalk of the street east of junction (3, 3), from the box at its east end to the one at its west end.
fn the_plain_route(map: &CityMap) -> Vec<Cell> {
    let rect = street(map, key(3, 3, false)).tile_rect();
    route(
        map,
        along_row(rect.end().y - 1, rect.end().x, rect.position.x - 1),
    )
}

#[test]
fn a_street_is_on_the_tree_where_a_route_runs_through_it() {
    let map = streets(&game_lattice()).finish();
    let tree = tree(&map, &[the_plain_route(&map)]);
    let on = street(&map, key(3, 3, false));
    assert!(tree.is_on_the_tree(on.key()) && tree.walks_the_street(&on));
    for segment in map.street_network().segments() {
        assert_eq!(
            tree.is_on_the_tree(segment.key()),
            segment.key() == on.key()
        );
    }
    // The whole street is marked, both sidewalks, and of a junction's box only the cells a route is on.
    for tile in on.tile_rect().cells() {
        assert!(tree.marks_the_curb_at(tile), "{tile:?}");
    }
    let rect = on.tile_rect();
    let in_the_box = Cell::new(rect.position.x - 1, rect.end().y - 1);
    assert!(tree.carries_a_route(in_the_box) && tree.marks_the_curb_at(in_the_box));
    let across_the_box = Cell::new(rect.position.x - 1, rect.position.y);
    assert!(!tree.carries_a_route(across_the_box) && !tree.marks_the_curb_at(across_the_box));
    // Along the street the route is on one sidewalk's cells alone.
    assert!(tree.carries_a_route(rect.end() - Cell::ONE));
    assert!(!tree.carries_a_route(rect.position));
    assert_eq!(tree.cells(), the_plain_route(&map));
    assert_eq!(tree.start(), map.doorstep_world_position());
}

/// The park's own street, where a route to it ends: the cell is route ground, the street is nobody's.
#[test]
fn a_street_that_holds_only_the_end_of_a_route_is_not_on_the_tree() {
    let map = streets(&game_lattice()).finish();
    let rect = street(&map, key(3, 3, false)).tile_rect();
    let south = rect.end().y - 1;
    let ends_there = route(&map, along_row(south, rect.end().x - 1, rect.end().x + 1));
    let tree = tree(&map, std::slice::from_ref(&ends_there));
    let end = Cell::new(rect.end().x - 1, south);
    assert!(!tree.is_on_the_tree(key(3, 3, false)));
    assert!(tree.carries_a_route(end) && !tree.marks_the_curb_at(end));
    let end_cell = map.route_cells().rect_of(ends_there[0]);
    assert_eq!(
        tree.end_tiles().iter().copied().collect::<Vec<_>>(),
        end_cell.cells().collect::<Vec<_>>()
    );
}

/// A cell that one route ends at and another walks on over is route ground of the second, and counting it among the end
/// tiles would take its street off the tree.
#[test]
#[cfg(debug_assertions)]
#[should_panic(expected = "a cell a route runs through")]
fn an_end_tile_that_a_route_runs_through_is_refused() {
    let map = streets(&game_lattice()).finish();
    let plain = the_plain_route(&map);
    let tree = tree(&map, std::slice::from_ref(&plain));
    let mut grown = tree.found().clone();
    grown.end_tiles = map.route_cells().rect_of(plain[1]).cells().collect();
    RouteTree::grown(grown, Rc::clone(&tree.grid), tree.corridor.clone(), &map);
}

#[test]
fn the_rim_is_the_streets_that_meet_the_tree_and_are_there() {
    let mut draft = streets(&game_lattice());
    let absent = key(3, 2, true);
    draft.mark_street_absent(absent);
    let map = draft.finish();
    let rim = tree(&map, &[the_plain_route(&map)]).rim();
    let meets = |segment: &Segment| {
        let (a, b) = (Cell::new(3, 3), Cell::new(4, 3));
        [segment.a(), segment.b()]
            .iter()
            .any(|end| [a, b].contains(end))
    };
    for segment in map.street_network().segments() {
        let is_beside = meets(segment) && segment.key() != key(3, 3, false);
        assert_eq!(
            rim.contains(&segment.key()),
            is_beside && segment.key() != absent,
            "{:?}",
            segment.key()
        );
    }
    assert_eq!(rim.len(), 5);
}

#[test]
fn an_alley_is_reached_from_either_street_its_mouths_open_onto() {
    let mut draft = streets(&game_lattice());
    for block in CellRect::new(0, 0, 8, 8).cells() {
        draft.plan_block(block, BlockPlan::of(BlockPurpose::Residential));
    }
    let map = draft.finish();
    let tree = tree(&map, &[the_plain_route(&map)]);
    let block = |x, y| map.lattice().block_rect(Cell::new(x, y));
    let up = |of: CellRect| CellRect::new(of.position.x + 3, of.position.y, 2, of.size.y);
    let across = |of: CellRect| CellRect::new(of.position.x, of.position.y + 3, of.size.x, 2);
    // The street runs along the north side of block (3, 3) and the south side of (3, 2).
    assert!(tree.reaches_the_alley(&map, up(block(3, 3))));
    assert!(tree.reaches_the_alley(&map, up(block(3, 2))));
    assert!(!tree.reaches_the_alley(&map, up(block(4, 3))));
    assert!(!tree.reaches_the_alley(&map, across(block(3, 3))));
    // And one up the screen, along the west side of block (5, 5) and the east side of (4, 5).
    let rect = street(&map, key(5, 5, true)).tile_rect();
    let runs_up = route(
        &map,
        (rect.position.y - 1..=rect.end().y).map(|y| Cell::new(rect.position.x, y)),
    );
    let tree = self::tree(&map, &[runs_up]);
    assert!(tree.reaches_the_alley(&map, across(block(5, 5))));
    assert!(tree.reaches_the_alley(&map, across(block(4, 5))));
    assert!(!tree.reaches_the_alley(&map, up(block(5, 5))));
}

#[test]
fn a_tile_names_the_branches_on_it_in_order() {
    let map = streets(&game_lattice()).finish();
    let plain = the_plain_route(&map);
    let shorter = plain[2..].to_vec();
    let tree = tree(&map, &[plain.clone(), shorter.clone(), plain[1..].to_vec()]);
    let tile = |cell: Cell| map.route_cells().rect_of(cell).position;
    assert_eq!(tree.branches_on(tile(plain[0])), [0]);
    assert_eq!(tree.branches_on(tile(plain[1])), [0, 2]);
    assert_eq!(tree.branches_on(tile(plain[2])), [0, 1, 2]);
    assert!(tree.branches_on(Cell::ZERO).is_empty());
    assert!(tree.branches_on(Cell::new(-1, -1)).is_empty());
}

#[test]
fn every_node_is_as_deep_as_it_is_steps_from_a_route() {
    let map = streets(&game_lattice()).finish();
    let plain = the_plain_route(&map);
    let tree = tree(&map, std::slice::from_ref(&plain));
    let depth_at = |tile: Cell| {
        *tree
            .node_depths()
            .get(&tree.grid.node_at(tile))
            .expect("reached")
    };
    let rect = street(&map, key(3, 3, false)).tile_rect();
    let south = Cell::new(rect.position.x, rect.end().y - 1);
    assert_eq!(depth_at(south), 0);
    // Over the road to the other sidewalk are two steps: the road's cell and the sidewalk's.
    assert_eq!(depth_at(Cell::new(rect.position.x, rect.position.y)), 2);
    let on_the_tree = tree
        .node_depths()
        .values()
        .filter(|depth| **depth == 0)
        .count();
    assert_eq!(on_the_tree, plain.len());
    assert_eq!(tree.node_depths().len() as i64, tree.grid.node_count());
}

#[test]
fn what_the_corridor_was_made_with_is_answered_as_it_was_found() {
    let map = streets(&game_lattice()).finish();
    let home = key(2, 3, false);
    let found = FoundCorridor {
        segment_depth: [(key(3, 3, false), 0), (key(4, 3, false), 1)]
            .into_iter()
            .collect(),
        gaps: [key(3, 4, false)].into_iter().collect(),
        junctions: vec![Cell::new(4, 3), Cell::new(3, 3)],
        home_street: Some(home),
        node_depth: Vec::new(),
    };
    let tree = tree_with(&map, &[the_plain_route(&map)], found.clone());
    assert_eq!(tree.junctions(), found.junctions);
    assert_eq!(tree.gaps(), [key(3, 4, false)]);
    assert_eq!(tree.segment_depths().get(&key(4, 3, false)), Some(&1));
    assert_eq!(tree.street_it_starts_in(), Some(home));
    assert_eq!(tree.corridor().found(), &found);
}

// ------------------------------------------------------------------------------------------- what is ahead ---

/// A route three streets long on one row, from east, where its calm area lies, to west.
fn long_route(map: &CityMap) -> Vec<Cell> {
    let first = street(map, key(2, 3, false)).tile_rect();
    let last = street(map, key(4, 3, false)).tile_rect();
    route(
        map,
        along_row(first.end().y - 1, last.end().x - 1, first.position.x),
    )
}

#[test]
fn the_cells_ahead_follow_the_route_the_way_she_heads() {
    let map = streets(&game_lattice()).finish();
    let route = long_route(&map);
    let tree = tree(&map, std::slice::from_ref(&route));
    let index = route.len() / 2;
    let at = tree.cell_center(route[index]) + Vec2::new(3.0, 0.0);
    let toward_the_area: Vec<Cell> = route[..index].iter().rev().copied().collect();
    let toward_home: Vec<Cell> = route[index + 1..].to_vec();
    for (heading, ahead) in [(Vec2::RIGHT, toward_the_area), (Vec2::LEFT, toward_home)] {
        let found = tree.cells_ahead(at, heading, f64::INFINITY);
        assert_eq!(found.keys().copied().collect::<Vec<_>>(), ahead);
        for (cell, distance) in found.iter() {
            assert_eq!(*distance, (tree.cell_center(*cell).x() - at.x()).abs());
        }
        // A cell exactly at the limit is still ahead of her, and nothing behind it is.
        let limit = *found.get(&ahead[3]).expect("it is ahead");
        let nearer = tree.cells_ahead(at, heading, limit);
        assert_eq!(nearer.keys().copied().collect::<Vec<_>>(), ahead[..4]);
    }
}

#[test]
fn a_place_is_ahead_by_any_distance_and_never_behind_her() {
    let map = streets(&game_lattice()).finish();
    let route = long_route(&map);
    let tree = tree(&map, std::slice::from_ref(&route));
    let index = route.len() / 2;
    let at = tree.cell_center(route[index]);
    let place = |n: usize| tree.cell_center(route[n]);
    assert!(tree.is_ahead(at, Vec2::RIGHT, place(0)));
    assert!(tree.is_ahead(at, Vec2::RIGHT, place(index - 1)));
    assert!(!tree.is_ahead(at, Vec2::RIGHT, place(index + 1)));
    assert!(!tree.is_ahead(at, Vec2::RIGHT, at));
    assert!(tree.is_ahead(at, Vec2::LEFT, place(route.len() - 1)));
    // Ground nobody stands on is ahead of nobody.
    let inside_a_house = map.lattice().block_rect(Cell::new(3, 3)).center();
    assert!(!tree.is_ahead(at, Vec2::RIGHT, map.grid().middle_of(inside_a_house)));
}

/// Off the tree the answer cannot be had: nothing is ahead, and every place counts as ahead.
#[test]
fn off_the_tree_nothing_is_ahead_and_every_place_is_left_alone() {
    let map = streets(&game_lattice()).finish();
    let route = long_route(&map);
    let tree = tree(&map, std::slice::from_ref(&route));
    let elsewhere = map
        .grid()
        .middle_of(street(&map, key(3, 6, false)).tile_rect().position);
    assert!(
        tree.cells_ahead(elsewhere, Vec2::RIGHT, f64::INFINITY)
            .is_empty()
    );
    assert!(tree.is_ahead(elsewhere, Vec2::RIGHT, tree.cell_center(route[0])));
}

/// Where two routes share a cell and part, both are ahead, and a cell of both is as far as the shorter way to it.
#[test]
fn every_route_through_her_cell_is_ahead() {
    let map = streets(&game_lattice()).finish();
    let shared = long_route(&map);
    let corner = shared.len() - 1;
    // The second goes the long way round: over the north sidewalk, to the same calm area.
    let rect = street(&map, key(4, 3, false)).tile_rect();
    let crossing = map.route_cells().rect_of(shared[6]).position;
    let mut round = vec![shared[0]];
    round.extend(route(
        &map,
        along_row(rect.position.y, rect.end().x - 1, crossing.x),
    ));
    round.push(shared[6] + Cell::UP);
    round.extend_from_slice(&shared[6..]);
    let tree = tree(&map, &[round.clone(), shared.clone()]);
    let at = tree.cell_center(shared[corner - 2]);
    let found = tree.cells_ahead(at, Vec2::RIGHT, f64::INFINITY);
    for cell in shared[..corner - 2].iter().chain(&round[..round.len() - 3]) {
        assert!(found.has(cell), "{cell:?}");
    }
    let straight = tree.cell_center(shared[0]).x() - at.x();
    assert_eq!(found.get(&shared[0]), Some(&straight));
}

/// The way she heads is read over the next cells and not from the one beside her: a step to the side does not turn it.
#[test]
fn a_wiggle_of_the_route_does_not_turn_the_way_round() {
    let map = streets(&game_lattice()).finish();
    let long = long_route(&map);
    // At the end toward the area the route goes one cell back west on the sidewalk's other row before it goes on.
    let index = 12;
    let side = long[index] + Cell::UP;
    let mut route = long[..index - 1].to_vec();
    route.extend([long[index - 1] + Cell::UP, side]);
    route.extend_from_slice(&long[index..]);
    let tree = tree(&map, std::slice::from_ref(&route));
    let at = tree.cell_center(long[index]);
    let found = tree.cells_ahead(at, Vec2::RIGHT, f64::INFINITY);
    assert_eq!(found.keys().next(), Some(&side));
    assert!(found.has(&route[0]));
    assert!(!found.has(&long[index + 1]));
}

/// Heading straight across the route she is as near one way as the other, and what is ahead lies toward the calm.
#[test]
fn between_two_ways_as_near_the_one_to_the_calm_area_is_ahead() {
    let map = streets(&game_lattice()).finish();
    let route = long_route(&map);
    let tree = tree(&map, std::slice::from_ref(&route));
    let at = tree.cell_center(route[10]);
    for heading in [Vec2::UP, Vec2::DOWN, Vec2::ZERO] {
        let found = tree.cells_ahead(at, heading, f64::INFINITY);
        assert_eq!(found.keys().next(), Some(&route[9]), "{heading:?}");
        assert_eq!(found.len(), 10);
    }
}

/// Which way she heads is read from the eighth cell of the route each way, neither nearer nor further: a way that winds back
/// under her and comes out on the side she heads for is hers from the eighth cell on.
#[test]
fn the_way_she_heads_is_read_from_the_eighth_cell() {
    let mut draft = streets(&game_lattice());
    draft.fill_rect(
        CellRect::at(Cell::ZERO, game_lattice().map_tiles()),
        TileType::Sidewalk,
    );
    let map = draft.finish();
    let from = Cell::new(30, 30);
    let (left, right, up) = (Cell::LEFT, Cell::RIGHT, Cell::UP);
    let winding = |ups: usize| {
        // Two to the left, up, and back over her: beside her after two more than `ups` and two, then on to the right.
        let mut steps = vec![left, left];
        steps.extend(vec![up; ups]);
        steps.extend([right, right, right, right]);
        let mut at = from;
        let mut cells: Vec<Cell> = steps
            .into_iter()
            .map(|step| {
                at += step;
                at
            })
            .collect();
        cells.reverse();
        cells.push(from);
        // The other way leads down and a little to the right.
        cells.push(from + right);
        cells.extend((1..9).map(|n| from + right + Cell::DOWN * n));
        cells
    };
    for (ups, leads_up) in [(3, true), (4, false)] {
        let tree = tree(&map, &[winding(ups)]);
        let found = tree.cells_ahead(tree.cell_center(from), Vec2::RIGHT, f64::INFINITY);
        assert_eq!(found.has(&(from + left)), leads_up, "{ups}");
        assert_eq!(found.has(&(from + right)), !leads_up, "{ups}");
    }
}

/// A way that is back on her own cell after eight says nothing of where it leads, so the other is ahead whatever she heads.
#[test]
fn a_way_that_comes_back_to_her_cell_is_not_one_she_heads_for() {
    let map = streets(&game_lattice()).finish();
    let long = long_route(&map);
    let round = [&long[7..12], &[long[10], long[9], long[8]]].concat();
    let mut route = [&long[..7], &round].concat();
    route.push(long[7]);
    let tree = tree(&map, &[route]);
    let at = tree.cell_center(long[7]);
    let found = tree.cells_ahead(at, Vec2::LEFT, f64::INFINITY);
    assert_eq!(found.keys().next(), Some(&long[6]));
    assert!(!found.has(&long[8]));
}

#[test]
fn a_route_of_one_cell_leads_nowhere() {
    let map = streets(&game_lattice()).finish();
    let cell = long_route(&map)[4];
    let tree = tree(&map, &[vec![cell]]);
    assert!(
        tree.cells_ahead(tree.cell_center(cell), Vec2::RIGHT, f64::INFINITY)
            .is_empty()
    );
}

// ------------------------------------------------------------------------------------ the curb to a court ---

/// The block with the court, whose archway opens north, and the one across the street, whose archway opens south.
const BLOCK: Cell = Cell::new(3, 3);
const ACROSS: Cell = Cell::new(3, 2);
const ARCHWAY_DEPTH: i32 = 2;
const COURT: i32 = 3;

/// The archway of the court of `BLOCK`, one tile wide, in the middle of the block's north side.
fn archway(lattice: &StreetLattice) -> CellRect {
    let block = lattice.block_rect(BLOCK);
    let x = block.position.x + block.size.x / 2;
    CellRect::new(x, block.position.y, 1, ARCHWAY_DEPTH)
}

/// The archway of the court of `ACROSS`, two tiles east of the other.
fn archway_across(lattice: &StreetLattice) -> CellRect {
    let x = archway(lattice).position.x + 2;
    let y = lattice.block_rect(ACROSS).end().y - ARCHWAY_DEPTH;
    CellRect::new(x, y, 1, ARCHWAY_DEPTH)
}

fn carve(draft: &mut CityDraft, block: Cell, archway: CellRect) {
    let court_y = if block == BLOCK {
        archway.end().y
    } else {
        archway.position.y - COURT
    };
    let court = CellRect::new(archway.position.x - COURT / 2, court_y, COURT, COURT);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(court);
    layout.carve_passage(archway);
    draft.carve_block(block, layout);
    draft.fill_rect(court, TileType::Courtyard);
    draft.fill_rect(archway, TileType::Alley);
}

/// A map with the court behind `archway` in `BLOCK`.
fn map_with(archway: CellRect) -> CityMap {
    let mut draft = streets(&game_lattice());
    carve(&mut draft, BLOCK, archway);
    draft.finish()
}

/// The way out of `archway` onto the sidewalk beside its block and along it into the box at the street's west end where
/// `west`, at its east end where not.
fn way_out(map: &CityMap, archway: CellRect, west: bool, across: bool) -> Vec<Cell> {
    let rect = street(map, key(3, 3, false)).tile_rect();
    let (sidewalk, door) = if across {
        (rect.position.y, archway.end().y - 1)
    } else {
        (rect.end().y - 1, archway.position.y)
    };
    let end = if west {
        rect.position.x - 1
    } else {
        rect.end().x
    };
    let mut tiles = vec![Cell::new(archway.position.x, door)];
    tiles.extend(along_row(sidewalk, archway.position.x, end));
    route(map, tiles)
}

/// The columns of the street left plain, which its two sidewalks have to agree on.
fn plain_columns(map: &CityMap, ways: &[Vec<Cell>]) -> Vec<i32> {
    let tree = tree(map, ways);
    let rect = street(map, key(3, 3, false)).tile_rect();
    (rect.position.x..rect.end().x)
        .filter(|x| {
            let is_plain = !tree.marks_the_curb_at(Cell::new(*x, rect.end().y - 1));
            let across = !tree.marks_the_curb_at(Cell::new(*x, rect.position.y));
            assert_eq!(is_plain, across, "column {x}");
            is_plain
        })
        .collect()
}

fn columns(from: i32, past: i32) -> Vec<i32> {
    (from..past).collect()
}

#[test]
fn the_yellow_ends_at_the_far_jamb_from_the_end_the_route_leaves_by() {
    let archway = archway(&game_lattice());
    let map = map_with(archway);
    let rect = street(&map, key(3, 3, false)).tile_rect();
    let west = plain_columns(&map, &[way_out(&map, archway, true, false)]);
    assert_eq!(west, columns(archway.end().x, rect.end().x));
    let east = plain_columns(&map, &[way_out(&map, archway, false, false)]);
    assert_eq!(east, columns(rect.position.x, archway.position.x));
}

#[test]
fn a_route_that_runs_on_keeps_the_street_whole() {
    let archway = archway(&game_lattice());
    let map = map_with(archway);
    let rect = street(&map, key(3, 3, false)).tile_rect();
    let turning = way_out(&map, archway, true, false);
    for sidewalk in [rect.end().y - 1, rect.position.y] {
        let passing = route(&map, along_row(sidewalk, rect.position.x - 1, rect.end().x));
        assert!(plain_columns(&map, &[turning.clone(), passing]).is_empty());
    }
    // And the court's own route, where it goes past its archway the other way before it turns back.
    let mut own = way_out(&map, archway, false, false)[..4].to_vec();
    own.extend(route(
        &map,
        along_row(rect.position.y, archway.position.x + 5, rect.position.x - 1),
    ));
    assert!(plain_columns(&map, &[own]).is_empty());
}

#[test]
fn a_route_that_stops_short_of_the_jamb_changes_nothing() {
    let archway = archway(&game_lattice());
    let map = map_with(archway);
    let rect = street(&map, key(3, 3, false)).tile_rect();
    let short = route(
        &map,
        along_row(rect.position.y, rect.position.x - 1, archway.position.x - 2),
    );
    let plain = plain_columns(&map, &[way_out(&map, archway, true, false), short]);
    assert_eq!(plain, columns(archway.end().x, rect.end().x));
}

/// A route that walks up to the archway's far jamb and no further, where a cell ends just there.
#[test]
fn a_route_that_stops_at_the_jamb_changes_nothing() {
    let lattice = game_lattice();
    let rect = street(&streets(&lattice).finish(), key(3, 3, false)).tile_rect();
    let y = lattice.block_rect(BLOCK).position.y;
    for west in [true, false] {
        let x = rect.position.x + if west { 5 } else { 4 };
        let archway = CellRect::new(x, y, 1, ARCHWAY_DEPTH);
        let map = map_with(archway);
        let from = if west {
            rect.position.x - 1
        } else {
            rect.end().x
        };
        let up_to_it = route(&map, along_row(rect.position.y, from, x));
        let plain = plain_columns(&map, &[way_out(&map, archway, west, false), up_to_it]);
        let beyond = if west {
            columns(x + 1, rect.end().x)
        } else {
            columns(rect.position.x, x)
        };
        assert_eq!(plain, beyond);
    }
}

#[test]
fn routes_from_both_ends_keep_the_street_whole() {
    let archway = archway(&game_lattice());
    let map = map_with(archway);
    let both = [true, false].map(|west| way_out(&map, archway, west, false));
    assert!(plain_columns(&map, &both).is_empty());
}

#[test]
fn two_courts_on_one_street_reach_to_the_farther_archway() {
    let lattice = game_lattice();
    let (near, far) = (archway(&lattice), archway_across(&lattice));
    let mut draft = streets(&lattice);
    carve(&mut draft, BLOCK, near);
    carve(&mut draft, ACROSS, far);
    let map = draft.finish();
    let rect = street(&map, key(3, 3, false)).tile_rect();
    for west in [true, false] {
        let ways = [
            way_out(&map, near, west, false),
            way_out(&map, far, west, true),
        ];
        let plain = if west {
            columns(far.end().x, rect.end().x)
        } else {
            columns(rect.position.x, near.position.x)
        };
        assert_eq!(plain_columns(&map, &ways), plain);
        let [one, other] = ways;
        assert_eq!(
            plain_columns(&map, &[other, one]),
            plain,
            "in the other order"
        );
    }
}

/// An archway a tile in from a corner stands in the street's first or last cell, so the cell the court's route turns in by
/// is also the only one past the jamb that a route walking the whole street has there: what the court's route is excused,
/// the passing one walks.
#[test]
fn a_route_passing_an_archway_in_an_end_cell_keeps_the_street_whole() {
    let lattice = game_lattice();
    let rect = street(&streets(&lattice).finish(), key(3, 3, false)).tile_rect();
    for in_the_last_cell in [true, false] {
        let x = if in_the_last_cell {
            rect.end().x - 2
        } else {
            rect.position.x + 1
        };
        let archway = CellRect::new(x, lattice.block_rect(BLOCK).position.y, 1, ARCHWAY_DEPTH);
        let map = map_with(archway);
        let turning = way_out(&map, archway, in_the_last_cell, false);
        let beyond = if in_the_last_cell {
            columns(archway.end().x, rect.end().x)
        } else {
            columns(rect.position.x, archway.position.x)
        };
        assert_eq!(plain_columns(&map, std::slice::from_ref(&turning)), beyond);
        for sidewalk in [rect.end().y - 1, rect.position.y] {
            let passing = route(&map, along_row(sidewalk, rect.position.x - 1, rect.end().x));
            assert!(plain_columns(&map, &[turning.clone(), passing]).is_empty());
        }
    }
}

/// A way that begins off the streets anywhere else and joins this street partway along it, and one that never leaves the
/// street its archway opens onto, say nothing of where the yellow ends.
#[test]
fn a_route_that_does_not_turn_in_at_an_archway_cuts_nothing() {
    let lattice = game_lattice();
    let archway = archway(&lattice);
    let map = map_with(archway);
    let rect = street(&map, key(3, 3, false)).tile_rect();
    let above = Cell::new(rect.position.x + 2, rect.position.y - 1);
    let mut tiles = vec![above];
    tiles.extend(along_row(rect.position.y, above.x, rect.position.x - 1));
    let from_elsewhere = route(&map, tiles);
    assert!(
        ArchwayTintEnd::of(&map, &[from_elsewhere], &CellSet::new())
            .plain
            .is_empty()
    );
    let mut stays = way_out(&map, archway, true, false);
    stays.pop();
    assert!(plain_columns(&map, &[stays]).is_empty());
}
