//! The walls just outside the map, so that nobody walks off the edge of the world, and those round a stretch of a city, where
//! a staged scene ends. Nothing is drawn of them. Replaces `_spawn_boundary()` and `_spawn_the_void_edge()` of
//! `src/city/city.gd`.

use base::{Cell, CellRect, OrderedMap, OrderedSet, Rect, Vec2};
use facts::CityMap;
use ports::{Solid, SolidNearHer, SolidOf, SolidShape, SolidThings};

const THICK: f64 = 64.0;

/// The four walls round one city, a scene's too that shows the whole of it; those round the ground a scene shows where it
/// shows a stretch; none where it shows a window of its city (`CityDraft`'s `has_exterior`), past which the city goes on.
#[derive(Clone, Debug, Default)]
pub struct EdgeWalls(Vec<Rect>);

impl EdgeWalls {
    pub fn round(map: &CityMap) -> Self {
        if let Some(stretch) = map.stretch() {
            let lots = stretch.buildings.iter().map(|(lot, _)| *lot);
            let built = lots.flat_map(|lot| lot.cells().collect::<Vec<_>>());
            let is_shown = |tile| map.in_stretch(tile);
            let strips = round_a_stretch(map.size_in_tiles(), &is_shown, &built.collect());
            let strips = strips.into_iter();
            return Self(strips.map(|tiles| map.grid().rect_of(tiles)).collect());
        }
        if map.scene().is_some_and(|scene| scene.has_exterior) {
            return Self::default();
        }
        Self::round_ground(map.grid().start_of(map.size_in_tiles()))
    }

    /// Round ground that reaches from the beginning to `end`.
    fn round_ground(end: Vec2) -> Self {
        let (wide, high) = (end.x(), end.y());
        Self(vec![
            Rect::new(-THICK, -THICK, wide + THICK * 2.0, THICK),
            Rect::new(-THICK, high, wide + THICK * 2.0, THICK),
            Rect::new(-THICK, 0.0, THICK, high),
            Rect::new(wide, 0.0, THICK, high),
        ])
    }
}

/// The tiles round those of a city of `size` that a stretch shows, at a corner too, but for those its own houses stand on: she,
/// whoever comes after her and a nudge of the crowd all stop there as at a front. A row of them side by side is one strip.
///
/// **The strips are in the old game's order**, the rows by which was found first and each from the west: where she touches
/// two at once, the first is met first.
fn round_a_stretch(
    size: Cell,
    is_shown: &dyn Fn(Cell) -> bool,
    built: &OrderedSet<Cell>,
) -> Vec<CellRect> {
    let mut edge = OrderedSet::new();
    for tile in CellRect::at(Cell::ZERO, size).cells() {
        if is_shown(tile) {
            let round = CellRect::at(tile - Cell::ONE, Cell::ONE * 3).cells();
            for beside in round.filter(|beside| !is_shown(*beside) && !built.has(beside)) {
                edge.insert(beside);
            }
        }
    }
    let mut rows: OrderedMap<i32, Vec<i32>> = OrderedMap::new();
    for tile in edge.iter() {
        rows.get_or_insert_with(tile.y, Vec::new).push(tile.x);
    }
    let mut strips = Vec::new();
    for (y, across) in rows.iter_mut() {
        across.sort_unstable();
        for strip in across.chunk_by(|one, next| *next == one + 1) {
            let wide = i32::try_from(strip.len()).expect("a row of a city");
            strips.push(CellRect::new(strip[0], *y, wide, 1));
        }
    }
    strips
}

impl SolidThings for EdgeWalls {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        out.extend(
            self.0
                .iter()
                .filter(|wall| wall.intersects(within))
                .map(|wall| Solid {
                    at: wall.center(),
                    axis: Vec2::RIGHT,
                    shape: SolidShape::Rectangle(wall.size * 0.5),
                    of: SolidOf::City,
                }),
        );
    }
}

#[cfg(test)]
mod tests;
