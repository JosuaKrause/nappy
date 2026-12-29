//! Replaces `src/tile_axis.gd`.

use crate::{floats, whole};

/// **One axis of the tile grid**: where each column (or row) of tiles starts, in px, and which one a place lies
/// in. The sizes given are one period's, and the pattern repeats along the whole axis in both directions, so a
/// place past the map's edge is in a tile too (`TileGrid` joins the two axes).
///
/// Numbers only: it names no map and no street. A street's tiles are not all as wide as a block's, which is why
/// a tile's start is a sum of sizes and never a multiple of one. **Tiles that are all one size are one tile of
/// a period** (`uniform_size()`), so the even city's answers are a multiple and a division: every question here
/// is asked of every body of the crowd every tick.
#[derive(Clone, Debug)]
pub struct TileAxis {
    tiles: i64,
    px: i64,
    px_float: f64,
    tiles_float: f64,
    /// Starts as `PackedInt32Array([0])`.
    starts: Vec<i32>,
    /// The tile of the period each whole px of it lies in. Starts as `PackedInt32Array()`.
    of_px: Vec<i32>,
}

impl TileAxis {
    /// `sizes` in px: the tiles of one period, first to last. Every size is at least 1.
    pub fn new(sizes: &[i64]) -> Self {
        let even = sizes.iter().all(|size| *size == sizes[0]);
        let sizes = if even { &sizes[..1] } else { sizes };
        let mut starts = vec![0];
        let mut of_px = Vec::new();
        for (tile, size) in sizes.iter().enumerate() {
            of_px.extend((0..*size).map(|_| tile as i32));
            starts.push(of_px.len() as i32);
        }
        let (tiles, px) = (sizes.len() as i64, of_px.len() as i64);
        Self {
            tiles,
            px,
            px_float: px as f64,
            tiles_float: tiles as f64,
            starts,
            of_px,
        }
    }

    /// How big every tile is, in px, where they are all one size, and `0.0` where they are not.
    pub fn uniform_size(&self) -> f64 {
        if self.tiles == 1 { self.px_float } else { 0.0 }
    }

    /// How big the smallest tile is, in px.
    pub fn least_size(&self) -> f64 {
        (0..self.tiles).fold(self.px_float, |least, tile| {
            floats::minf(self.size_of(tile), least)
        })
    }

    /// The tile `place` lies in: the one that starts at or before it and ends after it.
    pub fn index_at(&self, place: f64) -> i64 {
        let period = floats::floori(place / self.px_float);
        if self.tiles == 1 {
            return period;
        }
        let into = floats::to_whole(place - period as f64 * self.px_float);
        // The sum wraps, as the old game's does for a place no city reaches.
        period
            .wrapping_mul(self.tiles)
            .wrapping_add(i64::from(self.of_px[into.clamp(0, self.px - 1) as usize]))
    }

    /// Where the first `count` tiles start and the next one after them does, in px: `count + 1` lines, held by
    /// a reader that walks across many of them.
    pub fn starts_to(&self, count: i64) -> Vec<f64> {
        (0..=count).map(|index| self.start_of(index)).collect()
    }

    /// Where tile `index` starts, in px.
    pub fn start_of(&self, index: i64) -> f64 {
        if self.tiles == 1 {
            return (index * self.px) as f64;
        }
        let period = floats::floori(index as f64 / self.tiles_float);
        (period * self.px + self.start_within(whole::posmod(index, self.tiles))) as f64
    }

    /// The middle of tile `index`, in px.
    pub fn middle_of(&self, index: i64) -> f64 {
        if self.tiles == 1 {
            return (index as f64 + 0.5) * self.px_float;
        }
        let period = floats::floori(index as f64 / self.tiles_float);
        let within = index - period * self.tiles;
        (period * self.px + self.start_within(within)) as f64 + self.size_within(within) * 0.5
    }

    /// How big tile `index` is, in px.
    pub fn size_of(&self, index: i64) -> f64 {
        if self.tiles == 1 {
            return self.px_float;
        }
        self.size_within(whole::posmod(index, self.tiles))
    }

    /// Where the period's tile `within` starts, and its end for the one past the last.
    fn start_within(&self, within: i64) -> i64 {
        i64::from(self.starts[within as usize])
    }

    fn size_within(&self, within: i64) -> f64 {
        (self.start_within(within + 1) - self.start_within(within)) as f64
    }
}

#[cfg(test)]
mod tests;
