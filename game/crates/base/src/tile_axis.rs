//! Replaces `src/tile_axis.gd`.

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
        todo!()
    }

    /// How big every tile is, in px, where they are all one size, and `0.0` where they are not.
    pub fn uniform_size(&self) -> f64 {
        todo!()
    }

    /// How big the smallest tile is, in px.
    pub fn least_size(&self) -> f64 {
        todo!()
    }

    /// The tile `place` lies in: the one that starts at or before it and ends after it.
    pub fn index_at(&self, place: f64) -> i64 {
        todo!()
    }

    /// Where the first `count` tiles start and the next one after them does, in px: `count + 1` lines, held by
    /// a reader that walks across many of them.
    pub fn starts_to(&self, count: i64) -> Vec<f64> {
        todo!()
    }

    /// Where tile `index` starts, in px.
    pub fn start_of(&self, index: i64) -> f64 {
        todo!()
    }

    /// The middle of tile `index`, in px.
    pub fn middle_of(&self, index: i64) -> f64 {
        todo!()
    }

    /// How big tile `index` is, in px.
    pub fn size_of(&self, index: i64) -> f64 {
        todo!()
    }
}
