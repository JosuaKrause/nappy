//! Replaces `src/city/street_section.gd`.

use crate::{StreetLane, StreetSizes, TileAxis, floats, tuning, whole};

/// What the share of a tile inside its band is a multiple of, in px, so that its half and its quarter are whole
/// px too. The two outer tiles take what that leaves over as well, so theirs need not be: 110 px in two tiles
/// are 55 and 55.
pub const GRAIN: i64 = 4;

/// **The widest a street's tile may be, and one px more**: from here on she and a body beside her fit in one
/// tile (`2 * tuning::PLAYER_BODY_RADIUS` each), and "this tile is shut" stops saying that there is no way
/// past. The least is `tuning::TILE_SIZE`, the step a search takes: under it the step passes a tile over.
pub const TOO_WIDE_PX: f64 = 4.0 * tuning::PLAYER_BODY_RADIUS;

/// **The streets of one direction, cut across**: how wide such a street is and where its two sidewalks and its
/// road lie, and where each of them starts along the map's axis its width lies on. Every street of a direction
/// is alike, so one section answers for all of them; the two directions' are handed out by the `StreetLattice`
/// that makes them, and a reader says which it means.
///
/// A street is sidewalk | road | sidewalk across, from its low edge (west or north) to its high one. An
/// **offset** is a tile counted from the low edge, `0` to `width() - 1`. An **index** counts the streets of the
/// direction from the map's low edge, so street `index` is the one before the block of that column or row. A
/// **coordinate** is a tile on the axis the street's width lies along: `x` for a street running up the screen,
/// `y` for one running across it.
///
/// **A lane is a record** (`StreetLane`: its line, its band, road or sidewalk) and is named by one tile across:
/// the lists of lanes are those tiles' offsets, and `lane()` is the record of the one a tile names. A road has
/// two lanes whatever its width, each half of it, named by the tile against its own curb, so on a road three
/// tiles wide the middle tile names none.
///
/// **A sidewalk and a road are each so many px wide, and their tiles share that out** (`_share()`): a tile of a
/// street need not be as wide as a block's (`CitySizes::tile()`). Where they lie is the section's own axis
/// (`TileAxis`: the tiles of one period, repeated along the map), which the lattice joins with the other
/// direction's into the map's grid (`StreetLattice::grid()`); every width, edge and place in px below is asked
/// of it. **Half a street's tile is not half of `tuning::TILE_SIZE`**, so a middle, a curb and a lane's line
/// are asked here too.
///
/// Numbers and arithmetic only: it names no map, and what stands on a street is the map's answer.
#[derive(Clone, Debug)]
pub struct StreetSection {
    runs_up: bool,
    block: i64,
    sidewalk: i64,
    road: i64,
    width: i64,
    period: i64,
    /// The tiles of one period along the axis the width lies on, a street's first and then a block's.
    axis: TileAxis,
    /// The widths that never change, in px, held so a reader that asks every tick is not made to sum tiles.
    width_px: f64,
    sidewalk_px: f64,
    road_px: f64,
    period_px: f64,
    /// How big every tile is where they are all one size, else zero: asked of the axis only where they differ.
    even_px: f64,
    sidewalk_lanes: Vec<i64>,
    road_lanes: Vec<i64>,
    curb_lanes: Vec<i64>,
    every_lane: Vec<i64>,
    /// The lane each tile across names, `None` for a tile that names none.
    lanes: Vec<Option<StreetLane>>,
}

impl StreetSection {
    /// Not made by a reader: `StreetLattice` makes its two. Whether these streets run up the screen and how
    /// wide they are, then the block between two of them in tiles along the same axis and how big each of those
    /// tiles is along it, in px. The lattice refuses a width whose tiles could not be walked on
    /// (`refusal_of()`).
    pub fn new(runs_up: bool, widths: &StreetSizes, block_tiles: i64, block_tile_px: i64) -> Self {
        let (sidewalk, road) = (widths.sidewalk_tiles(), widths.road_tiles());
        let width = 2 * sidewalk + road;
        let period = block_tiles + width;
        let mut sizes = shared_out(widths.sidewalk_px(), sidewalk);
        sizes.extend(shared_out(widths.road_px(), road));
        sizes.extend(shared_out(widths.sidewalk_px(), sidewalk));
        sizes.extend((0..block_tiles).map(|_| block_tile_px));
        let axis = TileAxis::new(&sizes);
        let mut section = Self {
            runs_up,
            block: block_tiles,
            sidewalk,
            road,
            width,
            period,
            width_px: axis.start_of(width),
            sidewalk_px: axis.start_of(sidewalk),
            road_px: axis.start_of(width - sidewalk) - axis.start_of(sidewalk),
            period_px: axis.start_of(period),
            even_px: axis.uniform_size(),
            axis,
            sidewalk_lanes: Vec::new(),
            road_lanes: Vec::new(),
            curb_lanes: Vec::new(),
            every_lane: (0..width).collect(),
            lanes: vec![None; width as usize],
        };
        for offset in (0..width).filter(|offset| *offset < sidewalk || *offset >= width - sidewalk)
        {
            section.take(section.sidewalk_lane(offset));
        }
        let (start, end) = (section.road_start(), section.road_end());
        let (low_curb, high_curb) = (section.px_of(start), section.px_of(end));
        let between = (low_curb + high_curb) * 0.5;
        section.take(StreetLane::new(start, low_curb, between, true, -1.0, false));
        section.take(StreetLane::new(
            end - 1,
            between,
            high_curb,
            true,
            1.0,
            false,
        ));
        section
    }

    /// **Why a band `wide` px across is refused in `tiles` tiles**, in words, or `""` where it is not: a tile
    /// of it would be under `tuning::TILE_SIZE` or as wide as `TOO_WIDE_PX`, or its two halves would not be
    /// alike.
    pub fn refusal_of(wide: i64, tiles: i64) -> String {
        let sizes = shared_out(wide, tiles);
        for size in &sizes {
            let made = format!("{wide} px in {tiles} tiles makes one of {size} px, and");
            if *size < tuning::TILE_SIZE {
                let step = tuning::TILE_SIZE;
                return format!("{made} a search that steps {step} px passes it over");
            }
            if *size as f64 >= TOO_WIDE_PX {
                let too_wide = TOO_WIDE_PX as i64;
                return format!("{made} from {too_wide} px she fits beside a body in one tile");
            }
        }
        if sizes.iter().sum::<i64>() != wide {
            return format!(
                "{wide} px cannot be shared out among {tiles} tiles alike on both sides of the middle"
            );
        }
        String::new()
    }

    /// The tiles of one period along the axis the width lies on, which the lattice lays out the map's grid
    /// with.
    pub fn axis(&self) -> &TileAxis {
        &self.axis
    }

    /// Whether these streets run up the screen, so that their width lies along `x`.
    pub fn runs_up(&self) -> bool {
        self.runs_up
    }

    /// How wide a street is, in tiles.
    pub fn width(&self) -> i64 {
        self.width
    }

    /// How wide a street is, in px.
    pub fn width_px(&self) -> f64 {
        self.width_px
    }

    /// How wide one of its two sidewalks is, in px.
    pub fn sidewalk_px(&self) -> f64 {
        self.sidewalk_px
    }

    /// How far apart the two outer lanes of one sidewalk run, in px: from the middle of the tile against the
    /// buildings to the middle of the tile at the curb.
    pub fn far_lane_px(&self) -> f64 {
        self.axis.middle_of(self.sidewalk - 1) - self.axis.middle_of(0)
    }

    /// How wide the sidewalk's tile against the buildings is, in px: what a front's door stands over, and half
    /// of it what lies between the line of the buildings and the middle of the lane along them.
    pub fn frontage_tile_px(&self) -> f64 {
        self.axis.size_of(0)
    }

    /// How wide its road is, in tiles.
    pub fn road(&self) -> i64 {
        self.road
    }

    /// How wide its road is, in px: what she has to clear when a horn goes.
    pub fn road_px(&self) -> f64 {
        self.road_px
    }

    /// The offset of the first tile of the road.
    pub fn road_start(&self) -> i64 {
        self.sidewalk
    }

    /// The offset past the last tile of the road: the first of the high sidewalk.
    pub fn road_end(&self) -> i64 {
        self.width - self.sidewalk
    }

    /// Whether `offset` is on the road rather than on a sidewalk; false for `-1`, off the street.
    pub fn is_road(&self, offset: i64) -> bool {
        offset >= self.road_start() && offset < self.road_end()
    }

    /// **Whether `other` is on the sidewalk `one` is on**, two coordinates across the streets: the same street,
    /// and the same of its two sidewalks. False where `one` is on no sidewalk (on a road, in a block).
    pub fn is_on_the_sidewalk_of(&self, one: i64, other: i64) -> bool {
        let (offset, there) = (self.offset_at(one), self.offset_at(other));
        if offset < 0 || self.is_road(offset) || there < 0 || self.is_road(there) {
            return false;
        }
        self.index_at(other) == self.index_at(one)
            && (there < self.road_start()) == (offset < self.road_start())
    }

    /// The lane the tile at `offset` names, `None` for a road's tile that names none.
    pub fn lane(&self, offset: i64) -> Option<StreetLane> {
        *self.lanes.get(usize::try_from(offset).ok()?)?
    }

    /// The inner sidewalk lane of each side, the one against its curb, the low sidewalk's first. Read only: the
    /// list is the section's own.
    pub fn curb_lanes(&self) -> &[i64] {
        &self.curb_lanes
    }

    /// The sidewalk tiles across a street, each a lane a walker keeps to, the low sidewalk's first. Read only:
    /// the list is the section's own.
    pub fn sidewalk_lanes(&self) -> &[i64] {
        &self.sidewalk_lanes
    }

    /// The two lanes a car keeps to, each half of the road and named by the road's tile against its own curb:
    /// the road's first and its last. Read only: the list is the section's own.
    pub fn road_lanes(&self) -> &[i64] {
        &self.road_lanes
    }

    /// Every tile across a street, each a lane where the whole street is paved for walkers (a precinct). Read
    /// only: the list is the section's own.
    pub fn every_lane(&self) -> &[i64] {
        &self.every_lane
    }

    /// How many tiles the block between two of these streets is along the axis their width lies on: its width
    /// between two streets running up, its depth between two running across.
    pub fn block(&self) -> i64 {
        self.block
    }

    /// Tiles between the start of one street and the start of the next: a street and a block.
    pub fn period(&self) -> i64 {
        self.period
    }

    /// The same in px.
    pub fn period_px(&self) -> f64 {
        self.period_px
    }

    /// The coordinate street `index` starts at, its low edge.
    pub fn start_of(&self, index: i64) -> i64 {
        index * self.period
    }

    /// The coordinate of the middle tile of the block after street `index`.
    pub fn block_middle(&self, index: i64) -> i64 {
        self.end_of(index) + self.block / 2
    }

    /// Where street `index` starts, in px.
    pub fn start_px(&self, index: i64) -> f64 {
        index as f64 * self.period_px
    }

    /// The coordinate past street `index`, which is the first of the block after it.
    pub fn end_of(&self, index: i64) -> i64 {
        index * self.period + self.width
    }

    /// Where street `index` ends, in px.
    pub fn end_px(&self, index: i64) -> f64 {
        index as f64 * self.period_px + self.width_px
    }

    /// Where the middle of street `index` runs, in px.
    pub fn middle_px(&self, index: i64) -> f64 {
        (self.start_px(index) + self.end_px(index)) * 0.5
    }

    /// How far into its street `coordinate` lies, or `-1` where it lies in a block.
    pub fn offset_at(&self, coordinate: i64) -> i64 {
        let offset = whole::posmod(coordinate, self.period);
        if offset < self.width { offset } else { -1 }
    }

    /// The street `coordinate` lies in, or the one before its block. Floored rather than divided, so a
    /// coordinate just outside the map answers `-1` and not the first street.
    pub fn index_at(&self, coordinate: i64) -> i64 {
        floats::floori(coordinate as f64 / self.period as f64)
    }

    /// The street `coordinate` lies in, or `-1` where it lies in a block: `offset_at()` and `index_at()` in one
    /// ask.
    pub fn street_at(&self, coordinate: i64) -> i64 {
        if self.offset_at(coordinate) < 0 {
            -1
        } else {
            self.index_at(coordinate)
        }
    }

    /// `index_at()` for a place in px.
    pub fn index_at_px(&self, place: f64) -> i64 {
        floats::floori(place / self.period_px)
    }

    /// The coordinate (the tile on the axis the width lies along) a place lies in: `x` for a street running up
    /// the screen, `y` for one running across it.
    pub fn coordinate_at(&self, place: f64) -> i64 {
        if self.even_px > 0.0 {
            floats::floori(place / self.even_px)
        } else {
            self.axis.index_at(place)
        }
    }

    /// Where the tile at `coordinate` starts on that axis, in px: from the map's low edge, or from a street's
    /// where `coordinate` is an offset (`0` to `width()`), since every street starts at a whole period.
    pub fn px_of(&self, coordinate: i64) -> f64 {
        self.axis.start_of(coordinate)
    }

    /// How far into its street a place lies, in px, from the street's low edge to `place` on the axis the width
    /// lies along; for a place in a street, and a distance past the block's edge for one in a block.
    pub fn into_px(&self, place: f64) -> f64 {
        place - self.start_px(self.index_at_px(place))
    }

    /// Where the middle of the sidewalk that `offset` is on runs, in px from the street's low edge.
    pub fn sidewalk_middle_px(&self, offset: i64) -> f64 {
        if offset < self.sidewalk {
            self.px_of(self.sidewalk) * 0.5
        } else {
            (self.px_of(self.road_end()) + self.px_of(self.width)) * 0.5
        }
    }

    fn sidewalk_lane(&self, offset: i64) -> StreetLane {
        let is_low = offset < self.road_start();
        let at_the_curb = if is_low {
            self.road_start() - 1
        } else {
            self.road_end()
        };
        StreetLane::new(
            offset,
            self.px_of(offset),
            self.px_of(offset + 1),
            false,
            if is_low { 1.0 } else { -1.0 },
            offset == at_the_curb,
        )
    }

    fn take(&mut self, lane: StreetLane) {
        let tile = lane.tile();
        if lane.is_road() {
            self.road_lanes.push(tile);
        } else {
            self.sidewalk_lanes.push(tile);
        }
        if lane.is_inner() {
            self.curb_lanes.push(tile);
        }
        self.lanes[tile as usize] = Some(lane);
    }
}

/// The sizes of `tiles` tiles over `wide` px: all alike and a multiple of [`GRAIN`], and what is over to the first and the
/// last, half each.
fn shared_out(wide: i64, tiles: i64) -> Vec<i64> {
    if tiles == 1 {
        return vec![wide];
    }
    let each = wide / tiles / GRAIN * GRAIN;
    let over = (wide - each * tiles) / 2;
    (0..tiles)
        .map(|tile| {
            if tile == 0 || tile == tiles - 1 {
                each + over
            } else {
                each
            }
        })
        .collect()
}

#[cfg(test)]
mod tests;
