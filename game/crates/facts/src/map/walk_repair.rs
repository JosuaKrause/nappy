//! **A walk field made over when more ground shuts, without a second sweep of the city**: the field
//! `CityNow::walk_field()` lays from a doorstep over some blocked tiles, and the same sweep over those tiles and some
//! more, which is the field with the new tiles blocked and the distances of the tiles that walked through them
//! lengthened (or lost, where nothing else leads there).
//!
//! Replaces `src/world/walk_field_repair.gd`. It stands here, beside the sweep it repairs, since the part that keeps a
//! field between two shuttings (`the-cordon`, behind `ports::KeptWalk`) may name no other part.
//!
//! **The answer is exactly what a fresh sweep over all the blocked tiles lays**, tile for tile: a tile keeps its
//! distance while a neighbor one step nearer is left to it, and only the tiles every such neighbor of which is shut or
//! lengthened are walked again. The work follows what the new tiles cut off, not the size of the city.

use crate::below::*;

/// What a tile whose distance is being worked out again is marked with while it is.
const PENDING: i32 = -3;

/// `field` (`width` tiles a row) with the tiles at `shut` (their places in it, `y * width + x`) blocked as well; the
/// same as a sweep laid over every blocked tile at once. `None` when a tile of `shut` is a sweep's source (distance 0):
/// nothing then leads anywhere, and the caller sweeps afresh.
pub fn shut_more(field: &[i32], width: usize, shut: &[usize]) -> Option<Vec<i32>> {
    let mut kept = field.to_vec();
    // The tiles that may have lost their way, by the distance they were laid at.
    let mut due: Vec<Vec<usize>> = Vec::new();
    for &index in shut {
        let distance = kept[index];
        if distance == 0 {
            return None;
        }
        kept[index] = BLOCKED;
        if distance > 0 {
            hand_on(&kept, width, index, distance, &mut due);
        }
    }
    let mut pending = Vec::new();
    let mut level = 0;
    while level < due.len() {
        let mut at = 0;
        while at < due[level].len() {
            let index = due[level][at];
            at += 1;
            let laid = level as i32;
            // Shut, or already found to have lost its way, since it was handed on.
            if kept[index] != laid
                || beside(index, width, kept.len()).any(|next| kept[next] == laid - 1)
            {
                continue;
            }
            kept[index] = PENDING;
            pending.push(index);
            hand_on(&kept, width, index, laid, &mut due);
        }
        level += 1;
    }
    if !pending.is_empty() {
        lay_again(&mut kept, width, &pending);
    }
    Some(kept)
}

/// Hands the tiles one step further than `index` (laid at `distance`) to `due`, to be asked whether they still have a
/// way in.
fn hand_on(kept: &[i32], width: usize, index: usize, distance: i32, due: &mut Vec<Vec<usize>>) {
    let further = distance as usize + 1;
    while due.len() <= further {
        due.push(Vec::new());
    }
    for next in beside(index, width, kept.len()) {
        if kept[next] == distance + 1 {
            due[further].push(next);
        }
    }
}

/// The distances of the tiles that lost their way (`pending`), worked out from the tiles that kept theirs: each starts
/// from its best neighbor that kept its distance, and the nearest outward settles the rest, a tile reached no way left
/// unreached.
fn lay_again(kept: &mut [i32], width: usize, pending: &[usize]) {
    let starts: Vec<i32> = pending
        .iter()
        .map(|&index| {
            beside(index, width, kept.len())
                .filter(|&next| kept[next] >= 0)
                .map(|next| kept[next] + 1)
                .min()
                .unwrap_or(-1)
        })
        .collect();
    let mut due: Vec<Vec<usize>> = Vec::new();
    for (&index, &start) in pending.iter().zip(&starts) {
        if start < 0 {
            continue;
        }
        kept[index] = start;
        while due.len() <= start as usize {
            due.push(Vec::new());
        }
        due[start as usize].push(index);
    }
    let mut level = 0;
    while level < due.len() {
        let mut at = 0;
        while at < due[level].len() {
            let index = due[level][at];
            at += 1;
            let laid = level as i32;
            if kept[index] != laid {
                continue;
            }
            for next in beside(index, width, kept.len()) {
                if kept[next] == PENDING || kept[next] > laid + 1 {
                    kept[next] = laid + 1;
                    while due.len() <= level + 1 {
                        due.push(Vec::new());
                    }
                    due[level + 1].push(next);
                }
            }
        }
        level += 1;
    }
    for &index in pending {
        if kept[index] == PENDING {
            kept[index] = UNREACHED;
        }
    }
}

/// The tiles a step from `index` on a grid `width` wide of `cells`: a step off the end of a row does not land on the
/// next one.
fn beside(index: usize, width: usize, cells: usize) -> impl Iterator<Item = usize> {
    let x = index % width;
    [
        (x > 0).then(|| index - 1),
        (x + 1 < width).then(|| index + 1),
        (index >= width).then(|| index - width),
        (index + width < cells).then_some(index + width),
    ]
    .into_iter()
    .flatten()
}

#[cfg(test)]
mod tests;
