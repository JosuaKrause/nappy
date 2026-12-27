//! Maps drawn by hand for the tests of this part: the game's streets with houses between them, and on them the few parks,
//! alleys and dead ends a case names.

use base::{BlockPurpose, Cell, CellRect, CitySizes, StreetId, StreetLattice, TileType};
use facts::{
    BlockLayout, BlockPlan, BlockSide, CityDraft, CityMap, CityNow, CityState, DawnWishes, Today,
};

pub(crate) fn key(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

/// The streets with her door in the south front of the block `home` and the main road on the corridor `main_road`.
pub(crate) fn streets(main_road: i64, home: Cell) -> CityDraft {
    streets_of(&CitySizes::of_the_game(), main_road, home)
}

/// The same on streets and blocks of `sizes`.
pub(crate) fn streets_of(sizes: &CitySizes, main_road: i64, home: Cell) -> CityDraft {
    let lattice = StreetLattice::new(sizes, None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let at = lattice.offsets_at(tile);
        if at.x < 0 && at.y < 0 {
            continue;
        }
        let is_road = (at.x >= 0 && lattice.up().is_road(at.x.into()))
            || (at.y >= 0 && lattice.across().is_road(at.y.into()));
        let kind = if is_road {
            TileType::Road
        } else {
            TileType::Sidewalk
        };
        draft.set_tile(tile, kind);
    }
    draft.lay_main_road(main_road);
    let lot = lattice.block_rect(home);
    let notch = CellRect::new(lot.position.x + lot.size.x / 2 - 1, lot.end().y - 2, 2, 2);
    draft.record_home_block(home);
    draft.lay_home(notch);
    draft.fill_rect(notch, TileType::Home);
    draft
}

/// Makes the blocks of `blocks` one park, the streets between them its ground.
pub(crate) fn lay_a_park(draft: &mut CityDraft, blocks: CellRect) {
    let ground = draft.laid().lattice().blocks_rect(blocks);
    let anchor = blocks.position;
    draft.plan_block(anchor, BlockPlan::of(BlockPurpose::Park));
    if blocks.size != Cell::new(1, 1) {
        draft.record_zone(anchor, blocks);
        for block in blocks.cells() {
            draft.record_zone_member(block, anchor);
            if block.y > anchor.y {
                draft.mark_street_absent(key(block.x, block.y, false));
            }
            if block.x > anchor.x {
                draft.mark_street_absent(key(block.x, block.y, true));
            }
        }
    }
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(ground);
    draft.carve_block(anchor, layout);
    draft.fill_rect(ground, TileType::Park);
}

/// A court inside `block`, a calm area with one archway, down to the street south of it. Gives the court's ground.
pub(crate) fn lay_a_court(draft: &mut CityDraft, block: Cell) -> CellRect {
    let lot = draft.laid().lattice().block_rect(block);
    let court = CellRect::new(lot.position.x + 2, lot.position.y + 2, 4, 4);
    let way_in = lot.end().y - court.end().y;
    let archway = CellRect::new(court.position.x + 2, court.end().y, 2, way_in);
    draft.plan_block(block, BlockPlan::of(BlockPurpose::Courtyard));
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(court);
    layout.carve_passage(archway);
    draft.carve_block(block, layout);
    draft.fill_rect(court, TileType::Courtyard);
    draft.fill_rect(archway, TileType::Alley);
    court
}

/// Makes `street` a dead end: gone, with a wall across one of its ends.
pub(crate) fn wall_off(draft: &mut CityDraft, street: StreetId, at_a: bool) {
    let network = draft.laid().street_network();
    let wall = network.by_key(street).expect("a street").mouth_rect(at_a);
    draft.mark_street_absent(street);
    draft.fill_rect(wall, TileType::Building);
}

/// Stands the power station over two blocks side by side, its door on the south street of `door_block`.
pub(crate) fn stand_the_station(draft: &mut CityDraft, blocks: CellRect, door_block: Cell) {
    let map = draft.laid();
    let between = *map
        .street_network()
        .beside_block(blocks.position, BlockSide::East)
        .expect("a street between the two");
    let lot = map.lattice().block_rect(door_block);
    let door = CellRect::new(lot.position.x + (lot.size.x - 2) / 2, lot.end().y, 2, 1);
    let front = map.street_network().segment_containing(door.position);
    let front = front.expect("a street at the door").key();
    draft.mark_street_absent(between.key());
    draft.fill_rect(between.tile_rect(), TileType::Building);
    draft.record_power_station(blocks, front, door);
}

/// The ground of `day` on `map`, with nothing used up but `spent`.
pub(crate) fn painted(map: &CityMap, day: i64, spent: &[Cell]) -> Today {
    let mut trace = base::RunTrace::new();
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), day, &mut trace);
    let wishes = DawnWishes {
        spent_calm: spent.to_vec(),
        act: base::tuning::act_for_day(day),
        day,
        ..DawnWishes::default()
    };
    let mut today = Today::new(map);
    today.repaint(map, &state, &wishes, &mut trace);
    today
}

pub(crate) fn on<'a>(map: &'a CityMap, today: &'a Today) -> CityNow<'a> {
    CityNow { map, today }
}
