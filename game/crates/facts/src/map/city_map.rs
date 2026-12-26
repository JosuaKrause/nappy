//! The city of a run: everything that is laid once from its seed and then only read.
//!
//! Replaces `src/city/city_map.gd` for what never changes in a run. What a day paints, shuts and stands on it is
//! `Today`; the two asked together, as nearly every reader wants them, are `CityNow`. The writers of the old class are
//! `CityDraft`, so that a city that is finished cannot be written to.

use crate::below::*;

/// The plan of every block that anchors a lot, in the order the generator planned them.
pub type BlockPlans = OrderedMap<Cell, BlockPlan>;

/// One stretch of a corridor that is a precinct: which corridor, and from which block to which along it.
///
/// The old game's `Vector4i(1 where it runs up the screen, corridor, first block, last block)`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct PrecinctSpan {
    pub runs_up: bool,
    pub corridor: i64,
    pub from_block: i64,
    pub to_block: i64,
}

impl PrecinctSpan {
    /// Whether the precinct crosses the main road `main_road`, which runs up the screen. The old game's
    /// `CityGenerator.lies_across_the_main_road()`.
    pub fn lies_across(self, main_road: i64) -> bool {
        !self.runs_up && self.from_block < main_road && main_road <= self.to_block
    }
}

/// The two blocks of the power station and its front door, once the generator has placed it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PowerStation {
    /// The blocks it takes.
    pub blocks: CellRect,
    /// The street its front door opens onto.
    pub door_street: StreetId,
    /// The tiles of the door.
    pub door: CellRect,
}

/// The map of a run's city.
///
/// Shared as one box that is only read (`Rc<CityMap>`), from the moment `CityDraft::finish()` gives it out. Its fields
/// are what the old `CityMap.capture()` names, which is also its form in a file (`FORM_OF_THE_CITY`); what follows from
/// them (`derived`) is worked out again when a file is read.
///
/// **No purpose change moves a tile that may be walked**, so what is walkable, what is street and what is crossing are
/// asked here, whatever day it is. What *kind* of ground a block's tile is changes with its purpose and is asked of
/// `CityNow::tile_at()`.
#[derive(Clone, Debug)]
pub struct CityMap {
    seed: i64,
    lattice: StreetLattice,
    /// Tiles across and down.
    size: Cell,
    /// Each tile's `TileType`, by row, as the city is first laid (every block at the start of its arc).
    tiles: Vec<u8>,
    main_road: i64,
    home_block: Cell,
    home_rect: CellRect,
    power_station: Option<PowerStation>,
    block_plans: BlockPlans,
    block_layouts: OrderedMap<Cell, BlockLayout>,
    /// A calm zone's anchor and the blocks it covers.
    zones: OrderedMap<Cell, CellRect>,
    precincts: Vec<PrecinctSpan>,
    /// Streets a calm zone or a large building took out of the lattice.
    absent_streets: StreetSet,
    /// Streets a building stands on, each with its lot.
    built_over: OrderedMap<StreetId, CellRect>,
    big_buildings: Vec<CellRect>,
    building_lots: Vec<CellRect>,
    front_yards: Vec<CellRect>,
    alleys: Vec<CellRect>,
    squares: Vec<CellRect>,
    courtyards: Vec<CellRect>,
    /// The region of each junction, by `StreetNetwork::node_of()`.
    region_of_junction: Vec<i32>,
    /// Whether each region has a calm area in it.
    region_has_calm: Vec<bool>,
    /// At which end the wall of a street on a region's boundary stands: true at its first junction.
    boundary_wall_at_a: OrderedMap<StreetId, bool>,
    /// None in an authored scene and on a drawn map.
    tutorial_ground: Option<TutorialGround>,
    /// What the generator could not do, in words, for the run log.
    diagnostics: Vec<String>,
    /// What an authored scene lays over the city; none in a run.
    scene: Option<AuthoredScene>,
    derived: DerivedFromTheCity,
}

/// What follows from a city's facts and is asked too often to work out each time: made once by `CityDraft::finish()`.
#[derive(Clone, Debug)]
struct DerivedFromTheCity {
    grid: TileGrid,
    ground_rule: GroundRule,
    network: StreetNetwork,
    route_cells: RouteCells,
    fixtures: CityFixtures,
    /// The tiles of the precincts' posts.
    posts: CellSet,
    zone_of_block: OrderedMap<Cell, Cell>,
    /// On a draft each writer that changes calm ground or a street makes these again.
    calm_edges: OrderedMap<Cell, CalmEdge>,
    /// Of every block that is a park at some time in its arc, so that nobody makes one while the game runs.
    park_layouts: OrderedMap<Cell, ParkLayout>,
    park_furniture: OrderedMap<Cell, ParkFurniture>,
    chalk_marks: ChalkMarks,
    /// 1 for each tile that may be walked, by row.
    walkable: Vec<u8>,
}

impl CityMap {
    /// How far apart the posts across a precinct's mouth stand, in px.
    pub const BOLLARD_SPACING: f64 = 14.0;
    /// How many tiles wide the power station's front door is.
    pub const POWER_STATION_DOOR_TILES: i32 = 2;

    /// The calm area anchored at `block` as a rect of tiles: the whole lot of a zone, a courtyard's open ground, a
    /// square. The old game asks `ClosurePlanner.calm_area_rect()`, which reads nothing but the map.
    pub fn calm_area_rect(&self, block: Cell) -> CellRect {
        todo!()
    }

    /// The street outside the home, which is never closed: a doorway is not a route. The old game's
    /// `ClosurePlanner.home_street()`.
    pub fn home_street(&self) -> &Segment {
        todo!()
    }

    /// Whether `segment` lies in a precinct. The old game's `TutorialRoute.is_a_precinct()`.
    pub fn is_a_precinct(&self, segment: &Segment) -> bool {
        todo!()
    }

    /// Which region the ground of `segment` is in, or none where it is the boundary of two. The old game's
    /// `RegionPlanner.ground_region_of()`, whose answer for none is -1.
    pub fn ground_region_of(&self, segment: &Segment) -> Option<i64> {
        todo!()
    }

    /// Every street between two regions, where a day puts a wall or a door. The old game's
    /// `RegionPlanner.boundary_segments()`, in its order.
    pub fn boundary_segments(&self) -> Vec<&Segment> {
        todo!()
    }

    /// The region the home is in. The old game's `RegionPlanner.home_region()`.
    pub fn home_region(&self) -> i64 {
        todo!()
    }

    /// The block whose arc makes it the park with the swing of day 12; none where the city plans none. The old game's
    /// `CityGenerator.swing_park()`.
    pub fn swing_park(&self) -> Option<Cell> {
        todo!()
    }

    /// The three points a street door on `segment` stands its bodies at: a hut on each sidewalk and the gate between
    /// them, at the end its wall stands (`wall_stands_at_a()`). The old game's `RegionPlanner.door_positions()`.
    pub fn door_positions(&self, segment: &Segment) -> [Vec2; 3] {
        todo!()
    }

    /// Every point a street door could ever stand at, over all the boundary's streets. The old game's
    /// `MastSites.possible_door_points()`.
    pub fn possible_door_points(&self) -> Vec<Vec2> {
        todo!()
    }

    /// What an authored scene lays over this city; none in a run.
    pub fn scene(&self) -> Option<&AuthoredScene> {
        self.scene.as_ref()
    }

    /// What the generator could not do, in words. The old `recipe_diagnostics()`.
    pub fn diagnostics(&self) -> &[String] {
        &self.diagnostics
    }

    /// What is built into the sidewalks for the whole run.
    pub fn fixtures(&self) -> &CityFixtures {
        &self.derived.fixtures
    }

    /// Which tile a place is in, and where a tile lies.
    pub fn grid(&self) -> &TileGrid {
        &self.derived.grid
    }

    /// How long a way is for a mover: the two shares of `--up-the-screen`, the same for the whole run.
    pub fn ground_rule(&self) -> &GroundRule {
        &self.derived.ground_rule
    }

    /// Tiles across and down.
    pub fn size_in_tiles(&self) -> Cell {
        self.size
    }

    /// Whether this city has its power station — false only on a map `CityGenerator.validation_problems()` would
    /// refuse.
    pub fn has_power_station(&self) -> bool {
        todo!()
    }

    /// The street the power station's front door faces, or none when there is no station.
    pub fn power_station_door_street(&self) -> Option<&Segment> {
        todo!()
    }

    /// The world point in front of the power station's front door: the middle of the sidewalk tiles
    /// `_power_station_door` names, which is where she stands to reach it and what an arrow aims at.
    pub fn power_station_door_position(&self) -> Vec2 {
        todo!()
    }

    /// Whether a street is missing because something was built over it rather than because a calm zone painted a
    /// park across it. The question every rule about *zones* actually wants to ask, now that `_absent_segments` has
    /// two kinds of thing in it.
    pub fn is_hard_blocker(&self, key: StreetId) -> bool {
        todo!()
    }

    /// Whether a tile is inside the home block's own lot — the ground `_place_home` carves the notch out of.
    pub fn is_on_home_block(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The layout of this city's streets and blocks: how wide a street of each direction is, where each lies, and
    /// the rect of a block or a junction box.
    pub fn lattice(&self) -> &StreetLattice {
        todo!()
    }

    /// The street lattice as a graph (`_network`).
    pub fn street_network(&self) -> &StreetNetwork {
        todo!()
    }

    /// The cells the route search walks on (`RouteCells`): which cell a tile is in, and a cell as tiles. The one
    /// every reader of a route's cells asks, whether it holds the day's tree, its grid or neither.
    pub fn route_cells(&self) -> &RouteCells {
        todo!()
    }

    /// The corridor index of the main road, `-1` before generation (`_main_road`).
    pub fn main_road_corridor(&self) -> i64 {
        todo!()
    }

    /// Where day 1's tutorial stands, or none on a map generated without one (`_tutorial_ground`).
    pub fn tutorial_ground(&self) -> Option<&TutorialGround> {
        todo!()
    }

    /// The seed this city was generated from (`_seed_used`), which every placement keyed on the city rather than on
    /// the day hashes in.
    pub fn city_seed(&self) -> i64 {
        todo!()
    }

    /// The tile rect of her own front-door notch (`_home_rect`).
    pub fn home_tile_rect(&self) -> CellRect {
        todo!()
    }

    /// The coordinate of the block she lives on (`_home_block`).
    pub fn home_block_coordinate(&self) -> Cell {
        todo!()
    }

    /// The lot of every building the city stands, in the order the buildings are built (`_building_rects`).
    pub fn building_lots(&self) -> &[CellRect] {
        todo!()
    }

    /// The tile rect of each front yard: a piece of the home block beside her doorstep that cannot hold a floor and
    /// a roof, so it is a lot of its own kind (`_front_yard_rects`). Its tiles are solid, as a building's are, and
    /// no `building_lots()` entry holds them, so whoever puts a body or a picture over every solid tile asks for
    /// these too, as the city does when it stands its buildings (`City._lots_with_a_building()`).
    pub fn front_yard_lots(&self) -> &[CellRect] {
        todo!()
    }

    /// The fewest rows deep a building piece of this city is, one of the sizes its lattice is laid out by
    /// (`CitySizes.house_rows()`). A piece of a lot with a court inside its block may be shallower
    /// (`CityGenerator._least_rows_in()`).
    pub fn least_building_rows(&self) -> i64 {
        todo!()
    }
    /// The stretch of street a scene recipe builds in place of a whole city, `None` for a city: what stands on it, and that
    /// nothing outside it is laid or drawn.
    pub fn stretch(&self) -> Option<&crate::Stretch> {
        todo!()
    }

    /// The precincts as `(axis, corridor, first block, last block)` stretches (`_precinct_spans`).
    pub fn precinct_stretches(&self) -> &[PrecinctSpan] {
        todo!()
    }

    /// The tile rect of every through-alley (`_alley_rects`).
    pub fn alley_lots(&self) -> &[CellRect] {
        todo!()
    }

    /// The tile rect of every plaza (`_square_rects`).
    pub fn square_lots(&self) -> &[CellRect] {
        todo!()
    }

    /// The region the junction `node` (`StreetNetwork.node_of()`) belongs to, or `-1` for one past the regions
    /// recorded or never claimed (`_region_of_junction`).
    pub fn region_of_node(&self, node: i64) -> i64 {
        todo!()
    }

    /// Which regions held a calm area when generation drew them, one byte per region, `1` or `0`
    /// (`_region_has_calm`).
    pub fn region_has_calm(&self) -> &[bool] {
        todo!()
    }

    /// Whether the wall of the boundary segment `key` stands at its `a` end, or `otherwise` for a segment with no
    /// wall end recorded (`_boundary_wall_at_a`).
    pub fn wall_stands_at_a(&self, key: StreetId, otherwise: bool) -> bool {
        todo!()
    }

    /// The tile rect of every courtyard's open ground (`_courtyard_rects`).
    pub fn courtyard_lots(&self) -> &[CellRect] {
        todo!()
    }

    /// The tile rects the city's streets were built over, by segment key (`_built_over`).
    pub fn streets_built_over(&self) -> &OrderedMap<StreetId, CellRect> {
        todo!()
    }

    /// The pair of blocks the power station stands over, `Rect2i()` on a map that has none (`_power_station`).
    pub fn power_station_blocks(&self) -> CellRect {
        todo!()
    }

    /// The sidewalk tiles in front of the power station's door (`_power_station_door`).
    pub fn power_station_door_tiles(&self) -> CellRect {
        todo!()
    }

    /// Every block's arc by block, anchors only (`_block_plans`): what `CityState` is asked through.
    pub fn plans_by_block(&self) -> &BlockPlans {
        todo!()
    }

    /// Whether `block` anchors a lot and so has an arc (`_block_plans`).
    pub fn has_plan_for(&self, block: Cell) -> bool {
        todo!()
    }

    /// The blocks that anchor a lot, each with an arc (`_block_plans`).
    pub fn blocks_with_plans(&self) -> Vec<Cell> {
        todo!()
    }

    /// The carves of `block`, or none for a block that is not an anchor (`_block_layouts`).
    pub fn layout_of(&self, block: Cell) -> Option<&BlockLayout> {
        todo!()
    }

    /// How the park of the lot anchored at `block` is laid out: its paths, its playground, and where they leave
    /// room. Worked out the first time it is asked, which is while the generator carves the block, and the same
    /// object from then on; a playground the block was given otherwise (an authored scene's) stays where it is.
    /// Asked of a block that is or begins as a park; none for one without open ground.
    pub fn park_layout(&self, block: Cell) -> Option<&ParkLayout> {
        todo!()
    }

    /// What stands in the park of the lot anchored at `block` (`ParkFurniture`), worked out the first time it is
    /// asked and the same object from then on. Null for a block without open ground.
    pub fn park_furniture(&self, block: Cell) -> Option<&ParkFurniture> {
        todo!()
    }

    /// The blocks that have a layout (`_block_layouts`).
    pub fn blocks_with_layouts(&self) -> Vec<Cell> {
        todo!()
    }

    /// The anchor block of every multi-block lot (`_zone_rects`).
    pub fn zone_anchors(&self) -> Vec<Cell> {
        todo!()
    }

    /// The rect of blocks the multi-block lot anchored at `anchor` spans (`_zone_rects`).
    pub fn zone_footprint(&self, anchor: Cell) -> CellRect {
        todo!()
    }

    /// The arc planned for `block` (`_block_plans`).
    pub fn plan_of(&self, block: Cell) -> Option<&BlockPlan> {
        todo!()
    }

    /// The landmarks, each as the pair of blocks it joins (`_big_buildings`).
    pub fn big_building_pairs(&self) -> &[CellRect] {
        todo!()
    }

    /// Whether `corridor` on the given axis is the spine — a fact about this city, read off the map rather than re-
    /// derived. There is one main road and it runs north to south, so `vertical` has to be true as well as the
    /// index matching; a phantom arterial on the other axis, weighted like the real one but with no lights and no
    /// dark asphalt, is what computing this per axis instead makes.
    pub fn is_main_road(&self, vertical: bool, corridor: i64) -> bool {
        todo!()
    }

    /// Whether a lattice segment runs along the spine: `is_main_road()` asked of the segment's own axis and
    /// corridor, so the seal planner, the closure planner and the region plan read one answer. False for null.
    pub fn is_main_road_segment(&self, segment: &Segment) -> bool {
        todo!()
    }

    /// Whether any of `tiles` is a tile of the main road's carriageway or crossing paint, asked of the tiles a body
    /// shuts (`ShutGround.tiles_within()`). The one answer the main road's keepers ask: `MainRoadOpenRule` for a
    /// placed row and the seal planner for the site of a seal. False for a city with no main road.
    pub fn main_road_has_any_of(&self, tiles: &[Cell]) -> bool {
        todo!()
    }

    /// What kind of street a stretch of corridor is: the axis, the corridor index, and how far along it in tiles.
    /// `ORDINARY` for anything outside the lattice, which is what every caller means by "not a street I know
    /// about". It takes the along coordinate as well as the corridor because a precinct is three blocks of a street
    /// rather than the whole of it.
    pub fn street_kind(&self, vertical: bool, index: i64, along_tile: i64) -> StreetKind {
        todo!()
    }

    /// The kind of street at a tile, asked about one of the two corridors it may belong to. The along coordinate is
    /// the *other* axis, which is what a stretch is measured along.
    pub fn street_kind_at(&self, vertical: bool, tile: Cell) -> StreetKind {
        todo!()
    }

    /// A tile of walk as long as it is on average over a block and the street beside it, both ways, in the px a
    /// mover covers (`GroundRule.travel()`): what a walk through the city is counted in tiles by. A street's tiles
    /// are longer than a block's, so a block's own tile would count a walk shorter than it is.
    pub fn mean_tile_of_walk(&self) -> f64 {
        todo!()
    }

    /// How deep the framed border band outside the finite map is, in tiles: a block's longer side, on every side.
    /// The southern bridge's road and the unwalkable landscape beneath and beyond that band are drawn wherever the
    /// view asks for them, the player's camera included.
    pub fn outside_depth(&self) -> i64 {
        todo!()
    }

    /// Whether there is a carriageway here. The one question a car asks about a street that a walker never does: a
    /// precinct is paved from frontage to frontage, so it is perfectly walkable ground with nowhere on it a car is
    /// allowed to be. Stated over a point rather than over a corridor, because a precinct is three blocks of a
    /// street and the eight either side of it are an ordinary road that ought to have traffic on it.
    pub fn is_driveable(&self, vertical: bool, index: i64, along_tile: i64) -> bool {
        todo!()
    }

    /// The same for a world tile, checked against both corridors that meet there. A junction box belongs to two
    /// corridors at once, and a precinct on either one paves the whole box — so a car travelling an ordinary street
    /// that happens to cross a precinct is told the truth about the tile it is on rather than only about the street
    /// it is following.
    pub fn is_driveable_at(&self, vertical: bool, tile: Cell) -> bool {
        todo!()
    }

    /// Whether the city as built lets anybody stand on `tile`: walkable ground with no post on it. `passable()` for
    /// `Mover.lattice()`, spelt out because it is the hottest question the map answers.
    pub fn is_walkable(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The tiles a precinct's posts stand on (`post_positions()`), the carriageway band at each mouth's two tiles
    /// at the row.
    pub fn post_tiles(&self) -> &CellSet {
        todo!()
    }

    /// The edge of the calm area `block` anchors (`CalmEdge`): the ground that touches it, its ways in and where a
    /// route to it ends. The one laid when the map was finished (`lay_calm_edges()`), handed to whoever asks; on a
    /// map still being built, or while it shows a part of itself (a recipe's window, a stretch), whose ground is
    /// not the whole map's, the edge as the ground shown stands now.
    pub fn calm_edge(&self, block: Cell) -> Option<&CalmEdge> {
        todo!()
    }

    /// Where each of a precinct's posts stands, in world space: a row of them across the carriageway band at each
    /// end of every precinct span, `BOLLARD_SPACING` apart and centred in the band. What `index_posts()` records
    /// and what the city draws its posts at, so the tiles that stop her and the posts she sees are one list.
    pub fn post_positions(&self) -> Vec<Vec2> {
        todo!()
    }

    /// Street ground: sidewalk, carriageway or crossing. Anything that travels the lattice asks this, because a
    /// corridor may simply not be there — a four-block calm zone is painted over the streets between its blocks,
    /// and those tiles are park somebody walks on rather than street anybody drives down. A crowd agent that only
    /// checked `is_walkable` would drive across the grass.
    pub fn is_street(&self, tile: Cell) -> bool {
        todo!()
    }

    /// A road or a crossing tile: where a car that drives at her strikes her.
    pub fn is_carriageway(&self, tile: Cell) -> bool {
        todo!()
    }

    pub fn is_crossing(&self, tile: Cell) -> bool {
        todo!()
    }

    /// How far into a street the tile lies on each axis (`StreetLattice.offsets_at()`), whatever the tile's type,
    /// so a `ROAD` tile is asked exactly as a `SIDEWALK` one is.
    pub fn corridor_offsets(&self, tile: Cell) -> Cell {
        todo!()
    }

    /// The way the street whose corridor holds `tile` alone runs on the screen, as a unit step: right for a street
    /// across the screen, down for one up it; zero in a junction box, an alley or a block. Read from the lattice,
    /// whatever the tile's type, so a carriageway tile answers as a sidewalk does.
    pub fn street_runs_along(&self, tile: Cell) -> Cell {
        todo!()
    }

    pub fn junction_box_at(&self, tile: Cell) -> Cell {
        todo!()
    }

    /// The `_alley_rects` entry holding `tile`, or an empty rect.
    pub fn alley_at(&self, tile: Cell) -> CellRect {
        todo!()
    }

    /// Whether `tile` is walkable ground of a through-alley: an alley from one street to another (`alley_at()`),
    /// not a courtyard's archway, which is paved as an alley too, nor an alley a later pass of the generation built
    /// over. The ground no route the game plans for her goes through (`RouteTree`, `FinalePlanner`).
    pub fn is_in_a_through_alley(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The `_building_rects` entry holding `tile`, or an empty rect.
    pub fn lot_at(&self, tile: Cell) -> CellRect {
        todo!()
    }

    /// Which way is *away from the carriageway* from a sidewalk tile, as a unit tile step. Zero where the question
    /// has no single answer. A corridor is sidewalk | road | sidewalk across its own axis, so a sidewalk tile has a
    /// kerb on one side and a frontage on the other, and which is which follows from the offset.
    /// Old name: `pavement_inward`.
    pub fn sidewalk_inward(&self, tile: Cell) -> Cell {
        todo!()
    }

    /// Whether the lattice really has this street. False for the ones a calm zone absorbed.
    pub fn has_street(&self, key: StreetId) -> bool {
        todo!()
    }

    /// Every street this city's lattice really has, in the lattice's own order: the network's segments less the
    /// ones a calm zone absorbed (`has_street()`). What the day's locations are laid out over
    /// (`DayLocations.lay_out()`).
    pub fn street_segments(&self) -> Vec<Segment> {
        todo!()
    }

    /// The rect of *blocks* one lot covers — one block for almost everything, and a `CALM_ZONE_SHAPES` footprint
    /// for a zone. `block` may be any member of the lot; the answer is the same for all of them.
    pub fn lot_blocks(&self, block: Cell) -> CellRect {
        todo!()
    }

    /// How many blocks' worth of calm ground this lot has, which is what the sleepiness curve is a function of.
    pub fn calm_lot_blocks(&self, block: Cell) -> i64 {
        todo!()
    }

    /// The tile rect one lot covers, streets between its blocks included.
    pub fn lot_rect(&self, block: Cell) -> CellRect {
        todo!()
    }

    /// The block that stands for the lot this one belongs to. Identity for the 45 lots that are one block, and the
    /// anchor for the members of a zone.
    pub fn anchor_of(&self, block: Cell) -> Cell {
        todo!()
    }

    /// Where the swings of the park at `block` stand, the middle of the ground they cover, so that a caller can
    /// point at them rather than at the whole playground: what the park's own playground says
    /// (`ParkLayout.laid_out()`), INF where it has none.
    pub fn swing_position(&self, block: Cell) -> Vec2 {
        todo!()
    }

    /// The home's first tile (`_home_rect`'s corner): where a flood from home starts.
    pub fn home_tile(&self) -> Cell {
        todo!()
    }

    pub fn home_world_position(&self) -> Vec2 {
        todo!()
    }

    /// Where a day starts and ends: the sidewalk outside the front door, not the doorway itself. Spawning in the
    /// doorway drew her standing on top of the door.
    pub fn doorstep_world_position(&self) -> Vec2 {
        todo!()
    }

    /// The sidewalk tiles below the notch her door stands in, the ones she comes out onto.
    pub fn doorstep_tiles(&self) -> Vec<Cell> {
        todo!()
    }

    /// Where stepping out of her front door, facing south, puts her: centred under the door (the door stands at the
    /// middle of the notch's back wall, the notch being two tiles wide), half a tile below its foot, on the notch's
    /// first row.
    pub fn stepping_out_position(&self) -> Vec2 {
        todo!()
    }

    /// What a block was generated as. Fixed for the run — building heights, alley chances and the resistance's
    /// placements all key off this rather than off today's purpose.
    pub fn starting_purpose(&self, block: Cell) -> BlockPurpose {
        todo!()
    }

    /// The lot nearest a world position, named by one of its blocks. Events happen on streets, between blocks, so
    /// "which block did this happen to" is nearest-centre rather than containment — and it is nearest *lot* centre,
    /// so a fire on the edge of a four-block park is attributed to the park rather than to one quarter of it that
    /// has no arc of its own.
    pub fn block_at(&self, world_position: Vec2) -> Cell {
        todo!()
    }

    /// The lot whose ground `world_position` is on, named by its anchor block: what asks which park she is in asks
    /// this. `block_at()` names the lot with the nearest middle, which along the rim of a park of several blocks is
    /// a house block across the street. A place on a street answers the block before it, which for a street a zone
    /// absorbed is the zone's own.
    pub fn lot_holding(&self, world_position: Vec2) -> Cell {
        todo!()
    }

    /// The ground a purpose puts in its open rect. Everything degraded lands on `SPOILED`, which is the whole idea:
    /// the same ground, no longer worth walking to.
    pub fn open_tile_for(purpose: BlockPurpose) -> TileType {
        todo!()
    }

    /// Whether a sweep reached a tile. Out of bounds is not reached rather than an error, which is what every
    /// caller means by it.
    pub fn reaches(&self, field: &[i32], tile: Cell) -> bool {
        todo!()
    }

    /// How far a sweep had to walk to a tile, or -1 if it never got there.
    pub fn distance_at(&self, field: &[i32], tile: Cell) -> i64 {
        todo!()
    }

    /// Walkable tiles immediately outside a lot — its sidewalk, effectively. Used to place things "at" a district
    /// when the district itself is solid building.
    pub fn perimeter_tiles(&self, block: Cell) -> Vec<Cell> {
        todo!()
    }

    /// Where a chalk mark may stand (`ChalkMarks`), worked out the first time it is asked and the same object until
    /// a tile changes.
    pub fn chalk_marks(&self) -> &ChalkMarks {
        todo!()
    }

    pub fn rect_tiles(&self, rect: CellRect) -> Vec<Cell> {
        todo!()
    }

    /// Whether an authored scene lays a stretch of street by hand here, outside of which there is nothing.
    pub fn has_stretch(&self) -> bool {
        todo!()
    }

    /// Whether `tile` lies on the stretch of street an authored scene lays by hand.
    pub fn in_stretch(&self, tile: Cell) -> bool {
        todo!()
    }
}
