//! Replaces `src/tile_grid.gd`.

use crate::{Cell, CellRect, Rect, TileAxis, Vec2};
use crate::{floats, tuning};

/// **Where every tile of a map lies, in px**: the one object that owns the size of a tile. A reader that has a
/// place and wants its tile, or has a tile and wants its place, asks the grid its map hands out
/// (`WorldMap::grid()`), and no other reader divides by a tile's size or multiplies a tile's number by it
/// (`tools/check_tile_arithmetic.py`).
///
/// A tile need not be square, and its columns need not all be as wide as its rows are high: the grid is two
/// axes (`TileAxis`), the columns along x and the rows along y, each a pattern of sizes that repeats. The
/// street lattice makes the city's (`StreetLattice::grid()`); a map with no streets has the even one
/// (`even()`).
///
/// Numbers and arithmetic only: it names no map and nothing that stands on the ground.
#[derive(Clone, Debug)]
pub struct TileGrid {
    columns: TileAxis,
    rows: TileAxis,
    /// The size of every tile where the columns are all one size and so are the rows
    /// (`TileAxis::uniform_size()`), and zero where they are not: the even grid's answers are worked out here,
    /// without a call to an axis. Starts as `Vec2::ZERO`.
    side: Vec2,
    /// The smaller side of the smallest tile, in px.
    least: f64,
}

impl TileGrid {
    /// **The even grid of `tuning::TILE_SIZE` px tiles**, one shared object, for a map with no streets and for
    /// a reader that knows no map. The streets' grid (`StreetLattice::grid()`) is what a map with streets hands
    /// out, and a reader with a map asks that (`WorldMap::grid()`).
    pub fn even() -> Self {
        let axis = TileAxis::new(&[tuning::TILE_SIZE]);
        Self::new(&axis, &axis)
    }

    /// A grid of `columns` along x and `rows` along y.
    pub fn new(columns: &TileAxis, rows: &TileAxis) -> Self {
        let sides = (columns.uniform_size(), rows.uniform_size());
        Self {
            columns: columns.clone(),
            rows: rows.clone(),
            side: if sides.0 > 0.0 && sides.1 > 0.0 {
                Vec2::new(sides.0, sides.1)
            } else {
                Vec2::ZERO
            },
            least: floats::minf(columns.least_size(), rows.least_size()),
        }
    }

    /// The columns of tiles, along x.
    pub fn columns(&self) -> &TileAxis {
        &self.columns
    }

    /// The rows of tiles, along y.
    pub fn rows(&self) -> &TileAxis {
        &self.rows
    }

    /// The axis along y where `along_y`, along x where not.
    pub fn axis(&self, along_y: bool) -> &TileAxis {
        if along_y { &self.rows } else { &self.columns }
    }

    /// The size of every tile where the columns are all one size and so are the rows, and zero where they are
    /// not.
    pub fn even_side(&self) -> Vec2 {
        self.side
    }

    /// The least a tile measures either way, in px: what a gap one tile wide is at its narrowest.
    pub fn least_tile(&self) -> f64 {
        self.least
    }

    /// **The most tiles `length` px reach out over from the middle of one**, either way: how many tiles round a
    /// place a search looks at so that none within `length` of it is left out, however small the tiles there
    /// are.
    pub fn most_tiles_in(&self, length: f64) -> i64 {
        floats::ceili(length / self.least)
    }

    /// The tile a place is in.
    ///
    /// **It is asked about a finite place.** "Nowhere" is `Vec2::INF` in many parts, and the numbers make tile (0, 0)
    /// of it without a word, as the old game's do: a question about no place is a fault of whoever asks, and stops a
    /// test here.
    pub fn tile_at(&self, place: Vec2) -> Cell {
        debug_assert!(place.is_finite(), "a tile is asked of no place: {place:?}");
        if self.side.x > 0.0 {
            return Cell::new(
                floats::floori(place.x() / self.side.x()) as i32,
                floats::floori(place.y() / self.side.y()) as i32,
            );
        }
        Cell::new(
            self.columns.index_at(place.x()) as i32,
            self.rows.index_at(place.y()) as i32,
        )
    }

    /// Where a tile starts: its low corner, north-west.
    pub fn start_of(&self, tile: Cell) -> Vec2 {
        self.of_both(tile, TileAxis::start_of)
    }

    /// How big a tile is, in px.
    pub fn size_of(&self, tile: Cell) -> Vec2 {
        self.of_both(tile, TileAxis::size_of)
    }

    /// The middle of a tile.
    pub fn middle_of(&self, tile: Cell) -> Vec2 {
        self.of_both(tile, TileAxis::middle_of)
    }

    /// **How far `count` tiles on is, in px**, along y where `along_y` and along x where not, from the start of
    /// the tile `place` lies in to the start of the one `count` tiles beyond it (before it where `count` is
    /// negative): a length counted in tiles of this grid, which a street's tiles may make more or less than
    /// `count` times 32.
    pub fn span_from(&self, place: Vec2, along_y: bool, count: i64) -> f64 {
        let along = self.axis(along_y);
        let index = along.index_at(if along_y { place.y() } else { place.x() });
        along.start_of(index + count) - along.start_of(index)
    }

    /// **How far across the first tile beyond `tiles` is, in px**, on the side `outward` faces (one of the four
    /// unit steps, `Cell::UP`, `RIGHT`, `DOWN` or `LEFT`): the tile just outside the rect, which a step out
    /// from its edge crosses. It is the size of the tile outside on every side, the north and west one before
    /// the rect's first row and column and the south and east one after its last, and not the size of the tile
    /// a point stands in.
    pub fn size_beyond(&self, tiles: CellRect, outward: Cell) -> f64 {
        let along_y = outward.y != 0;
        let towards_the_end = outward.x + outward.y > 0;
        let (first, end) = if along_y {
            (tiles.position.y, tiles.end().y)
        } else {
            (tiles.position.x, tiles.end().x)
        };
        let beyond = if towards_the_end { end } else { first - 1 };
        self.axis(along_y).size_of(i64::from(beyond))
    }

    /// The ground a rect of tiles covers.
    pub fn rect_of(&self, tiles: CellRect) -> Rect {
        let low = self.start_of(tiles.position);
        Rect::at(low, self.start_of(tiles.end()) - low)
    }

    fn of_both(&self, tile: Cell, of: impl Fn(&TileAxis, i64) -> f64) -> Vec2 {
        Vec2::new(
            of(&self.columns, i64::from(tile.x)),
            of(&self.rows, i64::from(tile.y)),
        )
    }
}

#[cfg(test)]
mod tests;
