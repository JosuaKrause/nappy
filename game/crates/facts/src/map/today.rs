//! What a day does to the city: the ground it paints, what it shuts, and what stands on it.
//!
//! Replaces `src/city/city_map.gd` for what changes from day to day and within one. `Today` is a value of its own that
//! the `Day` holds; the map beside it is never written to.

use crate::below::*;

/// Who stands a body on the ground.
///
/// A plan and its live event are two owners on purpose: the plan's body is recorded at dawn and stays while its event
/// streams out, and what the event gives back is its own record alone, so neither opens ground the other still stands on.
/// Each kind of owner is a variant of its own, so that two parts never give out the same number.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BodyOwner {
    /// The body of a plan, for the whole day.
    Plan(PlanId),
    /// The body of a live event while it is in the world, one with no plan behind it included.
    Live(EventId),
    /// A heap of the day's garbage, by its place in the city's list.
    Garbage(u32),
    /// A thing that stands in a park, by its place in the city's list.
    ParkThing(u32),
    /// A stretch of the cordon round the fenced park, by its place in the cordon's list.
    Cordon(u32),
    /// The ground kept free at her doorstep while the day begins.
    Doorstep,
}

/// What a dawn asks of the ground beyond what the blocks' arcs say, handed to `Today::repaint()`. It takes the place of
/// the old map's fields "for the next repaint" (`set_spent_calm()`, `set_fenced_park_state()`).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct DawnWishes {
    /// The calm areas she has slept in this act (`RunState::settled_this_act()`), to be shut where enough others stay.
    pub spent_calm: Vec<Cell>,
    /// The park that is already fenced, with the act it was fenced in.
    pub fenced: Option<(Cell, i64)>,
    /// The act today is in.
    pub act: i64,
}

/// The city's ground today.
///
/// Its form in a file is `FORM_OF_TODAY`: what a dawn leaves in it, before anything is stood on it by the walk.
#[derive(Clone, Debug)]
pub struct Today {
    day: i64,
    /// Each tile's `TileType` today, by row.
    tiles: Vec<u8>,
    /// Where each type of tile lies, in the order of the rows.
    tiles_by_type: OrderedMap<TileType, Vec<Cell>>,
    calm_blocks: Vec<Cell>,
    playgrounds: Vec<CellRect>,
    /// The calm areas shut because she used them.
    shut_calm: Vec<Cell>,
    shut_tiles: CellSet,
    fenced_park: Option<(Cell, i64)>,
    fenced_tiles: CellSet,
    held: HeldStreets,
    /// Tree pits a closure or a seal has emptied.
    closure_tree_pits: CellSet,
    seal_tree_pits: CellSet,
    /// Posts, closed ground, soft seals and bodies.
    blocked: BlockedLayer,
    /// Counts the times the day's records were made anew, for whoever keeps something read off them.
    record_version: i64,
}

/// The writers. `repaint()` begins a day; the closures, the seals and the regions write after it, and while she walks
/// only bodies are stood and released.
impl Today {
    /// The ground of `map` as it is laid, with nothing shut: day 0.
    pub fn new(map: &CityMap) -> Self {
        todo!()
    }

    /// Shuts the park at `block` to her as the day's park closure does, its fence's tiles with it, and records it as the
    /// park fenced in `act`.
    pub fn fence_the_park(&mut self, map: &CityMap, block: Cell, act: i64) {
        todo!()
    }

    /// Clears today's held segments. Called once per day, before anything is added — see `held_streets()`.
    pub fn clear_day_holds(&mut self) {
        todo!()
    }

    /// Marks one segment as held for today, for `why`. See `held_streets()`.
    pub fn hold_segment(&mut self, key: StreetId, why: HeldFor) {
        todo!()
    }

    /// Clears today's soft seals. See `soft_sealed_tiles()`.
    pub fn clear_day_soft_seals(&mut self) {
        todo!()
    }

    /// Marks one tile as soft-sealed to walkers for today. See `soft_sealed_tiles()`.
    pub fn seal_soft_tile(&mut self, tile: Cell) {
        todo!()
    }

    /// Today's fallen-tree closures' pits, replacing whatever was there. See `_closure_tree_pits`.
    pub fn set_closure_tree_pits(&mut self, tiles: &[Cell]) {
        todo!()
    }

    /// Today's fallen-tree seals' pits, replacing whatever was there. See `_closure_tree_pits`.
    pub fn set_seal_tree_pits(&mut self, tiles: &[Cell]) {
        todo!()
    }

    /// Takes today's closed streets out of the network — the tiles genuinely cut off by the barriers, not the whole
    /// street on the assumption that they are. The barriers stand at the two mouths, and a street with an alley
    /// mouth or a courtyard archway opening onto its middle is still reachable from that side, whichever end the
    /// barriers seal; a street with no such opening is unreachable end to end exactly as it always was.
    pub fn close_streets(&mut self, map: &CityMap, closures: &[RoadClosure], dug_up: &[RoadDugUp]) {
        todo!()
    }

    /// Begins a day: paints every block's inside for the purpose `state` has it at, lets go of yesterday's closed
    /// ground, and shuts the calm areas she used where enough others stay (the old `ClosurePlanner.calm_to_shut()`),
    /// never one that `state` has forced open. Of each area she used that it weighs, `trace` is told, as the kind
    /// `"plan"`, that it is shut, or that it stays open and why: too few would stay open, ground would be cut off from
    /// the doorstep, or too few would stay reachable.
    pub fn repaint(
        &mut self,
        map: &CityMap,
        state: &CityState,
        wishes: &DawnWishes,
        trace: &mut RunTrace,
    ) {
        todo!()
    }

    /// Re-reads which blocks are calm and which playgrounds are open from `state`, after a block's purpose changed
    /// during the day — day 12's park, taken once she has reached its swing. No ground is repainted: the park stays
    /// grass while the police cordon it off (`ParkCordon`).
    pub fn recompute_calm(&mut self, map: &CityMap, state: &CityState) {
        todo!()
    }

    /// Clears today's solid bodies, once a day.
    pub fn clear_day_obstructions(&mut self) {
        todo!()
    }

    /// Records one body given by the tiles it stands on, under `owner`, an `Object.get_instance_id()` handed back
    /// later to `release_obstruction()`: it shuts the lanes those tiles name (`ShutLanes.under()`). One that
    /// `gives_way` is overlooked by whoever chooses the place of a figure to be put down (`Mover.put_down()`).
    pub fn obstruct_tiles(&mut self, owner: BodyOwner, tiles_covered: &[Cell], gives_way: bool) {
        todo!()
    }

    /// Records one body's footprint and the lanes of the road it shuts under `owner`, as `obstruct_tiles()` does
    /// one that is known by its tiles alone.
    pub fn obstruct_body(
        &mut self,
        owner: BodyOwner,
        tiles_covered: &[Cell],
        lanes_shut: &ShutLanes,
    ) {
        todo!()
    }

    /// Gives one body's footprint back; an unknown owner is a no-op.
    pub fn release_obstruction(&mut self, owner: BodyOwner) {
        todo!()
    }
}

/// What can be asked of the day alone.
impl Today {
    /// Which day this ground is of.
    pub fn day(&self) -> i64 {
        self.day
    }

    /// What stands on the ground, by layer.
    pub fn blocked(&self) -> &BlockedLayer {
        &self.blocked
    }

    /// Changes whenever the day's records are made anew.
    pub fn record_version(&self) -> i64 {
        self.record_version
    }

    /// Whether a tile is ground of a calm area today's route tree has been told to leave alone. See `_shut_calm`.
    /// Never a reason her body, or the crowd's, treats the tile any differently — `is_walkable()` and `is_open()`
    /// answer the same for it as for any other calm ground, unless it is also `_fenced_park`'s, which is
    /// `is_closed()` too.
    pub fn is_shut(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Today's held streets and why each is held, the one answer every reader asks. See `_held`.
    pub fn held_streets(&self) -> &HeldStreets {
        todo!()
    }

    /// Tiles a soft seal's own body stands on, shut to walkers only for today — the carriageway underneath a soft
    /// seal is untouched, so a car still drives straight through it.
    pub fn soft_sealed_tiles(&self) -> &CellSet {
        todo!()
    }

    /// Whether the street tree that stands in this pit is missing today, because the day put a fallen tree there.
    /// `City` reads it to decide which of its street-tree props to draw.
    pub fn is_tree_pit_emptied(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The blocks that are calm ground right now, anchor blocks only (`_calm_blocks`).
    pub fn calm_blocks_now(&self) -> &[Cell] {
        todo!()
    }

    /// The one calm area barriers stand around today, or `Vector2i(-1, -1)` (`_fenced_park`).
    pub fn fenced_park_block(&self) -> Option<Cell> {
        todo!()
    }

    /// Whether `tile` is ground of today's fenced park (`_fenced_tiles`), and so shut by the park's fence and not
    /// by a closed street.
    pub fn is_in_the_fenced_park(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The act today's fenced park was chosen in, or 0 when none stands today (`_fenced_park_act`).
    pub fn fenced_park_act(&self) -> i64 {
        todo!()
    }

    /// The calm areas taken off today's route tree, as the blocks that anchor them (`_shut_calm`).
    pub fn shut_calm(&self) -> &[Cell] {
        todo!()
    }

    /// The tile rect of each playground currently in the city (`_playgrounds`).
    pub fn playground_rects(&self) -> &[CellRect] {
        todo!()
    }

    /// The tiles of the streets closed today, as a set (`_closed_tiles`).
    pub fn closed_tile_set(&self) -> &CellSet {
        todo!()
    }

    /// The same as they stand, for whoever answers as a [`WorldMap`] over a map and a day it owns.
    pub fn walk_tiles(&self) -> &[u8] {
        &self.tiles
    }

    /// Every tile's type as `tile_at()` answers it, a byte a tile, row by row (a tile's place is `y *
    /// size_in_tiles().x + x`): what a whole-map reader that would ask `tile_at()` of every tile takes in one call.
    /// A map answering as its own grid hands the grid; one showing a stretch or a recipe's rectangle only is asked
    /// tile by tile, as the game asks it.
    pub fn tile_types(&self) -> Vec<u8> {
        todo!()
    }

    pub fn is_closed(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Every tile of a given type, as `tile_at()` answers it. Cached, since the scheduler samples these every day;
    /// each writer of the tiles drops the lists it can change, and each switch of the recipe window or the stretch
    /// drops them all, so a list is never the other state's.
    pub fn tiles_of_type(&self, kind: TileType) -> &[Cell] {
        todo!()
    }
}

/// The city as it is now: the map and the day on it, borrowed for one call.
///
/// This is what a part is handed where the old code holds a `CityMap`. It is as small as two references, so it is
/// passed by value, and it is never kept: no type of a part has a lifetime.
#[derive(Clone, Copy, Debug)]
pub struct CityNow<'a> {
    pub map: &'a CityMap,
    pub today: &'a Today,
}

impl CityNow<'_> {
    /// Whether `tile` is ground an authored stretch cut off: walkable in the city, void in the scene, which is the end of
    /// one of its streets rather than a wall. False where no scene lays a stretch.
    pub fn is_cut_off(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Today's calm ground as areas, each with its ground and the streets it is entered from, in the order of
    /// `Today::calm_blocks_now()`. The old game's `ClosurePlanner.calm_areas()`.
    pub fn calm_areas(&self) -> Vec<CalmArea> {
        todo!()
    }

    /// Whether the street segment a tile stands on is held today. False for a tile inside a junction or a block
    /// interior, where `StreetNetwork.segment_containing` names no segment at all.
    pub fn is_held_at(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether the street segment a tile stands on is held today for a body across it — a closure, a region wall or
    /// a hard seal, even where the street is also held for the home block — rather than only for the catalogue, as
    /// a region door and the streets round the home block are (`HeldStreets.has_a_body_across()`). False inside a
    /// junction or a block.
    pub fn is_barred_at(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether `tile` lies inside one of `walled_alleys` — today's crossing alleys where the region wall stands
    /// rather than a door (`RegionPlan.walled_alleys()`).
    pub fn is_in_walled_alley(&self, tile: Cell, walled_alleys: &[CellRect]) -> bool {
        todo!()
    }

    /// What calm ground today has, by kind, as the run log and the console print it: `arcs` (the run's block arcs)
    /// says what each calm block is for. Cheap, and the thing most worth knowing about a day now that a day can
    /// only be won on calm ground. `none` when no block is calm.
    pub fn calm_summary(&self, arcs: &CityState) -> String {
        todo!()
    }

    pub fn tile_at(&self, tile: Cell) -> TileType {
        todo!()
    }

    /// Walkable *and* open: what the player can actually use today. Anything choosing a place to put something — an
    /// event, a crowd agent, a resistance contact — wants this rather than `is_walkable`, or it will put it
    /// somewhere nobody can reach.
    pub fn is_open(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The lattice as a route search must see it: the streets this city never had, plus whatever today has shut on
    /// top of them. Every `StreetNetwork` call that takes a `closed` set wants this rather than the day's closures
    /// alone.
    pub fn blocked_segments(&self, closed_today: &StreetSet) -> StreetSet {
        todo!()
    }

    pub fn tile_type_at_world(&self, world_position: Vec2) -> TileType {
        todo!()
    }

    /// Whether `world_position` is calm ground at all — park, forest, quiet square, courtyard or playground — for
    /// the run log's arrivals and the debug readout, which want the yes or no. The baby asks how fast the
    /// sleepiness fills instead (`City.sleepiness_multiplier()`), because calm ground is a rate to it rather than a
    /// kind of place.
    pub fn is_calm_zone(&self, world_position: Vec2) -> bool {
        todo!()
    }

    /// Whether `world_position` is on an alley tile, for the baby's decay (`City.is_alley()`) and the debug
    /// readout, which want the yes or no.
    pub fn is_alley(&self, world_position: Vec2) -> bool {
        todo!()
    }

    /// Walking distance in tiles from `from` to every reachable walkable tile, as a flat grid indexed `y * size.x +
    /// x`. Negative where the tile cannot be reached. Read it with `reaches()` and `distance_at()` rather than
    /// indexing it by hand. Flat rather than a `Vector2i -> int` ordered map because this is the most-run piece of
    /// arithmetic in the project:
    pub fn walk_field(&self, from: Cell, blocked: &CellSet) -> Vec<i32> {
        todo!()
    }

    /// Multi-source version: distance to the nearest of `sources`. One sweep answers "how far is the nearest park
    /// from anywhere", which is how the home is placed.
    pub fn walk_field_from(&self, sources: &[Cell], blocked: &CellSet) -> Vec<i32> {
        todo!()
    }

    /// Whether a sweep reached a calm tile outside `besides`: the same as asking `reaches()` of each of
    /// `calm_tiles()` that `besides` does not hold, without listing them, so the scan ends at the first calm tile
    /// reached.
    pub fn reaches_calm_outside(&self, field: &[i32], besides: CellRect) -> bool {
        todo!()
    }

    /// Every calm tile in the city right now. It is the only ground a day can be won on, so it is what "how hard is
    /// today" actually means.
    pub fn calm_tiles(&self) -> Vec<Cell> {
        todo!()
    }
}

impl WorldMap for CityNow<'_> {
    fn blocked(&self) -> &BlockedLayer {
        &self.today.blocked
    }

    fn has_ground(&self) -> bool {
        true
    }

    fn grid(&self) -> &TileGrid {
        self.map.grid()
    }

    fn ground_rule(&self) -> &GroundRule {
        self.map.ground_rule()
    }

    fn size_in_tiles(&self) -> Cell {
        self.map.size_in_tiles()
    }

    fn fixtures(&self) -> &CityFixtures {
        self.map.fixtures()
    }

    fn lattice(&self) -> Option<&StreetLattice> {
        Some(self.map.lattice())
    }

    fn day_record_version(&self) -> i64 {
        self.today.record_version
    }

    fn is_walkable(&self, tile: Cell) -> bool {
        self.map.is_walkable(tile)
    }

    fn walk_tiles(&self) -> &[u8] {
        &self.today.tiles
    }

    fn is_street(&self, tile: Cell) -> bool {
        self.map.is_street(tile)
    }

    fn is_carriageway(&self, tile: Cell) -> bool {
        self.map.is_carriageway(tile)
    }

    fn is_crossing(&self, tile: Cell) -> bool {
        self.map.is_crossing(tile)
    }

    fn sidewalk_inward(&self, tile: Cell) -> Cell {
        self.map.sidewalk_inward(tile)
    }

    fn corridor_offsets(&self, tile: Cell) -> Cell {
        self.map.corridor_offsets(tile)
    }

    fn junction_box_at(&self, tile: Cell) -> Cell {
        self.map.junction_box_at(tile)
    }

    fn street_kind_at(&self, vertical: bool, tile: Cell) -> StreetKind {
        self.map.street_kind_at(vertical, tile)
    }

    fn alley_at(&self, tile: Cell) -> CellRect {
        self.map.alley_at(tile)
    }

    fn lot_at(&self, tile: Cell) -> CellRect {
        self.map.lot_at(tile)
    }
}
