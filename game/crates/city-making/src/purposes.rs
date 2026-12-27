//! What each block starts as.

use crate::calm_ground::{OPEN_CALM, calm_may_lie_here, has_a_calm_neighbor};
use crate::home::home_block;
use crate::shuffle::shuffle;
use crate::zones::{self, Zones};
use crate::{CityPins, Purposes};
use base::{BlockPurpose, Cell, CellRect, Random, tuning, words};
use facts::{BlockPlan, CityDraft, CityMap};

/// How many blocks that are not calm get each built purpose. The rest is residential, which most of a city is.
pub const BUILT_TARGETS: [(BlockPurpose, usize); 3] = [
    (BlockPurpose::Civic, 2),
    (BlockPurpose::Commercial, 8),
    (BlockPurpose::Industrial, 6),
];

/// The fewest calm areas of a city: a day spoils each she has used, so an act of four days uses four, and the one more keeps
/// its last day from being lost before it begins (`Tuning.calm_areas_needed()`).
pub(crate) const MIN_CALM_BLOCKS: i64 = 5;

/// How likely a residential block that may have a courtyard gets one.
const COURTYARD_CHANCE: f64 = 0.35;

/// How many of the calm areas and courtyards an authored scene pinned, which the drawn ones fill up.
#[derive(Default)]
struct Pinned {
    calm: i64,
    courtyards: i64,
    complexes: i64,
    zones: i64,
    has_the_square: bool,
}

/// What each block starts as, by the block that anchors its lot.
///
/// The zones come first, since they alone need a shape and all else can be put round one; then single calm blocks, never
/// beside other calm; then the built kinds; then the courtyards. While this runs every block of a zone has its purpose, so
/// that the rule about neighbors sees it, and at the end all but its anchor are taken out.
pub(crate) fn assign(city: &mut CityDraft, draws: &mut Random, pins: &CityPins) -> Purposes {
    let mut drawn: Vec<Cell> = CellRect::at(Cell::ZERO, tuning::CITY_BLOCKS)
        .cells()
        .collect();
    shuffle(&mut drawn, draws);

    let mut purposes = Purposes::new();
    let mut zones = Zones::new();
    // What is claimed here no zone, no calm, no built kind and no courtyard takes. The home's is the first.
    purposes.insert(home_block(), BlockPurpose::Residential);
    let mut areas = 0;
    if let Some(ground) = city.laid().tutorial_ground() {
        for block in ground.plain_blocks() {
            purposes.insert(block, BlockPurpose::Residential);
        }
        // They count among the calm areas, so the city draws as many fewer.
        for park in ground.park_blocks() {
            purposes.insert(park, BlockPurpose::Park);
            areas += 1;
        }
    }
    let pinned = lay_the_pinned_lots(city, pins, &mut purposes, &mut zones);
    areas += pinned.calm;

    let map = city.laid();
    let mut placing = zones::Placing {
        map,
        drawn: &drawn,
        purposes: &mut purposes,
        zones: &mut zones,
    };
    areas += placing.place_calm_zones(draws, pinned.zones, pinned.has_the_square);
    placing.place_the_complexes(pinned.complexes);

    let wanted = draws.randi_range(MIN_CALM_BLOCKS, tuning::MAX_CALM_BLOCKS);
    for block in &drawn {
        if areas >= wanted {
            break;
        }
        let itself = single(*block);
        if purposes.has(block)
            || has_a_calm_neighbor(&purposes, itself)
            || !calm_may_lie_here(itself, map)
        {
            continue;
        }
        purposes.insert(*block, draw_open_calm(draws));
        areas += 1;
    }

    let remaining: Vec<Cell> = drawn
        .iter()
        .copied()
        .filter(|block| !purposes.has(block))
        .collect();
    build_on(&remaining, &mut purposes);
    cut_the_courtyards(&remaining, &mut purposes, draws, map, pinned.courtyards);
    zones::record(city, &mut purposes, &zones);
    purposes
}

/// The footprint of one block.
pub(crate) fn single(block: Cell) -> CellRect {
    CellRect::at(block, Cell::ONE)
}

/// One of the three kinds of calm a whole lot can be.
pub(crate) fn draw_open_calm(draws: &mut Random) -> BlockPurpose {
    OPEN_CALM[draws.randi_range(0, OPEN_CALM.len() as i64 - 1) as usize]
}

/// Gives the lots an authored scene pins their purposes, by the rules every other lot is held to. One that breaks a rule is
/// left out and named among the city's diagnostics.
fn lay_the_pinned_lots(
    city: &mut CityDraft,
    pins: &CityPins,
    purposes: &mut Purposes,
    zones: &mut Zones,
) -> Pinned {
    let mut pinned = Pinned::default();
    for lot in &pins.lots {
        let covers_several = lot.blocks.size != Cell::ONE;
        let map = city.laid();
        let calm_fits = if !BlockPlan::is_calm(lot.purpose) {
            true
        } else if covers_several {
            zones::fits(purposes, lot.blocks, map)
        } else {
            calm_may_lie_here(lot.blocks, map) && !has_a_calm_neighbor(purposes, lot.blocks)
        };
        let is_free = lot.blocks.cells().all(|block| {
            !purposes.has(&block)
                || block == home_block() && lot.purpose == BlockPurpose::Residential
        });
        if !calm_fits || !is_free {
            city.note_diagnostic(&format!("lot.ineligible:{}", words::cell_rect(lot.blocks)));
            continue;
        }
        for block in lot.blocks.cells() {
            purposes.insert(block, lot.purpose);
        }
        if covers_several {
            zones.insert(lot.blocks.position, lot.blocks);
        }
        if OPEN_CALM.contains(&lot.purpose) {
            pinned.calm += 1;
            if covers_several {
                pinned.zones += 1;
                pinned.has_the_square |= lot.blocks.size == zones::the_square();
            }
        } else if lot.purpose == BlockPurpose::Courtyard {
            if covers_several {
                pinned.complexes += 1;
            } else {
                pinned.courtyards += 1;
            }
        }
    }
    pinned
}

/// Gives the blocks that are left their built purposes, in their order: as many of each kind as the city wants, and then
/// homes.
fn build_on(remaining: &[Cell], purposes: &mut Purposes) {
    let mut left = remaining.iter();
    for (purpose, wanted) in BUILT_TARGETS {
        let there = purposes.values().filter(|other| **other == purpose).count();
        for block in left.by_ref().take(wanted.saturating_sub(there)) {
            purposes.insert(*block, purpose);
        }
    }
    for block in left {
        purposes.insert(*block, BlockPurpose::Residential);
    }
}

/// Turns some residential blocks into courtyards, where calm ground may lie and none is beside it: a hidden court is worth
/// finding, and one across the street from a park is not.
fn cut_the_courtyards(
    remaining: &[Cell],
    purposes: &mut Purposes,
    draws: &mut Random,
    map: &CityMap,
    already: i64,
) {
    let mut cut = already;
    for block in remaining {
        if cut >= tuning::MAX_COURTYARD_BLOCKS {
            return;
        }
        let itself = single(*block);
        // The draw comes last: a block that may have none draws none.
        if purposes[block] == BlockPurpose::Residential
            && calm_may_lie_here(itself, map)
            && !has_a_calm_neighbor(purposes, itself)
            && draws.randf() < COURTYARD_CHANCE
        {
            purposes.insert(*block, BlockPurpose::Courtyard);
            cut += 1;
        }
    }
}

#[cfg(test)]
mod tests;
