//! The shade of a city's houses, kept. Replaces `src/city/roof_shadows.gd` and `src/city/building_shadows.gd` as they are
//! asked from outside.

use crate::falls::{self, Fall};
use crate::ground;
use crate::roofs::LitRoof;
use base::{Cell, CellRect, DrawKind, OrderedMap, Rect, TileGrid, Vec2, floats};
use paint::{DrawList, Roof, RoofOutlines, Shade, Shades, shade};
use std::cell::OnceCell;

/// The ground is worked out in squares of so many tiles.
const PATCH: i32 = 16;

/// The shade of one square of ground: each outline with the box round it.
type Patch = Vec<(Rect, Vec<Vec2>)>;

/// The shade of all houses of a city. Each roof's and each square of ground's is worked out at the first question and kept.
///
/// **On the ground no spot is darker than one house makes it**: what falls from a roof is laid only where no tile is dark
/// already, and ground under a house is told too, which the house is drawn over. The ground knows nothing of the roofs' reach
/// over the sidewalk, which is a picture alone.
pub struct HousesShade {
    grid: TileGrid,
    lots: Vec<CellRect>,
    roofs: Vec<LitRoof>,
    by_lot: OrderedMap<CellRect, usize>,
    falls: Vec<OnceCell<Fall>>,
    on_roofs: Vec<OnceCell<Shade>>,
    /// The squares that can have any shade, and each one's.
    patches: CellRect,
    on_ground: Vec<OnceCell<Patch>>,
    /// The tiles of those squares no shade may fall on: the void round an authored street has no ground to darken.
    void: Vec<Cell>,
    none: Shade,
}

impl HousesShade {
    /// The shade of a city whose houses stand on `lots`, each casting its one tile on the ground, under these `roofs`. A yard
    /// has a lot and no roof. `falls_on` says of a tile whether it has ground.
    pub fn of(
        lots: &[CellRect],
        roofs: &[Roof],
        outlines: &dyn RoofOutlines,
        grid: &TileGrid,
        falls_on: impl Fn(Cell) -> bool,
    ) -> Self {
        let roofs: Vec<LitRoof> = roofs
            .iter()
            .map(|roof| LitRoof::of(roof, outlines, grid))
            .collect();
        let mut by_lot = OrderedMap::new();
        for (line, roof) in roofs.iter().enumerate() {
            by_lot.insert(roof.lot, line);
        }
        let all = lots.iter().chain(roofs.iter().map(|roof| &roof.lot));
        let built = all.copied().reduce(CellRect::merge).unwrap_or_default();
        let patches = if built.has_area() {
            let round = built.grow(falls::REACH);
            let first = patch_of(round.position);
            let last = patch_of(round.end() - Cell::new(1, 1));
            CellRect::at(first, last - first + Cell::new(1, 1))
        } else {
            CellRect::default()
        };
        let tiles = CellRect::at(patches.position * PATCH, patches.size * PATCH);
        Self {
            grid: grid.clone(),
            lots: lots.to_vec(),
            by_lot,
            falls: roofs.iter().map(|_| OnceCell::new()).collect(),
            on_roofs: roofs.iter().map(|_| OnceCell::new()).collect(),
            on_ground: patches.cells().map(|_| OnceCell::new()).collect(),
            void: tiles.cells().filter(|tile| !falls_on(*tile)).collect(),
            patches,
            roofs,
            none: Shade::default(),
        }
    }

    /// Works out at most `most` pieces of what lies in `area` and is not known yet: a roof, or a square of ground. How many
    /// it did, so 0 once all of it is ready. The root calls it while a city is made and then with what is round the view, so
    /// that no picture has to work one out.
    pub fn work_ahead(&self, area: Rect, most: usize) -> usize {
        let mut done = 0;
        for patch in self.patches_in(area) {
            if done >= most {
                return done;
            }
            if self.on_ground[patch].get().is_none() {
                self.on_patch(patch);
                done += 1;
            }
        }
        for (line, roof) in self.roofs.iter().enumerate() {
            if done >= most {
                return done;
            }
            let is_near = self
                .grid
                .rect_of(roof.lot.grow(falls::REACH))
                .intersects(area);
            if is_near && self.on_roofs[line].get().is_none() {
                self.on_line(line);
                done += 1;
            }
        }
        done
    }

    fn fall(&self, line: usize) -> &Fall {
        self.falls[line].get_or_init(|| falls::fall_of(&self.roofs, line, &self.grid))
    }

    fn on_line(&self, line: usize) -> &Shade {
        self.on_roofs[line].get_or_init(|| {
            let mut dark = Shade::default();
            falls::lay_the_step_down(&mut dark, &self.roofs, line, &self.grid);
            dark.lay_all(&self.fall(line).own);
            for other in falls::near(&self.roofs, self.roofs[line].lot) {
                for (_, from_there) in self.fall(other).onto.iter().filter(|(on, _)| *on == line) {
                    dark.lay_all(from_there);
                }
            }
            dark
        })
    }

    fn on_patch(&self, patch: usize) -> &Patch {
        self.on_ground[patch].get_or_init(|| {
            let across = self.patches.size.x;
            let at = Cell::new(patch as i32 % across, patch as i32 / across);
            let area = CellRect::at(
                (self.patches.position + at) * PATCH,
                Cell::new(PATCH, PATCH),
            );
            let mut tiles = ground::tiles_in(&self.lots, area);
            tiles.full.retain(|tile| !self.is_void(*tile));
            tiles.triangles.retain(|tile| !self.is_void(*tile));
            let mut dark = tiles.shade(&self.grid);
            let fallen = self.fallen_on(area, &dark);
            dark.0.extend(fallen.0);
            dark.0
                .into_iter()
                .map(|outline| (Shade(vec![outline.clone()]).bounds(), outline))
                .collect()
        })
    }

    /// What falls from the roofs into `area`, less the tiles that are dark already and the void.
    fn fallen_on(&self, area: CellRect, tiles: &Shade) -> Shade {
        let mut fallen = Shade::default();
        let here = [self.grid.rect_of(area)];
        for line in falls::near(&self.roofs, area) {
            fallen.lay_all(&self.fall(line).street.within(&here));
        }
        if fallen.is_empty() {
            return fallen;
        }
        let mut taken = tiles.0.clone();
        if !self.void.is_empty() {
            let over = fallen.bounds();
            let from = self.grid.tile_at(over.position);
            let to = self.grid.tile_at(over.end());
            let round = CellRect::at(from, to - from + Cell::new(1, 1));
            let void = round.cells().filter(|tile| self.is_void(*tile));
            taken.extend(void.map(|tile| shade::full_tile(tile, &self.grid)));
        }
        fallen.without(&taken)
    }

    /// [`HousesShade::void`] is in the order of [`CellRect::cells`], row by row.
    fn is_void(&self, tile: Cell) -> bool {
        self.void
            .binary_search_by(|there| (there.y, there.x).cmp(&(tile.y, tile.x)))
            .is_ok()
    }

    /// The squares `area` lies over, by their place in the list, row by row.
    fn patches_in(&self, area: Rect) -> impl Iterator<Item = usize> {
        let first = patch_of(self.grid.tile_at(area.position));
        let last = patch_of(self.last_tile_before(area.end()));
        let seen = CellRect::at(first, last - first + Cell::new(1, 1)).intersection(self.patches);
        let (from, across) = (self.patches.position, self.patches.size.x);
        seen.cells()
            .map(move |at| ((at.y - from.y) * across + at.x - from.x) as usize)
    }

    /// The last tile an area that ends at `end` lies over each way: the one `end` lies in, or the one before it where `end`
    /// lies on that tile's start.
    fn last_tile_before(&self, end: Vec2) -> Cell {
        let tile = self.grid.tile_at(end);
        let start = self.grid.start_of(tile);
        tile - Cell::new(
            i32::from(floats::is_equal_approx(start.x(), end.x())),
            i32::from(floats::is_equal_approx(start.y(), end.y())),
        )
    }

    fn seen_in(&self, area: Rect) -> impl Iterator<Item = &Vec<Vec2>> {
        self.patches_in(area)
            .flat_map(|patch| self.on_patch(patch))
            .filter(move |(around, _)| around.intersects(area))
            .map(|(_, outline)| outline)
    }

    /// Lays what falls on the ground the picture shows, before anything that stands there.
    pub fn draw_on_the_ground(&self, list: &mut DrawList) {
        list.count_as(DrawKind::Scenery);
        let view = list.now().view;
        for outline in self.seen_in(view) {
            shade::draw_outline(outline.clone(), paint::Layer::Ground, 0.0, list);
        }
    }
}

impl Shades for HousesShade {
    fn on_roof(&self, lot: CellRect) -> &Shade {
        self.by_lot
            .get(&lot)
            .map_or(&self.none, |line| self.on_line(*line))
    }
    fn on_the_ground(&self, area: Rect) -> Shade {
        Shade(self.seen_in(area).cloned().collect())
    }
}

/// The square a tile is in.
fn patch_of(tile: Cell) -> Cell {
    Cell::new(tile.x.div_euclid(PATCH), tile.y.div_euclid(PATCH))
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
