//! The city of a run: everything that is laid once from its seed and then only read.
//!
//! Replaces `src/city/city_map.gd` for what never changes in a run. What a day paints, shuts and stands on it is
//! `Today`; the two asked together, as nearly every reader wants them, are `CityNow`. The writers of the old class are
//! `CityDraft`, so that a city that is finished cannot be written to.

use crate::below::*;
use base::floats::floori;
use base::hash::hash_text;
use std::cell::OnceCell;
use std::ops::Range;

mod file;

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

/// What is laid once from the seed, each fact as it was decided. It is what the old `CityMap.capture()` names and what a
/// file holds (`CITY_FORM`), as a plain value: the game asks the `CityMap` made of it.
#[derive(Clone, Debug)]
pub struct CityFacts {
    pub seed: i64,
    /// Tiles across and down.
    pub size: Cell,
    /// Each tile's `TileType`, by row, as the city is first laid (every block at the start of its arc).
    pub tiles: Vec<u8>,
    /// The corridor of the main road, -1 before it is laid.
    pub main_road: i64,
    pub home_block: Cell,
    pub home_rect: CellRect,
    pub power_station: Option<PowerStation>,
    pub block_plans: BlockPlans,
    pub block_layouts: OrderedMap<Cell, BlockLayout>,
    /// A calm zone's anchor and the blocks it covers.
    pub zones: OrderedMap<Cell, CellRect>,
    pub precincts: Vec<PrecinctSpan>,
    /// Streets a calm zone or a large building took out of the lattice.
    pub absent_streets: StreetSet,
    /// Streets a building stands on, each with its lot.
    pub built_over: OrderedMap<StreetId, CellRect>,
    pub big_buildings: Vec<CellRect>,
    pub building_lots: Vec<CellRect>,
    pub front_yards: Vec<CellRect>,
    pub alleys: Vec<CellRect>,
    pub squares: Vec<CellRect>,
    pub courtyards: Vec<CellRect>,
    /// The region of each junction, by `StreetNetwork::node_of()`.
    pub region_of_junction: Vec<i32>,
    /// Whether each region has a calm area in it.
    pub region_has_calm: Vec<bool>,
    /// At which end the wall of a street on a region's boundary stands: true at its first junction.
    pub boundary_wall_at_a: OrderedMap<StreetId, bool>,
    /// None in an authored scene and on a drawn map.
    pub tutorial_ground: Option<TutorialGround>,
    /// What the generator could not do, in words, for the run log.
    pub diagnostics: Vec<String>,
    /// What an authored scene lays over the city; none in a run.
    pub scene: Option<AuthoredScene>,
}

impl CityFacts {
    /// A city of `size` with nothing laid on it: every tile a building and no street taken out.
    pub fn nothing_laid(size: Cell) -> Self {
        Self {
            seed: 0,
            size,
            tiles: vec![TileType::Building as u8; size.x as usize * size.y as usize],
            main_road: -1,
            home_block: Cell::ZERO,
            home_rect: CellRect::default(),
            power_station: None,
            block_plans: BlockPlans::new(),
            block_layouts: OrderedMap::new(),
            zones: OrderedMap::new(),
            precincts: Vec::new(),
            absent_streets: StreetSet::new(),
            built_over: OrderedMap::new(),
            big_buildings: Vec::new(),
            building_lots: Vec::new(),
            front_yards: Vec::new(),
            alleys: Vec::new(),
            squares: Vec::new(),
            courtyards: Vec::new(),
            region_of_junction: Vec::new(),
            region_has_calm: Vec::new(),
            boundary_wall_at_a: OrderedMap::new(),
            tutorial_ground: None,
            diagnostics: Vec::new(),
            scene: None,
        }
    }

    /// Where `tile` is in `tiles`; none past the city's edge.
    pub fn index_of(&self, tile: Cell) -> Option<usize> {
        let inside = tile.x >= 0 && tile.y >= 0 && tile.x < self.size.x && tile.y < self.size.y;
        inside.then(|| tile.y as usize * self.size.x as usize + tile.x as usize)
    }

    /// The tile at `index` of `tiles`.
    pub fn tile_of(&self, index: usize) -> Cell {
        let across = self.size.x as usize;
        Cell::new((index % across) as i32, (index / across) as i32)
    }
}

/// The map of a run's city.
///
/// Shared as one box that is only read (`Rc<CityMap>`), from the moment `CityDraft::finish()` gives it out. It is what
/// was laid (`CityFacts`) and what follows from it, which is worked out again when a file is read.
///
/// **No purpose change moves a tile that may be walked**, so what is walkable, what is street and what is crossing are
/// asked here, whatever day it is. What *kind* of ground a block's tile is changes with its purpose and is asked of
/// `CityNow::tile_at()`.
#[derive(Clone, Debug)]
pub struct CityMap {
    facts: CityFacts,
    lattice: StreetLattice,
    derived: DerivedFromTheCity,
    /// Whether an authored scene's edges stand: false on the map `whole_city()` makes alone.
    shows_the_scene: bool,
}

/// What follows from a city's facts and is asked too often to work out each time.
///
/// **What is asked block by block is worked out when it is first asked and stays**, so that a draft, whose writers let go
/// of what they change, works out only what the generator asks of it. `CityDraft::finish()` asks for all of a block's, so
/// that none of it is made while the game runs.
#[derive(Clone, Debug)]
struct DerivedFromTheCity {
    grid: TileGrid,
    ground_rule: GroundRule,
    network: OnceCell<StreetNetwork>,
    route_cells: OnceCell<RouteCells>,
    fixtures: OnceCell<CityFixtures>,
    /// The tiles of the precincts' posts and of the squares' statues and fountains.
    posts: CellSet,
    zone_of_block: OrderedMap<Cell, Cell>,
    /// Of every block with open ground.
    calm_edges: OrderedMap<Cell, OnceCell<CalmEdge>>,
    /// Of every block with open ground, so of every park at some time in its arc.
    park_layouts: OrderedMap<Cell, OnceCell<ParkLayout>>,
    park_furniture: OrderedMap<Cell, OnceCell<ParkFurniture>>,
    chalk_marks: OnceCell<ChalkMarks>,
    /// The ground contracted, with the posts on it and with them left open.
    lattice_grid: OnceCell<Rc<ReachabilityGrid>>,
    ground_grid: OnceCell<Rc<ReachabilityGrid>>,
    /// The lattice's with every road crossed and not walked along.
    open_ways_grid: OnceCell<Rc<ReachabilityGrid>>,
    /// 1 for each tile that may be walked, by row: the type of its ground lets her, and no post stands on it.
    walkable: Vec<u8>,
}

/// What the draft writes a city through (`CityDraft`). Each keeps what follows from the facts it changes in step.
impl CityMap {
    /// A city of `facts` over `lattice`, on which a way is as long as `rule` says.
    pub(super) fn of(facts: CityFacts, lattice: &StreetLattice, rule: GroundRule) -> Self {
        let mut map = Self {
            derived: DerivedFromTheCity {
                grid: lattice.grid().clone(),
                ground_rule: rule,
                network: OnceCell::new(),
                route_cells: OnceCell::new(),
                fixtures: OnceCell::new(),
                posts: CellSet::new(),
                zone_of_block: OrderedMap::new(),
                calm_edges: OrderedMap::new(),
                park_layouts: OrderedMap::new(),
                park_furniture: OrderedMap::new(),
                chalk_marks: OnceCell::new(),
                lattice_grid: OnceCell::new(),
                ground_grid: OnceCell::new(),
                open_ways_grid: OnceCell::new(),
                walkable: Vec::new(),
            },
            facts,
            lattice: lattice.clone(),
            shows_the_scene: true,
        };
        for (anchor, blocks) in map.facts.zones.iter() {
            for block in blocks.cells() {
                map.derived.zone_of_block.insert(block, *anchor);
            }
        }
        map.forget_the_blocks();
        map.look_for_walkable_tiles();
        map
    }

    pub(super) fn facts(&self) -> &CityFacts {
        &self.facts
    }

    /// The facts, for a writer that changes nothing that follows from them, or that says so by the calls below.
    pub(super) fn facts_mut(&mut self) -> &mut CityFacts {
        &mut self.facts
    }

    pub(super) fn record_zone_member(&mut self, block: Cell, anchor: Cell) {
        self.derived.zone_of_block.insert(block, anchor);
    }

    pub(super) fn lay_fixtures(&mut self, fixtures: CityFixtures) {
        self.derived.fixtures = OnceCell::from(fixtures);
    }

    pub(super) fn lay_posts(&mut self, posts: CellSet) {
        self.derived.posts = posts;
        self.forget_the_ground();
        self.look_for_walkable_tiles();
    }

    /// Writes one tile. Whether it became another one.
    pub(super) fn set_tile(&mut self, tile: Cell, kind: TileType) -> bool {
        let Some(index) = self.facts.index_of(tile) else {
            return false;
        };
        if self.facts.tiles[index] == kind as u8 {
            return false;
        }
        self.facts.tiles[index] = kind as u8;
        self.derived.walkable[index] = u8::from(self.may_be_walked(tile));
        self.forget_the_ground();
        true
    }

    /// Writes every tile, or lays a scene that shows them otherwise.
    pub(super) fn set_tiles(&mut self, tiles: Vec<u8>) {
        assert_eq!(tiles.len(), self.facts.tiles.len(), "a city keeps its size");
        self.facts.tiles = tiles;
        self.forget_the_ground();
        self.look_for_walkable_tiles();
    }

    pub(super) fn carve_block(&mut self, block: Cell, layout: BlockLayout) {
        let has_open_ground = layout.has_open_ground();
        self.facts.block_layouts.insert(block, layout);
        if has_open_ground {
            self.derived.calm_edges.insert(block, OnceCell::new());
            self.derived.park_layouts.insert(block, OnceCell::new());
            self.derived.park_furniture.insert(block, OnceCell::new());
        } else {
            self.derived.calm_edges.erase(&block);
            self.derived.park_layouts.erase(&block);
            self.derived.park_furniture.erase(&block);
        }
    }

    /// Lets go of what is read off the ground's tiles and off which streets there are.
    pub(super) fn forget_the_ground(&mut self) {
        self.derived.chalk_marks = OnceCell::new();
        self.derived.lattice_grid = OnceCell::new();
        self.derived.ground_grid = OnceCell::new();
        self.derived.open_ways_grid = OnceCell::new();
        for (_, edge) in self.derived.calm_edges.iter_mut() {
            edge.take();
        }
    }

    /// Lets go of what is worked out for each block.
    pub(super) fn forget_the_blocks(&mut self) {
        let open: Vec<Cell> = self
            .facts
            .block_layouts
            .iter()
            .filter(|(_, layout)| layout.has_open_ground())
            .map(|(block, _)| *block)
            .collect();
        self.derived.calm_edges = open.iter().map(|at| (*at, OnceCell::new())).collect();
        self.derived.park_layouts = open.iter().map(|at| (*at, OnceCell::new())).collect();
        self.derived.park_furniture = open.iter().map(|at| (*at, OnceCell::new())).collect();
        self.derived.chalk_marks = OnceCell::new();
    }

    fn look_for_walkable_tiles(&mut self) {
        self.derived.walkable = (0..self.facts.tiles.len())
            .map(|index| u8::from(self.may_be_walked(self.facts.tile_of(index))))
            .collect();
    }

    fn may_be_walked(&self, tile: Cell) -> bool {
        Tile::is_walkable(self.laid_tile(tile)) && !self.derived.posts.has(&tile)
    }

    /// Works out what is asked of each block, so that none of it is made later.
    pub(super) fn work_out_the_blocks(&self) {
        for block in self.facts.block_layouts.keys() {
            self.calm_edge(*block);
            self.park_furniture(*block);
        }
    }
}

impl CityMap {
    /// How far apart the posts across a precinct's mouth stand, in px.
    pub const BOLLARD_SPACING: f64 = 14.0;
    /// How many tiles wide the power station's front door is.
    pub const POWER_STATION_DOOR_TILES: i32 = 2;
    /// How many tiles in from the junction a door across the main road stands (the old
    /// `RegionPlanner.MAIN_ROAD_DOOR_INSET`).
    pub const MAIN_ROAD_DOOR_INSET: i32 = 2;
    /// What stands in the middle of a park, drawn from its number: a name twice is twice as likely, and an empty one is a
    /// park with nothing there.
    const PARK_MIDDLES: [&'static str; 5] = ["fountain", "fountain", "statue", "round_bed", ""];

    /// The calm area anchored at `block` as a rect of tiles: the whole lot of a zone, a courtyard's open ground, a
    /// square. The old game asks `ClosurePlanner.calm_area_rect()`, which reads nothing but the map.
    pub fn calm_area_rect(&self, block: Cell) -> CellRect {
        match self.layout_of(block) {
            Some(layout) if layout.has_open_ground() => layout.open_ground(),
            Some(_) | None => self.lattice.block_rect(block),
        }
    }

    /// The street outside the home, which is never closed: a doorway is not a route. The old game's
    /// `ClosurePlanner.home_street()`.
    pub fn home_street(&self) -> &Segment {
        self.street_of_the_doorstep()
            .expect("the generator puts the home where its doorstep is on a street")
    }

    /// The side of `home`, the doorstep's street, her front door is on, as a place in `StreetLattice::sidewalk_bands()`: 0 for the
    /// upper or the left sidewalk.
    pub fn side_of_the_door(&self, home: &Segment) -> i64 {
        let door = self.home_tile_rect().center();
        let street = home.tile_rect().center();
        let is_on_the_first = if home.is_horizontal() {
            door.y < street.y
        } else {
            door.x < street.x
        };
        i64::from(!is_on_the_first)
    }

    /// Whether `segment` lies in a precinct. The old game's `TutorialRoute.is_a_precinct()`.
    pub fn is_a_precinct(&self, segment: &Segment) -> bool {
        let middle = segment.tile_rect().center();
        let (along, index) = if segment.is_horizontal() {
            (middle.x, segment.a().y)
        } else {
            (middle.y, segment.a().x)
        };
        self.street_kind(!segment.is_horizontal(), index.into(), along.into())
            == StreetKind::Pedestrian
    }

    /// Which region the ground of `segment` is in, or none where it is the boundary of two. The old game's
    /// `RegionPlanner.ground_region_of()`, whose answer for none is -1.
    pub fn ground_region_of(&self, segment: &Segment) -> Option<i64> {
        if !self.has_street(segment.key()) {
            return None;
        }
        let (at_a, at_b) = self.regions_at_the_ends(segment);
        let region = if at_a == at_b || !self.wall_stands_at_a(segment.key(), at_a < at_b) {
            at_a
        } else {
            at_b
        };
        (region >= 0).then_some(region)
    }

    /// Every street between two regions, where a day puts a wall or a door. The old game's
    /// `RegionPlanner.boundary_segments()`, in its order.
    pub fn boundary_segments(&self) -> Vec<&Segment> {
        self.street_network()
            .segments()
            .iter()
            .filter(|segment| self.has_street(segment.key()))
            .filter(|segment| {
                let (at_a, at_b) = self.regions_at_the_ends(segment);
                at_a != at_b
            })
            .collect()
    }

    /// The region the home is in. The old game's `RegionPlanner.home_region()`.
    pub fn home_region(&self) -> i64 {
        let Some(home) = self.street_of_the_doorstep() else {
            return -1;
        };
        let (at_a, at_b) = self.regions_at_the_ends(home);
        if self.has_street(home.key()) && at_a == at_b {
            at_a
        } else {
            -1
        }
    }

    /// The block whose arc makes it the park with the swing of day 12; none where the city plans none. The old game's
    /// `CityGenerator.swing_park()`.
    pub fn swing_park(&self) -> Option<Cell> {
        self.facts
            .block_plans
            .iter()
            .find(|(_, plan)| plan.is_swing_park())
            .map(|(block, _)| *block)
    }

    /// The three points a street door on `segment` stands its bodies at: a hut on each sidewalk and the gate between
    /// them, at the end its wall stands (`wall_stands_at_a()`). The old game's `RegionPlanner.door_positions()`.
    pub fn door_positions(&self, segment: &Segment) -> [Vec2; 3] {
        let (region_a, region_b) = self.regions_at_the_ends(segment);
        let at_a = self.wall_stands_at_a(segment.key(), region_a < region_b);
        let mut mouth = segment.mouth_rect(at_a);
        if self.is_main_road_segment(segment) {
            let inward = if segment.is_horizontal() {
                Cell::RIGHT
            } else {
                Cell::DOWN
            };
            let inset = if at_a {
                Self::MAIN_ROAD_DOOR_INSET
            } else {
                -Self::MAIN_ROAD_DOOR_INSET
            };
            mouth.position += inward * inset;
        }
        StreetSpread::by_bands(
            self.derived.grid.rect_of(mouth),
            segment.is_horizontal(),
            segment.section(&self.lattice),
        )
        .try_into()
        .expect("a street has three bands: a sidewalk, the road and a sidewalk")
    }

    /// Every point a street door could ever stand at, over all the boundary's streets. The old game's
    /// `MastSites.possible_door_points()`.
    pub fn possible_door_points(&self) -> Vec<Vec2> {
        self.boundary_segments()
            .into_iter()
            .flat_map(|segment| self.door_positions(segment))
            .collect()
    }

    /// What an authored scene lays over this city, whether or not its edges stand (`whole_city()`); none in a run.
    pub fn scene(&self) -> Option<&AuthoredScene> {
        self.facts.scene.as_ref()
    }

    /// The same city with the edges of its authored scene off: no window and no void, and everything the scene laid in its
    /// place. **It is what a scene's dawn plans on**, where the old game switches the edges off for a while
    /// (`witness_only()`, `restore_edges()`): the routes, the regions, where the scene's events and its task may stand, and
    /// what the scene's houses are measured against are questions about the city, and the void round a stretch would answer
    /// most of them no.
    ///
    /// The map that is handed says which ground is read, and the day is the same for both: `CityNow { map: &whole, today }`
    /// reads the whole city and `CityNow { map: &shown, today }` the scene, so what is stood on the day through one stands
    /// in the other. Whoever boots a scene makes the second map once and hands it to whatever plans; a planner reads the
    /// `CityNow` it is handed and knows of no scene. What she walks in reads the map with the scene.
    ///
    /// **`Today::close_streets()` is never asked through it**, but through the map with the scene, as the old game does once
    /// the edges stand again: what the barriers cut off is told from the ground she can walk.
    ///
    /// In a run there is no scene, and nobody needs a second map.
    pub fn whole_city(&self) -> Self {
        let mut whole = self.clone();
        whole.shows_the_scene = false;
        whole.forget_the_ground();
        whole.look_for_walkable_tiles();
        whole.work_out_the_blocks();
        whole
    }

    /// What the generator could not do, in words. The old `recipe_diagnostics()`.
    pub fn diagnostics(&self) -> &[String] {
        &self.facts.diagnostics
    }

    /// What is built into the sidewalks for the whole run.
    pub fn fixtures(&self) -> &CityFixtures {
        self.derived.fixtures.get_or_init(CityFixtures::none)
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
        self.facts.size
    }

    /// Whether this city has its power station — false only on a map `CityGenerator.validation_problems()` would
    /// refuse.
    pub fn has_power_station(&self) -> bool {
        self.facts.power_station.is_some()
    }

    /// The street the power station's front door faces, or none when there is no station.
    pub fn power_station_door_street(&self) -> Option<&Segment> {
        let station = self.facts.power_station.as_ref()?;
        self.street_network().by_key(station.door_street)
    }

    /// The world point in front of the power station's front door: the middle of the sidewalk tiles
    /// `_power_station_door` names, which is where she stands to reach it and what an arrow aims at.
    pub fn power_station_door_position(&self) -> Vec2 {
        self.derived
            .grid
            .rect_of(self.power_station_door_tiles())
            .center()
    }

    /// Whether a street is missing because something was built over it rather than because a calm zone painted a
    /// park across it. The question every rule about *zones* actually wants to ask, now that `_absent_segments` has
    /// two kinds of thing in it.
    pub fn is_hard_blocker(&self, key: StreetId) -> bool {
        self.facts.built_over.has(&key)
    }

    /// Whether a tile is inside the home block's own lot — the ground `_place_home` carves the notch out of.
    pub fn is_on_home_block(&self, tile: Cell) -> bool {
        self.lot_rect(self.facts.home_block).has_cell(tile)
    }

    /// The layout of this city's streets and blocks: how wide a street of each direction is, where each lies, and
    /// the rect of a block or a junction box.
    pub fn lattice(&self) -> &StreetLattice {
        &self.lattice
    }

    /// The street lattice as a graph (`_network`).
    pub fn street_network(&self) -> &StreetNetwork {
        self.derived
            .network
            .get_or_init(|| StreetNetwork::new(&self.lattice))
    }

    /// The cells the route search walks on (`RouteCells`): which cell a tile is in, and a cell as tiles. The one
    /// every reader of a route's cells asks, whether it holds the day's tree, its grid or neither.
    pub fn route_cells(&self) -> &RouteCells {
        self.derived
            .route_cells
            .get_or_init(|| RouteCells::new(&self.lattice, self.facts.size))
    }

    /// The corridor index of the main road, `-1` before generation (`_main_road`).
    pub fn main_road_corridor(&self) -> i64 {
        self.facts.main_road
    }

    /// Where day 1's tutorial stands, or none on a map generated without one (`_tutorial_ground`).
    pub fn tutorial_ground(&self) -> Option<&TutorialGround> {
        self.facts.tutorial_ground.as_ref()
    }

    /// The seed this city was generated from (`_seed_used`), which every placement keyed on the city rather than on
    /// the day hashes in.
    pub fn city_seed(&self) -> i64 {
        self.facts.seed
    }

    /// The tile rect of her own front-door notch (`_home_rect`).
    pub fn home_tile_rect(&self) -> CellRect {
        self.facts.home_rect
    }

    /// The coordinate of the block she lives on (`_home_block`).
    pub fn home_block_coordinate(&self) -> Cell {
        self.facts.home_block
    }

    /// The lot of every building the city stands, in the order the buildings are built (`_building_rects`).
    pub fn building_lots(&self) -> &[CellRect] {
        &self.facts.building_lots
    }

    /// The tile rect of each front yard: a piece of the home block beside her doorstep that cannot hold a floor and
    /// a roof, so it is a lot of its own kind (`_front_yard_rects`). Its tiles are solid, as a building's are, and
    /// no `building_lots()` entry holds them, so whoever puts a body or a picture over every solid tile asks for
    /// these too, as the city does when it stands its buildings (`City._lots_with_a_building()`).
    pub fn front_yard_lots(&self) -> &[CellRect] {
        &self.facts.front_yards
    }

    /// The fewest rows deep a building piece of this city is, one of the sizes its lattice is laid out by
    /// (`CitySizes.house_rows()`). A piece of a lot with a court inside its block may be shallower
    /// (`CityGenerator._least_rows_in()`).
    pub fn least_building_rows(&self) -> i64 {
        self.lattice.sizes().house_rows()
    }

    /// The precincts as `(axis, corridor, first block, last block)` stretches (`_precinct_spans`).
    pub fn precinct_stretches(&self) -> &[PrecinctSpan] {
        &self.facts.precincts
    }

    /// The tile rect of every through-alley (`_alley_rects`).
    pub fn alley_lots(&self) -> &[CellRect] {
        &self.facts.alleys
    }

    /// The tile rect of every plaza (`_square_rects`).
    pub fn square_lots(&self) -> &[CellRect] {
        &self.facts.squares
    }

    /// The region the junction `node` (`StreetNetwork.node_of()`) belongs to, or `-1` for one past the regions
    /// recorded or never claimed (`_region_of_junction`).
    pub fn region_of_node(&self, node: i64) -> i64 {
        usize::try_from(node)
            .ok()
            .and_then(|node| self.facts.region_of_junction.get(node))
            .map_or(-1, |region| i64::from(*region))
    }

    /// Which regions held a calm area when generation drew them, one byte per region, `1` or `0`
    /// (`_region_has_calm`).
    pub fn region_has_calm(&self) -> &[bool] {
        &self.facts.region_has_calm
    }

    /// Whether the wall of the boundary segment `key` stands at its `a` end, or `otherwise` for a segment with no
    /// wall end recorded (`_boundary_wall_at_a`).
    pub fn wall_stands_at_a(&self, key: StreetId, otherwise: bool) -> bool {
        self.facts
            .boundary_wall_at_a
            .get(&key)
            .copied()
            .unwrap_or(otherwise)
    }

    /// The tile rect of every courtyard's open ground (`_courtyard_rects`).
    pub fn courtyard_lots(&self) -> &[CellRect] {
        &self.facts.courtyards
    }

    /// The tile rects the city's streets were built over, by segment key (`_built_over`).
    pub fn streets_built_over(&self) -> &OrderedMap<StreetId, CellRect> {
        &self.facts.built_over
    }

    /// The pair of blocks the power station stands over, `Rect2i()` on a map that has none (`_power_station`).
    pub fn power_station_blocks(&self) -> CellRect {
        self.facts
            .power_station
            .map_or(CellRect::default(), |station| station.blocks)
    }

    /// The sidewalk tiles in front of the power station's door (`_power_station_door`).
    pub fn power_station_door_tiles(&self) -> CellRect {
        self.facts
            .power_station
            .map_or(CellRect::default(), |station| station.door)
    }

    /// Every block's arc by block, anchors only (`_block_plans`): what `CityState` is asked through.
    pub fn plans_by_block(&self) -> &BlockPlans {
        &self.facts.block_plans
    }

    /// Whether `block` anchors a lot and so has an arc (`_block_plans`).
    pub fn has_plan_for(&self, block: Cell) -> bool {
        self.facts.block_plans.has(&block)
    }

    /// The blocks that anchor a lot, each with an arc (`_block_plans`).
    pub fn blocks_with_plans(&self) -> Vec<Cell> {
        self.facts.block_plans.keys().copied().collect()
    }

    /// The carves of `block`, or none for a block that is not an anchor (`_block_layouts`).
    pub fn layout_of(&self, block: Cell) -> Option<&BlockLayout> {
        self.facts.block_layouts.get(&block)
    }

    /// How the park of the lot anchored at `block` is laid out: its paths, its playground, and where they leave
    /// room. Worked out the first time it is asked, which is while the generator carves the block, and the same
    /// object from then on; a playground the block was given otherwise (an authored scene's) stays where it is.
    /// Asked of a block that is or begins as a park; none for one without open ground.
    pub fn park_layout(&self, block: Cell) -> Option<&ParkLayout> {
        Some(
            self.derived
                .park_layouts
                .get(&block)?
                .get_or_init(|| self.lay_out_the_park(block)),
        )
    }

    /// What stands in the park of the lot anchored at `block` (`ParkFurniture`), worked out the first time it is
    /// asked and the same object from then on. Null for a block without open ground.
    pub fn park_furniture(&self, block: Cell) -> Option<&ParkFurniture> {
        let kept = self.derived.park_furniture.get(&block)?;
        let layout = self.layout_of(block)?;
        let park = self.park_layout(block)?;
        Some(kept.get_or_init(|| {
            let size = self.lattice.block_size();
            ParkFurniture::new(
                park,
                self.number_of("park_furniture", block),
                layout.open_ground().area() as f64 / f64::from(size.x * size.y),
                park.laid_out().filter(|_| layout.has_playground()),
            )
        }))
    }

    /// The blocks that have a layout (`_block_layouts`).
    pub fn blocks_with_layouts(&self) -> Vec<Cell> {
        self.facts.block_layouts.keys().copied().collect()
    }

    /// The anchor block of every multi-block lot (`_zone_rects`).
    pub fn zone_anchors(&self) -> Vec<Cell> {
        self.facts.zones.keys().copied().collect()
    }

    /// The rect of blocks the multi-block lot anchored at `anchor` spans (`_zone_rects`).
    pub fn zone_footprint(&self, anchor: Cell) -> CellRect {
        *self
            .facts
            .zones
            .get(&anchor)
            .expect("only an anchor of `zone_anchors()` is asked about")
    }

    /// The arc planned for `block` (`_block_plans`).
    pub fn plan_of(&self, block: Cell) -> Option<&BlockPlan> {
        self.facts.block_plans.get(&block)
    }

    /// The landmarks, each as the pair of blocks it joins (`_big_buildings`).
    pub fn big_building_pairs(&self) -> &[CellRect] {
        &self.facts.big_buildings
    }

    /// Whether `corridor` on the given axis is the spine — a fact about this city, read off the map rather than re-
    /// derived. There is one main road and it runs north to south, so `vertical` has to be true as well as the
    /// index matching; a phantom arterial on the other axis, weighted like the real one but with no lights and no
    /// dark asphalt, is what computing this per axis instead makes.
    pub fn is_main_road(&self, vertical: bool, corridor: i64) -> bool {
        vertical && corridor == self.facts.main_road
    }

    /// Whether a lattice segment runs along the spine: `is_main_road()` asked of the segment's own axis and
    /// corridor, so the seal planner, the closure planner and the region plan read one answer. False for null.
    pub fn is_main_road_segment(&self, segment: &Segment) -> bool {
        self.is_main_road(!segment.is_horizontal(), segment.a().x.into())
    }

    /// Whether any of `tiles` is a tile of the main road's carriageway or crossing paint, asked of the tiles a body
    /// shuts (`ShutGround.tiles_within()`). The one answer the main road's keepers ask: `MainRoadOpenRule` for a
    /// placed row and the seal planner for the site of a seal. False for a city with no main road.
    pub fn main_road_has_any_of(&self, tiles: &[Cell]) -> bool {
        if self.facts.main_road < 0 {
            return false;
        }
        let spine = self.lattice.up();
        let left = spine.start_of(self.facts.main_road);
        let right = left + spine.width();
        tiles
            .iter()
            .any(|tile| (left..right).contains(&i64::from(tile.x)) && self.is_carriageway(*tile))
    }

    /// What kind of street a stretch of corridor is: the axis, the corridor index, and how far along it in tiles.
    /// `ORDINARY` for anything outside the lattice, which is what every caller means by "not a street I know
    /// about". It takes the along coordinate as well as the corridor because a precinct is three blocks of a street
    /// rather than the whole of it.
    pub fn street_kind(&self, vertical: bool, index: i64, along_tile: i64) -> StreetKind {
        if self.is_main_road(vertical, index) {
            return StreetKind::Main;
        }
        for span in &self.facts.precincts {
            if span.runs_up == vertical
                && span.corridor == index
                && self.paving_of(span).contains(&along_tile)
            {
                return StreetKind::Pedestrian;
            }
        }
        StreetKind::Ordinary
    }

    /// The kind of street at a tile, asked about one of the two corridors it may belong to. The along coordinate is
    /// the *other* axis, which is what a stretch is measured along.
    pub fn street_kind_at(&self, vertical: bool, tile: Cell) -> StreetKind {
        let (across, along) = if vertical {
            (tile.x, tile.y)
        } else {
            (tile.y, tile.x)
        };
        let index = self.lattice.street_at(vertical, across.into());
        if index < 0 {
            return StreetKind::Ordinary;
        }
        self.street_kind(vertical, index, along.into())
    }

    /// A tile of walk as long as it is on average over a block and the street beside it, both ways, in the px a
    /// mover covers (`GroundRule.travel()`): what a walk through the city is counted in tiles by. A street's tiles
    /// are longer than a block's, so a block's own tile would count a walk shorter than it is.
    pub fn mean_tile_of_walk(&self) -> f64 {
        let up = self.lattice.up();
        let across = self.lattice.across();
        let ground = self.derived.ground_rule.travel();
        (ground.length(Vec2::new(up.period_px(), 0.0))
            + ground.length(Vec2::new(0.0, across.period_px())))
            / (up.period() + across.period()) as f64
    }

    /// How deep the framed border band outside the finite map is, in tiles: a block's longer side, on every side.
    /// The southern bridge's road and the unwalkable landscape beneath and beyond that band are drawn wherever the
    /// view asks for them, the player's camera included.
    pub fn outside_depth(&self) -> i64 {
        let block = self.lattice.block_size();
        block.x.max(block.y).into()
    }

    /// Whether there is a carriageway here. The one question a car asks about a street that a walker never does: a
    /// precinct is paved from frontage to frontage, so it is perfectly walkable ground with nowhere on it a car is
    /// allowed to be. Stated over a point rather than over a corridor, because a precinct is three blocks of a
    /// street and the eight either side of it are an ordinary road that ought to have traffic on it.
    pub fn is_driveable(&self, vertical: bool, index: i64, along_tile: i64) -> bool {
        self.street_kind(vertical, index, along_tile) != StreetKind::Pedestrian
    }

    /// The same for a world tile, checked against both corridors that meet there. A junction box belongs to two
    /// corridors at once, and a precinct on either one paves the whole box — so a car travelling an ordinary street
    /// that happens to cross a precinct is told the truth about the tile it is on rather than only about the street
    /// it is following.
    pub fn is_driveable_at(&self, vertical: bool, tile: Cell) -> bool {
        self.street_kind_at(vertical, tile) != StreetKind::Pedestrian
            && self.street_kind_at(!vertical, tile) != StreetKind::Pedestrian
    }

    /// Whether the city as built lets anybody stand on `tile`: walkable ground with no post on it. `passable()` for
    /// `Mover.lattice()`, spelt out because it is the hottest question the map answers.
    pub fn is_walkable(&self, tile: Cell) -> bool {
        match self.facts.index_of(tile) {
            Some(index) => self.derived.walkable[index] == 1,
            None => Tile::is_walkable(self.laid_tile(tile)),
        }
    }

    /// The tiles a precinct's posts stand on (`post_positions()`), the carriageway band at each mouth's two tiles
    /// at the row.
    pub fn post_tiles(&self) -> &CellSet {
        &self.derived.posts
    }

    /// The edge of the calm area `block` anchors (`CalmEdge`): the ground that touches it, its ways in and where a
    /// route to it ends. The one laid when the map was finished (`CityDraft::finish()`), handed to whoever asks; on a
    /// map still being built, or while it shows a part of itself (a recipe's window, a stretch), whose ground is
    /// not the whole map's, the edge as the ground shown stands now.
    pub fn calm_edge(&self, block: Cell) -> Option<&CalmEdge> {
        Some(
            self.derived
                .calm_edges
                .get(&block)?
                .get_or_init(|| CalmEdge::of(self, self.calm_area_rect(block))),
        )
    }

    /// Where each of a precinct's posts stands, in world space: a row of them across the carriageway band at each
    /// end of every precinct span, `BOLLARD_SPACING` apart and centred in the band. What `index_posts()` records
    /// and what the city draws its posts at, so the tiles that stop her and the posts she sees are one list.
    pub fn post_positions(&self) -> Vec<Vec2> {
        let mut positions = Vec::new();
        for span in &self.facts.precincts {
            let street = self.lattice.streets(span.runs_up);
            let band = street.road_px();
            let count = (floori(band / Self::BOLLARD_SPACING) + 1).max(2);
            let margin = (band - (count - 1) as f64 * Self::BOLLARD_SPACING) * 0.5;
            let paving = self.paving_of(span);
            let band_start = street.px_of(street.start_of(span.corridor) + street.road_start());
            for along_tile in [paving.start, paving.end - 1] {
                let along = self.derived.grid.axis(span.runs_up).middle_of(along_tile);
                for post in 0..count {
                    let across = band_start + margin + post as f64 * Self::BOLLARD_SPACING;
                    positions.push(if span.runs_up {
                        Vec2::new(across, along)
                    } else {
                        Vec2::new(along, across)
                    });
                }
            }
        }
        positions
    }

    /// Street ground: sidewalk, carriageway or crossing. Anything that travels the lattice asks this, because a
    /// corridor may simply not be there — a four-block calm zone is painted over the streets between its blocks,
    /// and those tiles are park somebody walks on rather than street anybody drives down. A crowd agent that only
    /// checked `is_walkable` would drive across the grass.
    pub fn is_street(&self, tile: Cell) -> bool {
        Tile::is_street(self.laid_tile(tile))
    }

    /// A road or a crossing tile: where a car that drives at her strikes her.
    pub fn is_carriageway(&self, tile: Cell) -> bool {
        Tile::is_road(self.laid_tile(tile))
    }

    pub fn is_crossing(&self, tile: Cell) -> bool {
        self.laid_tile(tile) == TileType::Crossing
    }

    /// How far into a street the tile lies on each axis (`StreetLattice.offsets_at()`), whatever the tile's type,
    /// so a `ROAD` tile is asked exactly as a `SIDEWALK` one is.
    pub fn corridor_offsets(&self, tile: Cell) -> Cell {
        self.lattice.offsets_at(tile)
    }

    /// The way the street whose corridor holds `tile` alone runs on the screen, as a unit step: right for a street
    /// across the screen, down for one up it; zero in a junction box, an alley or a block. Read from the lattice,
    /// whatever the tile's type, so a carriageway tile answers as a sidewalk does.
    pub fn street_runs_along(&self, tile: Cell) -> Cell {
        let offsets = self.corridor_offsets(tile);
        match (offsets.x >= 0, offsets.y >= 0) {
            (true, false) => Cell::DOWN,
            (false, true) => Cell::RIGHT,
            (true, true) | (false, false) => Cell::ZERO,
        }
    }

    pub fn junction_box_at(&self, tile: Cell) -> Cell {
        self.lattice.junction_at(tile)
    }

    /// The `_alley_rects` entry holding `tile`, or an empty rect.
    pub fn alley_at(&self, tile: Cell) -> CellRect {
        the_one_holding(&self.facts.alleys, tile)
    }

    /// Whether `tile` is walkable ground of a through-alley: an alley from one street to another (`alley_at()`),
    /// not a courtyard's archway, which is paved as an alley too, nor an alley a later pass of the generation built
    /// over. The ground no route the game plans for her goes through (`RouteTree`, `FinalePlanner`).
    pub fn is_in_a_through_alley(&self, tile: Cell) -> bool {
        self.laid_tile(tile) == TileType::Alley && self.alley_at(tile).has_area()
    }

    /// The `_building_rects` entry holding `tile`, or an empty rect.
    pub fn lot_at(&self, tile: Cell) -> CellRect {
        the_one_holding(&self.facts.building_lots, tile)
    }

    /// Which way is *away from the carriageway* from a sidewalk tile, as a unit tile step. Zero where the question
    /// has no single answer. A corridor is sidewalk | road | sidewalk across its own axis, so a sidewalk tile has a
    /// kerb on one side and a frontage on the other, and which is which follows from the offset.
    /// Old name: `pavement_inward`.
    pub fn sidewalk_inward(&self, tile: Cell) -> Cell {
        if self.laid_tile(tile) != TileType::Sidewalk {
            return Cell::ZERO;
        }
        self.lattice.sidewalk_side_at(tile)
    }

    /// Whether the lattice really has this street. False for the ones a calm zone absorbed.
    pub fn has_street(&self, key: StreetId) -> bool {
        !self.facts.absent_streets.has(&key)
    }

    /// Every street this city's lattice really has, in the lattice's own order: the network's segments less the
    /// ones a calm zone absorbed (`has_street()`). What the day's locations are laid out over
    /// (`DayLocations.lay_out()`).
    pub fn street_segments(&self) -> Vec<Segment> {
        self.street_network()
            .segments()
            .iter()
            .filter(|segment| self.has_street(segment.key()))
            .copied()
            .collect()
    }

    /// The rect of *blocks* one lot covers — one block for almost everything, and a `CALM_ZONE_SHAPES` footprint
    /// for a zone. `block` may be any member of the lot; the answer is the same for all of them.
    pub fn lot_blocks(&self, block: Cell) -> CellRect {
        let anchor = self.anchor_of(block);
        self.facts
            .zones
            .get(&anchor)
            .copied()
            .unwrap_or(CellRect::new(anchor.x, anchor.y, 1, 1))
    }

    /// How many blocks' worth of calm ground this lot has, which is what the sleepiness curve is a function of.
    pub fn calm_lot_blocks(&self, block: Cell) -> i64 {
        if self.starting_purpose(self.anchor_of(block)) == BlockPurpose::Courtyard {
            return 1;
        }
        self.lot_blocks(block).area()
    }

    /// The tile rect one lot covers, streets between its blocks included.
    pub fn lot_rect(&self, block: Cell) -> CellRect {
        self.lattice.blocks_rect(self.lot_blocks(block))
    }

    /// The block that stands for the lot this one belongs to. Identity for the 45 lots that are one block, and the
    /// anchor for the members of a zone.
    pub fn anchor_of(&self, block: Cell) -> Cell {
        self.derived
            .zone_of_block
            .get(&block)
            .copied()
            .unwrap_or(block)
    }

    /// Where the swings of the park at `block` stand, the middle of the ground they cover, so that a caller can
    /// point at them rather than at the whole playground: what the park's own playground says
    /// (`ParkLayout.laid_out()`), INF where it has none.
    pub fn swing_position(&self, block: Cell) -> Vec2 {
        self.park_layout(block)
            .and_then(ParkLayout::laid_out)
            .map_or(Vec2::INF, |playground| playground.place_of("swing"))
    }

    /// The home's first tile (`_home_rect`'s corner): where a flood from home starts.
    pub fn home_tile(&self) -> Cell {
        self.facts.home_rect.position
    }

    pub fn home_world_position(&self) -> Vec2 {
        self.derived.grid.rect_of(self.facts.home_rect).center()
    }

    /// Where a day starts and ends: the sidewalk outside the front door, not the doorway itself. Spawning in the
    /// doorway drew her standing on top of the door.
    pub fn doorstep_world_position(&self) -> Vec2 {
        let below = self.tile_below_the_door();
        let beside = below + Cell::RIGHT;
        let grid = &self.derived.grid;
        if self.is_walkable(beside) {
            return (grid.middle_of(below) + grid.middle_of(beside)) * 0.5;
        }
        grid.middle_of(below)
    }

    /// The sidewalk tiles below the notch her door stands in, the ones she comes out onto.
    pub fn doorstep_tiles(&self) -> Vec<Cell> {
        let below = self.tile_below_the_door();
        let beside = below + Cell::RIGHT;
        if self.is_walkable(beside) {
            vec![below, beside]
        } else {
            vec![below]
        }
    }

    /// Where stepping out of her front door, facing south, puts her: centred under the door (the door stands at the
    /// middle of the notch's back wall, the notch being two tiles wide), half a tile below its foot, on the notch's
    /// first row.
    pub fn stepping_out_position(&self) -> Vec2 {
        let notch = self.derived.grid.rect_of(self.facts.home_rect);
        Vec2::new(
            notch.center().x(),
            notch.position.y() + tuning::TILE_SIZE as f64 * 0.5,
        )
    }

    /// What a block was generated as. Fixed for the run — building heights, alley chances and the resistance's
    /// placements all key off this rather than off today's purpose.
    pub fn starting_purpose(&self, block: Cell) -> BlockPurpose {
        self.plan_of(block)
            .map_or(BlockPurpose::Residential, BlockPlan::starting_purpose)
    }

    /// The lot nearest a world position, named by one of its blocks. Events happen on streets, between blocks, so
    /// "which block did this happen to" is nearest-centre rather than containment — and it is nearest *lot* centre,
    /// so a fire on the edge of a four-block park is attributed to the park rather than to one quarter of it that
    /// has no arc of its own.
    pub fn block_at(&self, world_position: Vec2) -> Cell {
        let mut best = Cell::ZERO;
        let mut closest = f64::INFINITY;
        for block in self.facts.block_plans.keys() {
            let middle = self.derived.grid.rect_of(self.lot_rect(*block)).center();
            let distance = middle.distance_squared_to(world_position);
            if distance < closest {
                closest = distance;
                best = *block;
            }
        }
        best
    }

    /// The lot whose ground `world_position` is on, named by its anchor block: what asks which park she is in asks
    /// this. `block_at()` names the lot with the nearest middle, which along the rim of a park of several blocks is
    /// a house block across the street. A place on a street answers the block before it, which for a street a zone
    /// absorbed is the zone's own.
    pub fn lot_holding(&self, world_position: Vec2) -> Cell {
        let tile = self.derived.grid.tile_at(world_position);
        self.anchor_of(self.lattice.block_of(tile))
    }

    /// The ground a purpose puts in its open rect. Everything degraded lands on `SPOILED`, which is the whole idea:
    /// the same ground, no longer worth walking to.
    pub fn open_tile_for(purpose: BlockPurpose) -> TileType {
        match purpose {
            BlockPurpose::Park => TileType::Park,
            BlockPurpose::Forest => TileType::Forest,
            BlockPurpose::QuietSquare => TileType::QuietSquare,
            BlockPurpose::Courtyard => TileType::Courtyard,
            BlockPurpose::Residential
            | BlockPurpose::Commercial
            | BlockPurpose::Industrial
            | BlockPurpose::Civic
            | BlockPurpose::Requisitioned
            | BlockPurpose::BoardedUp
            | BlockPurpose::BurntOut
            | BlockPurpose::BigBuilding => TileType::Spoiled,
        }
    }

    /// Whether a sweep reached a tile. Out of bounds is not reached rather than an error, which is what every
    /// caller means by it.
    pub fn reaches(&self, field: &[i32], tile: Cell) -> bool {
        self.facts
            .index_of(tile)
            .is_some_and(|index| field[index] >= 0)
    }

    /// How far a sweep had to walk to a tile, or -1 if it never got there.
    pub fn distance_at(&self, field: &[i32], tile: Cell) -> i64 {
        self.facts
            .index_of(tile)
            .map_or(-1, |index| field[index].max(-1).into())
    }

    /// Walkable tiles immediately outside a lot — its sidewalk, effectively. Used to place things "at" a district
    /// when the district itself is solid building.
    pub fn perimeter_tiles(&self, block: Cell) -> Vec<Cell> {
        let lot = self.lot_rect(block);
        let (first, end) = (lot.position, lot.end());
        let above_and_below =
            (first.x - 1..end.x + 1).flat_map(|x| [Cell::new(x, first.y - 1), Cell::new(x, end.y)]);
        let beside =
            (first.y..end.y).flat_map(|y| [Cell::new(first.x - 1, y), Cell::new(end.x, y)]);
        above_and_below
            .chain(beside)
            .filter(|tile| self.is_walkable(*tile))
            .collect()
    }

    /// Where a chalk mark may stand (`ChalkMarks`) in the city as it is laid, before the first day, worked out the
    /// first time it is asked and the same object until a tile changes. **These are not a day's marks**: a day that
    /// paints a block anew may have more of them, and which one the day draws goes by its place in the list. Who asks on
    /// a day asks `ChalkMarks::of()` with that day's `CityNow`.
    pub fn chalk_marks(&self) -> &ChalkMarks {
        self.derived
            .chalk_marks
            .get_or_init(|| ChalkMarks::new(self))
    }

    pub fn rect_tiles(&self, rect: CellRect) -> Vec<Cell> {
        rect.cells().collect()
    }

    /// Each tile's `TileType` as the city was first laid, by row, whatever an authored scene shows of it: what a day begins
    /// to paint on.
    pub fn laid_tiles(&self) -> &[u8] {
        &self.facts.tiles
    }

    /// What `tile` was first laid as. On no day is it other ground on a street or in an alley; what a block's open ground
    /// is today is `CityNow::tile_at()`'s.
    pub fn laid_tile(&self, tile: Cell) -> TileType {
        self.tile_shown(&self.facts.tiles, tile)
    }

    /// [`CityNow::lattice_grid`], made by `build` where nobody has asked for it since the ground was last written.
    pub(super) fn grid_of_the_lattice(
        &self,
        build: impl FnOnce() -> ReachabilityGrid,
    ) -> Rc<ReachabilityGrid> {
        let kept = &self.derived.lattice_grid;
        Rc::clone(kept.get_or_init(|| Rc::new(build())))
    }

    /// [`CityNow::open_ways_grid`], kept in the same way.
    pub(super) fn grid_of_the_open_ways(
        &self,
        build: impl FnOnce() -> ReachabilityGrid,
    ) -> Rc<ReachabilityGrid> {
        let kept = &self.derived.open_ways_grid;
        Rc::clone(kept.get_or_init(|| Rc::new(build())))
    }

    /// [`CityNow::ground_grid`], kept in the same way.
    pub(super) fn grid_of_the_ground(
        &self,
        build: impl FnOnce() -> ReachabilityGrid,
    ) -> Rc<ReachabilityGrid> {
        let kept = &self.derived.ground_grid;
        Rc::clone(kept.get_or_init(|| Rc::new(build())))
    }

    /// Every tile laid as `kind`, by row: the old `tiles_of_type()` for ground no day changes.
    pub fn laid_tiles_of_type(&self, kind: TileType) -> Vec<Cell> {
        let size = self.facts.size;
        CellRect::new(0, 0, size.x, size.y)
            .cells()
            .filter(|tile| self.laid_tile(*tile) == kind)
            .collect()
    }

    /// What `tile` is on the ground `tiles`, the city as some day painted it: a building past the city's edge. Where an
    /// authored scene's edges stand, the ground outside its window is an alley, and outside its stretch a building.
    pub fn tile_shown(&self, tiles: &[u8], tile: Cell) -> TileType {
        if self.is_void(tile) {
            return TileType::Building;
        }
        if self.window().is_some_and(|window| !window.has_cell(tile)) {
            return TileType::Alley;
        }
        self.facts
            .index_of(tile)
            .map_or(TileType::Building, |index| {
                Tile::from_byte(tiles[index]).expect("a map holds only numbers of tile types")
            })
    }

    /// Whether this map answers for less than its city: an authored scene's window or stretch is what it shows.
    pub fn shows_a_part(&self) -> bool {
        self.window().is_some() || self.shows_a_stretch()
    }

    /// Whether an authored scene lays a stretch of street by hand here, whether or not its edges stand.
    pub fn has_stretch(&self) -> bool {
        self.stretch().is_some()
    }

    /// Whether `tile` is the void round an authored scene's stretch: outside it, while the scene is what is shown.
    pub fn is_void(&self, tile: Cell) -> bool {
        self.shows_a_stretch() && !self.in_stretch(tile)
    }

    /// Shuts the void round an authored scene's stretch in the field of a sweep. **A sweep reads the raw bytes of
    /// `walk_tiles()`**, which hold the whole city, so where the scene ends has to be in the ground it runs on.
    pub(super) fn shut_the_void(&self, ground: &mut [i32]) {
        if !self.shows_a_stretch() {
            return;
        }
        for (index, cell) in ground.iter_mut().enumerate() {
            if self.is_void(self.facts.tile_of(index)) {
                *cell = BLOCKED;
            }
        }
    }

    /// Whether `tile` lies on the stretch of street an authored scene lays by hand, whether or not its edges stand.
    pub fn in_stretch(&self, tile: Cell) -> bool {
        self.stretch()
            .is_some_and(|stretch| stretch.tiles.has(&tile))
    }

    /// Whether the ground as built lets a mover stopped by `layers` onto `tile` (`WorldMap::ground_lets()`).
    pub fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        if layers & Mover::GROUND != 0 && !Tile::is_walkable(self.laid_tile(tile)) {
            return false;
        }
        if layers & Mover::POSTS != 0 && self.derived.posts.has(&tile) {
            return false;
        }
        layers & Mover::STREETS == 0 || self.is_street(tile)
    }

    /// Whether the tile at (`x`, `y`) is open to sight (`WorldMap::is_open_to_sight()`): walkable ground, posts left open.
    pub fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        let (Ok(x), Ok(y)) = (i32::try_from(x), i32::try_from(y)) else {
            return false;
        };
        Tile::is_walkable(self.laid_tile(Cell::new(x, y)))
    }

    /// The tiles along its corridor a precinct paves. It is wider than its blocks by a sidewalk at each end, so that it
    /// reaches the crossing street's own road: that side of the box is precinct ground too, which leaves no zebra painted
    /// over a road that stops a sidewalk's width later. Its rows of posts stand on the first and the last tile of it.
    fn paving_of(&self, span: &PrecinctSpan) -> Range<i64> {
        let crossing = self.lattice.cross_streets(span.runs_up);
        crossing.start_of(span.from_block) + crossing.road_end()
            ..crossing.start_of(span.to_block + 1) + crossing.road_start()
    }

    /// The stretch of street a scene recipe builds in place of a whole city, `None` for a city: what stands on it, and that
    /// nothing outside it is laid or drawn.
    pub fn stretch(&self) -> Option<&Stretch> {
        self.facts.scene.as_ref()?.stretch.as_ref()
    }

    fn shows_a_stretch(&self) -> bool {
        self.shows_the_scene && self.has_stretch()
    }

    /// The window an authored scene shows of its city, none where it shows no less than the whole.
    fn window(&self) -> Option<CellRect> {
        let scene = self.scene().filter(|scene| scene.has_exterior)?;
        self.shows_the_scene.then_some(scene.window)
    }

    /// The street the doorstep is on, none on a map that has none there.
    fn street_of_the_doorstep(&self) -> Option<&Segment> {
        let tile = self.derived.grid.tile_at(self.doorstep_world_position());
        self.street_network().segment_containing(tile)
    }

    /// The region at each end of `segment`, -1 for a junction that is in none.
    fn regions_at_the_ends(&self, segment: &Segment) -> (i64, i64) {
        let region_at = |junction: Cell| {
            if StreetNetwork::in_bounds(junction) {
                self.region_of_node(StreetNetwork::node_of(junction))
            } else {
                -1
            }
        };
        (region_at(segment.a()), region_at(segment.b()))
    }

    /// The first of the two sidewalk tiles below the notch of her door.
    fn tile_below_the_door(&self) -> Cell {
        let home = self.facts.home_rect;
        Cell::new(home.position.x, home.end().y)
    }

    /// The number `what` is drawn from for `block`, the same for every day of the city.
    fn number_of(&self, what: &str, block: Cell) -> i64 {
        let Cell { x, y } = block;
        hash_text(&format!("{what}:{}:{x}:{y}", self.facts.seed))
    }

    /// How the park on `block` is laid out. **The playground of a city's own park lies where the park's drawing puts it**,
    /// so the paths are drawn first and it beside them; only where the block was given another (an authored scene's) are
    /// the paths laid along the one that is there.
    fn lay_out_the_park(&self, block: Cell) -> ParkLayout {
        let layout = self
            .layout_of(block)
            .expect("only a block with open ground has a park to lay out");
        let kinds = Self::PARK_MIDDLES.len() as i64;
        let middle = self.number_of("park_middle", block).rem_euclid(kinds);
        let laid_with = |playground: CellRect| {
            ParkLayout::new(
                &self.derived.grid,
                layout.open_ground(),
                self.number_of("park_layout", block),
                &[],
                PathStyle::Swinging,
                playground,
                Self::PARK_MIDDLES[middle as usize],
            )
        };
        let own = laid_with(CellRect::default());
        if !layout.has_playground() || own.playground() == layout.playground_rect() {
            own
        } else {
            laid_with(layout.playground_rect())
        }
    }
}

/// The first of `rects` that holds `tile`, or an empty rect.
fn the_one_holding(rects: &[CellRect], tile: Cell) -> CellRect {
    rects
        .iter()
        .find(|rect| rect.has_cell(tile))
        .copied()
        .unwrap_or_default()
}

#[cfg(test)]
mod tests;
