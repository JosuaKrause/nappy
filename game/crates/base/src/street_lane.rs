//! Replaces `src/city/street_lane.gd`.

use crate::Vec2;

/// **One lane of a street, a strip of it somebody travels down**: the line it is travelled along, the band it
/// takes of the street's width and whether it is road or sidewalk. A `StreetSection` makes its streets' lanes
/// and hands them out, so a lane is as wide as its street makes it: a road's two lanes share the road between
/// them whatever its width, and a sidewalk's are a tile each.
///
/// Every place here is in px **from the street's low edge** (west or north), so one lane stands for that lane
/// of every street of its direction; `StreetSection::start_px()` is what makes it a place on the map.
///
/// **A lane has a tile it is named by** (`tile()`), the offset a lane key and the day's records look it up by:
/// the sidewalk tile it is, or the road tile against its curb.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct StreetLane {
    tile: i64,
    low: f64,
    high: f64,
    road: bool,
    curb_side: f64,
    inner: bool,
}

impl StreetLane {
    /// Not made by a reader: `StreetSection` makes its own. The tile it is named by, its band from `low` to
    /// `high`, whether it is road, which way across the street its curb lies (`-1.0` toward the low edge, `1.0`
    /// toward the high one) and, for a sidewalk lane, whether it is the one against the curb.
    ///
    /// Where a caller has none of its own: `inner` is `false`.
    pub fn new(tile_offset: i64, low: f64, high: f64, road: bool, curb: f64, inner: bool) -> Self {
        Self {
            tile: tile_offset,
            low,
            high,
            road,
            curb_side: curb,
            inner,
        }
    }

    /// The offset of the tile it is named by.
    pub fn tile(&self) -> i64 {
        self.tile
    }

    /// Where its line runs: the middle of its band, which is where a car drives.
    pub fn line(&self) -> f64 {
        (self.low + self.high) * 0.5
    }

    /// The low and the high edge of its band.
    pub fn band(&self) -> Vec2 {
        Vec2::new(self.low, self.high)
    }

    /// Whether `across` is in its band, the low edge in it and the high one the next lane's.
    pub fn holds(&self, across: f64) -> bool {
        across >= self.low && across < self.high
    }

    /// Whether it is a lane of the road rather than of a sidewalk.
    pub fn is_road(&self) -> bool {
        self.road
    }

    /// Whether it is the sidewalk lane against the curb, rather than one along the building fronts.
    pub fn is_inner(&self) -> bool {
        self.inner
    }

    /// Which way across the street its curb lies from its line: `-1.0` toward the street's low edge, `1.0`
    /// toward its high one.
    pub fn curb_side(&self) -> f64 {
        self.curb_side
    }
}
