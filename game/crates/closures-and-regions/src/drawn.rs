//! A city drawn by hand for the tests of a day: the game's whole lattice of streets round blocks of buildings, her door
//! on one block, park on three, and a region on either side of a line across it.

use base::{
    BlockPurpose, Cell, CellRect, CitySizes, OrderedMap, OrderedSet, StreetId, StreetLattice,
    TileType,
};
use facts::map::street_network::{Segment, StreetNetwork};
use facts::{
    BlockLayout, BlockPlan, CityDraft, CityMap, CityNow, CityState, Corridor, FoundCorridor,
    GrownRoutes, Mover, ReachabilityGrid, RouteBranch, RouteTree, Today,
};
use rows::EventCatalogue;
use std::rc::Rc;

/// The block her door is in.
pub(crate) const HOME: Cell = Cell::new(2, 4);
/// The blocks that are parks.
pub(crate) const PARKS: [Cell; 3] = [Cell::new(1, 1), Cell::new(8, 2), Cell::new(2, 8)];
/// The junctions from this row on are region 1, those above it region 0.
pub(crate) const SPLIT: i32 = 6;
/// The corridor of the main road, which runs up the screen.
pub(crate) const MAIN_ROAD: i64 = 7;

pub(crate) fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

pub(crate) fn rows() -> EventCatalogue {
    EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice()),
    )
}

/// The drawn city and its ground before the first day.
#[derive(Clone)]
pub(crate) struct City {
    pub map: CityMap,
    pub today: Today,
}

impl City {
    pub(crate) fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    pub(crate) fn street(&self, x: i32, y: i32, runs_up: bool) -> Segment {
        *self
            .map
            .street_network()
            .by_key(key(x, y, runs_up))
            .expect("a street of the lattice")
    }
}

pub(crate) fn key(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

pub(crate) fn city() -> City {
    city_with(&PARKS, |_| {})
}

pub(crate) fn city_with(parks: &[Cell], more: impl FnOnce(&mut CityDraft)) -> City {
    let lattice = lattice();
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let offsets = lattice.offsets_at(tile);
        if offsets.x < 0 && offsets.y < 0 {
            continue;
        }
        let road = (offsets.x >= 0 && lattice.up().is_road(i64::from(offsets.x)))
            || (offsets.y >= 0 && lattice.across().is_road(i64::from(offsets.y)));
        let kind = if road {
            TileType::Road
        } else {
            TileType::Sidewalk
        };
        draft.set_tile(tile, kind);
    }
    let home = lattice.block_rect(HOME);
    let door = CellRect::new(home.position.x + 3, home.end().y - 1, 1, 1);
    draft.fill_rect(door, TileType::Home);
    draft.record_home_block(HOME);
    draft.lay_home(door);
    // Every block has a plan, as a made city's has: the lot nearest a place is looked for among them.
    for block in CellRect::at(Cell::ZERO, Cell::new(11, 11)).cells() {
        let is_a_park = parks.contains(&block);
        if is_a_park {
            let lot = lattice.block_rect(block);
            draft.fill_rect(lot, TileType::Park);
            let mut layout = BlockLayout::new();
            layout.carve_open_ground(lot);
            draft.carve_block(block, layout);
        }
        let purpose = if is_a_park {
            BlockPurpose::Park
        } else {
            BlockPurpose::Residential
        };
        draft.plan_block(block, BlockPlan::of(purpose));
    }
    draft.lay_main_road(MAIN_ROAD);
    let regions: Vec<i32> = (0..StreetNetwork::node_total())
        .map(|node| {
            i32::from(node / i64::from(StreetNetwork::junction_count().x) >= i64::from(SPLIT))
        })
        .collect();
    draft.record_junction_regions(&regions);
    more(&mut draft);
    let map = draft.finish();
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &CityState::new());
    City { map, today }
}

/// A tree of routes along the whole of each of `streets`, by their upper or left sidewalk: a route begins in the
/// junction before its street, which it ends at, and runs through every cell of the street.
pub(crate) fn tree_along(city: &City, streets: &[StreetId]) -> RouteTree {
    tree_with(city, streets, false, FoundCorridor::default())
}

/// `tree_along()`, by the lower or right sidewalk where `far`, and with the corridor `found`.
pub(crate) fn tree_with(
    city: &City,
    streets: &[StreetId],
    far: bool,
    found: FoundCorridor,
) -> RouteTree {
    let map = &city.map;
    let routes: Vec<Vec<Cell>> = streets
        .iter()
        .map(|&street| {
            let segment = map.street_network().by_key(street).expect("a street");
            let rect = segment.tile_rect();
            let (step, long) = if segment.is_horizontal() {
                (Cell::RIGHT, rect.size.x)
            } else {
                (Cell::DOWN, rect.size.y)
            };
            let side = if far {
                Cell::new(step.y * (rect.size.x - 1), step.x * (rect.size.y - 1))
            } else {
                Cell::ZERO
            };
            let mut cells: Vec<Cell> = Vec::new();
            for at in -1..long {
                let tile = rect.position + side + Cell::new(step.x * at, step.y * at);
                let cell = map.route_cells().cell_of(tile);
                if cells.last() != Some(&cell) {
                    cells.push(cell);
                }
            }
            cells
        })
        .collect();
    let grid = Rc::new(ReachabilityGrid::build(city.now(), Some(Mover::ground())));
    let mut branches_of_node: OrderedMap<i64, Vec<i64>> = OrderedMap::new();
    for (route, branch) in routes.iter().zip(0..) {
        for &cell in route {
            let node = map
                .route_cells()
                .rect_of(cell)
                .cells()
                .map(|tile| grid.node_at(tile))
                .find(|&node| node != ReachabilityGrid::NONE)
                .expect("a route is on ground");
            branches_of_node
                .get_or_insert_with(node, Vec::new)
                .insert(0, branch);
        }
    }
    let end_tiles: OrderedSet<Cell> = routes
        .iter()
        .flat_map(|route| map.route_cells().rect_of(route[0]).cells())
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
        home_street: None,
        streets: map
            .street_network()
            .segments()
            .iter()
            .map(Segment::key)
            .filter(|street| streets.contains(street))
            .collect(),
        adopted: routes,
        end_tiles,
    };
    let corridor = Corridor::new(found, Rc::clone(&grid), map);
    RouteTree::grown(grown, grid, corridor, map)
}
