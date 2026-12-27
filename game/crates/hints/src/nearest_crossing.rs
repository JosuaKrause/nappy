//! Whether a crosswalk lies near a tile: the one answer the hints about a crossing share.
//!
//! Replaces `src/player/hints/nearest_crossing.gd`.

use base::Cell;
use facts::WorldMap;

/// How far, in tiles, a crosswalk is looked for.
const SEARCH_TILES: i32 = 10;

/// **Whether a crosswalk lies within ten tiles.** The last answer is kept for its tile, so a bubble up while she
/// stands still searches once.
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct NearestCrossing {
    last: Option<(Cell, bool)>,
}

impl NearestCrossing {
    /// Whether `tile` lies within the reach a crosswalk is looked for in from `from`.
    pub(crate) fn reaches(from: Cell, tile: Cell) -> bool {
        (tile.x - from.x).abs() <= SEARCH_TILES && (tile.y - from.y).abs() <= SEARCH_TILES
    }

    pub(crate) fn is_near(&mut self, map: &dyn WorldMap, tile: Cell) -> bool {
        if let Some((from, answer)) = self.last
            && from == tile
        {
            return answer;
        }
        let answer = (-SEARCH_TILES..=SEARCH_TILES).any(|x| {
            (-SEARCH_TILES..=SEARCH_TILES).any(|y| map.is_crossing(tile + Cell::new(x, y)))
        });
        self.last = Some((tile, answer));
        answer
    }

    /// Forgets the last answer, as a new day's ground is another.
    pub(crate) fn forget(&mut self) {
        self.last = None;
    }
}

#[cfg(test)]
mod tests;
