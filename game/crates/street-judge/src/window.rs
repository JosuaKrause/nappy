//! A stretch of tiles with a mark on some of them, and the ground joined four ways over it.

use base::{Cell, CellRect};

/// The four steps to a tile's neighbors.
pub(crate) const NEIGHBOR_STEPS: [Cell; 4] = [
    Cell::new(1, 0),
    Cell::new(-1, 0),
    Cell::new(0, -1),
    Cell::new(0, 1),
];

/// A mark a tile over a rectangle; a tile outside it has none and takes none.
#[derive(Clone, Debug)]
pub(crate) struct Window {
    rect: CellRect,
    marks: Vec<u8>,
}

impl Window {
    pub(crate) fn over(rect: CellRect) -> Self {
        Self {
            rect,
            marks: vec![0; usize::try_from(rect.area()).unwrap_or(0)],
        }
    }

    fn index(&self, tile: Cell) -> Option<usize> {
        let into = tile - self.rect.position;
        self.rect
            .has_cell(tile)
            .then(|| (into.y * self.rect.size.x + into.x) as usize)
    }

    pub(crate) fn mark(&self, tile: Cell) -> u8 {
        self.index(tile).map_or(0, |index| self.marks[index])
    }

    pub(crate) fn has(&self, tile: Cell) -> bool {
        self.mark(tile) != 0
    }

    /// Puts `mark` on `tile`, and says whether it was another before.
    pub(crate) fn put(&mut self, tile: Cell, mark: u8) -> bool {
        let Some(index) = self.index(tile) else {
            return false;
        };
        std::mem::replace(&mut self.marks[index], mark) != mark
    }

    /// The marked tiles joined four ways to any of `starts`, the marked ones among them.
    pub(crate) fn joined_to(&self, starts: impl IntoIterator<Item = Cell>) -> Joined {
        let mut found = Self::over(self.rect);
        let mut tiles = Vec::new();
        for start in starts {
            if self.has(start) && found.put(start, 1) {
                tiles.push(start);
            }
        }
        let mut head = 0;
        while let Some(&at) = tiles.get(head) {
            head += 1;
            for step in NEIGHBOR_STEPS {
                let next = at + step;
                if self.has(next) && found.put(next, 1) {
                    tiles.push(next);
                }
            }
        }
        Joined { found, tiles }
    }
}

/// One piece of ground, or several where it was begun at several.
#[derive(Clone, Debug)]
pub(crate) struct Joined {
    found: Window,
    tiles: Vec<Cell>,
}

impl Joined {
    pub(crate) fn has(&self, tile: Cell) -> bool {
        self.found.has(tile)
    }

    /// In the order they were reached.
    pub(crate) fn tiles(&self) -> &[Cell] {
        &self.tiles
    }

    pub(crate) fn has_any(&self, tiles: &[Cell]) -> bool {
        tiles.iter().any(|tile| self.has(*tile))
    }
}
