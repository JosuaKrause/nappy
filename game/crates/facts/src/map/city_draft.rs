//! A city while it is being made: the writers of the map, for the generator, the dressing and the authored scenes.
//!
//! Replaces the writing half of `src/city/city_map.gd`. The making itself is the parts' `city-making`,
//! `closures-and-regions` (which region each junction is in) and `city-dressing` (the fixtures).

use crate::below::*;
use std::cell::OnceCell;

/// A city that is not finished. The generator lays facts into it and asks the same questions of it that are asked of a
/// finished one (`so_far()`), since it checks each choice against the city as it stands.
///
/// What follows from the facts (`CityMap`'s derived part) is brought up to date by the writer that changes it, so no
/// question of a draft is answered from before a write.
#[derive(Clone, Debug)]
pub struct CityDraft {
    map: CityMap,
    /// The day before the first: the ground as laid, nothing shut and nothing standing. Made when it is first asked for
    /// after a write that changes it.
    before_the_first_day: OnceCell<Today>,
    /// Whether the blocks were painted (`repaint()`), from when on the calm is known.
    is_painted: bool,
}

impl CityDraft {
    /// Paints every block as its plan begins, which the generator does once the arcs are laid and before it asks which
    /// ground is walkable and which is calm. The old `map.repaint(CityState.new())`, with nothing shut and nothing told.
    /// What it writes is the ground itself, not what an authored scene shows of it.
    pub fn repaint(&mut self) {
        let mut today = self.the_ground_as_laid();
        today.repaint(
            &self.map,
            &CityState::new(),
            &DawnWishes::default(),
            &mut RunTrace::new(),
        );
        let painted = CityNow {
            map: &self.map,
            today: &today,
        };
        self.map.set_tiles(painted.walk_tiles().to_vec());
        self.is_painted = true;
        self.before_the_first_day = OnceCell::from(today);
    }

    /// A city of the facts a file holds, or that are laid otherwise than by the writers here. Its posts are indexed.
    pub fn of_facts(facts: CityFacts, lattice: &StreetLattice, rule: GroundRule) -> Self {
        let mut draft = Self {
            map: CityMap::of(facts, lattice, rule),
            before_the_first_day: OnceCell::new(),
            is_painted: false,
        };
        draft.index_posts();
        draft
    }

    /// An empty city over `lattice`: every tile a building, no street taken out. `rule` is how long its ways are.
    pub fn new(lattice: &StreetLattice, rule: GroundRule) -> Self {
        Self::of_facts(CityFacts::nothing_laid(lattice.map_tiles()), lattice, rule)
    }

    /// A city drawn by hand, for the tests of every part: `rows` from the top, one letter a tile, over `lattice`. A
    /// letter for each `TileType`:
    ///
    /// `#` building, `.` sidewalk, `=` road, `x` crossing, `,` park, `:` playground, `s` square, `c` courtyard,
    /// `a` alley, `H` home, `f` forest, `q` quiet square, `~` calm ground that was taken, `|` a precinct's paving, which
    /// is sidewalk. A letter it does not know is an error that names the row.
    ///
    /// The `H` tiles are the notch of her door. What else a city has beside its tiles (a precinct, a block's plan, an
    /// alley's rect) is laid by the writers after it.
    pub fn drawn(lattice: &StreetLattice, rows: &[&str]) -> Result<Self, String> {
        let across = rows.first().map_or(0, |row| row.chars().count());
        let mut facts = CityFacts::nothing_laid(Cell::new(across as i32, rows.len() as i32));
        let mut homes: Option<CellRect> = None;
        for (y, row) in rows.iter().enumerate() {
            if row.chars().count() != across {
                return Err(format!("row {y} is not as long as the first: {row}"));
            }
            for (x, letter) in row.chars().enumerate() {
                let kind = drawn_as(letter)
                    .ok_or_else(|| format!("row {y} has a letter no tile is drawn as: {letter}"))?;
                facts.tiles[y * across + x] = kind as u8;
                if kind == TileType::Home {
                    let tile = CellRect::new(x as i32, y as i32, 1, 1);
                    homes = Some(homes.map_or(tile, |so_far| so_far.merge(tile)));
                }
            }
        }
        facts.home_rect = homes.unwrap_or_default();
        Ok(Self::of_facts(facts, lattice, lattice.ground_rule()))
    }

    /// The city as far as it is laid, to be asked.
    ///
    /// **A write to the ground lets go of the day this answers with, and the next ask makes it again**, so a loop that
    /// writes tiles and asks between two writes asks `laid()`.
    pub fn so_far(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: self
                .before_the_first_day
                .get_or_init(|| self.the_ground_as_laid()),
        }
    }

    /// The map as far as it is laid, for what is asked of it and not of a day: which street a tile is on, whether it may
    /// be walked, what it is laid as.
    pub fn laid(&self) -> &CityMap {
        &self.map
    }

    /// The finished city, which nobody writes to again. The calm edges, the parks' layouts and what stands in them are
    /// worked out here, so that none of them is made while she walks. The chalk marks wait for whoever asks first, which
    /// is a dawn.
    pub fn finish(self) -> CityMap {
        self.map.work_out_the_blocks();
        self.map
    }

    /// Lays an authored scene over the city (the part `scene-recipes`), its stretch over the ground its dawn painted. From
    /// here on the map answers for what the scene shows; `CityMap::whole_city()` answers for all of the city. A scene walks
    /// no tutorial, so the city has no tutorial's ground from here on.
    pub fn lay_a_scene(&mut self, mut scene: AuthoredScene) {
        let mut tiles = if scene.dawn_tiles.is_empty() {
            self.map.laid_tiles().to_vec()
        } else {
            scene.dawn_tiles.clone()
        };
        if let Some(stretch) = &scene.stretch {
            for (tile, kind) in stretch.tiles.iter() {
                if let Some(index) = self.map.facts().index_of(*tile) {
                    tiles[index] = *kind as u8;
                }
            }
        }
        if !scene.dawn_tiles.is_empty() {
            scene.dawn_tiles.clone_from(&tiles);
        }
        let facts = self.map.facts_mut();
        facts.tutorial_ground = None;
        facts.scene = Some(scene);
        self.map.set_tiles(tiles);
        self.forget_the_day();
    }

    /// Replaces the lots of buildings the city stands (`_building_rects`).
    pub fn set_building_lots(&mut self, lots: &[CellRect]) {
        self.map.facts_mut().building_lots = lots.to_vec();
    }

    /// Records the seed the city is generated from (`_seed_used`).
    pub fn generated_from(&mut self, seed_value: i64) {
        self.map.facts_mut().seed = seed_value;
        self.map.forget_the_blocks();
    }

    /// Records the block she lives on (`_home_block`).
    pub fn record_home_block(&mut self, block: Cell) {
        self.map.facts_mut().home_block = block;
    }

    /// Records which corridor is the main road (`_main_road`).
    pub fn lay_main_road(&mut self, corridor: i64) {
        self.map.facts_mut().main_road = corridor;
    }

    /// Records where day 1's tutorial stands (`_tutorial_ground`).
    pub fn lay_tutorial(&mut self, ground: TutorialGround) {
        self.map.facts_mut().tutorial_ground = Some(ground);
    }

    /// Records the tile rect of her own front-door notch (`_home_rect`).
    pub fn lay_home(&mut self, rect: CellRect) {
        self.map.facts_mut().home_rect = rect;
    }

    /// Records one more courtyard's open ground, as a tile rect (`_courtyard_rects`).
    pub fn add_courtyard(&mut self, rect: CellRect) {
        self.map.facts_mut().courtyards.push(rect);
    }

    /// Forgets every precinct (`_precinct_spans`).
    pub fn clear_precincts(&mut self) {
        self.map.facts_mut().precincts.clear();
    }

    /// Records a precinct, `(axis, corridor, first block, last block)` (`_precinct_spans`).
    pub fn add_precinct(&mut self, span: PrecinctSpan) {
        self.map.facts_mut().precincts.push(span);
    }

    /// Records the lots of buildings the city stands (`_building_rects`).
    pub fn add_building_lots(&mut self, rects: &[CellRect]) {
        self.map.facts_mut().building_lots.extend_from_slice(rects);
    }

    /// Records the lot of one more building (`_building_rects`).
    pub fn add_building_lot(&mut self, rect: CellRect) {
        self.map.facts_mut().building_lots.push(rect);
    }

    /// Records one more front yard, a tile rect (`_front_yard_rects`).
    pub fn add_front_yard(&mut self, rect: CellRect) {
        self.map.facts_mut().front_yards.push(rect);
    }

    /// Notes a pinned choice the generator could not honor, for the recipe to report (`_recipe_diagnostics`).
    pub fn note_diagnostic(&mut self, text: &str) {
        self.map.facts_mut().diagnostics.push(text.to_owned());
    }

    /// Records a multi-block lot: the rect of blocks it spans, by its anchor block (`_zone_rects`).
    pub fn record_zone(&mut self, anchor: Cell, footprint: CellRect) {
        self.map.facts_mut().zones.insert(anchor, footprint);
    }

    /// Records that `block` belongs to the lot anchored at `anchor` (`_zone_anchor`).
    pub fn record_zone_member(&mut self, block: Cell, anchor: Cell) {
        self.map.record_zone_member(block, anchor);
    }

    /// Takes a street out of the lattice for good, as a four-block calm zone or a dead end does
    /// (`_absent_segments`).
    pub fn mark_street_absent(&mut self, key: StreetId) {
        self.map.facts_mut().absent_streets.insert(key);
        self.map.forget_the_ground();
    }

    /// Puts a street back in the lattice (`_absent_segments`).
    pub fn restore_street(&mut self, key: StreetId) {
        self.map.facts_mut().absent_streets.erase(&key);
        self.map.forget_the_ground();
    }

    /// Records that a hard blocker built over the street `key`, now solid on `rect` (`_built_over`).
    pub fn record_built_over(&mut self, key: StreetId, rect: CellRect) {
        self.map.facts_mut().built_over.insert(key, rect);
    }

    /// Forgets that the street `key` was built over (`_built_over`).
    pub fn forget_built_over(&mut self, key: StreetId) {
        self.map.facts_mut().built_over.erase(&key);
    }

    /// Plans `block`'s arc (`_block_plans`).
    pub fn plan_block(&mut self, block: Cell, plan: BlockPlan) {
        self.map.facts_mut().block_plans.insert(block, plan);
        self.forget_the_day();
    }

    /// Gives `block` its carves (`_block_layouts`).
    pub fn carve_block(&mut self, block: Cell, layout: BlockLayout) {
        self.map.carve_block(block, layout);
        self.forget_the_day();
    }

    /// Records a plaza (`_square_rects`).
    pub fn add_square(&mut self, rect: CellRect) {
        self.map.facts_mut().squares.push(rect);
    }

    /// Records a through-alley (`_alley_rects`).
    pub fn add_alley(&mut self, rect: CellRect) {
        self.map.facts_mut().alleys.push(rect);
        self.map.forget_the_ground();
    }

    /// Records which region each junction belongs to, indexed by `StreetNetwork.node_of()` (`_region_of_junction`).
    pub fn record_junction_regions(&mut self, regions: &[i32]) {
        self.map.facts_mut().region_of_junction = regions.to_vec();
    }

    /// Records which regions held a calm area, one byte per region (`_region_has_calm`).
    pub fn record_calm_regions(&mut self, calm: &[bool]) {
        self.map.facts_mut().region_has_calm = calm.to_vec();
    }

    /// Records the end each boundary segment's wall stands at, segment key -> `true` for its `a` end
    /// (`_boundary_wall_at_a`).
    pub fn record_wall_ends(&mut self, ends: &OrderedMap<StreetId, bool>) {
        self.map.facts_mut().boundary_wall_at_a = ends.clone();
    }

    /// Records a landmark over the pair of blocks `pair` (`_big_buildings`).
    pub fn add_big_building(&mut self, pair: CellRect) {
        self.map.facts_mut().big_buildings.push(pair);
    }

    /// Forgets the landmark recorded last (`_big_buildings`).
    pub fn drop_last_big_building(&mut self) {
        self.map.facts_mut().big_buildings.pop();
    }

    /// Records the power station: the pair of blocks it stands over, the street its door opens onto and the
    /// sidewalk tiles in front of the door (`_power_station`, `_power_station_door_key`, `_power_station_door`).
    pub fn record_power_station(
        &mut self,
        pair: CellRect,
        door_key: StreetId,
        door_rect: CellRect,
    ) {
        self.map.facts_mut().power_station = Some(PowerStation {
            blocks: pair,
            door_street: door_key,
            door: door_rect,
        });
    }

    /// A copy of the tile bytes, to put back with `restore_tiles()` (`_tiles`).
    pub fn tiles_snapshot(&self) -> Vec<u8> {
        self.map.laid_tiles().to_vec()
    }

    /// Puts back the tile bytes `tiles_snapshot()` copied (`_tiles`).
    pub fn restore_tiles(&mut self, snapshot: &[u8]) {
        self.map.set_tiles(snapshot.to_vec());
        self.forget_the_day();
    }

    pub fn set_tile(&mut self, tile: Cell, kind: TileType) {
        if self.map.set_tile(tile, kind) {
            self.forget_the_day();
        }
    }

    pub fn fill_rect(&mut self, rect: CellRect, kind: TileType) {
        for tile in rect.cells() {
            self.set_tile(tile, kind);
        }
    }

    /// Records the post tiles: the precincts' posts from `_precinct_spans` (`post_positions()`), and the footing of
    /// every quiet square's statue or fountain (`BlockLayout.monument_rect()`), which is solid ground she walks
    /// round for the whole run as a row of posts is. Call it again whenever the spans or the layouts change.
    pub fn index_posts(&mut self) {
        let grid = self.map.grid();
        let mut posts: CellSet = self
            .map
            .post_positions()
            .into_iter()
            .map(|place| grid.tile_at(place))
            .collect();
        for layout in self.map.facts().block_layouts.values() {
            if layout.has_monument() {
                for tile in layout.monument_rect().cells() {
                    posts.insert(tile);
                }
            }
        }
        self.map.lay_posts(posts);
        self.forget_the_day();
    }

    /// Lays the city's fixtures, the street trees and the crossings' lamps (`fixtures()`,
    /// `CityFixtures.laid_for()`), replacing whatever was laid before.
    pub fn lay_fixtures(&mut self, fixtures: CityFixtures) {
        self.map.lay_fixtures(fixtures);
    }

    /// Lays the edge of every block's open ground (`calm_edge()`). Whatever finishes the map calls it while the map
    /// shows itself whole, once the streets and the blocks are final: from there no tile's walkability changes, so
    /// an edge serves every day of the run. The scene recipes' city builder calls it again after it has written a
    /// stretch's ground.
    pub fn lay_calm_edges(&mut self) {
        self.map.work_out_the_blocks();
    }

    /// The day before the first on the ground as it is laid now, with the calm of the blocks once they are painted.
    fn the_ground_as_laid(&self) -> Today {
        let mut today = Today::new(&self.map);
        if self.is_painted {
            today.recompute_calm(&self.map, &CityState::new());
        }
        today
    }

    fn forget_the_day(&mut self) {
        self.before_the_first_day = OnceCell::new();
    }
}

/// The tile a letter of a drawn map stands for (`CityDraft::drawn()`).
fn drawn_as(letter: char) -> Option<TileType> {
    match letter {
        '#' => Some(TileType::Building),
        '.' | '|' => Some(TileType::Sidewalk),
        '=' => Some(TileType::Road),
        'x' => Some(TileType::Crossing),
        ',' => Some(TileType::Park),
        ':' => Some(TileType::Playground),
        's' => Some(TileType::Square),
        'c' => Some(TileType::Courtyard),
        'a' => Some(TileType::Alley),
        'H' => Some(TileType::Home),
        'f' => Some(TileType::Forest),
        'q' => Some(TileType::QuietSquare),
        '~' => Some(TileType::Spoiled),
        _ => None,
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
    /// The tiles as the scene's dawn painted them, by row, of the whole city: a repaint puts them back. Empty where the
    /// day paints them as ever.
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

#[cfg(test)]
mod tests;
