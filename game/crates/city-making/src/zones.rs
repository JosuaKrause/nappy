//! Lots of several blocks: the calm zones, whose streets become a park, and the apartment complex, whose streets are built
//! over.

use crate::Purposes;
use crate::calm_ground::{calm_may_lie_here, has_a_calm_neighbor};
use crate::purposes::draw_open_calm;
use crate::shuffle::shuffle;
use crate::street_kinds::touches_a_precinct;
use base::{BlockPurpose, Cell, CellRect, OrderedMap, Random, StreetId, TileType, tuning};
use facts::{CityDraft, CityMap};

/// The blocks each lot of several covers, by the one that anchors it.
pub(crate) type Zones = OrderedMap<Cell, CellRect>;

/// The fewest open calm zones of a city: one of single blocks alone is one of laps.
pub(crate) const MIN_CALM_ZONES: i64 = 1;

/// The blocks of the zone every city has: square, so that there is somewhere with a way through it and not only round it.
pub(crate) fn the_square() -> Cell {
    Cell::ONE * tuning::CALM_ZONE_BLOCKS as i32
}

/// Whether a lot of several blocks may lie on `footprint`: inside the city, where calm ground may lie, on blocks nobody has
/// taken, with no other calm round it and on no precinct's paving.
pub(crate) fn fits(purposes: &Purposes, footprint: CellRect, map: &CityMap) -> bool {
    let end = footprint.end();
    end.x <= tuning::CITY_BLOCKS.x
        && end.y <= tuning::CITY_BLOCKS.y
        && calm_may_lie_here(footprint, map)
        && !touches_a_precinct(map, map.lattice().blocks_rect(footprint))
        && !footprint.cells().any(|block| purposes.has(&block))
        && !has_a_calm_neighbor(purposes, footprint)
}

/// What the zones are placed with, for one call.
pub(crate) struct Placing<'a> {
    pub(crate) map: &'a CityMap,
    /// Every block, in the drawn order they are tried in.
    pub(crate) drawn: &'a [Cell],
    pub(crate) purposes: &'a mut Purposes,
    pub(crate) zones: &'a mut Zones,
}

impl Placing<'_> {
    /// Places the open calm zones, and says how many. `already` of them are there, and `has_the_square` says whether the
    /// square one is.
    ///
    /// **The first is the square and nothing else**, so that every city has one whatever is drawn. Each after it tries every
    /// shape, in a drawn order, until one fits.
    pub(crate) fn place_calm_zones(
        &mut self,
        draws: &mut Random,
        already: i64,
        has_the_square: bool,
    ) -> i64 {
        let wanted = draws.randi_range(MIN_CALM_ZONES, tuning::MAX_CALM_ZONES);
        let mut made = 0;
        for index in 0..(wanted - already).max(0) {
            let shapes = if index == 0 && !has_the_square {
                vec![the_square()]
            } else {
                let mut shapes = tuning::CALM_ZONE_SHAPES.to_vec();
                shuffle(&mut shapes, draws);
                shapes
            };
            made += i64::from(shapes.into_iter().any(|shape| self.place_one(shape, draws)));
        }
        made
    }

    /// Puts one zone of `shape` where the first block takes it as its anchor, and draws what it is. Whether any did.
    fn place_one(&mut self, shape: Cell, draws: &mut Random) -> bool {
        let Some(footprint) = self.first_that_fits(shape) else {
            return false;
        };
        self.take(footprint, draw_open_calm(draws));
        true
    }

    /// Places the apartment complexes. Each is a courtyard as large as the square zone, and like every courtyard it is
    /// calm beyond the areas the city counts.
    pub(crate) fn place_the_complexes(&mut self, already: i64) {
        for _ in 0..(tuning::MAX_APARTMENT_COMPLEXES - already).max(0) {
            if let Some(footprint) = self.first_that_fits(the_square()) {
                self.take(footprint, BlockPurpose::Courtyard);
            }
        }
    }

    fn first_that_fits(&self, shape: Cell) -> Option<CellRect> {
        self.drawn
            .iter()
            .map(|anchor| CellRect::at(*anchor, shape))
            .find(|footprint| fits(self.purposes, *footprint, self.map))
    }

    fn take(&mut self, footprint: CellRect, purpose: BlockPurpose) {
        for block in footprint.cells() {
            self.purposes.insert(block, purpose);
        }
        self.zones.insert(footprint.position, footprint);
    }
}

/// Writes the zones onto the city and takes every block but the anchors out of `purposes`: from here on a lot is one entry,
/// whatever ground it owns.
pub(crate) fn record(city: &mut CityDraft, purposes: &mut Purposes, zones: &Zones) {
    for (anchor, footprint) in zones.iter() {
        city.record_zone(*anchor, *footprint);
        for block in footprint.cells() {
            city.record_zone_member(block, *anchor);
            if block != *anchor {
                purposes.erase(&block);
            }
        }
        take_the_streets_inside(
            city,
            *footprint,
            purposes[anchor] == BlockPurpose::Courtyard,
        );
    }
}

/// Takes the streets between the blocks of `footprint` out of the lattice. Those of an apartment complex, `is_solid`, are
/// recorded as built over as well, which is what makes them no park to walk across for every rule that asks.
fn take_the_streets_inside(city: &mut CityDraft, footprint: CellRect, is_solid: bool) {
    let (first, end) = (footprint.position, footprint.end());
    for y in first.y + 1..end.y {
        for x in first.x..end.x {
            take_one(city, Cell::new(x, y), false, is_solid);
        }
    }
    for x in first.x + 1..end.x {
        for y in first.y..end.y {
            take_one(city, Cell::new(x, y), true, is_solid);
        }
    }
    let ground = city.laid().lattice().blocks_rect(footprint);
    seal_the_stubs(city, ground);
}

fn take_one(city: &mut CityDraft, junction: Cell, runs_up: bool, is_solid: bool) {
    let key = StreetId { junction, runs_up };
    city.mark_street_absent(key);
    if is_solid {
        let street = city.laid().street_network().by_key(key);
        let ground = street
            .expect("a street between two blocks of the city is one of the lattice")
            .tile_rect();
        city.record_built_over(key, ground);
    }
}

/// Makes sidewalk of the crossings that lead onto `gone`, ground that stopped being a street: a zone's, a dead end's wall and
/// a large building all leave such a stub. A crossing beside it is never the road of a street that is still there, since
/// that crosses at the far side of its own junction.
pub(crate) fn seal_the_stubs(city: &mut CityDraft, gone: CellRect) {
    let beside = gone.grow(city.laid().lattice().sidewalk() as i32);
    for tile in beside.cells().filter(|tile| !gone.has_cell(*tile)) {
        if city.laid().laid_tile(tile) == TileType::Crossing {
            city.set_tile(tile, TileType::Sidewalk);
        }
    }
}

#[cfg(test)]
mod tests;
