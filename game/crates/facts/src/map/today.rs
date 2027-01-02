//! What a day does to the city: the ground it paints, what it shuts, and what stands on it.
//!
//! Replaces `src/city/city_map.gd` for what changes from day to day and within one. `Today` is a value of its own that
//! the `Day` holds; the map beside it is never written to.

use super::world_map::ground_of_the_record;
use crate::below::*;
use std::cell::OnceCell;

/// How many calm areas a day keeps open to her: the count every closure and every shut calm area is held to. Two is
/// what stops a day arriving where the only calm left is the one this morning spoiled.
pub const MIN_CALM_AREAS_REACHABLE: i64 = 2;

/// The tile types in the order of their numbers in a tile's byte.
const TILE_TYPES: [TileType; 13] = [
    TileType::Building,
    TileType::Sidewalk,
    TileType::Road,
    TileType::Crossing,
    TileType::Park,
    TileType::Square,
    TileType::Alley,
    TileType::Playground,
    TileType::Home,
    TileType::Forest,
    TileType::QuietSquare,
    TileType::Courtyard,
    TileType::Spoiled,
];

fn type_of(byte: u8) -> TileType {
    TILE_TYPES[usize::from(byte)]
}

/// A tile's place in a grid `size` tiles across and down, by row.
fn index_of(size: Cell, tile: Cell) -> usize {
    (tile.y * size.x + tile.x) as usize
}

/// The tile a grid place stands for.
fn cell_at(size: Cell, index: usize) -> Cell {
    Cell::new(index as i32 % size.x, index as i32 / size.x)
}

fn in_bounds(size: Cell, tile: Cell) -> bool {
    tile.x >= 0 && tile.y >= 0 && tile.x < size.x && tile.y < size.y
}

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

/// What a day's dawn asks of the ground beyond what the blocks' arcs say, handed to `Today::repaint()`. It takes the
/// place of the old map's fields "for the next repaint" (`set_spent_calm()`, `set_fenced_park_state()`). The escape's
/// dawn is handed none: `Today::repaint_for_the_escape()`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct DawnWishes {
    /// The calm areas she has slept in this act (`RunState::settled_this_act()`), to be shut where enough others stay.
    pub spent_calm: Vec<Cell>,
    /// The park the run remembers it fenced, with the act it was fenced in, as it remembers it before this dawn
    /// (`RunFacts::fenced_park()` with `fenced_park_act()`; `None` while that block is off the map). **It is not the
    /// fence that stands after a dawn** (`Today::fenced_park_block()`): that one is `None` once its act is over, and a
    /// dawn handed `None` here chooses a park to fence again.
    pub fenced: Option<(Cell, i64)>,
    /// The act today is in.
    pub act: i64,
    /// Which day is being dawned: what `Today::day()` answers afterwards.
    pub day: i64,
}

/// The city's ground today.
///
/// **One value lives as long as its city**: it is made with the city and dawned again each day, never made anew for a
/// day. A new one would count `record_version()` from 0 again, so that a reader comparing versions might keep an old
/// answer, would hold nothing for the escape to take over, and would fill the pit of the last day's fallen tree.
///
/// **A dawn is written in this order**, and nothing but `repaint()` lets go of what the one before left:
///
/// 1. `repaint()`: the ground, no street closed, the calm, the used areas shut and the fence.
/// 2. The routes, the walls and doors, the fires and the closures are planned on this ground, yesterday's holds, seals
///    and bodies still on it as in the old game; `set_closure_tree_pits()` takes the pits of today's closures, none
///    included.
/// 3. `close_streets()`, with those closures and the roads dug up.
/// 4. `clear_day_obstructions()`, before the day's plan is made, which reads the ground without yesterday's bodies.
/// 5. `clear_day_holds()`, then `hold_segment()` for the streets of the closures, the walls, the doors and the home.
/// 6. `clear_day_soft_seals()`, then the seals: `seal_soft_tile()`, `hold_segment()` and `set_seal_tree_pits()`.
/// 7. The day's events are planned on all of that, and the bodies of the day are stood: `obstruct_body()` and
///    `obstruct_tiles()`.
///
/// While she walks, bodies are stood and released, and `recompute_calm()` follows a block whose purpose changes.
///
/// **The escape** dawns with `repaint_for_the_escape()` and closes no street, so steps 2 and 3 are left out and the
/// closures' pits of the last day stay empty; its holds are cleared and none held, and its seals and bodies follow.
///
/// Its form in a file is `FORM_OF_TODAY`: what a dawn leaves in it, before anything is stood on it by the walk.
#[derive(Clone, Debug)]
pub struct Today {
    day: i64,
    /// Each tile's `TileType` today, by row.
    tiles: Vec<u8>,
    /// Where each type of tile lies, in the order of the rows: worked out when first asked, and dropped by whatever
    /// writes tiles. The first lists are those of the whole city, the second those of what an authored scene shows.
    tiles_by_type: [[OnceCell<Vec<Cell>>; TILE_TYPES.len()]; 2],
    /// Tiles across and down.
    size: Cell,
    /// The streets' layout, which says what lane a tile names.
    lattice: StreetLattice,
    calm_blocks: Vec<Cell>,
    playgrounds: Vec<CellRect>,
    /// The calm areas shut because she used them.
    shut_calm: Vec<Cell>,
    shut_tiles: CellSet,
    fenced_park: Option<(Cell, i64)>,
    fenced_tiles: CellSet,
    /// The fence and the act the last day's dawn was handed, which the escape's dawn takes over.
    handed_fence: Option<(Cell, i64)>,
    handed_act: i64,
    held: HeldStreets,
    /// Tree pits a closure or a seal has emptied.
    closure_tree_pits: CellSet,
    seal_tree_pits: CellSet,
    /// Posts, closed ground, soft seals and bodies.
    blocked: BlockedLayer,
    /// Counts the times the day's records were made anew, for whoever keeps something read off them.
    record_version: i64,
}

/// The writers, in the order of a dawn as `Today` has it.
impl Today {
    /// The ground of `map` as it is laid, with nothing shut: day 0. It names no calm block until a repaint or
    /// `recompute_calm()` reads the blocks' arcs.
    pub fn new(map: &CityMap) -> Self {
        let mut today = Self {
            day: 0,
            tiles: map.laid_tiles().to_vec(),
            tiles_by_type: Default::default(),
            size: map.size_in_tiles(),
            lattice: map.lattice().clone(),
            calm_blocks: Vec::new(),
            playgrounds: Vec::new(),
            shut_calm: Vec::new(),
            shut_tiles: CellSet::new(),
            fenced_park: None,
            fenced_tiles: CellSet::new(),
            handed_fence: None,
            handed_act: 0,
            held: HeldStreets::default(),
            closure_tree_pits: CellSet::new(),
            seal_tree_pits: CellSet::new(),
            blocked: BlockedLayer::of_a_map(map.size_in_tiles()),
            record_version: 0,
        };
        let posts: Vec<Cell> = map.post_tiles().iter().copied().collect();
        today.blocked.lay_posts(&posts);
        today
    }

    /// Clears today's held segments. Called once per day, before anything is added — see `held_streets()`.
    pub fn clear_day_holds(&mut self) {
        self.held.clear();
        self.record_version += 1;
    }

    /// Marks one segment as held for today, for `why`. See `held_streets()`.
    pub fn hold_segment(&mut self, key: StreetId, why: HeldFor) {
        self.held.hold(key, why);
        self.record_version += 1;
    }

    /// Clears today's soft seals. See `soft_sealed_tiles()`.
    pub fn clear_day_soft_seals(&mut self) {
        self.blocked.clear_soft_seals();
        self.record_version += 1;
    }

    /// Marks one tile as soft-sealed to walkers for today. See `soft_sealed_tiles()`.
    pub fn seal_soft_tile(&mut self, tile: Cell) {
        self.blocked.seal_soft_tile(tile);
        self.record_version += 1;
    }

    /// Writes a day's closed and fenced ground as a record of that day has it, for a proof against the old game that
    /// holds no closures to close and no run to repaint from.
    pub fn shut_as_recorded(&mut self, closed: CellSet, fenced: CellSet) {
        self.record_version += 1;
        self.fenced_tiles = fenced;
        self.blocked.replace_closed_tiles(closed);
    }

    /// Today's fallen-tree closures' pits, replacing whatever was there. See `_closure_tree_pits`.
    pub fn set_closure_tree_pits(&mut self, tiles: &[Cell]) {
        self.closure_tree_pits = tiles.iter().copied().collect();
    }

    /// Today's fallen-tree seals' pits, replacing whatever was there. See `_closure_tree_pits`.
    pub fn set_seal_tree_pits(&mut self, tiles: &[Cell]) {
        self.seal_tree_pits = tiles.iter().copied().collect();
    }

    /// Takes today's closed streets out of the network — the tiles genuinely cut off by the barriers, not the whole
    /// street on the assumption that they are. The barriers stand at the two mouths, and a street with an alley
    /// mouth or a courtyard archway opening onto its middle is still reachable from that side, whichever end the
    /// barriers seal; a street with no such opening is unreachable end to end exactly as it always was.
    pub fn close_streets(&mut self, map: &CityMap, closures: &[RoadClosure], dug_up: &[RoadDugUp]) {
        self.record_version += 1;
        // A park's fence is no street: its ground is in the fenced tiles already.
        let streets: Vec<&RoadClosure> = closures
            .iter()
            .filter(|closure| closure.street().is_some())
            .collect();
        let mut closed = self.fenced_tiles.clone();
        if !streets.is_empty() {
            let mut barrier = self.fenced_tiles.clone();
            for closure in &streets {
                for mouth in closure.mouth_rects() {
                    for tile in map.rect_tiles(mouth) {
                        barrier.insert(tile);
                    }
                }
            }
            for road in dug_up {
                for tile in road.tiles() {
                    barrier.insert(*tile);
                }
            }
            let grid = CityNow { map, today: self }.lattice_grid();
            let doorstep = map.grid().tile_at(map.doorstep_world_position());
            let reached = grid.flood(&[doorstep], &barrier);
            for closure in &streets {
                for tile in closure.tiles(map) {
                    if !grid.reaches(tile, &reached) {
                        closed.insert(tile);
                    }
                }
            }
        }
        self.blocked.replace_closed_tiles(closed);
    }

    /// Begins a day: paints every block's inside for the purpose `state` has it at, lets go of yesterday's closed
    /// ground, and shuts the calm areas she used where enough others stay (the old `ClosurePlanner.calm_to_shut()`),
    /// never one that `state` has forced open. Of each area she used that it weighs, `trace` is told, as the kind
    /// `"plan"`, that it is shut, or that it stays open and why: too few would stay open, ground would be cut off from
    /// the doorstep, or too few would stay reachable.
    ///
    /// **It leaves standing** the held streets, the soft seals, the emptied tree pits of the closures and of the
    /// seals, and the bodies of the day before: each is let go by whoever lays it, in the order `Today` has.
    pub fn repaint(
        &mut self,
        map: &CityMap,
        state: &CityState,
        wishes: &DawnWishes,
        trace: &mut RunTrace,
    ) {
        // Yesterday's closures and ground are replaced below, so what has read the day's records reads them again,
        // whether or not today closes a street.
        self.record_version += 1;
        self.day = wishes.day;
        self.handed_fence = wishes.fenced;
        self.handed_act = wishes.act;
        let dawn_tiles = map
            .scene()
            .map(|scene| &scene.dawn_tiles)
            .filter(|tiles| !tiles.is_empty());
        if let Some(dawn_tiles) = dawn_tiles {
            self.tiles.clone_from(dawn_tiles);
        } else {
            // Two passes: one lot's ground may cover blocks that are not its own, so clearing a lot just before
            // painting it would punch a building-shaped hole in the park next door. Clear all, then paint all.
            for y in 0..tuning::CITY_BLOCKS.y {
                for x in 0..tuning::CITY_BLOCKS.x {
                    self.fill_rect(
                        map.lattice().block_rect(Cell::new(x, y)),
                        TileType::Building,
                    );
                }
            }
            let plans = map.plans_by_block();
            for block in plans.keys() {
                self.repaint_block(map, *block, state.purpose_of(plans, *block));
            }
            // The home notch is carved out of a block interior, so it goes back on top.
            let home = map.home_tile_rect();
            if home.size != Cell::ZERO {
                self.fill_rect(home, TileType::Home);
            }
        }
        self.forget_the_tile_lists();
        // Yesterday's closures are gone before today's are planned, so the planner sees the whole lattice.
        self.blocked.replace_closed_tiles(CellSet::new());
        self.shut_calm.clear();
        self.shut_tiles.clear();
        self.fenced_tiles.clear();
        self.fenced_park = None;
        self.recompute_calm(map, state);
        self.shut_the_spent_calm(map, state, wishes, trace);
    }

    /// Begins the escape's day, the run's last: a `repaint()` that shuts no used area and keeps the fence and the act
    /// the last day's dawn was handed, as the old map kept them. So a fence carried from an earlier day of the act
    /// stands, and one the last day chose does not.
    pub fn repaint_for_the_escape(
        &mut self,
        map: &CityMap,
        state: &CityState,
        trace: &mut RunTrace,
    ) {
        let wishes = DawnWishes {
            spent_calm: Vec::new(),
            fenced: self.handed_fence,
            act: self.handed_act,
            day: tuning::RUN_LENGTH_DAYS,
        };
        self.repaint(map, state, &wishes, trace);
    }

    /// Re-reads which blocks are calm and which playgrounds are open from `state`, after a block's purpose changed
    /// during the day — day 12's park, taken once she has reached its swing. No ground is repainted: the park stays
    /// grass while the police cordon it off (`ParkCordon`).
    pub fn recompute_calm(&mut self, map: &CityMap, state: &CityState) {
        let plans = map.plans_by_block();
        self.calm_blocks = state.calm_blocks(plans);
        // Only the fenced park is left out, and so is its playground: a merely shut area stays calm ground.
        if let Some((fenced, _)) = self.fenced_park {
            self.calm_blocks.retain(|block| *block != fenced);
        }
        self.playgrounds.clear();
        for block in &self.calm_blocks {
            if state.purpose_of(plans, *block) != BlockPurpose::Park {
                continue;
            }
            if let Some(layout) = map.layout_of(*block)
                && layout.has_playground()
            {
                self.playgrounds.push(layout.playground_rect());
            }
        }
    }

    /// Clears today's solid bodies, once a day.
    pub fn clear_day_obstructions(&mut self) {
        self.blocked.clear_bodies();
    }

    /// Records one body given by the tiles it stands on, under `owner`, an `Object.get_instance_id()` handed back
    /// later to `release_obstruction()`: it shuts the lanes those tiles name (`ShutLanes.under()`). One that
    /// `gives_way` is overlooked by whoever chooses the place of a figure to be put down (`Mover.put_down()`).
    pub fn obstruct_tiles(&mut self, owner: BodyOwner, tiles_covered: &[Cell], gives_way: bool) {
        let shut = ShutLanes::under(&self.lattice, tiles_covered);
        self.blocked
            .obstruct(owner, tiles_covered, Some(&shut), gives_way);
    }

    /// Records one body's footprint and the lanes of the road it shuts under `owner`, as `obstruct_tiles()` does
    /// one that is known by its tiles alone.
    pub fn obstruct_body(
        &mut self,
        owner: BodyOwner,
        tiles_covered: &[Cell],
        lanes_shut: &ShutLanes,
    ) {
        self.blocked
            .obstruct(owner, tiles_covered, Some(lanes_shut), false);
    }

    /// Gives one body's footprint back; an unknown owner is a no-op.
    pub fn release_obstruction(&mut self, owner: BodyOwner) {
        self.blocked.release(owner);
    }
}

impl Today {
    fn forget_the_tile_lists(&mut self) {
        self.tiles_by_type = Default::default();
    }

    fn fill_rect(&mut self, rect: CellRect, kind: TileType) {
        let end = rect.end();
        for y in rect.position.y..end.y {
            for x in rect.position.x..end.x {
                let tile = Cell::new(x, y);
                if in_bounds(self.size, tile) {
                    let index = index_of(self.size, tile);
                    self.tiles[index] = kind as u8;
                }
            }
        }
    }

    fn repaint_block(&mut self, map: &CityMap, block: Cell, purpose: BlockPurpose) {
        let Some(layout) = map.layout_of(block) else {
            return;
        };
        if layout.has_open_ground() {
            self.fill_rect(layout.open_ground(), CityMap::open_tile_for(purpose));
        }
        if purpose == BlockPurpose::Park && layout.has_playground() {
            self.fill_rect(layout.playground_rect(), TileType::Playground);
        }
        if layout.has_square() {
            self.fill_rect(layout.square_rect(), TileType::Square);
        }
        if layout.has_alley() {
            self.fill_rect(layout.alley_rect(), TileType::Alley);
        }
        for archway in layout.passage_rects() {
            self.fill_rect(archway, TileType::Alley);
        }
    }

    /// Adds today's fenced park to the closed ground.
    fn close_the_fenced_tiles(&mut self) {
        let mut closed = self.blocked.todays_closed_tiles().clone();
        for tile in self.fenced_tiles.iter() {
            closed.insert(*tile);
        }
        self.blocked.replace_closed_tiles(closed);
    }

    /// Decides the calm areas today's routes leave out and, at most once a run, the park the barriers stand round,
    /// from what the dawn was handed. The park day 12 sends her to is never shut or fenced on its day: the day's own
    /// task is in it.
    ///
    /// An existing fence outlives the day that chose it: a park fenced in this act is carried into today
    /// unconditionally, and every guarantee a used area is asked for is asked with it standing. A new fence needs
    /// act III or later and nothing chosen yet: the first area shut is the one the run ever fences.
    fn shut_the_spent_calm(
        &mut self,
        map: &CityMap,
        state: &CityState,
        wishes: &DawnWishes,
        trace: &mut RunTrace,
    ) {
        let has_fenced_this_run = wishes.fenced.is_some();
        let carried = wishes
            .fenced
            .filter(|(_, act)| *act == wishes.act)
            .inspect(|fenced| self.fenced_park = Some(*fenced))
            .map(|(block, _)| block);
        if wishes.spent_calm.is_empty() && carried.is_none() {
            return;
        }
        let protected: Vec<Cell> = self
            .calm_blocks
            .iter()
            .copied()
            .filter(|block| state.is_forced_open(*block))
            .collect();
        let now = CityNow { map, today: self };
        let mut shut = now.calm_to_shut(&wishes.spent_calm, &protected, carried, trace);
        if let Some(carried) = carried {
            shut.push(carried);
        } else if !has_fenced_this_run
            && wishes.act >= 3
            && let Some(first) = shut.first()
        {
            self.fenced_park = Some((*first, wishes.act));
        }
        self.shut_calm = shut;
        if self.shut_calm.is_empty() {
            return;
        }
        for block in &self.shut_calm {
            for tile in map.rect_tiles(map.calm_area_rect(*block)) {
                if map.is_walkable(tile) {
                    self.shut_tiles.insert(tile);
                }
            }
        }
        if let Some((fenced, _)) = self.fenced_park {
            for tile in map.rect_tiles(map.calm_area_rect(fenced)) {
                if map.is_walkable(tile) {
                    self.fenced_tiles.insert(tile);
                }
            }
        }
        self.recompute_calm(map, state);
        self.close_the_fenced_tiles();
        self.record_version += 1;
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
        self.shut_tiles.has(&tile)
    }

    /// Today's held streets and why each is held, the one answer every reader asks. See `_held`.
    pub fn held_streets(&self) -> &HeldStreets {
        &self.held
    }

    /// Tiles a soft seal's own body stands on, shut to walkers only for today — the carriageway underneath a soft
    /// seal is untouched, so a car still drives straight through it.
    pub fn soft_sealed_tiles(&self) -> &CellSet {
        self.blocked.todays_soft_sealed_tiles()
    }

    /// Whether the street tree that stands in this pit is missing today, because the day put a fallen tree there.
    /// `City` reads it to decide which of its street-tree props to draw.
    pub fn is_tree_pit_emptied(&self, tile: Cell) -> bool {
        self.closure_tree_pits.has(&tile) || self.seal_tree_pits.has(&tile)
    }

    /// The blocks that are calm ground right now, anchor blocks only (`_calm_blocks`).
    pub fn calm_blocks_now(&self) -> &[Cell] {
        &self.calm_blocks
    }

    /// The one calm area barriers stand around today, or `Vector2i(-1, -1)` (`_fenced_park`).
    pub fn fenced_park_block(&self) -> Option<Cell> {
        self.fenced_park.map(|(block, _)| block)
    }

    /// The act today's fenced park was chosen in, or 0 when none stands today (`_fenced_park_act`).
    pub fn fenced_park_act(&self) -> i64 {
        self.fenced_park.map_or(0, |(_, act)| act)
    }

    /// The calm areas taken off today's route tree, as the blocks that anchor them (`_shut_calm`).
    pub fn shut_calm(&self) -> &[Cell] {
        &self.shut_calm
    }

    /// The tile rect of each playground currently in the city (`_playgrounds`).
    pub fn playground_rects(&self) -> &[CellRect] {
        &self.playgrounds
    }

    /// The tiles of the streets closed today, as a set (`_closed_tiles`).
    pub fn closed_tile_set(&self) -> &CellSet {
        self.blocked.todays_closed_tiles()
    }

    /// The tiles as they stand ([`WorldMap::walk_tiles`]), for whoever answers as a [`WorldMap`] over a map and a day it owns.
    pub fn walk_tiles(&self) -> &[u8] {
        &self.tiles
    }

    pub fn is_closed(&self, tile: Cell) -> bool {
        self.closed_tile_set().has(&tile)
    }
}

/// The city as it is now: the map and the day on it, borrowed for one call.
///
/// This is what a part is handed where the old code holds a `CityMap`. It is as small as two references, so it is
/// passed by value, and it is never kept: no type of a part has a lifetime.
///
/// **What an authored scene shows of the ground is the map's to say**, so the same day is read over the whole city through
/// `CityMap::whole_city()` and over the scene through the map that shows it.
#[derive(Clone, Copy, Debug)]
pub struct CityNow<'a> {
    pub map: &'a CityMap,
    pub today: &'a Today,
}

impl<'a> CityNow<'a> {
    /// Every tile of a given type, as `tile_at()` answers it. Cached, since the scheduler samples these every day; each
    /// writer of the tiles drops the lists, and what a scene shows has lists of its own.
    pub fn tiles_of_type(&self, kind: TileType) -> &'a [Cell] {
        let CityNow { map, today } = *self;
        let lists = &today.tiles_by_type[usize::from(map.shows_a_part())];
        lists[kind as usize].get_or_init(|| {
            (0..today.tiles.len())
                .map(|index| cell_at(today.size, index))
                .filter(|tile| map.tile_shown(&today.tiles, *tile) == kind)
                .collect()
        })
    }
}

impl CityNow<'_> {
    /// The ground as built with the posts on it, contracted ([`ReachabilityGrid::build`] for [`Mover::lattice`]). It knows
    /// of nothing a day puts down, so the map keeps it, and whoever floods it hands in what is shut.
    pub fn lattice_grid(&self) -> Rc<ReachabilityGrid> {
        self.map
            .grid_of_the_lattice(|| ReachabilityGrid::build(*self, Some(Mover::lattice())))
    }

    /// The same with every road crossed and not walked along ([`ReachabilityGrid::with_roads_crossed_alone`]): the ground
    /// of the open ways.
    pub fn open_ways_grid(&self) -> Rc<ReachabilityGrid> {
        self.map
            .grid_of_the_open_ways(|| ReachabilityGrid::with_roads_crossed_alone(*self))
    }

    /// The same with the posts left open ([`Mover::ground`]), which the routes grow on.
    pub fn ground_grid(&self) -> Rc<ReachabilityGrid> {
        self.map
            .grid_of_the_ground(|| ReachabilityGrid::build(*self, Some(Mover::ground())))
    }

    /// Every tile's type as `tile_at()` answers it, a byte a tile, row by row (a tile's place is `y *
    /// size_in_tiles().x + x`): what a whole-map reader that would ask `tile_at()` of every tile takes in one call.
    /// A map answering as its own grid hands the grid; one showing a stretch or a recipe's rectangle only is asked
    /// tile by tile, as the game asks it.
    pub fn tile_types(&self) -> Vec<u8> {
        let tiles = &self.today.tiles;
        if !self.map.shows_a_part() {
            return tiles.clone();
        }
        (0..tiles.len())
            .map(|index| self.tile_at(cell_at(self.today.size, index)) as u8)
            .collect()
    }

    /// Whether `tile` is ground an authored stretch cut off: walkable in the city, void in the scene, which is the end of
    /// one of its streets rather than a wall. False where no scene's stretch is shown.
    pub fn is_cut_off(&self, tile: Cell) -> bool {
        let today = self.today;
        self.map.is_void(tile)
            && in_bounds(today.size, tile)
            && Tile::is_walkable(type_of(today.tiles[index_of(today.size, tile)]))
    }

    /// Today's calm ground as areas, each with its ground and the streets it is entered from, in the order of
    /// `Today::calm_blocks_now()`. The old game's `ClosurePlanner.calm_areas()`.
    pub fn calm_areas(&self) -> Vec<CalmArea> {
        let mut found = Vec::new();
        for &block in self.today.calm_blocks_now() {
            let rect = self.map.calm_area_rect(block);
            let access = self.access_segments(rect, self.map.calm_edge(block));
            if !access.is_empty() {
                found.push(CalmArea {
                    block,
                    rect,
                    access,
                });
            }
        }
        found
    }

    /// Whether the street segment a tile stands on is held today. False for a tile inside a junction or a block
    /// interior, where `StreetNetwork.segment_containing` names no segment at all.
    pub fn is_held_at(&self, tile: Cell) -> bool {
        self.map
            .street_network()
            .segment_containing(tile)
            .is_some_and(|segment| self.today.held.has(segment.key()))
    }

    /// Whether the street segment a tile stands on is held today for a body across it — a closure, a region wall or
    /// a hard seal, even where the street is also held for the home block — rather than only for the catalogue, as
    /// a region door and the streets round the home block are (`HeldStreets.has_a_body_across()`). False inside a
    /// junction or a block.
    pub fn is_barred_at(&self, tile: Cell) -> bool {
        self.map
            .street_network()
            .segment_containing(tile)
            .is_some_and(|segment| self.today.held.has_a_body_across(segment.key()))
    }

    /// Whether `tile` lies inside one of `walled_alleys` — today's crossing alleys where the region wall stands
    /// rather than a door (`RegionPlan.walled_alleys()`).
    pub fn is_in_walled_alley(&self, tile: Cell, walled_alleys: &[CellRect]) -> bool {
        walled_alleys.iter().any(|rect| rect.has_cell(tile))
    }

    /// What calm ground today has, by kind, as the run log and the console print it: `arcs` (the run's block arcs)
    /// says what each calm block is for. Cheap, and the thing most worth knowing about a day now that a day can
    /// only be won on calm ground. `none` when no block is calm.
    pub fn calm_summary(&self, arcs: &CityState) -> String {
        let mut counts: OrderedMap<&str, i64> = OrderedMap::new();
        for &block in self.today.calm_blocks_now() {
            let purpose = arcs.purpose_of(self.map.plans_by_block(), block);
            *counts.get_or_insert_with(base::run_trace::purpose(purpose), || 0) += 1;
        }
        let mut parts: Vec<String> = counts
            .iter()
            .map(|(kind, count)| format!("{count} {kind}"))
            .collect();
        parts.sort();
        if parts.is_empty() {
            "none".to_string()
        } else {
            parts.join(", ")
        }
    }

    pub fn tile_at(&self, tile: Cell) -> TileType {
        self.map.tile_shown(&self.today.tiles, tile)
    }

    /// Walkable *and* open: what the player can actually use today. Anything choosing a place to put something — an
    /// event, a crowd agent, a resistance contact — wants this rather than `is_walkable`, or it will put it
    /// somewhere nobody can reach.
    pub fn is_open(&self, tile: Cell) -> bool {
        !self.today.is_closed(tile) && self.map.is_walkable(tile)
    }

    /// The lattice as a route search must see it: the streets this city never had, plus whatever today has shut on
    /// top of them. Every `StreetNetwork` call that takes a `closed` set wants this rather than the day's closures
    /// alone.
    pub fn blocked_segments(&self, closed_today: &StreetSet) -> StreetSet {
        let mut blocked = self.map.facts().absent_streets.clone();
        for key in closed_today.iter() {
            blocked.insert(*key);
        }
        blocked
    }

    pub fn tile_type_at_world(&self, world_position: Vec2) -> TileType {
        self.tile_at(self.map.grid().tile_at(world_position))
    }

    /// Whether `world_position` is calm ground at all — park, forest, quiet square, courtyard or playground — for
    /// the run log's arrivals and the debug readout, which want the yes or no. The baby asks how fast the
    /// sleepiness fills instead (`City.sleepiness_multiplier()`), because calm ground is a rate to it rather than a
    /// kind of place.
    pub fn is_calm_zone(&self, world_position: Vec2) -> bool {
        Tile::is_calm(self.tile_type_at_world(world_position))
    }

    /// Whether `world_position` is on an alley tile, for the baby's decay (`City.is_alley()`) and the debug
    /// readout, which want the yes or no.
    pub fn is_alley(&self, world_position: Vec2) -> bool {
        Tile::is_alley(self.tile_type_at_world(world_position))
    }

    /// Walking distance in tiles from `from` to every reachable walkable tile, as a flat grid indexed `y * size.x +
    /// x`. Negative where the tile cannot be reached. Read it with `reaches()` and `distance_at()` rather than
    /// indexing it by hand. Flat rather than a `Vector2i -> int` ordered map because this is the most-run piece of
    /// arithmetic in the project:
    pub fn walk_field(&self, from: Cell, blocked: &CellSet) -> Vec<i32> {
        self.walk_field_from(&[from], blocked)
    }

    /// Multi-source version: distance to the nearest of `sources`. One sweep answers "how far is the nearest park
    /// from anywhere", which is how the home is placed.
    pub fn walk_field_from(&self, sources: &[Cell], blocked: &CellSet) -> Vec<i32> {
        let size = self.today.size;
        let width = size.x as usize;
        let cells = width * size.y as usize;
        let mut field = vec![UNREACHED; cells];
        for tile in blocked.iter().chain(self.map.post_tiles().iter()) {
            if in_bounds(size, *tile) {
                field[index_of(size, *tile)] = BLOCKED;
            }
        }
        let walkable = |index: usize| Tile::is_walkable(type_of(self.today.tiles[index]));
        let mut queue = Vec::with_capacity(cells);
        for &tile in sources {
            if !in_bounds(size, tile) || !walkable(index_of(size, tile)) {
                continue;
            }
            let index = index_of(size, tile);
            if field[index] == UNREACHED {
                field[index] = 0;
                queue.push(index);
            }
        }
        let mut head = 0;
        while head < queue.len() {
            let index = queue[head];
            head += 1;
            let next_distance = field[index] + 1;
            let x = index % width;
            // The row's own ends for left and right: the grid is one array, so a step off the left edge would land
            // on the right end of the row above and walk through the boundary wall.
            let neighbors = [
                (x > 0).then(|| index - 1),
                (x < width - 1).then(|| index + 1),
                (index >= width).then(|| index - width),
                (index + width < cells).then(|| index + width),
            ];
            for neighbor in neighbors.into_iter().flatten() {
                if field[neighbor] == UNREACHED && walkable(neighbor) {
                    field[neighbor] = next_distance;
                    queue.push(neighbor);
                }
            }
        }
        field
    }

    /// Whether a sweep reached a calm tile outside `besides`: the same as asking `reaches()` of each of
    /// `calm_tiles()` that `besides` does not hold, without listing them, so the scan ends at the first calm tile
    /// reached.
    pub fn reaches_calm_outside(&self, field: &[i32], besides: CellRect) -> bool {
        self.today.tiles.iter().enumerate().any(|(index, tile)| {
            Tile::is_calm(type_of(*tile))
                && field[index] >= 0
                && !besides.has_cell(cell_at(self.today.size, index))
        })
    }

    /// Every calm tile in the city right now. It is the only ground a day can be won on, so it is what "how hard is
    /// today" actually means.
    pub fn calm_tiles(&self) -> Vec<Cell> {
        self.today
            .tiles
            .iter()
            .enumerate()
            .filter(|(_, tile)| Tile::is_calm(type_of(**tile)))
            .map(|(index, _)| cell_at(self.today.size, index))
            .collect()
    }
}

impl CityNow<'_> {
    /// The streets a calm area can be entered from, found by walking out from the ground its edge names rather than
    /// by reasoning about the lot's shape: an open block's every bordering street is one step away, and a
    /// courtyard's archway is walked through until a real street is reached.
    fn access_segments(&self, rect: CellRect, edge: Option<&CalmEdge>) -> Vec<Segment> {
        let mut found: OrderedMap<StreetId, Segment> = OrderedMap::new();
        let mut visited: CellSet = self.map.rect_tiles(rect).into_iter().collect();
        let mut queue: Vec<Cell> = edge
            .map(|edge| edge.frontage().to_vec())
            .unwrap_or_default();
        for tile in &queue {
            visited.insert(*tile);
        }
        let mut head = 0;
        while head < queue.len() {
            let tile = queue[head];
            head += 1;
            // A real street ends the search this way. A street a zone absorbed is named by its tiles' geometry
            // alone and is no street, so the walk goes through it.
            if let Some(segment) = self.map.street_network().segment_containing(tile)
                && self.map.has_street(segment.key())
            {
                found.insert(segment.key(), *segment);
                continue;
            }
            for offset in [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN] {
                let neighbor = tile + offset;
                if !visited.has(&neighbor) && self.map.is_walkable(neighbor) {
                    visited.insert(neighbor);
                    queue.push(neighbor);
                }
            }
        }
        found.values().copied().collect()
    }

    /// Which of the calm areas she used (`spent`) are left out of today's routes: the old
    /// `ClosurePlanner.calm_to_shut()`. Each is checked before it is accepted, one at a time, and refused when
    /// leaving it out would leave fewer than `MIN_CALM_AREAS_REACHABLE` calm areas open or reachable, or would cut
    /// any ground off from the doorstep. `protected` is never left out, and `carried`, the fence standing already,
    /// counts as shut ground.
    fn calm_to_shut(
        &self,
        spent: &[Cell],
        protected: &[Cell],
        carried: Option<Cell>,
        trace: &mut RunTrace,
    ) -> Vec<Cell> {
        let calm = self.today.calm_blocks_now();
        let mut shut = Vec::new();
        let mut candidates: Vec<Cell> = Vec::new();
        for &block in spent {
            if calm.contains(&block)
                && !protected.contains(&block)
                && Some(block) != carried
                && !candidates.contains(&block)
            {
                candidates.push(block);
            }
        }
        if candidates.is_empty() {
            return shut;
        }
        let home = self.map.grid().tile_at(self.map.doorstep_world_position());
        // Every area already off the tree, the carried fence and then each one accepted below.
        let mut off: Vec<Cell> = Vec::new();
        let mut blocked = CellSet::new();
        if let Some(fenced) = carried.filter(|fenced| calm.contains(fenced)) {
            off.push(fenced);
            self.block_walkable_area(fenced, &mut blocked);
        }
        let before = self.walk_field(home, &blocked);
        for block in candidates {
            let said = base::run_trace::tile(block);
            if (calm.len() as i64) - (off.len() as i64) - 1 < MIN_CALM_AREAS_REACHABLE {
                trace.note(
                    "plan",
                    format!(
                        "the calm area she used at {said} stays open: shutting it would leave fewer than \
                         {MIN_CALM_AREAS_REACHABLE} open"
                    ),
                );
                continue;
            }
            let mut trial = blocked.clone();
            self.block_walkable_area(block, &mut trial);
            let after = self.walk_field(home, &trial);
            let cut = before
                .iter()
                .zip(&after)
                .enumerate()
                .filter(|(index, (before, after))| {
                    **before >= 0 && **after < 0 && !trial.has(&cell_at(self.today.size, *index))
                })
                .count();
            if cut > 0 {
                trace.note(
                    "plan",
                    format!(
                        "the calm area she used at {said} stays open: shutting it would cut {cut} tiles off \
                         from the doorstep"
                    ),
                );
                continue;
            }
            if self.open_calm_reached(&after, &off, block) < MIN_CALM_AREAS_REACHABLE {
                trace.note(
                    "plan",
                    format!(
                        "the calm area she used at {said} stays open: shutting it would leave fewer than \
                         {MIN_CALM_AREAS_REACHABLE} reachable"
                    ),
                );
                continue;
            }
            shut.push(block);
            off.push(block);
            blocked = trial;
            trace.note(
                "plan",
                format!("the calm area she used at {said} is shut today"),
            );
        }
        shut
    }

    /// Adds the walkable ground of the calm area at `block` to `blocked`.
    fn block_walkable_area(&self, block: Cell, blocked: &mut CellSet) {
        for tile in self.map.rect_tiles(self.map.calm_area_rect(block)) {
            if self.map.is_walkable(tile) {
                blocked.insert(tile);
            }
        }
    }

    /// How many calm areas neither shut already (`shut`) nor about to be (`besides`) still have a calm tile
    /// `field` reaches.
    fn open_calm_reached(&self, field: &[i32], shut: &[Cell], besides: Cell) -> i64 {
        self.today
            .calm_blocks_now()
            .iter()
            .filter(|&&block| block != besides && !shut.contains(&block))
            .filter(|&&block| {
                self.map
                    .rect_tiles(self.map.calm_area_rect(block))
                    .into_iter()
                    .any(|tile| Tile::is_calm(self.tile_at(tile)) && self.map.reaches(field, tile))
            })
            .count() as i64
    }
}

impl WorldMap for CityNow<'_> {
    fn is_legal_ground(&self, tile: Cell, walled_alleys: &[CellRect], allow_held: bool) -> bool {
        crate::plan::placing::is_legal_ground(*self, tile, walled_alleys, allow_held)
    }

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

    fn walkable_lut(&self) -> &[u8] {
        &Tile::WALKABLE
    }

    /// The day's record, and outside an authored scene's stretch everything, for a mover the ground stops.
    fn ground_for(&self, mover: Mover) -> Vec<i32> {
        let mut ground = ground_of_the_record(self, mover);
        if mover.is_blocked_by(Mover::GROUND) {
            self.map.shut_the_void(&mut ground);
        }
        ground
    }

    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.map.ground_lets(tile, layers)
    }

    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.map.is_open_to_sight(x, y)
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

#[cfg(test)]
mod tests;

#[cfg(test)]
pub(crate) mod drawn;
