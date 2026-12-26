//! One roof as the light meets it. Replaces `Roof` of `src/city/roof_shadows.gd`.

use base::{Cell, CellRect, Rect, TileGrid, Vec2, tuning};
use paint::{Roof, RoofOutlines, Shade};

/// The side of a cell of a house's front, in px.
pub(crate) const TILE: f64 = tuning::TILE_SIZE as f64;

/// The lot a house stands on, how tall its wall is, which tiles its roof is drawn over, and what its things throw on flat
/// ground.
pub(crate) struct LitRoof {
    pub(crate) lot: CellRect,
    pub(crate) wall_rows: i32,
    piece_of: Option<u32>,
    /// The lot's columns of tiles under the roof, `[first, end)`, counted from the lot's west edge.
    hall: (i32, i32),
    /// By column of the lot's tiles: how many rows the roof goes on to the north, and how far it reaches past its edge.
    above: Vec<i32>,
    reach: Vec<f64>,
    /// The shadow of each thing on it, on flat ground at its foot's height.
    pub(crate) thrown: Vec<Shade>,
}

impl LitRoof {
    /// A house counts its columns in cells of 32 px, and a lot laid over a street has fewer tiles than that, wider ones. So
    /// each column of tiles takes what is told of the cell over its middle.
    pub(crate) fn of(roof: &Roof, outlines: &dyn RoofOutlines, grid: &TileGrid) -> Self {
        let lot = roof.lot;
        let cell_over = |col: i32| {
            let middle = grid.middle_of(lot.position + Cell::new(col, 0)).x();
            ((middle - grid.start_of(lot.position).x()) / TILE).floor() as i64
        };
        let (from, to) = (i64::from(roof.hall.0), i64::from(roof.hall.1));
        let mut hall = (lot.size.x, lot.size.x);
        for col in (0..lot.size.x).rev() {
            let cell = cell_over(col);
            if cell >= to {
                hall.1 = col;
            }
            if cell >= from {
                hall.0 = col;
            }
        }
        let at = |cell: i64| usize::try_from(cell).ok();
        let above = (0..lot.size.x)
            .map(|col| at(cell_over(col)).and_then(|cell| roof.goes_on.get(cell).copied()))
            .map(Option::unwrap_or_default)
            .collect();
        let reach = (0..lot.size.x)
            .map(|col| {
                let cell = cell_over(col);
                let is_under_the_roof = cell >= from && cell < to;
                at(cell)
                    .filter(|_| is_under_the_roof)
                    .and_then(|cell| roof.reaches_out.get(cell).copied())
                    .unwrap_or(0.0)
            })
            .collect();
        let thrown = roof
            .things
            .iter()
            .map(|thing| {
                outlines
                    .shadow_of(thing.picture, thing.scale, thing.links)
                    .moved(thing.foot)
            })
            .collect();
        Self {
            lot,
            wall_rows: roof.wall_rows,
            piece_of: roof.piece_of,
            hall,
            above,
            reach,
            thrown,
        }
    }

    /// Whether the two are one roof, as the pieces round a courtyard are: no step stands between them.
    pub(crate) fn is_one_with(&self, other: &Self) -> bool {
        self.piece_of.is_some() && self.piece_of == other.piece_of
    }

    /// The tiles the roof is drawn over, columns of one depth taken together.
    pub(crate) fn tiles(&self) -> Vec<CellRect> {
        let mut runs: Vec<CellRect> = Vec::new();
        for col in self.hall.0..self.hall.1 {
            let above = self.above[col as usize];
            let run = CellRect::at(
                self.lot.position + Cell::new(col, -above),
                Cell::new(1, self.lot.size.y - self.wall_rows + above),
            );
            match runs.last_mut() {
                Some(last) if last.position.y == run.position.y => last.size.x += 1,
                _ => runs.push(run),
            }
        }
        runs
    }

    /// How many px the roof is drawn past this tile's north edge: none but on the lot's first row, where a sidewalk lies
    /// behind.
    pub(crate) fn reach_past(&self, tile: Cell) -> f64 {
        if !self.lot.has_cell(tile) || tile.y != self.lot.position.y {
            return 0.0;
        }
        self.reach[(tile.x - self.lot.position.x) as usize]
    }

    /// The ground the roof is drawn over, in px: its tiles, and what it reaches over past them.
    pub(crate) fn surface(&self, grid: &TileGrid) -> Vec<Rect> {
        let mut all: Vec<Rect> = self
            .tiles()
            .into_iter()
            .map(|run| grid.rect_of(run))
            .collect();
        for x in self.lot.position.x..self.lot.end().x {
            let tile = Cell::new(x, self.lot.position.y);
            let reach = self.reach_past(tile);
            if reach > 0.0 {
                let top = grid.start_of(tile);
                all.push(Rect::new(
                    top.x(),
                    top.y() - reach,
                    grid.size_of(tile).x(),
                    reach,
                ));
            }
        }
        all
    }

    /// The tiles that stand higher than a roof `rows` high, when this house does: its mass from its roof's far edge down to
    /// where its wall comes through that roof.
    pub(crate) fn tiles_above(&self, rows: i32) -> Vec<CellRect> {
        self.tiles()
            .into_iter()
            .map(|run| CellRect::at(run.position, run.size + Cell::new(0, self.wall_rows - rows)))
            .collect()
    }

    /// The foot of this house's front, the `rows` of wall south of [`LitRoof::tiles_above`].
    pub(crate) fn foot_of_the_front(&self, rows: i32) -> CellRect {
        let (first, end) = self.hall;
        let from = Cell::new(self.lot.position.x + first, self.lot.end().y - rows);
        CellRect::at(from, Cell::new(end - first, rows))
    }

    /// Whether this roof starts at the foot of `other`'s front, in some column, with the front in view above it: a roof not
    /// drawn up over the front it stands against.
    pub(crate) fn stands_at_the_foot_of(&self, other: &Self) -> bool {
        let foot = other.foot_of_the_front(1);
        self.tiles().iter().any(|run| {
            run.position.y == foot.end().y
                && run.position.x < foot.end().x
                && foot.position.x < run.end().x
        })
    }

    /// The front's own tiles.
    pub(crate) fn front(&self) -> CellRect {
        let from = Cell::new(self.lot.position.x, self.lot.end().y - self.wall_rows);
        CellRect::at(from, Cell::new(self.lot.size.x, self.wall_rows))
    }

    /// How high its wall is drawn, in px.
    pub(crate) fn height(&self) -> f64 {
        f64::from(self.wall_rows) * TILE
    }
}

/// These areas as outlines, each `by` farther on.
pub(crate) fn outlines_of(areas: &[Rect], by: Vec2) -> Vec<Vec<Vec2>> {
    areas
        .iter()
        .map(|area| paint::shade::corners(Rect::at(area.position + by, area.size)))
        .collect()
}

#[cfg(test)]
mod tests;
