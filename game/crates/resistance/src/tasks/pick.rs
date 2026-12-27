//! The draw of a place out of many: the day's stream picks one, and one she cannot be sent to is drawn again.

use super::way::Ways;
use base::{Cell, Random, Rect, Vec2};
use ports::{AroundHer, ConfirmsAWay, Sight, StartAsk, StartRule};

/// How often a refused draw is drawn again before the nearest place that takes her stands in for it.
const REDRAWS: usize = 24;

/// A tile of `candidates` she can be sent to today, drawn from `chance`; `None` where there is none.
///
/// The tiles whose ground is legal are drawn among, those of alleys an earlier task used left out while any other is
/// left. **Whether something stands on a tile and whether she gets to it is asked of the drawn one alone**: asked of all
/// of them it would draw the whole city's ground for one mark, and move the draw with everything that stands.
pub(super) fn pick_reachable(
    candidates: &[Cell],
    legal: StartRule,
    chance: &mut Random,
    ways: &mut Ways,
    around: &mut AroundHer<'_>,
    confirms: &mut dyn ConfirmsAWay,
) -> Option<Cell> {
    let used = around.run.facts().completed_resistance_alley_tiles();
    let reachable: Vec<Cell> = candidates
        .iter()
        .copied()
        .filter(|&tile| allows(around, legal, tile))
        .collect();
    let unused: Vec<Cell> = reachable
        .iter()
        .copied()
        .filter(|tile| !used.contains(tile))
        .collect();
    let pool = if unused.is_empty() { reachable } else { unused };
    if pool.is_empty() {
        return None;
    }
    let mut open = |tile: Cell| {
        allows(around, StartRule::OpenToIt, tile)
            && around.reach.reaches(tile)
            && ways.lead_from_home_to(
                tile,
                &mut |around| allows(around, StartRule::OpenToIt, tile),
                around,
                confirms,
            )
    };
    let mut drawn = draw(&pool, chance);
    for _ in 0..REDRAWS {
        if open(drawn) {
            return Some(drawn);
        }
        drawn = draw(&pool, chance);
    }
    if open(drawn) {
        return Some(drawn);
    }
    nearest_open(&pool, drawn, &mut open)
}

fn draw(pool: &[Cell], chance: &mut Random) -> Cell {
    let last = i64::try_from(pool.len()).expect("few tiles") - 1;
    pool[usize::try_from(chance.randi_range(0, last)).expect("a place of the pool")]
}

/// The tile of `pool` nearest `from` that `open` takes, of two as near the first in the pool.
fn nearest_open(pool: &[Cell], from: Cell, open: &mut dyn FnMut(Cell) -> bool) -> Option<Cell> {
    let mut nearest = None;
    let mut nearest_distance = i64::MAX;
    for &tile in pool {
        if !open(tile) {
            continue;
        }
        let across = i64::from(tile.x - from.x);
        let down = i64::from(tile.y - from.y);
        let distance = across * across + down * down;
        if distance < nearest_distance {
            nearest_distance = distance;
            nearest = Some(tile);
        }
    }
    nearest
}

fn allows(around: &AroundHer<'_>, rule: StartRule, tile: Cell) -> bool {
    let asked = StartAsk {
        her: Vec2::INF,
        drawing: Rect::default(),
        mover: None,
        in_sight: false,
    };
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    around
        .starts
        .allows(sight, &[rule], &asked, sight.world.tile_to_world(tile))
}

#[cfg(test)]
mod tests;
