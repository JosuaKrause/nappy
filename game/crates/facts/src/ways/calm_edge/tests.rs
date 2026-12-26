//! The edge of a one-block park, of courts and of parks shut along their sides, on a map of nothing but streets.

use super::*;
use crate::map::today::drawn::{game_lattice, streets};
use std::collections::BTreeSet;

const BLOCK: Cell = Cell::new(3, 3);
/// How many tiles wide a route cell is along a block.
const ACROSS_A_BLOCK: i64 = 2;
const SIDES: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

fn corners() -> [Cell; 4] {
    [
        BLOCK,
        BLOCK + Cell::RIGHT,
        BLOCK + Cell::DOWN,
        BLOCK + Cell::ONE,
    ]
}

/// How many cells the edge of a one-block park holds: those along its four sides.
fn edge_cells() -> usize {
    let lattice = game_lattice();
    let a_side = |block: i64| (block / ACROSS_A_BLOCK) as usize;
    2 * (a_side(lattice.up().block()) + a_side(lattice.across().block()))
}

fn block_rect() -> CellRect {
    game_lattice().block_rect(BLOCK)
}

fn park() -> CityDraft {
    let mut draft = streets(&game_lattice());
    draft.fill_rect(block_rect(), TileType::Park);
    draft
}

fn side(rect: CellRect, out: Cell) -> CellRect {
    let mut from = rect.position;
    if out == Cell::RIGHT {
        from.x = rect.end().x - 1;
    } else if out == Cell::DOWN {
        from.y = rect.end().y - 1;
    }
    let size = if out.y != 0 {
        Cell::new(rect.size.x, 1)
    } else {
        Cell::new(1, rect.size.y)
    };
    CellRect::at(from, size)
}

/// The tiles of `rect`'s side `out` across from the sidewalk cell that holds its middle: a gap one cell wide.
fn middle_of(map: &CityMap, rect: CellRect, out: Cell) -> CellRect {
    let side = side(rect, out);
    let cell = map
        .route_cells()
        .rect_of(map.route_cells().cell_of(side.center() + out));
    if out.y != 0 {
        CellRect::new(cell.position.x, side.position.y, cell.size.x, 1)
    } else {
        CellRect::new(side.position.x, cell.position.y, 1, cell.size.y)
    }
}

/// Shuts `rect`'s sides but for a gap in the middle of each side in `gaps`, with statues' footings.
fn shut_the_sides(draft: &mut CityDraft, rect: CellRect, gaps: &[Cell]) {
    let mut solid = Vec::new();
    for out in SIDES {
        let side = side(rect, out);
        if !gaps.contains(&out) {
            solid.push(side);
            continue;
        }
        let gap = middle_of(draft.laid(), rect, out);
        if out.y != 0 {
            solid.push(CellRect::at(
                side.position,
                Cell::new(gap.position.x - side.position.x, 1),
            ));
            solid.push(CellRect::new(
                gap.end().x,
                side.position.y,
                side.end().x - gap.end().x,
                1,
            ));
        } else {
            solid.push(CellRect::at(
                side.position,
                Cell::new(1, gap.position.y - side.position.y),
            ));
            solid.push(CellRect::new(
                side.position.x,
                gap.end().y,
                1,
                side.end().y - gap.end().y,
            ));
        }
    }
    for (i, rect) in solid.into_iter().enumerate() {
        let mut layout = BlockLayout::new();
        layout.carve_monument(rect, Monument::Statue);
        draft.carve_block(Cell::new(i as i32, 0), layout);
    }
    draft.index_posts();
}

fn openings(edge: &CalmEdge) -> Vec<Opening> {
    edge.ways_in()
        .iter()
        .flat_map(|way| SIDES.iter().flat_map(|&out| way.openings_on(out)))
        .collect()
}

fn touching_tiles(map: &CityMap, edge: &CalmEdge) -> Vec<Cell> {
    let around = game_lattice().with_the_streets_round(block_rect()).grow(2);
    map.rect_tiles(around)
        .into_iter()
        .filter(|&tile| edge.touches(tile))
        .collect()
}

#[test]
fn the_edge_of_a_block_park_is_the_sidewalk_along_its_four_sides() {
    let draft = park();
    let map = draft.laid();
    let rect = block_rect();
    let edge = CalmEdge::of(map, rect);
    let touching = touching_tiles(map, &edge);
    let cells: BTreeSet<Cell> = touching
        .iter()
        .map(|&tile| map.route_cells().cell_of(tile))
        .collect();
    assert_eq!(cells.len(), edge_cells());
    let lattice = game_lattice();
    assert!(
        touching
            .iter()
            .all(|&tile| lattice.junction_at(tile) == Cell::new(-1, -1))
    );
    assert!(
        touching
            .iter()
            .all(|&tile| map.laid_tile(tile) == TileType::Sidewalk)
    );
    let west = rect.position.x - 1;
    let row = rect.position.y + 3;
    assert!(edge.touches(Cell::new(west, row)) && edge.touches(Cell::new(west - 1, row)));
    assert!(!edge.touches(Cell::new(west - 4, row)));
    assert!(!edge.touches(Cell::new(west - 2, row)));
    assert!(!edge.touches(rect.position + Cell::new(3, 3)));
}

#[test]
fn an_end_cell_is_beside_a_corner_box_on_each_of_its_two_streets() {
    let draft = park();
    let edge = CalmEdge::of(draft.laid(), block_rect());
    for corner in corners() {
        let cells = edge.end_cells_at(corner);
        assert_eq!(cells.len(), 2, "{corner:?}");
        let around = game_lattice().box_rect(corner);
        for cell in cells {
            let rect = draft.laid().route_cells().rect_of(cell);
            assert!(!rect.intersects(around) && rect.grow(1).intersects(around));
            assert!(edge.touches(rect.position));
        }
    }
    assert!(edge.end_cells_at(BLOCK + Cell::new(-1, -1)).is_empty());
}

#[test]
fn the_streets_and_junctions_of_a_block_park() {
    let draft = park();
    let map = draft.laid();
    let edge = CalmEdge::of(map, block_rect());
    let expected: BTreeSet<StreetId> = [
        BlockSide::North,
        BlockSide::South,
        BlockSide::West,
        BlockSide::East,
    ]
    .into_iter()
    .filter_map(|side| map.street_network().beside_block(BLOCK, side))
    .map(Segment::key)
    .collect();
    assert_eq!(edge.streets().len(), 4);
    assert!(edge.streets().iter().all(|key| expected.contains(key)));
    let found: BTreeSet<Cell> = edge.junctions().iter().copied().collect();
    assert!(edge.junctions().len() == 4 && found == corners().into_iter().collect());
    assert_eq!(edge.cells().len(), edge_cells());
}

#[test]
fn ground_nobody_can_walk_is_no_edge() {
    let mut draft = park();
    let rect = block_rect();
    let cell_tiles = CellRect::new(rect.position.x - 2, rect.position.y + 2, 2, 2);
    draft.fill_rect(cell_tiles, TileType::Building);
    let edge = CalmEdge::of(draft.laid(), rect);
    let lattice = game_lattice();
    let touching = 2 * (lattice.up().block() + lattice.across().block()) * 2 - cell_tiles.area();
    assert!(!edge.touches(cell_tiles.position));
    assert_eq!(touching_tiles(draft.laid(), &edge).len() as i64, touching);
}

#[test]
fn an_open_park_has_one_way_in_its_whole_edge() {
    let draft = park();
    let edge = CalmEdge::of(draft.laid(), block_rect());
    assert_eq!(edge.ways_in().len(), 1);
    let openings = openings(&edge);
    assert_eq!(openings.len(), 4);
    for opening in openings {
        assert_eq!(opening.strip(), side(block_rect(), opening.outward()));
        assert!(opening.start_turns_a_corner() && opening.end_turns_a_corner());
    }
}

#[test]
fn a_court_is_entered_at_its_archway_and_nowhere_else() {
    let mut draft = streets(&game_lattice());
    let block = block_rect();
    let court = block.grow(-3);
    let archway = CellRect::new(
        court.position.x + 1,
        court.end().y,
        2,
        block.end().y - court.end().y,
    );
    draft.fill_rect(court, TileType::Courtyard);
    draft.fill_rect(archway, TileType::Alley);
    let edge = CalmEdge::of(draft.laid(), court);
    let openings = openings(&edge);
    assert!(edge.ways_in().len() == 1 && openings.len() == 1);
    assert_eq!(openings[0].outward(), Cell::DOWN);
    assert_eq!(
        openings[0].strip(),
        CellRect::at(archway.position + Cell::UP, Cell::new(2, 1))
    );
    assert!(!openings[0].start_turns_a_corner() && !openings[0].end_turns_a_corner());
    assert_eq!(
        edge.frontage(),
        [archway.position, archway.position + Cell::RIGHT]
    );
    assert!(edge.streets().is_empty());
    for corner in corners() {
        assert!(edge.end_cells_at(corner).is_empty());
    }
}

/// A court in a lot of four blocks, whose own streets the lot took in, two tiles in from the lot's north-west corner
/// and ending at `court_end`, with its archway two tiles wide going south from `from_x` to the lot's edge.
fn court_of_four_blocks(court_end: Cell, from_x: i32) -> (CityDraft, CalmEdge, CellRect) {
    let mut draft = streets(&game_lattice());
    let lot = game_lattice().blocks_rect(CellRect::at(BLOCK, Cell::new(2, 2)));
    draft.fill_rect(lot, TileType::Building);
    let absorbed: Vec<StreetId> = [
        (BLOCK, BlockSide::South),
        (BLOCK, BlockSide::East),
        (BLOCK + Cell::ONE, BlockSide::North),
        (BLOCK + Cell::ONE, BlockSide::West),
    ]
    .into_iter()
    .filter_map(|(block, side)| draft.laid().street_network().beside_block(block, side))
    .map(Segment::key)
    .collect();
    assert_eq!(absorbed.len(), 4);
    for key in absorbed {
        draft.mark_street_absent(key);
    }
    let position = lot.position + Cell::new(2, 2);
    let court = CellRect::at(position, court_end - position);
    draft.fill_rect(court, TileType::Courtyard);
    let archway = CellRect::new(from_x, court.end().y, 2, lot.end().y - court.end().y);
    draft.fill_rect(archway, TileType::Alley);
    let edge = CalmEdge::of(draft.laid(), court);
    (draft, edge, court)
}

#[test]
fn a_court_of_four_blocks_ends_no_route_at_the_junction_it_took_in() {
    let middle = BLOCK + Cell::ONE;
    let around = game_lattice().box_rect(middle);
    let far = game_lattice().block_rect(BLOCK).position.x + 2;
    for from_x in [around.position.x, far] {
        let (draft, edge, _) = court_of_four_blocks(around.center(), from_x);
        let in_the_box = from_x == around.position.x;
        assert!(!edge.frontage().is_empty() && edge.streets().is_empty());
        assert_eq!(edge.junctions().contains(&middle), in_the_box);
        for junction in [middle, BLOCK, BLOCK + Cell::new(2, 2)] {
            assert!(edge.end_cells_at(junction).is_empty(), "{junction:?}");
        }
        let network = draft.laid().street_network();
        assert!(
            network
                .at_junction(middle)
                .iter()
                .all(|street| !draft.laid().has_street(street.key()))
        );
    }
}

#[test]
fn a_court_opening_into_a_junction_box_ends_a_route_there_if_it_has_a_street() {
    let junction = BLOCK + Cell::new(1, 2);
    let around = game_lattice().box_rect(junction);
    let lot = game_lattice().blocks_rect(CellRect::at(BLOCK, Cell::new(2, 2)));
    let court_end = lot.end() - Cell::new(2, 2);
    let (mut draft, edge, court) = court_of_four_blocks(court_end, around.position.x);
    let archway_cell = draft
        .laid()
        .route_cells()
        .cell_of(Cell::new(around.position.x, court_end.y));
    assert!(edge.streets().is_empty() && !edge.junctions().contains(&junction));
    assert!(
        draft
            .laid()
            .route_cells()
            .rect_of(archway_cell)
            .grow(1)
            .intersects(around)
    );
    assert_eq!(edge.end_cells_at(junction), [archway_cell]);
    let keys: Vec<StreetId> = draft
        .laid()
        .street_network()
        .at_junction(junction)
        .iter()
        .map(Segment::key)
        .collect();
    for key in keys {
        draft.mark_street_absent(key);
    }
    let cut_off = CalmEdge::of(draft.laid(), court);
    assert!(cut_off.end_cells_at(junction).is_empty());
}

fn threshold(map: &CityMap, gap: CellRect, out: Cell) -> Cell {
    map.route_cells().cell_of(gap.position + out)
}

#[test]
fn a_park_with_two_ways_in_ends_routes_at_a_way_in() {
    let mut draft = park();
    let rect = block_rect();
    shut_the_sides(&mut draft, rect, &[Cell::UP, Cell::LEFT]);
    let map = draft.laid();
    let edge = CalmEdge::of(map, rect);
    let open = CalmEdge::of(park().laid(), rect);
    assert!(edge.cells() == open.cells() && edge.streets() == open.streets());
    assert_eq!(edge.junctions(), open.junctions());
    assert_eq!(edge.ways_in().len(), 2);
    for opening in openings(&edge) {
        assert_eq!(opening.strip(), middle_of(map, rect, opening.outward()));
        assert!(!opening.start_turns_a_corner() && !opening.end_turns_a_corner());
    }
    let north = threshold(map, middle_of(map, rect, Cell::UP), Cell::UP);
    let west = threshold(map, middle_of(map, rect, Cell::LEFT), Cell::LEFT);
    assert_eq!(edge.end_cells_at(BLOCK), [north, west]);
    assert_eq!(edge.end_cells_at(BLOCK + Cell::RIGHT), [north]);
    assert_eq!(edge.end_cells_at(BLOCK + Cell::DOWN), [west]);
    assert!(edge.end_cells_at(BLOCK + Cell::ONE).is_empty());
}

#[test]
fn a_park_with_four_ways_in_ends_a_route_at_one_of_two_at_each_corner() {
    let mut draft = park();
    shut_the_sides(&mut draft, block_rect(), &SIDES);
    let edge = CalmEdge::of(draft.laid(), block_rect());
    assert_eq!(edge.ways_in().len(), 4);
    for corner in corners() {
        assert_eq!(edge.end_cells_at(corner).len(), 2);
    }
}

#[test]
fn a_long_park_with_a_way_in_where_a_street_ends_against_it() {
    let mut draft = streets(&game_lattice());
    let rect = game_lattice().blocks_rect(CellRect::at(BLOCK, Cell::new(2, 1)));
    draft.fill_rect(rect, TileType::Park);
    draft.mark_street_absent(StreetId {
        junction: Cell::new(BLOCK.x + 1, BLOCK.y),
        runs_up: true,
    });
    shut_the_sides(&mut draft, rect, &[Cell::DOWN]);
    let map = draft.laid();
    let edge = CalmEdge::of(map, rect);
    assert_eq!(edge.ways_in().len(), 1);
    let threshold = threshold(map, middle_of(map, rect, Cell::DOWN), Cell::DOWN);
    let against_it = BLOCK + Cell::ONE;
    assert!(
        game_lattice()
            .box_rect(against_it)
            .intersects(map.route_cells().rect_of(threshold))
    );
    for junction in [against_it, BLOCK + Cell::DOWN, BLOCK + Cell::new(2, 1)] {
        assert_eq!(edge.end_cells_at(junction), [threshold], "{junction:?}");
    }
    assert!(edge.end_cells_at(BLOCK).is_empty());
}

#[test]
fn the_edge_is_the_same_whatever_the_block_is_today() {
    let mut draft = park();
    let rect = block_rect();
    shut_the_sides(&mut draft, rect, &[Cell::UP, Cell::LEFT]);
    let calm = CalmEdge::of(draft.laid(), rect);
    draft.fill_rect(rect, CityMap::open_tile_for(BlockPurpose::Requisitioned));
    let taken = CalmEdge::of(draft.laid(), rect);
    assert!(taken.cells() == calm.cells() && taken.frontage() == calm.frontage());
    assert_eq!(taken.junctions(), calm.junctions());
    let strips =
        |edge: &CalmEdge| -> Vec<CellRect> { openings(edge).iter().map(Opening::strip).collect() };
    assert_eq!(strips(&taken), strips(&calm));
    assert_eq!(taken.ways_in().len(), 2);
}

#[test]
fn the_ground_beside_a_tile_is_found_east_west_north_and_south() {
    let draft = streets(&game_lattice());
    let tile = block_rect().position - Cell::new(2, 2);
    let edge = CalmEdge::of(draft.laid(), CellRect::at(tile, Cell::ONE));
    let around: Vec<Cell> = [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN]
        .into_iter()
        .map(|step| tile + step)
        .collect();
    assert_eq!(edge.frontage(), around);
}

/// Stands a statue's footing on each of `tiles`.
fn stop(draft: &mut CityDraft, tiles: &[Cell]) {
    for (i, &tile) in tiles.iter().enumerate() {
        let mut layout = BlockLayout::new();
        layout.carve_monument(CellRect::at(tile, Cell::ONE), Monument::Statue);
        draft.carve_block(Cell::new(i as i32, 0), layout);
    }
    draft.index_posts();
}

fn strips_on(way: &CalmEntrance, out: Cell) -> Vec<(CellRect, bool, bool)> {
    way.openings_on(out)
        .iter()
        .map(|opening| {
            (
                opening.strip(),
                opening.start_turns_a_corner(),
                opening.end_turns_a_corner(),
            )
        })
        .collect()
}

#[test]
fn a_way_in_goes_on_round_the_corners_and_names_its_stretches_from_north_to_south() {
    let rect = block_rect();
    let middle = rect.position.y + rect.size.y / 2;
    let mut draft = park();
    stop(&mut draft, &[Cell::new(rect.position.x, middle)]);
    let edge = CalmEdge::of(draft.laid(), rect);
    assert_eq!(edge.ways_in().len(), 1);
    let north = CellRect::new(
        rect.position.x,
        rect.position.y,
        1,
        middle - rect.position.y,
    );
    let south = CellRect::new(rect.position.x, middle + 1, 1, rect.end().y - middle - 1);
    assert_eq!(
        strips_on(&edge.ways_in()[0], Cell::LEFT),
        [(north, true, false), (south, false, true)]
    );
}

#[test]
fn two_ways_in_are_named_in_the_reading_order_of_their_first_tiles() {
    let rect = block_rect();
    let middle = rect.position + Cell::new(rect.size.x / 2, rect.size.y / 2);
    let mut draft = park();
    stop(
        &mut draft,
        &[
            Cell::new(rect.position.x, middle.y),
            Cell::new(middle.x, rect.end().y - 1),
        ],
    );
    let edge = CalmEdge::of(draft.laid(), rect);
    let ways = edge.ways_in();
    assert_eq!(ways.len(), 2);
    assert!(!ways[0].openings_on(Cell::UP).is_empty());
    assert!(ways[1].openings_on(Cell::UP).is_empty());
    assert_eq!(ways[1].openings_on(Cell::DOWN).len(), 1);
}

#[test]
fn a_stretch_that_does_not_reach_the_corner_turns_none() {
    let rect = block_rect();
    let mut draft = park();
    // The sidewalk east of the north-east corner tile is a wall: the corner is open to the north alone.
    draft.set_tile(Cell::new(rect.end().x, rect.position.y), TileType::Building);
    let edge = CalmEdge::of(draft.laid(), rect);
    let north = openings(&edge)
        .into_iter()
        .find(|opening| opening.outward() == Cell::UP)
        .expect("the north side is open");
    assert!(north.start_turns_a_corner() && !north.end_turns_a_corner());
}

/// The court of the block, `inset` tiles in from its sides, with its archway two tiles wide going south.
fn court(inset: i32) -> (CityDraft, CellRect) {
    let mut draft = streets(&game_lattice());
    let block = block_rect();
    draft.fill_rect(block, TileType::Building);
    let court = block.grow(-inset);
    let archway = CellRect::new(
        court.position.x + 1,
        court.end().y,
        2,
        block.end().y - court.end().y,
    );
    draft.fill_rect(court, TileType::Courtyard);
    draft.fill_rect(archway, TileType::Alley);
    (draft, court)
}

#[test]
fn the_tile_a_route_goes_on_to_is_in_another_cell_than_the_one_it_ends_on() {
    for inset in [1, 2, 3, 4] {
        let (draft, court) = court(inset);
        let map = draft.laid();
        let edge = CalmEdge::of(map, court);
        for &cell in edge.cells() {
            let inside = edge.tile_inside_from(cell);
            if inside != Cell::new(-1, -1) {
                assert!(court.has_cell(inside), "{inset}");
                assert_ne!(map.route_cells().cell_of(inside), cell, "{inset}");
            }
        }
    }
}

#[test]
fn a_court_one_tile_inside_its_block_ends_no_route_at_the_corners() {
    let (draft, court) = court(1);
    let edge = CalmEdge::of(draft.laid(), court);
    for corner in corners() {
        assert!(edge.end_cells_at(corner).is_empty(), "{corner:?}");
    }
}

#[test]
fn of_two_ways_in_as_near_to_a_junction_the_first_ends_the_route() {
    let mut draft = streets(&game_lattice());
    let rect = game_lattice().blocks_rect(CellRect::at(BLOCK, Cell::new(2, 1)));
    draft.fill_rect(rect, TileType::Park);
    draft.mark_street_absent(StreetId {
        junction: Cell::new(BLOCK.x + 1, BLOCK.y),
        runs_up: true,
    });
    let against_it = BLOCK + Cell::ONE;
    let around = game_lattice().box_rect(against_it);
    let row = rect.end().y;
    let cell_at = |x: i32| draft.laid().route_cells().cell_of(Cell::new(x, row));
    let cell_rect = |cell: Cell| draft.laid().route_cells().rect_of(cell);
    // A cell of sidewalk as far before the box as another is past it.
    let west = cell_rect(cell_at(around.position.x - 7));
    let gap = around.position.x - west.end().x;
    let east = cell_rect(cell_at(around.end().x + gap));
    assert_eq!(east.position.x - around.end().x, gap);
    let in_front = [cell_at(west.position.x), cell_at(east.position.x)];
    let mut shut: Vec<CellRect> = SIDES
        .iter()
        .filter(|&&out| out != Cell::DOWN)
        .map(|&out| side(rect, out))
        .collect();
    let y = rect.end().y - 1;
    let mut from = rect.position.x;
    for open in [west, east] {
        shut.push(CellRect::new(from, y, open.position.x - from, 1));
        from = open.end().x;
    }
    shut.push(CellRect::new(from, y, rect.end().x - from, 1));
    for (i, solid) in shut.into_iter().enumerate() {
        let mut layout = BlockLayout::new();
        layout.carve_monument(solid, Monument::Statue);
        draft.carve_block(Cell::new(i as i32, 0), layout);
    }
    draft.index_posts();
    let edge = CalmEdge::of(draft.laid(), rect);
    assert_eq!(edge.ways_in().len(), 2);
    assert_eq!(edge.end_cells_at(against_it), [in_front[0]]);
}

#[test]
fn the_stretches_of_a_side_are_named_from_west_to_east_though_the_way_in_goes_round_from_the_east()
{
    let rect = block_rect();
    let middle = rect.position.x + rect.size.x / 2;
    let mut draft = park();
    stop(&mut draft, &[Cell::new(middle, rect.position.y)]);
    let edge = CalmEdge::of(draft.laid(), rect);
    assert_eq!(edge.ways_in().len(), 1);
    let west = CellRect::new(
        rect.position.x,
        rect.position.y,
        middle - rect.position.x,
        1,
    );
    let east = CellRect::new(middle + 1, rect.position.y, rect.end().x - middle - 1, 1);
    assert_eq!(
        strips_on(&edge.ways_in()[0], Cell::UP),
        [(west, true, false), (east, false, true)]
    );
}

/// A court as high as its block and a column in from each side of it, with a way out through the column east of it.
#[test]
fn a_side_that_lies_on_no_streets_line_ends_no_route_at_the_corner() {
    let block = block_rect();
    let court = block.grow_individual(-1, 0, -1, 0);
    let mut draft = streets(&game_lattice());
    draft.fill_rect(block, TileType::Building);
    draft.fill_rect(court, TileType::Courtyard);
    let way = Cell::new(court.end().x, court.position.y + court.size.y / 2);
    draft.set_tile(way, TileType::Alley);
    let edge = CalmEdge::of(draft.laid(), court);
    let archway = draft.laid().route_cells().cell_of(way);
    let ends = edge.end_cells_at(BLOCK + Cell::RIGHT);
    assert!(!ends.is_empty() && !ends.contains(&archway), "{ends:?}");
}
