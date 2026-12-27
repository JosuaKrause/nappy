//! The power station, the one large building every city has: the last night's task is its front door.

use crate::hard_blockers::Blockers;
use crate::home::home_block;
use crate::{CellSet, Purposes, assign_regions};
use base::{BlockPurpose, Cell, CellRect, StreetLattice};
use facts::{BlockLayout, BlockPlan, BlockSide, CityMap, Segment};
use ports::CityChecks;

/// How many blocks her home and the station's front door are apart at the least, over the lattice.
pub(crate) const POWER_STATION_MIN_BLOCKS_FROM_HOME: i64 = 4;

/// Places the station on the first pair of `pool` that keeps every clause, industrial ground before other: two blocks wide,
/// so that the front door on its long south side is seen; free, with the calm still reached; its door on a street far enough
/// from the home; and that street in another region than hers, since a region's door stands between the two.
///
/// **The regions grow over the streets that are left, so the station changes the answer to its own question.** Each candidate
/// is therefore built, the regions are asked for, and it is taken down again where the door is in hers. A city where none
/// passes has no station and is given up.
///
/// `pinned_door` names the one block the door may be on, among those it could be on anyway.
pub(crate) fn place(
    blockers: &mut Blockers<'_>,
    pool: &[CellRect],
    pinned_door: Option<Cell>,
    checks: &dyn CityChecks,
) {
    for pair in in_the_order_tried(pool, &industrial_blocks(blockers.purposes)) {
        let Some(between) = blockers.street_of_a_free_pair(pair) else {
            continue;
        };
        let mut doors = door_blocks(blockers.city.laid(), pair);
        if let Some(asked) = pinned_door {
            doors.retain(|(block, _)| *block == asked);
        }
        if doors.is_empty() || !blockers.take_the_street(between.key()) {
            continue;
        }
        let before = Before::of(blockers, pair);
        blockers.make_solid(pair, &between);
        assign_regions(blockers.city, checks);
        let map = blockers.city.laid();
        let home_region = map.home_region();
        let is_elsewhere =
            |street: &Segment| map.ground_region_of(street).unwrap_or(-1) != home_region;
        let door = doors.iter().find(|(_, street)| is_elsewhere(street));
        if let Some((block, street)) = door {
            let tiles = door_rect(*block, map.lattice());
            blockers
                .city
                .record_power_station(pair, street.key(), tiles);
            return;
        }
        before.put_back(blockers, &between);
    }
}

/// The pairs of `pool` that are two blocks wide, by their rank and then in the order of the pool.
fn in_the_order_tried(pool: &[CellRect], industrial: &CellSet) -> Vec<CellRect> {
    let mut ranked: Vec<(i64, usize, CellRect)> = pool
        .iter()
        .enumerate()
        .filter(|(_, pair)| pair.size == Cell::new(2, 1))
        .map(|(index, pair)| (rank(*pair, industrial), index, *pair))
        .collect();
    ranked.sort_by_key(|(rank, index, _)| (*rank, *index));
    ranked.into_iter().map(|(_, _, pair)| pair).collect()
}

/// How far a pair is from industrial ground, the lower the better: 0 where both blocks are, 1 where one is, and one more than
/// the blocks to the nearest where neither is. In a city with none every pair is alike.
fn rank(pair: CellRect, industrial: &CellSet) -> i64 {
    let there = pair.cells().filter(|block| industrial.has(block)).count() as i64;
    if there > 0 {
        return 2 - there;
    }
    let nearest = industrial
        .iter()
        .flat_map(|other| pair.cells().map(|block| blocks_apart(*other, block)))
        .min();
    1 + nearest.unwrap_or(1)
}

fn industrial_blocks(purposes: &Purposes) -> CellSet {
    purposes
        .iter()
        .filter(|(_, purpose)| **purpose == BlockPurpose::Industrial)
        .map(|(block, _)| *block)
        .collect()
}

/// The blocks of `pair` the front door may be on, each with its street to the south, the nearer to the home first and then
/// the western one.
fn door_blocks(map: &CityMap, pair: CellRect) -> Vec<(Cell, Segment)> {
    let mut found: Vec<(Cell, Segment)> = pair
        .cells()
        .filter_map(|block| {
            let street = map.street_network().beside_block(block, BlockSide::South)?;
            let may_have_it = map.has_street(street.key())
                && blocks_from_home(block) >= POWER_STATION_MIN_BLOCKS_FROM_HOME;
            may_have_it.then_some((block, *street))
        })
        .collect();
    found.sort_by_key(|(block, _)| (blocks_from_home(*block), block.x));
    found
}

/// How many blocks `block` is from her home, along the streets.
pub(crate) fn blocks_from_home(block: Cell) -> i64 {
    blocks_apart(block, home_block())
}

fn blocks_apart(one: Cell, other: Cell) -> i64 {
    let away = (one - other).abs();
    i64::from(away.x) + i64::from(away.y)
}

/// The sidewalk before the door of a station whose door is on `block`: in the middle of its south side, one row deep.
pub(crate) fn door_rect(block: Cell, lattice: &StreetLattice) -> CellRect {
    let lot = lattice.block_rect(block);
    let wide = CityMap::POWER_STATION_DOOR_TILES;
    let west = lot.position.x + (lot.size.x - wide) / 2;
    CellRect::new(west, lot.end().y, wide, 1)
}

/// What a building changes of the city, kept to be put back.
struct Before {
    tiles: Vec<u8>,
    blocks: Vec<BlockBefore>,
}

struct BlockBefore {
    block: Cell,
    purpose: BlockPurpose,
    plan: BlockPlan,
    layout: BlockLayout,
    pieces: Vec<CellRect>,
}

impl Before {
    fn of(blockers: &Blockers<'_>, pair: CellRect) -> Self {
        let map = blockers.city.laid();
        let has = "a free pair is of two lots that were planned and carved";
        Self {
            tiles: blockers.city.tiles_snapshot(),
            blocks: pair
                .cells()
                .map(|block| BlockBefore {
                    block,
                    purpose: blockers.purposes[&block],
                    plan: map.plan_of(block).expect(has).clone(),
                    layout: map.layout_of(block).expect(has).clone(),
                    pieces: blockers.pieces[&block].clone(),
                })
                .collect(),
        }
    }

    fn put_back(self, blockers: &mut Blockers<'_>, between: &Segment) {
        let city = &mut *blockers.city;
        city.restore_tiles(&self.tiles);
        for was in self.blocks {
            blockers.purposes.insert(was.block, was.purpose);
            city.plan_block(was.block, was.plan);
            city.carve_block(was.block, was.layout);
            blockers.pieces.insert(was.block, was.pieces);
        }
        city.drop_last_big_building();
        city.forget_built_over(between.key());
        city.restore_street(between.key());
    }
}

#[cfg(test)]
mod tests;
