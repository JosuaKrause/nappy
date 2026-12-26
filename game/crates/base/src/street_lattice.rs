//! Replaces `src/city/street_lattice.gd`.

use crate::floats::{maxf, minf};
use crate::{Cell, CellRect, CitySizes, GroundRule, StreetSection, TileGrid, Vec2};
use crate::{tuning, whole};

/// **The layout of the city's streets and blocks**, the one object that owns its arithmetic: a block is so many
/// tiles wide and so many deep, every street has two sidewalks of as many tiles, and how many tiles its road
/// has and how wide its sidewalks and its road are in px its direction says. Streets and blocks alternate from
/// the map's corner, with a street on every side of every block:
///
/// |<- street ->|<--- block --->|<- street ->|<--- block --->| ...
///
/// so a tile's place within its period says which it is in.
///
/// **A street has one of two directions, and a reader says which it means.** A street running **up** the screen
/// is north to south and its width lies along `x`; one running **across** it is east to west and its width lies
/// along `y`. `vertical` is true of the first wherever a direction is a flag, as the crowd's code has it.
/// `streets()` answers the section of the streets running that way, and `cross_streets()` of the ones a street
/// running that way meets, which is where its junctions lie along it.
///
/// **The two directions need not be alike**, so nothing here answers "a street's width": a reader with a street
/// asks that street's direction, one keeping a promise on whatever street it is kept asks the street that
/// binds, by a name that says which one that is (`widest_street()`, `narrowest_sidewalk_px()`).
///
/// Numbers and arithmetic only: no map, no node and nothing that stands on the ground. A `CityMap` is built
/// with one and answers it (`WorldMap::lattice()`); a caller with no map is handed it. It is made of the city's
/// sizes (`CitySizes`), which it hands on (`sizes()`): the game's once, by the composition root, on the run's
/// own (`RunConfig::city_sizes()`), and a suite's on others, to ask about streets of another width
/// (`tests/lattices.gd`).
#[derive(Clone, Debug)]
pub struct StreetLattice {
    sizes: CitySizes,
    /// A block's width and depth, in tiles.
    block: Cell,
    sidewalk: i64,
    up: StreetSection,
    across: StreetSection,
    /// The sections' widths and periods, held here as well because the questions about a tile are asked tile by
    /// tile over the whole map and of every body of the crowd each tick.
    up_width: i64,
    up_period: i64,
    across_width: i64,
    across_period: i64,
    /// The street that binds each way, held beside them for the same reason.
    widest: i64,
    /// The same in px, which never change either.
    narrowest_sidewalk_px: f64,
    widest_sidewalk_px: f64,
    nearest_far_lane_px: f64,
    widest_px: f64,
    widest_road_px: f64,
    longest_period_px: f64,
    /// Where every tile of a map laid out on these streets lies, in px.
    grid: TileGrid,
    /// How a length up these streets counts beside one across them (`ground_rule()`).
    rule: GroundRule,
}

impl StreetLattice {
    /// The streets and blocks of a city of `sizes`, which is played by the ground rule `rule`, the shipped one
    /// where none is named. Both directions' sidewalks have as many tiles. A street whose tiles are refused
    /// (`StreetSizes::refusal()`) is laid out as they stand; who builds it says so in the log.
    ///
    /// Where a caller has none of its own: `rule` is `None`.
    pub fn new(sizes: &CitySizes, rule: Option<&GroundRule>) -> Self {
        let block = sizes.block();
        let up = StreetSection::new(
            true,
            &sizes.streets(true),
            i64::from(block.x),
            i64::from(sizes.tile().x),
        );
        let across = StreetSection::new(
            false,
            &sizes.streets(false),
            i64::from(block.y),
            i64::from(sizes.tile().y),
        );
        Self {
            sizes: sizes.clone(),
            block,
            sidewalk: sizes.streets(true).sidewalk_tiles(),
            up_width: up.width(),
            up_period: up.period(),
            across_width: across.width(),
            across_period: across.period(),
            widest: up.width().max(across.width()),
            narrowest_sidewalk_px: minf(up.sidewalk_px(), across.sidewalk_px()),
            widest_sidewalk_px: maxf(up.sidewalk_px(), across.sidewalk_px()),
            nearest_far_lane_px: minf(up.far_lane_px(), across.far_lane_px()),
            widest_px: maxf(up.width_px(), across.width_px()),
            widest_road_px: maxf(up.road_px(), across.road_px()),
            longest_period_px: maxf(up.period_px(), across.period_px()),
            grid: TileGrid::new(up.axis(), across.axis()),
            rule: rule.cloned().unwrap_or_else(GroundRule::shipped),
            up,
            across,
        }
    }

    /// The sizes these streets and blocks are laid out by, the ones that are no street's among them: what a
    /// building needs.
    pub fn sizes(&self) -> &CitySizes {
        &self.sizes
    }

    /// **Where every tile of a map on these streets lies, in px**: the streets running up lay the columns out
    /// and the ones running across the rows, each as its section has them. A map hands it out as its own
    /// (`WorldMap::grid()`).
    pub fn grid(&self) -> &TileGrid {
        &self.grid
    }

    /// **How a length up the screen counts beside one across it on these streets**, which a map on them hands
    /// out as its own (`WorldMap::ground_rule()`).
    pub fn ground_rule(&self) -> GroundRule {
        self.rule.clone()
    }

    /// The streets running up the screen.
    pub fn up(&self) -> &StreetSection {
        &self.up
    }

    /// The streets running across the screen.
    pub fn across(&self) -> &StreetSection {
        &self.across
    }

    /// The streets running up the screen where `vertical`, and across it where not.
    pub fn streets(&self, vertical: bool) -> &StreetSection {
        if vertical { &self.up } else { &self.across }
    }

    /// The streets one running up the screen meets where `vertical`, and one running across it where not: where
    /// its junctions lie along it.
    pub fn cross_streets(&self, vertical: bool) -> &StreetSection {
        self.streets(!vertical)
    }

    /// A block's size in tiles: `x` its width across the screen, `y` its depth up it. A reader that goes along
    /// a street, or across one, asks that direction's section (`StreetSection::block()`).
    pub fn block_size(&self) -> Cell {
        self.block
    }

    /// One sidewalk's width, in tiles: the same on every street.
    pub fn sidewalk(&self) -> i64 {
        self.sidewalk
    }

    /// The widest a street is, in tiles: for a lead or a look ahead, which has to be long enough whichever
    /// street it is kept on.
    pub fn widest_street(&self) -> i64 {
        self.widest
    }

    /// The same in px.
    pub fn widest_street_px(&self) -> f64 {
        self.widest_px
    }

    /// The wider of the two directions' roads, in px (`StreetSection::road_px()`): the furthest she ever has to
    /// walk off a road, for a reach that has to be long enough whichever she stands on.
    pub fn widest_road_px(&self) -> f64 {
        self.widest_road_px
    }

    /// The narrower of the two directions' sidewalks, in px (`StreetSection::sidewalk_px()`): for a body that
    /// has to fit on whichever it stands on.
    pub fn narrowest_sidewalk_px(&self) -> f64 {
        self.narrowest_sidewalk_px
    }

    /// The wider of them, in px: for a reach that has to cover whichever it is on.
    pub fn widest_sidewalk_px(&self) -> f64 {
        self.widest_sidewalk_px
    }

    /// How far apart the two outer lanes of one sidewalk run (`StreetSection::far_lane_px()`) on the street
    /// where they are nearest, in px: for a reach that may not touch the far one on any street.
    pub fn nearest_far_lane_px(&self) -> f64 {
        self.nearest_far_lane_px
    }

    /// The longer of the two periods, in px: no street and block of the map are longer.
    pub fn longest_period_px(&self) -> f64 {
        self.longest_period_px
    }

    /// The whole map in tiles: a street on every side of every block.
    pub fn map_tiles(&self) -> Cell {
        cell(
            self.up.end_of(i64::from(tuning::CITY_BLOCKS.x)),
            self.across.end_of(i64::from(tuning::CITY_BLOCKS.y)),
        )
    }

    /// The tiles of one block, without the streets round it.
    pub fn block_rect(&self, which: Cell) -> CellRect {
        CellRect::at(self.box_origin(which) + self.box_size(), self.block)
    }

    /// The tiles a rect of blocks spans, **the streets between them included**.
    ///
    /// For one block that is `block_rect()`. For a 2x2 zone it is two blocks and the street between them on
    /// each side, because the block interiors and the streets between them are contiguous, which is the whole
    /// reason a four-block calm zone can be one rect of grass rather than four with roads through it.
    pub fn blocks_rect(&self, blocks: CellRect) -> CellRect {
        let first = self.block_rect(blocks.position);
        let last = self.block_rect(blocks.end() - Cell::ONE);
        CellRect::at(first.position, last.end() - first.position)
    }

    /// The block a tile is in, or the one before the street it is in.
    pub fn block_of(&self, tile: Cell) -> Cell {
        self.streets_before(tile - self.box_size())
    }

    /// The first tile of the junction box of `junction`.
    pub fn box_origin(&self, junction: Cell) -> Cell {
        cell(
            i64::from(junction.x) * self.up_period,
            i64::from(junction.y) * self.across_period,
        )
    }

    /// A junction box's size, in tiles.
    pub fn box_size(&self) -> Cell {
        cell(self.up_width, self.across_width)
    }

    /// The tiles of the junction box of `junction`: as wide as the street running up and as high as the one
    /// running across.
    pub fn box_rect(&self, junction: Cell) -> CellRect {
        CellRect::at(self.box_origin(junction), self.box_size())
    }

    /// The middle of the junction box of `junction`, in tiles.
    pub fn box_middle(&self, junction: Cell) -> Vec2 {
        self.box_origin(junction).to_vec2() + self.box_size().to_vec2() * 0.5
    }

    /// The square of sidewalk at one corner of the junction box of `junction`, where the sidewalks of its two
    /// streets meet. `corner` is `Cell(0 west or 1 east, 0 north or 1 south)`.
    pub fn corner_rect(&self, junction: Cell, corner: Cell) -> CellRect {
        let past_the_road = cell(self.up.road_end(), self.across.road_end());
        let side = cell(self.sidewalk, self.sidewalk);
        CellRect::at(self.box_origin(junction) + corner * past_the_road, side)
    }

    /// The point of that corner nearest the middle of the box, in px, where the edges of its two roads meet:
    /// the sidewalk of the corner lies away from it on both axes. `corner` is `corner_rect()`'s.
    pub fn curb_corner(&self, junction: Cell, corner: Cell) -> Vec2 {
        let curb = |street: &StreetSection, index: i32, far: bool| {
            let edge = if far {
                street.road_end()
            } else {
                street.road_start()
            };
            street.start_px(i64::from(index)) + street.px_of(edge)
        };
        Vec2::new(
            curb(&self.up, junction.x, corner.x == 1),
            curb(&self.across, junction.y, corner.y == 1),
        )
    }

    /// The junction a tile stands in, the pair of streets that cross there, or `(-1, -1)` where it is not
    /// inside one.
    ///
    /// A junction is the one piece of street that belongs to two streets at once, which is why it needs a name
    /// of its own: a lane is a queue and a junction is a **box**, and two cars on crossing arms can each have a
    /// clear lane ahead while both are about to be in the same box.
    pub fn junction_at(&self, tile: Cell) -> Cell {
        let offsets = self.offsets_at(tile);
        if offsets.x < 0 || offsets.y < 0 {
            return Cell::new(-1, -1);
        }
        self.streets_before(tile)
    }

    /// How far into a street a tile lies on each axis: `x` across the street running up it is in, `y` across
    /// the one running across, `-1` where it is in none. A tile in both is in a junction.
    pub fn offsets_at(&self, tile: Cell) -> Cell {
        cell(
            self.up.offset_at(i64::from(tile.x)),
            self.across.offset_at(i64::from(tile.y)),
        )
    }

    /// **How wide the road is of the street a tile stands in**, in px: what somebody on it has to walk off. In
    /// a junction box, which is in two streets, the wider of the two, since a car comes to her there from
    /// either. `0` for a tile in no street.
    pub fn road_px_at(&self, tile: Cell) -> f64 {
        let offsets = self.offsets_at(tile);
        match (offsets.x >= 0, offsets.y >= 0) {
            (true, true) => self.widest_road_px,
            (false, true) => self.across.road_px(),
            (true, false) => self.up.road_px(),
            (false, false) => 0.0,
        }
    }

    /// The street running up the screen where `vertical`, and across it where not, that `coordinate` lies in,
    /// or `-1` where it lies in a block (`StreetSection::street_at()`).
    pub fn street_at(&self, vertical: bool, coordinate: i64) -> i64 {
        self.streets(vertical).street_at(coordinate)
    }

    /// Which side of its street's road a tile's sidewalk lies on, as a step across the street away from the
    /// road: zero on the road, in a junction box, which has sidewalks of two streets, and off the streets.
    pub fn sidewalk_side_at(&self, tile: Cell) -> Cell {
        let (x, y) = (
            whole::posmod(i64::from(tile.x), self.up_period),
            whole::posmod(i64::from(tile.y), self.across_period),
        );
        let side = |offset, width, low, high| {
            if offset < self.sidewalk {
                low
            } else if offset >= width - self.sidewalk {
                high
            } else {
                Cell::ZERO
            }
        };
        match (x < self.up_width, y < self.across_width) {
            (true, false) => side(x, self.up_width, Cell::LEFT, Cell::RIGHT),
            (false, true) => side(y, self.across_width, Cell::UP, Cell::DOWN),
            (true, true) | (false, false) => Cell::ZERO,
        }
    }

    /// The street running up and the one running across that a tile is in or past (`StreetSection::index_at()`
    /// on each axis): the junction its block or its box is counted from.
    pub fn streets_before(&self, tile: Cell) -> Cell {
        cell(
            self.up.index_at(i64::from(tile.x)),
            self.across.index_at(i64::from(tile.y)),
        )
    }

    /// The tiles of the street leaving `junction` east where `horizontal` and south where not, between its two
    /// junction boxes: one block long and one street wide.
    pub fn street_rect(&self, junction: Cell, horizontal: bool) -> CellRect {
        let (origin, size) = (self.box_origin(junction), self.box_size());
        if horizontal {
            CellRect::new(origin.x + size.x, origin.y, self.block.x, size.y)
        } else {
            CellRect::new(origin.x, origin.y + size.y, size.x, self.block.y)
        }
    }

    /// The two sidewalks along `rect`, a stretch of street as wide as the street is and running across the
    /// screen where `horizontal`: the low one first.
    pub fn sidewalk_bands(&self, rect: CellRect, horizontal: bool) -> Vec<CellRect> {
        let sidewalk = self.sidewalk as i32;
        let (across_it, size) = if horizontal {
            (Cell::DOWN, Cell::new(rect.size.x, sidewalk))
        } else {
            (Cell::RIGHT, Cell::new(sidewalk, rect.size.y))
        };
        let far = across_it * self.streets(!horizontal).road_end() as i32;
        vec![
            CellRect::at(rect.position, size),
            CellRect::at(rect.position + far, size),
        ]
    }

    /// `rect`, a block's or a lot's tiles, with the streets round it and their junction boxes.
    pub fn with_the_streets_round(&self, rect: CellRect) -> CellRect {
        let size = self.box_size();
        rect.grow_individual(size.x, size.y, size.x, size.y)
    }

    /// **The radius of the tightest circle a car turns on anywhere on these streets**, on the ground before the
    /// camera shortens it (`GroundRule::drawn()`): the nearer of the two directions' lanes to its own curb,
    /// which is the circle that fits the corner of a junction box between the lane a car leaves and the one it
    /// joins.
    pub fn tightest_turn(&self) -> f64 {
        minf(
            self.lane_from_its_curb(&self.up),
            self.lane_from_its_curb(&self.across),
        )
    }

    /// **Where the curb runs beside the road lane `at` stands in**: `at` moved across its street onto the line
    /// between that lane and the sidewalk on the lane's own side, kept where it is along the street.
    ///
    /// **`at` itself where it is on no one street's road**: a junction box, which is in two streets at once and
    /// has no one curb beside it, a sidewalk, or ground off the streets. A point already on a curb line is
    /// kept, so asking twice answers what asking once did: the low curb is the lane's own edge, and the high
    /// one is the edge of the sidewalk beyond it. Geometry alone: what is painted on the ground is not read,
    /// and the one caller places only on a carriageway (`EventDef::stands_at_its_kerb()`, the roadblock).
    pub fn curb_beside(&self, at: Vec2) -> Vec2 {
        self.across_its_street(at, false)
    }

    /// **Where the middle of the street runs that the road lane `at` stands in**: `at` moved across its street
    /// onto the line halfway between its two curbs, kept where it is along the street. `at` itself where
    /// `curb_beside()` finds no one street's road (`EventDef::stands_mid_street()`, the closing roadblock).
    pub fn street_middle_beside(&self, at: Vec2) -> Vec2 {
        self.across_its_street(at, true)
    }

    fn lane_from_its_curb(&self, street: &StreetSection) -> f64 {
        let lane = street
            .lane(street.road_start())
            .expect("the road's first tile always has a lane");
        self.rule
            .drawn()
            .length_of_seen(!street.runs_up(), lane.line() - lane.band().x())
    }

    /// `at` moved across the street whose road it is on, to the curb it is nearer or to the middle; anywhere else it
    /// stays.
    fn across_its_street(&self, at: Vec2, to_the_middle: bool) -> Vec2 {
        let offsets = self.offsets_at(self.grid.tile_at(at));
        if (offsets.x >= 0) == (offsets.y >= 0) {
            return at;
        }
        let vertical = offsets.x >= 0;
        let street = self.streets(vertical);
        if !street.is_road(i64::from(if vertical { offsets.x } else { offsets.y })) {
            return at;
        }
        let into = street.into_px(if vertical { at.x() } else { at.y() });
        let line = if to_the_middle {
            street.width_px() * 0.5
        } else if into < street.width_px() * 0.5 {
            street.px_of(street.road_start())
        } else {
            street.px_of(street.road_end())
        };
        at + if vertical { Vec2::RIGHT } else { Vec2::DOWN } * (line - into)
    }
}

/// A cell from the lattice's own sums, which are counted wider than a cell keeps them.
fn cell(x: i64, y: i64) -> Cell {
    Cell::new(x as i32, y as i32)
}

#[cfg(test)]
mod tests;
