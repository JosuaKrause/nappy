//! Replaces `src/city/street_side.gd`.

use crate::{Cell, CellRect, Rect, SideId, StreetId, StreetLattice, TileGrid, Vec2};

/// **One sidewalk of one street between two crossings, in px**: what a street fixture is placed on. Its tiles
/// are counted from either end, the tile at the crossing being the first, and a place across it from the edge
/// of its road, so a placer writes the rule as it is said (the third tile from this end, 6 px behind the road)
/// whatever the street's direction, the length of its blocks and the size of its tiles.
///
/// A value over the city's lattice (`StreetLattice`), with no map: what is painted on the side, and what opens
/// onto it, is the map's.
#[derive(Clone, Debug)]
pub struct StreetSide {
    key: StreetId,
    lane: i64,
    runs_up: bool,
    toward_the_road: Cell,
    tiles: CellRect,
    ground: Rect,
    curb_lane: Rect,
    grid: TileGrid,
}

impl StreetSide {
    /// The side of the street `key` (`StreetNetwork::Segment::key()`) on `lattice` whose lane against the curb
    /// is the one `curb_offset` tiles into the street (`StreetSection::curb_lanes()`).
    pub fn new(lattice: &StreetLattice, key: StreetId, curb_offset: i64) -> Self {
        todo!()
    }

    /// Which side it is, as one value: its street's key and its curb lane's offset. What a set of sides is
    /// keyed on.
    pub fn identity(&self) -> SideId {
        todo!()
    }

    /// The key of its street.
    pub fn street(&self) -> StreetId {
        todo!()
    }

    /// The offset of its lane against the curb, as its street counts its tiles.
    pub fn lane(&self) -> i64 {
        todo!()
    }

    /// Whether its street runs up the screen.
    pub fn runs_up(&self) -> bool {
        todo!()
    }

    /// The step across the street from it to its road.
    pub fn toward_the_road(&self) -> Cell {
        todo!()
    }

    /// Its tiles.
    pub fn tiles(&self) -> CellRect {
        todo!()
    }

    /// Its ground, in px.
    pub fn ground(&self) -> Rect {
        todo!()
    }

    /// The ground of its lane against the curb, in px.
    pub fn curb_lane(&self) -> Rect {
        todo!()
    }

    /// The tile of it `place` lies in.
    pub fn tile_at(&self, place: Vec2) -> Cell {
        todo!()
    }

    /// The block it runs along, which lies past the edge of the lattice for the outer side of the city's edge.
    pub fn block(&self) -> Cell {
        todo!()
    }

    /// The ground of `count` of its tiles along, as wide as it is, from the tile `first` (1 at the crossing) of
    /// the end at the higher coordinate where `from_the_far_end` and of the other where not.
    pub fn stretch(&self, from_the_far_end: bool, first: i64, count: i64) -> Rect {
        todo!()
    }

    /// A foot of `size` px whose low edge along the side lies at `along` and whose near face lies `behind` px
    /// behind the edge of the road.
    pub fn foot_at(&self, along: f64, size: Vec2, behind: f64) -> Rect {
        todo!()
    }

    /// **The cross-sections `foot` takes**: the ground of the side as wide as it is, as far along as the foot
    /// goes, and `more_tiles` tiles further to either side.
    ///
    /// Where a caller has none of its own: `more_tiles` is `0`.
    pub fn cross_section(&self, foot: Rect, more_tiles: i64) -> Rect {
        todo!()
    }

    /// The ground of the side before `opening`, tiles of the block an alley or an archway takes, and
    /// `more_tiles` tiles further to either side; an empty rect where the opening does not touch the side.
    pub fn ground_before(&self, opening: CellRect, more_tiles: i64) -> Rect {
        todo!()
    }
}
