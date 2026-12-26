//! The ground of a day: its squares of tiles, each laid the first time the view reaches it and kept.
//!
//! The old game paints the ground into squares it keeps resident round the view and lets go of, since preparing one
//! costs time and a retained drawing costs the graphics card memory (`SceneryResidency`). Here a square is a list
//! of pieces, made once and copied from then on, and what the view does not reach is not put on the list
//! ([`paint::DrawList::shows`]); so there is nothing to schedule, no margin and nothing to let go of.
//!
//! Replaces `src/city/scenery_ground.gd`, with the splash of `src/city/sea_wall_splash.gd` and the cells of
//! `src/city/scenery_water.gd`.

use crate::paving::Paving;
use crate::region::Region;
use crate::source::{source_of, variant_of};
use base::scenery_regions::{self, CHUNK_TILES};
use base::{Cell, CellRect, Rect, TileGrid};
use facts::{CityNow, DayWalk};
use paint::{DrawList, Drawn, Harbor, Layer, Pictures, Shape};
use ports::Dressing;
use std::collections::BTreeMap;
use std::collections::btree_map::Entry;

/// What the ground reads to lay a square, lent for one picture.
#[derive(Clone, Copy)]
pub struct GroundAsk<'a> {
    /// The city the ground was made with, on its day.
    pub city: CityNow<'a>,
    pub dressing: &'a dyn Dressing,
    /// The day's walk, whose streets' curbs are tinted yellow; none before it is grown.
    pub route: Option<&'a DayWalk>,
    pub pictures: &'a dyn Pictures,
}

/// The ground of one day's city.
#[derive(Debug)]
pub struct Ground {
    paving: Paving,
    harbor: Harbor,
    laid: BTreeMap<Cell, Region>,
}

impl Ground {
    /// The ground of `city` as its day has painted it, nothing laid yet. A new day is a new ground.
    pub fn new(city: CityNow<'_>) -> Self {
        let map = city.map;
        // The sea wall is the first row past the map, and the water begins at its foot.
        let wall = CellRect::new(0, map.size_in_tiles().y, 1, 1);
        Self {
            paving: Paving::new(city),
            harbor: Harbor {
                foot: map.grid().rect_of(wall).end().y(),
            },
            laid: BTreeMap::new(),
        }
    }

    /// Where the harbor's water begins, for the painter, which works its pictures out.
    pub fn harbor(&self) -> Harbor {
        self.harbor
    }

    /// Forgets what was laid, for when the ground itself changes: the day's walk is grown and its curbs tinted.
    pub fn repaint(&mut self) {
        self.laid.clear();
    }

    /// Writes what of the ground the list's view shows, square by square: the pieces in laying order, then the water
    /// and the splash over the wall. The root calls it before whatever lies on the ground.
    pub fn draw(&mut self, asked: &GroundAsk<'_>, list: &mut DrawList) {
        let grid = asked.city.map.grid();
        for key in keys_in(list.now().view, grid) {
            let region = match self.laid.entry(key) {
                Entry::Occupied(entry) => entry.into_mut(),
                Entry::Vacant(entry) => entry.insert(lay(&mut self.paving, asked, key)),
            };
            for piece in &region.pieces {
                if list.shows(piece.on) {
                    let what = Shape::Part {
                        picture: piece.picture,
                        part: piece.part,
                        on: piece.on,
                    };
                    list.add(Drawn::new(Layer::Ground, piece.on.end().y(), what));
                }
            }
            for cell in &region.water {
                if list.shows(*cell) {
                    self.harbor.lay_water(*cell, list);
                }
            }
            for cell in &region.wall {
                if list.shows(*cell) {
                    self.harbor.lay_on_the_wall(*cell, list);
                }
            }
        }
    }
}

/// The squares of tiles that `view` reaches, row by row. A view that ends exactly on a tile's line does not reach
/// into the tile beyond it.
fn keys_in(view: Rect, grid: &TileGrid) -> Vec<Cell> {
    if !view.has_area() {
        return Vec::new();
    }
    let low = scenery_regions::key_for(grid.tile_at(view.position));
    let mut last = grid.tile_at(view.end());
    let begins = grid.start_of(last);
    if begins.x >= view.end().x {
        last.x -= 1;
    }
    if begins.y >= view.end().y {
        last.y -= 1;
    }
    let high = scenery_regions::key_for(last);
    (low.y..=high.y)
        .flat_map(|y| (low.x..=high.x).map(move |x| Cell::new(x, y)))
        .collect()
}

/// Lays the square `key`, tile by tile in rows.
fn lay(paving: &mut Paving, asked: &GroundAsk<'_>, key: Cell) -> Region {
    let grid = asked.city.map.grid();
    let seed = asked.city.map.city_seed();
    let first = key * CHUNK_TILES;
    let mut region = Region::default();
    for y in first.y..first.y + CHUNK_TILES {
        for x in first.x..first.x + CHUNK_TILES {
            let tile = Cell::new(x, y);
            let rect = grid.rect_of(CellRect::new(x, y, 1, 1));
            let source = source_of(asked, tile);
            if source == rows::ground_tiles::WATER {
                region.water.push(rect);
                continue;
            }
            if source == rows::ground_tiles::BULKHEAD
                && source_of(asked, tile + Cell::DOWN) == rows::ground_tiles::WATER
            {
                region.wall.push(rect);
            }
            if source >= 0 {
                let floor_from = paving.floor_from(asked.city, tile, source);
                let which = variant_of(source, seed, tile);
                region.lay(rect, source, which, floor_from, asked.pictures);
                paving.lay_on(&mut region, asked, tile, rect, source);
            }
        }
    }
    region
}

#[cfg(test)]
mod tests;
