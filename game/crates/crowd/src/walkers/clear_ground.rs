//! Which tiles nothing stops a body of the crowd on, so that a look ahead asks its kind only of those that are left.
//! Replaces `src/crowd/clear_ground.gd`.
//!
//! **It is worked out in whole as the day's record changes, and round the bodies alone as one is put down or taken away**:
//! that happens while she walks, and all tiles of a city in one step would be a hitch. A body shuts lanes beside it too,
//! and those lie in its own street, so the ground a street's width round what came or went is worked out again. Where what
//! is shut changed and no body came or went, one was put down again where it stood with other lanes, and all of it is. The old
//! game works a tile out when it is first asked for; the answers are the same.

use base::{Cell, CellRect, OrderedMap, crowd_numbers};
use facts::{CityNow, Mover, WorldMap};
use ports::ClearRuns;

#[derive(Clone, Debug)]
pub struct ClearGround {
    /// By tile, row by row, the kinds nothing stops there: [`ClearGround::WALKER`], `CAR_VERTICAL`, `CAR_HORIZONTAL`.
    bits: Vec<u8>,
    size: Cell,
    /// How many bodies stood on each tile when this was worked out last.
    under_bodies: OrderedMap<Cell, i64>,
    built_from: Option<(i64, i64)>,
    stops: [Mover; 4],
}

impl Default for ClearGround {
    fn default() -> Self {
        Self {
            bits: Vec::new(),
            size: Cell::ZERO,
            under_bodies: OrderedMap::new(),
            built_from: None,
            stops: [
                Mover::of(Mover::CLOSED),
                Mover::of(Mover::CLOSED | Mover::SOFT_SEALS | Mover::WALKER_GROUND),
                Mover::in_a_lane(true, Mover::CLOSED),
                Mover::in_a_lane(false, Mover::CLOSED),
            ],
        }
    }
}

impl ClearGround {
    /// The number of a walker among the kinds, beside those of a car in `base::crowd_numbers`.
    pub const WALKER: i64 = 1;
    fn line_of(&self, tile: Cell) -> Option<usize> {
        let is_on_it = tile.x >= 0 && tile.y >= 0 && tile.x < self.size.x && tile.y < self.size.y;
        is_on_it.then(|| usize::try_from(tile.y * self.size.x + tile.x).expect("both are above 0"))
    }

    /// The ground round each body that came or went, those that touch taken together: also of one that came where another
    /// stands.
    fn changed_since(&self, city: CityNow<'_>) -> Vec<CellRect> {
        let (before, now) = (&self.under_bodies, city.obstructed_tiles());
        let came = now
            .iter()
            .filter(|(tile, bodies)| before.get(tile) != Some(*bodies));
        let went = before.iter().filter(|(tile, _)| !now.has(tile));
        let wide = i32::try_from(city.map.lattice().widest_street()).expect("a street is narrow");
        let mut around: Vec<CellRect> = Vec::new();
        for (tile, _) in came.chain(went) {
            let its = CellRect::at(*tile, Cell::ONE).grow(wide);
            match around.iter_mut().find(|other| other.has_cell(*tile)) {
                Some(other) => *other = other.merge(its),
                None => around.push(its),
            }
        }
        around
    }

    fn work_out(&self, city: CityNow<'_>, tile: Cell) -> u8 {
        let [closed, walker, car_up, car_across] = self.stops;
        let is_street_nothing_lies_on = city.in_bounds(tile)
            && !city.is_cut_off(tile)
            && city.is_street(tile)
            && city.passable(tile, closed)
            && !city.is_held_at(tile);
        if !is_street_nothing_lies_on {
            return 0;
        }
        let mut bits = 0;
        if city.passable(tile, walker) {
            bits |= Self::WALKER;
        }
        if city.passable(tile, car_up) && city.map.is_driveable_at(true, tile) {
            bits |= crowd_numbers::CAR_VERTICAL;
        }
        if city.passable(tile, car_across) && city.map.is_driveable_at(false, tile) {
            bits |= crowd_numbers::CAR_HORIZONTAL;
        }
        u8::try_from(bits).expect("three bits")
    }
}

impl ClearRuns for ClearGround {
    fn refresh(&mut self, city: CityNow<'_>) {
        let now = (city.day_record_version(), city.obstruction_version());
        if self.built_from == Some(now) {
            return;
        }
        let size = city.size_in_tiles();
        let is_the_same_day =
            self.size == size && self.built_from.is_some_and(|(the_day, _)| the_day == now.0);
        let changed = if is_the_same_day {
            self.changed_since(city)
        } else {
            Vec::new()
        };
        if !changed.is_empty() {
            for around in changed {
                for tile in around.cells() {
                    if let Some(line) = self.line_of(tile) {
                        self.bits[line] = self.work_out(city, tile);
                    }
                }
            }
        } else {
            self.size = size;
            let across = 0..size.x;
            let tiles = (0..size.y).flat_map(|y| across.clone().map(move |x| Cell::new(x, y)));
            self.bits = tiles.map(|tile| self.work_out(city, tile)).collect();
        }
        self.under_bodies = city.obstructed_tiles().clone();
        self.built_from = Some(now);
    }

    fn clear_run(&self, kind: i64, from: Cell, step: Cell, limit: u32) -> u32 {
        let mut at = from;
        for run in 0..limit {
            at += step;
            let is_clear = self
                .line_of(at)
                .is_some_and(|line| i64::from(self.bits[line]) & kind != 0);
            if !is_clear {
                return run;
            }
        }
        limit
    }
}

#[cfg(test)]
mod tests;
