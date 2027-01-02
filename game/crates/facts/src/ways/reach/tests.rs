//! The tiles contracted into nodes: that a flood over them reaches what a walk from tile to tile does, for every pattern
//! of open tiles a cell can hold. That it does so over whole cities is held in `tests/old_game/routes`.

use super::*;
use crate::map::today::drawn::{game_lattice, streets};
use base::StreetSizes;

/// A map of `size` tiles, building throughout but for `open`, asked with the ground `ask` wants.
fn on_a_map<T>(
    lattice: &StreetLattice,
    size: Cell,
    open: &[Cell],
    ask: impl FnOnce(CityNow<'_>) -> T,
) -> T {
    let row = "#".repeat(size.x as usize);
    let rows = vec![row.as_str(); size.y as usize];
    let mut draft = CityDraft::drawn(lattice, &rows).expect("a map of buildings");
    for tile in open {
        draft.set_tile(*tile, TileType::Sidewalk);
    }
    ask(draft.so_far())
}

fn grid_of(lattice: &StreetLattice, size: Cell, open: &[Cell]) -> ReachabilityGrid {
    on_a_map(lattice, size, open, |now| {
        ReachabilityGrid::build(now, None)
    })
}

fn all_of(size: Cell) -> Vec<Cell> {
    CellRect::at(Cell::ZERO, size).cells().collect()
}

fn blocking(tiles: &[Cell]) -> CellSet {
    tiles.iter().copied().collect()
}

/// A lattice whose streets up the screen have a road three tiles wide, and those across one of `across`, with square tiles.
fn wide(across: i64) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let street = |road| StreetSizes::new(64, road * 32, 2, road);
    let sizes = CitySizes::new(
        Cell::new(8, 8),
        Cell::new(32, 32),
        &street(3),
        &street(across),
        2,
        game.archways(),
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

/// The pieces a walk that goes from side to side finds in `open`, by their tiles' first tile.
fn walked_from(open: &CellSet, from: Cell) -> CellSet {
    let mut found = blocking(&[from]);
    let mut queue = vec![from];
    while let Some(at) = queue.pop() {
        for step in [Cell::LEFT, Cell::DOWN, Cell::RIGHT, Cell::UP] {
            if open.has(&(at + step)) && found.insert(at + step) {
                queue.push(at + step);
            }
        }
    }
    found
}

/// Two tiles that meet only at a corner are two pieces; every other pattern of a cell of two by two hangs together.
#[test]
fn a_cell_is_as_many_nodes_as_it_has_pieces() {
    let slots = all_of(Cell::new(2, 2));
    for mask in 0..16_usize {
        let open: Vec<Cell> = (0..4)
            .filter(|n| mask >> n & 1 == 1)
            .map(|n| slots[n])
            .collect();
        let grid = grid_of(&game_lattice(), Cell::new(2, 2), &open);
        let pieces = match mask {
            0 => 0,
            6 | 9 => 2,
            _ => 1,
        };
        assert_eq!(grid.node_count(), pieces, "mask {mask}");
        for tile in &slots {
            assert_eq!(grid.node_at(*tile) >= 0, open.contains(tile), "mask {mask}");
        }
        for node in 0..grid.node_count() {
            assert_eq!(grid.cell_of(node), Cell::ZERO);
            assert_eq!(grid.any_tile_of(node), Cell::ZERO);
        }
    }
}

/// Every pattern of open tiles in a cell of three by two and one of three by three, whether the ground is so or a flood is
/// told of the blocked tiles.
#[test]
fn a_cell_of_any_size_falls_into_the_pieces_a_walk_finds() {
    for across in [2, 3] {
        let lattice = wide(across);
        let at = Cell::new(
            lattice.up().road_start() as i32,
            lattice.across().road_start() as i32,
        );
        let cell = CellRect::at(at, Cell::new(3, across as i32));
        let tiles: Vec<Cell> = cell.cells().collect();
        let whole = grid_of(&lattice, cell.end(), &tiles);
        assert_eq!(whole.node_count(), 1);
        for mask in 0..1_usize << tiles.len() {
            let is_open = |n: usize| mask >> n & 1 == 1;
            let pick = |wanted: bool| -> Vec<Cell> {
                let chosen = (0..tiles.len()).filter(|n| is_open(*n) == wanted);
                chosen.map(|n| tiles[n]).collect()
            };
            let (open, shut) = (pick(true), blocking(&pick(false)));
            let grid = grid_of(&lattice, cell.end(), &open);
            let ground = blocking(&open);
            for from in &open {
                let walked = walked_from(&ground, *from);
                let reached = whole.flood(&[*from], &shut);
                for to in &tiles {
                    let is_walked = walked.has(to);
                    assert_eq!(
                        grid.node_at(*to) == grid.node_at(*from),
                        is_walked,
                        "{mask}"
                    );
                    assert_eq!(whole.reaches(*to, &reached), is_walked, "{mask}");
                }
            }
        }
    }
}

/// Two cells three tiles wide, one above the other, with every pattern of open tiles along the side they share: a pair
/// with one open tile joined is what holds that tile's edge.
#[test]
fn every_tile_of_a_side_joins_its_two_cells() {
    let lattice = wide(3);
    let (x, y) = (
        lattice.up().road_start() as i32,
        lattice.across().road_start() as i32,
    );
    let depth = 2;
    let upper = CellRect::new(x, y - depth, 3, depth);
    let lower = CellRect::new(x, y, 3, 3);
    let shared: Vec<Cell> = (x..x + 3)
        .flat_map(|x| [Cell::new(x, y - 1), Cell::new(x, y)])
        .collect();
    let ends = [upper.position, lower.end() - Cell::ONE];
    let mut joined = 0;
    for mask in 0..1_usize << shared.len() {
        let open: Vec<Cell> = upper
            .cells()
            .chain(lower.cells())
            .filter(|tile| {
                let at = shared.iter().position(|one| one == tile);
                at.is_none_or(|n| mask >> n & 1 == 1)
            })
            .collect();
        let grid = grid_of(&lattice, lower.end(), &open);
        let walked = walked_from(&blocking(&open), ends[0]);
        let reached = grid.flood(&[ends[0]], &CellSet::new());
        for tile in upper.cells().chain(lower.cells()) {
            assert_eq!(grid.reaches(tile, &reached), walked.has(&tile), "{mask}");
        }
        joined += usize::from(walked.has(&ends[1]));
    }
    assert!(joined > 0);
}

#[test]
fn a_wall_one_tile_thick_is_not_walked_through() {
    let open: Vec<Cell> = all_of(Cell::new(8, 4))
        .into_iter()
        .filter(|tile| tile.x != 4)
        .collect();
    let grid = grid_of(&game_lattice(), Cell::new(8, 4), &open);
    let west = grid.flood(&[Cell::ZERO], &CellSet::new());
    assert!(grid.reaches(Cell::new(3, 0), &west));
    assert!(!grid.reaches(Cell::new(5, 0), &west));
    assert!(!grid.reaches(Cell::new(4, 0), &west));
    assert!(!grid.reaches(Cell::new(-1, 0), &west));
}

/// Every pair of tiles over a side is kept, both ways, with the tile of either node.
#[test]
fn a_node_names_each_pair_of_tiles_it_is_left_by() {
    let size = Cell::new(4, 2);
    let grid = grid_of(&game_lattice(), size, &all_of(size));
    let (west, east) = (grid.node_at(Cell::ZERO), grid.node_at(Cell::new(3, 1)));
    let pair = |neighbor, here, there| BoundaryPair {
        neighbor,
        here,
        there,
    };
    let (at, beyond) = (Cell::new(1, 0), Cell::new(2, 0));
    assert_eq!(
        grid.neighbors(west),
        [
            pair(east, at, beyond),
            pair(east, at + Cell::DOWN, beyond + Cell::DOWN)
        ]
    );
    assert_eq!(
        grid.neighbors(east),
        [
            pair(west, beyond, at),
            pair(west, beyond + Cell::DOWN, at + Cell::DOWN)
        ]
    );
}

/// A blocked tile takes its own node apart into tiles and leaves every other whole: what is beside it in its cell is
/// still reached round it.
#[test]
fn a_flood_goes_round_a_blocked_tile_in_its_cell() {
    let size = Cell::new(4, 4);
    let grid = grid_of(&game_lattice(), size, &all_of(size));
    let blocked = Cell::new(2, 2);
    let reached = grid.flood(&[Cell::ZERO], &blocking(&[blocked]));
    for tile in all_of(size) {
        assert_eq!(grid.reaches(tile, &reached), tile != blocked, "{tile:?}");
    }
    // From the blocked tile itself nobody sets out.
    let nowhere = grid.flood(&[blocked], &blocking(&[blocked]));
    assert!(
        all_of(size)
            .iter()
            .all(|tile| !grid.reaches(*tile, &nowhere))
    );
    // And a grid asked once with a blocked tile answers the next flood as before.
    let open = grid.flood(&[Cell::ZERO], &CellSet::new());
    assert!(grid.reaches(blocked, &open));
}

#[test]
fn a_source_shut_in_on_every_side_reaches_nothing_else() {
    let size = Cell::new(6, 6);
    let grid = grid_of(&game_lattice(), size, &all_of(size));
    let from = Cell::new(2, 2);
    let round_it = [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN].map(|step| from + step);
    let reached = grid.flood(&[from], &blocking(&round_it));
    let found: Vec<Cell> = all_of(size)
        .into_iter()
        .filter(|tile| grid.reaches(*tile, &reached))
        .collect();
    assert_eq!(found, [from]);
}

/// A flood is taken a fixed number of keys at a step, so that who asks between two of them does not wait long.
#[test]
fn a_flood_taken_a_step_at_a_time_holds_what_a_whole_one_does() {
    let map = streets(&game_lattice()).finish();
    let today = Today::new(&map);
    let grid = ReachabilityGrid::build(
        CityNow {
            map: &map,
            today: &today,
        },
        None,
    );
    let from = map.lattice().box_rect(Cell::new(3, 3)).position;
    let shut = blocking(&[from + Cell::RIGHT, from + Cell::new(9, 1)]);
    let mut flood = grid.begin_flood(&[from], &shut);
    let mut steps = 0;
    while !flood.is_done() {
        flood.advance(&grid);
        steps += 1;
        assert_eq!(flood.head, (steps * 128).min(flood.queue.len()));
    }
    let keys = flood.queue.len();
    assert_eq!(steps, keys.div_ceil(128));
    assert!(steps > 1);
    flood.advance(&grid);
    assert_eq!(flood.head, keys, "nothing on a flood that is done");
    assert_eq!(flood.reached().size(), keys as i64);
    assert_eq!(flood.reached(), &grid.flood(&[from], &shut));
}

/// Whose ground it is: her own floods see a precinct's posts, and the grid the routes grow on does not.
#[test]
fn the_posts_of_a_precinct_are_ground_to_who_asks_for_the_ground_alone() {
    let mut draft = streets(&game_lattice());
    draft.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: 3,
        from_block: 3,
        to_block: 4,
    });
    draft.index_posts();
    let map = draft.finish();
    let post = *map
        .post_tiles()
        .iter()
        .next()
        .expect("a precinct has posts");
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert_eq!(
        ReachabilityGrid::build(now, None).node_at(post),
        ReachabilityGrid::NONE
    );
    assert!(ReachabilityGrid::build(now, Some(Mover::ground())).node_at(post) >= 0);
    assert_eq!(now.lattice_grid().node_at(post), ReachabilityGrid::NONE);
    assert!(now.ground_grid().node_at(post) >= 0);
}

/// The city keeps the two grids of its ground for whoever asks again, and lets go of them once a tile is written; a map
/// that shows a part of the city keeps its own.
#[test]
fn a_grid_of_the_ground_is_kept_until_the_ground_is_written() {
    let mut draft = streets(&game_lattice());
    let street = Cell::new(1, 1) + game_lattice().box_rect(Cell::new(2, 2)).position;
    let kept = [draft.so_far().lattice_grid(), draft.so_far().ground_grid()];
    assert!(Rc::ptr_eq(&kept[0], &draft.so_far().lattice_grid()));
    assert!(Rc::ptr_eq(&kept[1], &draft.so_far().ground_grid()));
    assert!(kept.iter().all(|grid| grid.node_at(street) >= 0));
    draft.set_tile(street, TileType::Building);
    let now = [draft.so_far().lattice_grid(), draft.so_far().ground_grid()];
    assert!(now.iter().all(|grid| grid.node_at(street) < 0));
    draft.lay_a_scene(crate::AuthoredScene {
        window: CellRect::at(Cell::new(60, 60), Cell::new(20, 20)),
        has_exterior: true,
        ..crate::AuthoredScene::default()
    });
    let map = draft.finish();
    let (whole, today) = (map.whole_city(), Today::new(&map));
    // Past a scene's window all is an alley.
    let asks = [(&map, true), (&whole, false)];
    for (map, is_ground) in asks.into_iter().chain(asks) {
        let shown = CityNow { map, today: &today };
        let built = ReachabilityGrid::build(shown, None);
        assert_eq!(shown.lattice_grid().node_at(street), built.node_at(street));
        assert_eq!(built.node_at(street) >= 0, is_ground);
    }
}

/// One street across the screen and the two junctions at its ends, with nothing else to walk on.
fn one_street() -> (CityDraft, Segment) {
    let lattice = game_lattice();
    let everywhere = streets(&lattice);
    let mut draft = crate::map::today::drawn::houses(&lattice);
    let (first, last) = (
        lattice.box_rect(Cell::new(3, 3)),
        lattice.box_rect(Cell::new(4, 3)),
    );
    for tile in first.merge(last).cells() {
        draft.set_tile(tile, everywhere.so_far().tile_at(tile));
    }
    let between = Cell::new(first.end().x, first.position.y);
    let street = draft
        .so_far()
        .map
        .street_network()
        .segment_containing(between)
        .expect("a street")
        .clone();
    (draft, street)
}

/// **With the roads crossed alone, a thing on each sidewalk shuts a street**, wherever along it the two stand and where the
/// second stands a tile further on; the road past them is a way on the other grid. Two with room to cross between them
/// shut nothing.
#[test]
fn a_road_that_is_crossed_and_not_walked_along_leads_past_no_two_things() {
    let (draft, street) = one_street();
    let now = draft.so_far();
    let (roads_too, crossed_alone) = (now.lattice_grid(), now.open_ways_grid());
    let tiles = street.tile_rect();
    let from = tiles.position + Cell::LEFT;
    let to = Cell::new(tiles.end().x, tiles.position.y);
    let middle = tiles.position.y + tiles.size.y / 2;
    let on_the_sidewalk = |x: i32, is_upper: bool| {
        let tiles = (tiles.position.y..tiles.end().y).map(move |y| Cell::new(x, y));
        tiles.filter(move |tile| {
            now.tile_at(*tile) == TileType::Sidewalk && (tile.y < middle) == is_upper
        })
    };
    let passes = |grid: &ReachabilityGrid, upper: i32, lower: Option<i32>| {
        let mut shut: CellSet = on_the_sidewalk(upper, true).collect();
        for tile in lower.into_iter().flat_map(|x| on_the_sidewalk(x, false)) {
            shut.insert(tile);
        }
        grid.reaches(to, &grid.flood(&[from], &shut))
    };
    for x in tiles.position.x..tiles.end().x - 2 {
        assert!(passes(&crossed_alone, x, None), "over and back at {x}");
        for lower in [x, x + 1] {
            assert!(passes(&roads_too, x, Some(lower)));
            assert!(!passes(&crossed_alone, x, Some(lower)), "{x} {lower}");
        }
        assert!(passes(&crossed_alone, x, Some(x + 2)), "between them at {x}");
    }
}
