//! The resistance's tags: the places of the run's walls and how many of them are sprayed. Replaces
//! `src/city/graffiti.gd`, `graffiti_look.gd` and `graffiti_places.gd`.

use base::palette::GRAFFITI_PAIRS;
use base::tuning::GRAFFITI_AFTER_TASKS;
use base::{Cell, OrderedMap, Random};
use ports::TagNow;
use rows::GraffitiSign;
use std::collections::BTreeSet;

const SPACING: i32 = 12;
const MOST_SHIFT: i64 = 2;
const SIGNS: [GraffitiSign; 3] = [
    GraffitiSign::Sprout,
    GraffitiSign::TwoBirds,
    GraffitiSign::ClosedEye,
];

/// The places a run tags, in the order it takes them, and each one's look.
#[derive(Clone, Debug, Default)]
pub struct GraffitiPlaces {
    looks: Vec<TagNow>,
    positions: OrderedMap<Cell, usize>,
}

impl GraffitiPlaces {
    /// Places among `cells`, the tiles before walls that may be tagged, far from one another, the first nearest the
    /// `home`, drawn by `draws`.
    pub fn of(cells: &[Cell], home: Cell, draws: &mut Random) -> Self {
        let mut shuffled = cells.to_vec();
        shuffled.sort_by_key(|tile| (tile.y, tile.x));
        for i in (1..shuffled.len()).rev() {
            let j = draws.randi_range(0, i as i64) as usize;
            shuffled.swap(i, j);
        }
        let mut kept: Vec<Cell> = Vec::new();
        for tile in shuffled {
            let far = kept
                .iter()
                .all(|&other| (tile.x - other.x).abs().max((tile.y - other.y).abs()) >= SPACING);
            if far {
                kept.push(tile);
            }
        }
        let ordered = by_task(&kept, home);
        let signs = SIGNS.len() as i64;
        let pairs = GRAFFITI_PAIRS.len() as i64;
        let first_sign = draws.randi_range(0, signs - 1);
        let first_pair = draws.randi_range(0, pairs - 1);
        let mut found = Self::default();
        for (i, tile) in ordered.into_iter().enumerate() {
            let shift = draws.randi_range(-MOST_SHIFT, MOST_SHIFT) as f64;
            found.positions.insert(tile, i);
            found.looks.push(TagNow {
                sign: SIGNS[((i as i64 + first_sign) % signs) as usize],
                picture: ((i as i64 + first_pair) % pairs) as u32,
                shift,
            });
        }
        found
    }

    fn index_of(&self, tile: Cell) -> Option<usize> {
        self.positions.get(&tile).copied()
    }
}

fn by_task(kept: &[Cell], home: Cell) -> Vec<Cell> {
    let steps = |tile: Cell| (tile.x - home.x).abs() + (tile.y - home.y).abs();
    let mut nearest_first = kept.to_vec();
    nearest_first.sort_by_key(|&tile| (steps(tile), tile.y, tile.x));
    let table = GRAFFITI_AFTER_TASKS;
    let most = table[table.len() - 1].min(kept.len() as i64) as usize;
    let mut taken = BTreeSet::new();
    let mut ordered = Vec::new();
    for task in 1..table.len() {
        let step = (table[task] - table[task - 1]).max(0);
        let mut nearest = if task == 1 { step } else { step.min(1) };
        let mut rest = step - nearest;
        for &tile in &nearest_first {
            if nearest == 0 || ordered.len() >= most {
                break;
            }
            if taken.insert((tile.x, tile.y)) {
                ordered.push(tile);
                nearest -= 1;
            }
        }
        for &tile in kept {
            if rest == 0 || ordered.len() >= most {
                break;
            }
            if taken.insert((tile.x, tile.y)) {
                ordered.push(tile);
                rest -= 1;
            }
        }
    }
    ordered
}

/// The places of the run and how many of them are tagged by now.
#[derive(Clone, Debug, Default)]
pub(crate) struct Graffiti {
    places: GraffitiPlaces,
    standing: usize,
}

impl Graffiti {
    pub(crate) fn new(places: GraffitiPlaces) -> Self {
        Self {
            places,
            standing: 0,
        }
    }

    /// The tags follow the tasks done, `progress` of them.
    pub(crate) fn count_the_tasks(&mut self, progress: i64) {
        let table = GRAFFITI_AFTER_TASKS;
        let tasks = progress.max(0).min(table.len() as i64 - 1) as usize;
        self.standing = (table[tasks] as usize).min(self.places.looks.len());
    }

    pub(crate) fn tag_at(&self, tile: Cell) -> Option<TagNow> {
        let i = self.places.index_of(tile).filter(|&i| i < self.standing)?;
        Some(self.places.looks[i])
    }

    /// Whether the wall before this place gets no sheets: every second place, in groups of four.
    pub(crate) fn keeps_bare(&self, tile: Cell) -> bool {
        self.places
            .index_of(tile)
            .is_some_and(|i| (i + (i >> 2)).is_multiple_of(2))
    }

    pub(crate) fn has_a_place_at(&self, tile: Cell) -> bool {
        self.places.index_of(tile).is_some()
    }

    pub(crate) fn standing(&self) -> usize {
        self.standing
    }
}

#[cfg(test)]
mod tests;
