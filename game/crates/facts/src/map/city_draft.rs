//! A city while it is being made: the writers of the map, for the generator, the dressing and the authored scenes.
//!
//! Replaces the writing half of `src/city/city_map.gd`. The making itself is the parts' `city-making`,
//! `closures-and-regions` (which region each junction is in) and `city-dressing` (the fixtures).

use crate::below::*;

/// A city that is not finished. The generator lays facts into it and asks the same questions of it that are asked of a
/// finished one (`so_far()`), since it checks each choice against the city as it stands.
///
/// What follows from the facts (`CityMap`'s derived part) is brought up to date by the writer that changes it, so no
/// question of a draft is answered from before a write.
#[derive(Clone, Debug)]
pub struct CityDraft {
    map: CityMap,
    /// The day before the first: the ground as laid, nothing shut and nothing standing.
    before_the_first_day: Today,
}

impl CityDraft {
    /// Paints every block as its plan begins, which the generator does once the arcs are laid and before it asks which
    /// ground is walkable and which is calm. The old `map.repaint(CityState.new())`, with nothing shut and nothing told.
    pub fn repaint(&mut self) {
        todo!()
    }

    /// An empty city over `lattice`: every tile a building, no street taken out. `rule` is how long its ways are.
    pub fn new(lattice: &StreetLattice, rule: GroundRule) -> Self {
        todo!()
    }

    /// A city drawn by hand, for the tests of every part: `rows` from the top, one letter a tile, over `lattice`. A
    /// letter for each `TileType`:
    ///
    /// `#` building, `.` sidewalk, `=` road, `x` crossing, `,` park, `:` playground, `s` square, `c` courtyard,
    /// `a` alley, `H` home, `|` a precinct's paving. A letter it does not know is an error that names the row.
    pub fn drawn(lattice: &StreetLattice, rows: &[&str]) -> Result<Self, String> {
        todo!()
    }

    /// The city as far as it is laid, to be asked.
    pub fn so_far(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.before_the_first_day,
        }
    }

    /// The finished city, which nobody writes to again. Whatever follows from its facts is worked out here, the calm
    /// edges and the parks' layouts included, so that nothing is made while the game runs.
    pub fn finish(self) -> CityMap {
        todo!()
    }

    /// Lays an authored scene over the city (the part `scene-recipes`).
    pub fn lay_a_scene(&mut self, scene: AuthoredScene) {
        todo!()
    }

    /// Replaces the lots of buildings the city stands (`_building_rects`).
    pub fn set_building_lots(&mut self, lots: &[CellRect]) {
        todo!()
    }

    /// Records the seed the city is generated from (`_seed_used`).
    pub fn generated_from(&mut self, seed_value: i64) {
        todo!()
    }

    /// Records the block she lives on (`_home_block`).
    pub fn record_home_block(&mut self, block: Cell) {
        todo!()
    }

    /// Records which corridor is the main road (`_main_road`).
    pub fn lay_main_road(&mut self, corridor: i64) {
        todo!()
    }

    /// Records where day 1's tutorial stands (`_tutorial_ground`).
    pub fn lay_tutorial(&mut self, ground: TutorialGround) {
        todo!()
    }

    /// Records the tile rect of her own front-door notch (`_home_rect`).
    pub fn lay_home(&mut self, rect: CellRect) {
        todo!()
    }

    /// Records one more courtyard's open ground, as a tile rect (`_courtyard_rects`).
    pub fn add_courtyard(&mut self, rect: CellRect) {
        todo!()
    }

    /// Forgets every precinct (`_precinct_spans`).
    pub fn clear_precincts(&mut self) {
        todo!()
    }

    /// Records a precinct, `(axis, corridor, first block, last block)` (`_precinct_spans`).
    pub fn add_precinct(&mut self, span: PrecinctSpan) {
        todo!()
    }

    /// Records the lots of buildings the city stands (`_building_rects`).
    pub fn add_building_lots(&mut self, rects: &[CellRect]) {
        todo!()
    }

    /// Records the lot of one more building (`_building_rects`).
    pub fn add_building_lot(&mut self, rect: CellRect) {
        todo!()
    }

    /// Records one more front yard, a tile rect (`_front_yard_rects`).
    pub fn add_front_yard(&mut self, rect: CellRect) {
        todo!()
    }

    /// Notes a pinned choice the generator could not honor, for the recipe to report (`_recipe_diagnostics`).
    pub fn note_diagnostic(&mut self, text: &str) {
        todo!()
    }

    /// Records a multi-block lot: the rect of blocks it spans, by its anchor block (`_zone_rects`).
    pub fn record_zone(&mut self, anchor: Cell, footprint: CellRect) {
        todo!()
    }

    /// Records that `block` belongs to the lot anchored at `anchor` (`_zone_anchor`).
    pub fn record_zone_member(&mut self, block: Cell, anchor: Cell) {
        todo!()
    }

    /// Takes a street out of the lattice for good, as a four-block calm zone or a dead end does
    /// (`_absent_segments`).
    pub fn mark_street_absent(&mut self, key: StreetId) {
        todo!()
    }

    /// Puts a street back in the lattice (`_absent_segments`).
    pub fn restore_street(&mut self, key: StreetId) {
        todo!()
    }

    /// Records that a hard blocker built over the street `key`, now solid on `rect` (`_built_over`).
    pub fn record_built_over(&mut self, key: StreetId, rect: CellRect) {
        todo!()
    }

    /// Forgets that the street `key` was built over (`_built_over`).
    pub fn forget_built_over(&mut self, key: StreetId) {
        todo!()
    }

    /// Plans `block`'s arc (`_block_plans`).
    pub fn plan_block(&mut self, block: Cell, plan: BlockPlan) {
        todo!()
    }

    /// Gives `block` its carves (`_block_layouts`).
    pub fn carve_block(&mut self, block: Cell, layout: BlockLayout) {
        todo!()
    }

    /// Records a plaza (`_square_rects`).
    pub fn add_square(&mut self, rect: CellRect) {
        todo!()
    }

    /// Records a through-alley (`_alley_rects`).
    pub fn add_alley(&mut self, rect: CellRect) {
        todo!()
    }

    /// Records which region each junction belongs to, indexed by `StreetNetwork.node_of()` (`_region_of_junction`).
    pub fn record_junction_regions(&mut self, regions: &[i32]) {
        todo!()
    }

    /// Records which regions held a calm area, one byte per region (`_region_has_calm`).
    pub fn record_calm_regions(&mut self, calm: &[bool]) {
        todo!()
    }

    /// Records the end each boundary segment's wall stands at, segment key -> `true` for its `a` end
    /// (`_boundary_wall_at_a`).
    pub fn record_wall_ends(&mut self, ends: &OrderedMap<StreetId, bool>) {
        todo!()
    }

    /// Records a landmark over the pair of blocks `pair` (`_big_buildings`).
    pub fn add_big_building(&mut self, pair: CellRect) {
        todo!()
    }

    /// Forgets the landmark recorded last (`_big_buildings`).
    pub fn drop_last_big_building(&mut self) {
        todo!()
    }

    /// Records the power station: the pair of blocks it stands over, the street its door opens onto and the
    /// sidewalk tiles in front of the door (`_power_station`, `_power_station_door_key`, `_power_station_door`).
    pub fn record_power_station(
        &mut self,
        pair: CellRect,
        door_key: StreetId,
        door_rect: CellRect,
    ) {
        todo!()
    }

    /// A copy of the tile bytes, to put back with `restore_tiles()` (`_tiles`).
    pub fn tiles_snapshot(&self) -> Vec<u8> {
        todo!()
    }

    /// Puts back the tile bytes `tiles_snapshot()` copied (`_tiles`).
    pub fn restore_tiles(&mut self, snapshot: &[u8]) {
        todo!()
    }

    pub fn set_tile(&mut self, tile: Cell, kind: TileType) {
        todo!()
    }

    pub fn fill_rect(&mut self, rect: CellRect, kind: TileType) {
        todo!()
    }

    /// Records the post tiles: the precincts' posts from `_precinct_spans` (`post_positions()`), and the footing of
    /// every quiet square's statue or fountain (`BlockLayout.monument_rect()`), which is solid ground she walks
    /// round for the whole run as a row of posts is. Call it again whenever the spans or the layouts change.
    pub fn index_posts(&mut self) {
        todo!()
    }

    /// Lays the city's fixtures, the street trees and the crossings' lamps (`fixtures()`,
    /// `CityFixtures.laid_for()`), replacing whatever was laid before.
    pub fn lay_fixtures(&mut self, fixtures: CityFixtures) {
        todo!()
    }

    /// Lays the edge of every block's open ground (`calm_edge()`). Whatever finishes the map calls it while the map
    /// shows itself whole, once the streets and the blocks are final: from there no tile's walkability changes, so
    /// an edge serves every day of the run. The scene recipes' city builder calls it again after it has written a
    /// stretch's ground.
    pub fn lay_calm_edges(&mut self) {
        todo!()
    }
}

/// What an authored scene (a recipe) lays over a city: the window it is played in, and what stands in it whatever the
/// day would do. It takes the place of the old map's `_recipe_*` and `_stretch_*` fields and their writers.
#[derive(Clone, Debug, Default)]
pub struct AuthoredScene {
    /// The tiles the scene shows; everything outside is void to it.
    pub window: CellRect,
    /// Whether the scene is a whole city's window rather than a stretch of its own.
    pub has_exterior: bool,
    /// The tiles as the scene's dawn painted them, by row; empty where the day paints them as ever.
    pub dawn_tiles: Vec<u8>,
    /// The streets the scene closes.
    pub closures: Vec<RoadClosure>,
    /// Where each street tree of the scene stands.
    pub trees: Vec<Cell>,
    /// A tree moved from one tile to another.
    pub tree_moves: OrderedMap<Cell, Cell>,
    /// A stretch of street laid by hand, with its own houses and things.
    pub stretch: Option<Stretch>,
}

/// A stretch of street an authored scene lays by hand.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Stretch {
    /// The tiles of the stretch and what each is.
    pub tiles: OrderedMap<Cell, TileType>,
    /// A crack in the paving, by tile, as the picture's cell.
    pub cracks: OrderedMap<Cell, Cell>,
    /// How the building on each lot looks, as the recipe's file says it.
    pub buildings: Vec<(CellRect, Json)>,
    /// Things standing on it, as the recipe's file says them.
    pub props: Vec<Json>,
    /// Litter on it, as the recipe's file says it.
    pub litter: Vec<Json>,
}
