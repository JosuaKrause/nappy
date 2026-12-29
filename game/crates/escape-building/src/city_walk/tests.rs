//! The two ways through a city drawn by hand: the game's streets, a few parks, her block, and nothing else.

use super::*;
use base::BlockPurpose;
use base::{CellRect, CitySizes, StreetLattice, TileType};
use facts::map::blocks::{BlockLayout, BlockPlan};
use facts::{CityDraft, CityState, Today};

const HOME: Cell = Cell::new(5, 5);
const MAIN_ROAD: i64 = 3;

/// The calm places of the drawn city, by block, from north to south.
const PARKS: [Cell; 6] = [
    Cell::new(2, 1),
    Cell::new(7, 2),
    Cell::new(3, 3),
    Cell::new(8, 7),
    Cell::new(2, 8),
    Cell::new(7, 9),
];

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// Every street of the lattice round blocks of buildings, with a park on each block of `parks`.
fn drawn(parks: &[Cell]) -> CityDraft {
    let lattice = lattice();
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    let size = lattice.map_tiles();
    for y in 0..size.y {
        for x in 0..size.x {
            let up = lattice.up().offset_at(x.into());
            let across = lattice.across().offset_at(y.into());
            if up < 0 && across < 0 {
                continue;
            }
            let is_road = (up >= 0 && lattice.up().is_road(up))
                || (across >= 0 && lattice.across().is_road(across));
            let kind = if is_road {
                TileType::Road
            } else {
                TileType::Sidewalk
            };
            draft.set_tile(Cell::new(x, y), kind);
        }
    }
    for park in parks {
        draft.fill_rect(lattice.block_rect(*park), TileType::Park);
    }
    draft.record_home_block(HOME);
    draft.lay_main_road(MAIN_ROAD);
    draft
}

fn route(map: &CityMap) -> EscapeRoute {
    let mut today = Today::new(map);
    today.recompute_calm(map, &CityState::new());
    EscapeRoute::through(CityNow { map, today: &today })
}

/// The cells a block's own ground lies in.
fn cells_of(map: &CityMap, rect: CellRect) -> OrderedSet<Cell> {
    let mut found = OrderedSet::new();
    for tile in rect.cells() {
        found.insert(map.route_cells().cell_of(tile));
    }
    found
}

fn enters(map: &CityMap, chain: &Chain, block: Cell) -> bool {
    let ground = cells_of(map, map.lattice().block_rect(block));
    chain.cells.iter().any(|cell| ground.has(cell))
}

#[test]
fn one_way_leaves_by_the_tunnel_past_the_northern_parks_and_one_by_the_bridge() {
    let map = drawn(&PARKS).finish();
    let route = route(&map);
    let [tunnel, bridge] = route.chains();
    assert_eq!(
        (tunnel.exit, bridge.exit),
        (CityExit::Tunnel, CityExit::Bridge)
    );
    assert_eq!((tunnel.stops, bridge.stops), (3, 3));
    assert!(tunnel.is_whole && bridge.is_whole);
    for (index, park) in PARKS.iter().enumerate() {
        assert_eq!(enters(&map, tunnel, *park), index < 3, "tunnel, {park:?}");
        assert_eq!(enters(&map, bridge, *park), index >= 3, "bridge, {park:?}");
    }
}

#[test]
fn the_two_ways_part_at_the_door_and_never_meet_again() {
    let map = drawn(&PARKS).finish();
    let route = route(&map);
    let [tunnel, bridge] = route.chains();
    let door = map
        .route_cells()
        .cell_of(map.grid().tile_at(EscapeRoute::side_door(&map)));
    assert!(tunnel.cells.has(&door) && bridge.cells.has(&door));
    assert!(
        tunnel
            .cells
            .iter()
            .all(|cell| *cell == door || !bridge.cells.has(cell))
    );
    assert!(tunnel.cells.len() > 20 && bridge.cells.len() > 20);
}

/// The exit's tile is the main road's, the last she can stand on at that end of the city.
#[test]
fn each_way_ends_on_the_main_road_at_its_own_edge() {
    let lattice = lattice();
    // All of the last street's width but one row.
    for built_over in [0, lattice.across().width() as i32 - 1] {
        let mut draft = drawn(&PARKS);
        let up = lattice.up();
        let column = (up.start_of(MAIN_ROAD) + up.road_start()) as i32;
        let height = lattice.map_tiles().y;
        for row in 0..built_over {
            draft.set_tile(Cell::new(column, row), TileType::Building);
            draft.set_tile(Cell::new(column, height - 1 - row), TileType::Building);
        }
        let map = draft.finish();
        let route = route(&map);
        let ends = &route.walk().ends;
        let tunnel = Cell::new(column, built_over);
        let bridge = Cell::new(column, height - 1 - built_over);
        assert_eq!(
            ends,
            &vec![map.grid().middle_of(tunnel), map.grid().middle_of(bridge)]
        );
        let cells = map.route_cells();
        let [to_tunnel, to_bridge] = route.chains();
        assert!(to_tunnel.cells.has(&cells.cell_of(tunnel)));
        assert!(to_bridge.cells.has(&cells.cell_of(bridge)));
    }
}

#[test]
fn her_side_door_is_beside_her_block_away_from_the_main_road() {
    let lattice = lattice();
    let block = lattice.block_rect(HOME);
    let row = block.position.y + block.size.y / 2;
    let (west, east) = (
        Cell::new(block.position.x - 1, row),
        Cell::new(block.end().x, row),
    );
    let at = |draft: CityDraft| {
        let map = draft.finish();
        map.grid().tile_at(EscapeRoute::side_door(&map))
    };
    assert_eq!(at(drawn(&PARKS)), west, "the main road is elsewhere");
    let mut beside = drawn(&PARKS);
    beside.lay_main_road(HOME.x.into());
    assert_eq!(at(beside), east, "the main road runs along its west side");
    // With the west built over, the east; with both, the next ground round her block.
    let mut built = drawn(&PARKS);
    built.set_tile(west, TileType::Building);
    assert_eq!(at(built), east);
    let mut both = drawn(&PARKS);
    both.set_tile(west, TileType::Building);
    both.set_tile(east, TileType::Building);
    let next = at(both);
    assert!(next != west && next != east);
    assert!(
        next.y == block.position.y - 1 || next.x == block.position.x - 1 || next.y == block.end().y
    );
}

/// Calm ground of fewer than 16 tiles is a corner of a place and none itself.
#[test]
fn a_calm_corner_too_small_to_walk_in_is_no_stop() {
    let lattice = lattice();
    let north = lattice.block_rect(Cell::new(5, 0)).position;
    for (size, is_a_stop) in [(Cell::new(5, 3), false), (Cell::new(4, 4), true)] {
        let mut draft = drawn(&PARKS);
        draft.fill_rect(CellRect::at(north, size), TileType::Park);
        let map = draft.finish();
        let route = route(&map);
        let ground = cells_of(&map, CellRect::at(north, size));
        let visits = route.chains()[0].cells.iter().any(|cell| ground.has(cell));
        assert_eq!(visits, is_a_stop, "{size:?}");
    }
}

#[test]
fn with_too_few_calm_places_for_three_each_way_each_takes_its_half() {
    let map = drawn(&PARKS[..5]).finish();
    let route = route(&map);
    assert_eq!(route.chains().each_ref().map(|chain| chain.stops), [2, 2]);
    let [tunnel, bridge] = route.chains();
    assert!(enters(&map, tunnel, PARKS[0]) && enters(&map, tunnel, PARKS[1]));
    assert!(enters(&map, bridge, PARKS[3]) && enters(&map, bridge, PARKS[4]));
    assert!(!enters(&map, tunnel, PARKS[2]) && !enters(&map, bridge, PARKS[2]));
}

/// A way goes through no calm place but its own stops, though the short way leads over one.
#[test]
fn a_way_goes_round_the_calm_it_does_not_stop_at() {
    let lattice = lattice();
    // A park that lies across the streets between her door and the northern stops: round it is longer. Its middle is
    // between the two sets of parks, so it is a stop of neither way.
    let wide = lattice.blocks_rect(CellRect::new(2, 4, 7, 1));
    let in_the_way = CellRect::at(wide.position, Cell::new(wide.size.x, 6));
    let mut draft = drawn(&PARKS);
    let straight = route(&draft.clone().finish());
    let cells = cells_of(&draft.clone().finish(), in_the_way);
    assert!(
        straight.chains()[0]
            .cells
            .iter()
            .any(|cell| cells.has(cell)),
        "the way without the park leads over its ground"
    );
    draft.fill_rect(in_the_way, TileType::Park);
    let map = draft.finish();
    let route = route(&map);
    let [tunnel, bridge] = route.chains();
    let ground = cells_of(&map, in_the_way);
    assert!(tunnel.is_whole && bridge.is_whole);
    assert!(tunnel.cells.iter().all(|cell| !ground.has(cell)));
}

#[test]
fn no_way_goes_through_an_alley() {
    let straight = {
        let map = drawn(&PARKS).finish();
        route(&map).chains()[0].cells.clone()
    };
    // A strip of a street the way walks, laid as an alley from one street to the next.
    let lattice = lattice();
    let map = drawn(&PARKS).finish();
    let cells = map.route_cells();
    let size = lattice.map_tiles();
    let strip = straight
        .iter()
        .map(|cell| cells.rect_of(*cell))
        .find(|rect| {
            rect.position.y < size.y / 3 && lattice.up().offset_at(rect.position.x.into()) >= 0
        })
        .expect("the way walks a street up the screen");
    let across = CellRect::new(
        lattice
            .up()
            .start_of(lattice.up().index_at(strip.position.x.into())) as i32,
        strip.position.y,
        lattice.up().width() as i32,
        strip.size.y,
    );
    let mut draft = drawn(&PARKS);
    draft.fill_rect(across, TileType::Alley);
    draft.add_alley(across);
    let map = draft.finish();
    let route = route(&map);
    let alley = cells_of(&map, across);
    assert!(straight.iter().any(|cell| alley.has(cell)));
    let [tunnel, bridge] = route.chains();
    assert!(
        tunnel
            .cells
            .iter()
            .chain(bridge.cells.iter())
            .all(|cell| !alley.has(cell))
    );
    assert!(tunnel.is_whole && bridge.is_whole);
}

#[test]
fn a_way_that_cannot_be_walked_is_said_to_be_incomplete() {
    let lattice = lattice();
    let mut draft = drawn(&PARKS);
    let height = lattice.map_tiles().y;
    let width = lattice.map_tiles().x;
    // A wall right across the city, north of the southern parks' streets.
    let row = lattice.block_rect(Cell::new(0, 6)).position.y + 2;
    draft.fill_rect(CellRect::new(0, row, width, 2), TileType::Building);
    let map = draft.finish();
    let route = route(&map);
    let [tunnel, bridge] = route.chains();
    assert!(tunnel.is_whole && !bridge.is_whole);
    let said = route.summary(12);
    let expected = format!(
        "tunnel via 3 calm, {} cells | bridge via {} calm, {} cells (incomplete) | {} open streets, 12 placements",
        tunnel.cells.len(),
        bridge.stops,
        bridge.cells.len(),
        route.walk().streets.len(),
    );
    assert_eq!(said, expected);
    assert!(height > row);
}

/// The walk a day is planned round: every tile of both ways' cells, the streets they run through from end to end and
/// their tiles, where it starts and in which street.
#[test]
fn the_day_is_handed_the_ground_of_both_ways_and_the_streets_they_run_through() {
    let map = drawn(&PARKS).finish();
    let route = route(&map);
    let walk = route.walk();
    let cells = map.route_cells();
    let [tunnel, bridge] = route.chains();
    let mut open = OrderedSet::new();
    for cell in tunnel.cells.iter().chain(bridge.cells.iter()) {
        open.insert(*cell);
    }
    let size = map.size_in_tiles();
    for tile in CellRect::at(Cell::ZERO, size).cells() {
        assert_eq!(
            walk.tiles.has(&tile),
            open.has(&cells.cell_of(tile)),
            "{tile:?}"
        );
    }
    assert!(!walk.streets.is_empty());
    let mut on_streets = OrderedSet::new();
    for street in map.street_network().segments() {
        let runs = runs_through(street, cells, &open, None);
        assert_eq!(walk.streets.contains(&street.key()), runs);
        if runs {
            for tile in street.tile_rect().cells() {
                on_streets.insert(tile);
            }
        }
    }
    assert_eq!(walk.street_tiles.len(), on_streets.len());
    assert!(on_streets.iter().all(|tile| walk.street_tiles.has(tile)));
    let start = map.grid().tile_at(walk.start);
    assert_eq!(walk.start, EscapeRoute::side_door(&map));
    let street = map
        .street_network()
        .segment_containing(start)
        .expect("a street");
    assert_eq!(walk.starts_in, Some(street.key()));
    assert!(walk.corridor.is_none());
}

#[test]
fn a_street_taken_out_of_the_city_is_no_street_of_the_walk() {
    let map = drawn(&PARKS).finish();
    let through = route(&map).walk().streets.clone();
    let gone = through[through.len() / 2];
    let mut draft = drawn(&PARKS);
    draft.mark_street_absent(gone);
    let map = draft.finish();
    assert!(!route(&map).walk().streets.contains(&gone));
}

/// A seal keeps off the mouth of a court the way stops in.
#[test]
fn the_mouths_of_a_court_the_way_stops_in_are_marked_where_it_walks_them() {
    let lattice = lattice();
    let court = PARKS[0];
    let block = lattice.block_rect(court);
    // An archway along each side of the court, so that whichever side the way comes by, it walks one.
    let (at, across, down) = (block.position, block.size.x, block.size.y);
    let mouths = [
        CellRect::at(at, Cell::new(across, 2)),
        CellRect::at(at + Cell::new(0, down - 2), Cell::new(across, 2)),
        CellRect::at(at, Cell::new(2, down)),
        CellRect::at(at + Cell::new(across - 2, 0), Cell::new(2, down)),
    ];
    let mut draft = drawn(&PARKS[1..]);
    draft.fill_rect(block, TileType::Courtyard);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(block);
    for mouth in mouths {
        layout.carve_passage(mouth);
    }
    draft.plan_block(court, BlockPlan::of(BlockPurpose::Courtyard));
    draft.carve_block(court, layout);
    let map = draft.finish();
    let route = route(&map);
    let walk = route.walk();
    assert!(enters(&map, &route.chains()[0], court));
    let in_a_mouth = |tile: Cell| mouths.iter().any(|mouth| mouth.has_cell(tile));
    for tile in block.cells() {
        let is_marked = in_a_mouth(tile) && walk.tiles.has(&tile);
        assert_eq!(walk.end_tiles.has(&tile), is_marked, "{tile:?}");
    }
    assert!(walk.end_tiles.iter().all(|tile| in_a_mouth(*tile)));
    assert!(!walk.end_tiles.is_empty());
}

/// Both exits are walked to from her door over the ground of the two ways alone, and the same city gives the same ways
/// again, a section begun again included.
#[test]
fn both_exits_are_walked_to_over_the_ways_alone_and_the_same_city_gives_them_again() {
    let map = drawn(&PARKS).finish();
    let first = route(&map);
    let walk = first.walk();
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &CityState::new());
    let grid = ReachabilityGrid::build(
        CityNow {
            map: &map,
            today: &today,
        },
        None,
    );
    let start = grid.node_at(map.grid().tile_at(walk.start));
    let mut reached = OrderedSet::new();
    reached.insert(start);
    let mut open = vec![start];
    while let Some(node) = open.pop() {
        for edge in grid.neighbors(node) {
            let next = edge.neighbor;
            let cell = grid.cell_of(next);
            let is_open = first.chains().iter().any(|chain| chain.cells.has(&cell));
            if is_open && reached.insert(next) {
                open.push(next);
            }
        }
    }
    for end in &walk.ends {
        assert!(reached.has(&grid.node_at(map.grid().tile_at(*end))));
    }
    let again = route(&map);
    assert_eq!(again.walk().streets, walk.streets);
    assert_eq!(again.summary(3), first.summary(3));
}

/// The steps of a way are one walk: from the door, each next to the one before, over exactly its cells.
#[test]
fn every_step_of_a_way_is_beside_the_one_before_and_in_its_cells() {
    let map = drawn(&PARKS).finish();
    let route = route(&map);
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &CityState::new());
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let grid = ReachabilityGrid::build(now, None);
    let door = grid.node_at(map.grid().tile_at(route.walk().start));
    for chain in route.chains() {
        assert_eq!(chain.nodes[0], door);
        for pair in chain.nodes.windows(2) {
            let is_beside = pair[0] == pair[1]
                || grid
                    .neighbors(pair[0])
                    .iter()
                    .any(|edge| edge.neighbor == pair[1]);
            assert!(is_beside, "{pair:?}");
        }
        let mut walked = OrderedSet::new();
        for node in &chain.nodes {
            walked.insert(grid.cell_of(*node));
        }
        assert_eq!(walked.len(), chain.cells.len());
        assert!(walked.iter().all(|cell| chain.cells.has(cell)));
    }
    // The planner of a day is handed the same walk through the building's head.
    let here = crate::building::Building::new(map.lattice().ground_rule());
    let handed = ports::PlansTheEscape::walk_through_the_city(&here, now);
    let walk = route.walk();
    assert_eq!(handed.streets, walk.streets);
    assert_eq!(
        (handed.start, handed.ends.clone()),
        (walk.start, walk.ends.clone())
    );
    assert_eq!(handed.tiles.len(), walk.tiles.len());
}

/// Calm ground that is one place only by the way westward is one place: two arms of it, neither large enough alone.
#[test]
fn a_calm_place_is_one_however_its_ground_turns() {
    let lattice = lattice();
    let corner = lattice.block_rect(Cell::new(5, 0)).position;
    // An arm down from the top, 10 tiles, and from its foot an arm to the west, 8 more.
    let down = CellRect::at(corner + Cell::new(8, 0), Cell::new(2, 5));
    let west = CellRect::at(corner + Cell::new(0, 4), Cell::new(8, 1));
    let mut draft = drawn(&PARKS);
    draft.fill_rect(down, TileType::Park);
    draft.fill_rect(west, TileType::Park);
    let map = draft.finish();
    let route = route(&map);
    let (ground, arm) = (cells_of(&map, down), cells_of(&map, west));
    assert!(
        route.chains()[0]
            .cells
            .iter()
            .any(|cell| ground.has(cell) || arm.has(cell))
    );
}

/// Each way goes one direction: the northern places from the south on up, the southern ones from the north on down.
#[test]
fn each_way_takes_its_stops_in_one_direction() {
    let map = drawn(&PARKS).finish();
    let route = route(&map);
    let order = |chain: &Chain| -> Vec<usize> {
        let mut met: Vec<usize> = Vec::new();
        for cell in chain.cells.iter() {
            for (index, park) in PARKS.iter().enumerate() {
                let ground = cells_of(&map, map.lattice().block_rect(*park));
                if ground.has(cell) && !met.contains(&index) {
                    met.push(index);
                }
            }
        }
        met
    };
    let [tunnel, bridge] = route.chains();
    assert_eq!(order(tunnel), [2, 1, 0]);
    assert_eq!(order(bridge), [3, 4, 5]);
}

/// The two ways keep off each other's ground where one would lie along the other: every calm place to the north of her.
#[test]
fn the_ways_stay_apart_where_both_go_north_first() {
    let northern = [
        Cell::new(2, 1),
        Cell::new(8, 1),
        Cell::new(5, 2),
        Cell::new(2, 3),
        Cell::new(8, 3),
        Cell::new(5, 4),
    ];
    let map = drawn(&northern).finish();
    let route = route(&map);
    let [tunnel, bridge] = route.chains();
    let door = map
        .route_cells()
        .cell_of(map.grid().tile_at(route.walk().start));
    assert!(
        tunnel
            .cells
            .iter()
            .all(|cell| *cell == door || !bridge.cells.has(cell))
    );
    assert!(bridge.cells.len() > 20);
}

/// A place is north or south by its middle, not by where it begins.
#[test]
fn a_long_calm_place_counts_by_its_middle() {
    let lattice = lattice();
    let others = [Cell::new(7, 2), Cell::new(7, 3), Cell::new(7, 9)];
    let mut draft = drawn(&others);
    // It begins north of all the others and reaches far south.
    let top = lattice.block_rect(Cell::new(1, 0));
    let foot = lattice.block_rect(Cell::new(1, 8));
    let long = CellRect::at(
        top.position,
        Cell::new(top.size.x, foot.end().y - top.position.y),
    );
    draft.fill_rect(long, TileType::Park);
    let map = draft.finish();
    let route = route(&map);
    let [tunnel, bridge] = route.chains();
    let ground = cells_of(&map, long);
    assert!(
        bridge.cells.iter().any(|cell| ground.has(cell)),
        "a southern place"
    );
    assert!(enters(&map, tunnel, others[0]) && enters(&map, tunnel, others[1]));
}

/// The door's own cell is on both ways, the way to the bridge included. Here it is the only ground that joins the north of
/// the city with the south, and the way to the bridge begins to the north, at a park west of her block: it walks the cell
/// again to get south.
#[test]
fn the_way_to_the_bridge_walks_the_cell_of_her_door_again() {
    let lattice = lattice();
    let block = lattice.block_rect(HOME);
    let door = Cell::new(block.position.x - 1, block.position.y + block.size.y / 2);
    let parks = [
        Cell::new(7, 0),
        Cell::new(7, 1),
        Cell::new(8, 2),
        Cell::new(2, 4),
        Cell::new(8, 7),
        Cell::new(2, 8),
    ];
    let mut draft = drawn(&parks);
    // A wall right across the city below the door, open over the width of its sidewalk alone.
    let (width, row) = (lattice.map_tiles().x, door.y + 2);
    draft.fill_rect(CellRect::new(0, row, door.x - 1, 2), TileType::Building);
    draft.fill_rect(
        CellRect::new(door.x + 1, row, width - door.x - 1, 2),
        TileType::Building,
    );
    let map = draft.finish();
    let route = route(&map);
    let [tunnel, bridge] = route.chains();
    assert!(tunnel.is_whole && bridge.is_whole);
    let cells = map.route_cells();
    let grid_of = |tile: Cell| cells.cell_of(tile);
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &CityState::new());
    let grid = ReachabilityGrid::build(
        CityNow {
            map: &map,
            today: &today,
        },
        None,
    );
    let at_the_door = bridge
        .nodes
        .iter()
        .filter(|node| grid.cell_of(**node) == grid_of(door))
        .count();
    assert!(
        at_the_door >= 2,
        "from the door, and past it: {at_the_door}"
    );
}

/// The two ways out are won in the middle of the main road, on the row where her own control ends: the last she can stand on.
#[test]
fn each_way_out_is_won_on_the_last_row_of_the_main_road() {
    let map = drawn(&PARKS).finish();
    let thresholds = EscapeRoute::thresholds(&map);
    let middle = map.lattice().up().middle_px(MAIN_ROAD);
    for (exit, beyond) in [(CityExit::Tunnel, Cell::UP), (CityExit::Bridge, Cell::DOWN)] {
        let at = *thresholds.get(&exit).expect("both are there");
        assert_eq!(at.x(), middle);
        let tile = map.grid().tile_at(at);
        assert_eq!(at.y(), map.grid().middle_of(tile).y());
        assert!(
            map.is_walkable(tile) && !map.is_walkable(tile + beyond),
            "{exit:?} at {tile:?}"
        );
    }
}
