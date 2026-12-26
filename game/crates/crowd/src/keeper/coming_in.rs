//! Which streets a shot's field comes to, and where on them its walkers are owed a seat. Replaces
//! `src/crowd/streets_coming_in.gd`.

use crate::walkers::Field;
use base::floats::{clampf, maxf, minf};
use base::{Cell, OrderedMap, Random, TileType};
use facts::{CityNow, CrowdLanes, WorldMap};
use ports::{CrowdField, Seat};

#[cfg(test)]
mod tests;

#[derive(Clone, Debug)]
pub struct StreetsComingIn {
    walkers: i64,
    draws: Random,
    /// The first and last corridor the field had, across and up; and from where to where along them.
    corridors: [(i64, i64); 2],
    bounds: [(f64, f64); 2],
    weights: OrderedMap<(bool, i64), f64>,
    /// How many tiles of a corridor a walker may stand on, up to each.
    open: OrderedMap<(bool, i64), Vec<i64>>,
}

impl StreetsComingIn {
    pub fn new(walkers: i64, draws: Random) -> Self {
        Self {
            walkers,
            draws,
            corridors: [(0, -1); 2],
            bounds: [(0.0, 0.0); 2],
            weights: OrderedMap::new(),
            open: OrderedMap::new(),
        }
    }

    /// One seat for each walker owed to what the field has come over since this was asked last: a corridor new to it in its
    /// whole length, one it had at its two ends.
    pub fn owed(&mut self, city: CityNow<'_>, field: &Field) -> Vec<Seat> {
        let mut found = Vec::new();
        for runs_up in [false, true] {
            let axis = usize::from(runs_up);
            let (had, covered) = (self.corridors[axis], self.bounds[axis]);
            let corridors = field.corridors_in_the_box(runs_up);
            let bounds = field.along_bounds(runs_up);
            // The old game keeps both ends in a place, of 32 bits, and so does what it has covered.
            let bounds = (f64::from(bounds.0 as f32), f64::from(bounds.1 as f32));
            self.corridors[axis] = corridors;
            self.bounds[axis] = bounds;
            if bounds.1 <= bounds.0 {
                continue;
            }
            for corridor in corridors.0..=corridors.1 {
                let street = (runs_up, corridor);
                if corridor < had.0 || corridor > had.1 {
                    self.owe(&mut found, city, field, street, bounds);
                    continue;
                }
                let before = (bounds.0, minf(bounds.1, covered.0));
                let after = (maxf(bounds.0, covered.1), bounds.1);
                self.owe(&mut found, city, field, street, before);
                self.owe(&mut found, city, field, street, after);
            }
        }
        found
    }

    pub fn roll_a_seed(&mut self) -> i64 {
        self.draws.randi()
    }

    fn owe(
        &mut self,
        found: &mut Vec<Seat>,
        city: CityNow<'_>,
        field: &Field,
        street: (bool, i64),
        along: (f64, f64),
    ) {
        // The old game keeps both ends in a place, of 32 bits.
        let along = (f64::from(along.0 as f32), f64::from(along.1 as f32));
        if along.1 <= along.0 {
            return;
        }
        let around = (along.0 + along.1) * 0.5;
        let count =
            self.walkers_a_tile(city, field, street, around) * self.open_tiles(city, street, along);
        let one_more = i64::from(self.draws.randf() < count % 1.0);
        for _ in 0..(count.floor() as i64 + one_more) {
            found.push(Seat {
                runs_up: street.0,
                corridor: street.1,
                along,
                is_under_a_cut: false,
            });
        }
    }

    /// How many walkers of the day's number a tile of this street has, by how busy it is among those around it.
    fn walkers_a_tile(
        &mut self,
        city: CityNow<'_>,
        field: &Field,
        street: (bool, i64),
        around: f64,
    ) -> f64 {
        let reach = f64::from(field.half_extent() as f32);
        let around = f64::from(around as f32);
        let ends = (
            f64::from((around - reach) as f32),
            f64::from((around + reach) as f32),
        );
        let open = self.open_tiles(city, street, ends);
        if open <= 0.0 {
            return 0.0;
        }
        let (runs_up, corridor) = street;
        let middle = city.map.lattice().streets(runs_up).middle_px(corridor);
        let (first, last) = field.corridors(runs_up, Some(middle));
        let mut busy = 0.0;
        for other in first..=last {
            busy += self.busyness(city, (runs_up, other));
        }
        0.5 * self.walkers as f64 * self.busyness(city, street) / busy / open
    }

    fn open_tiles(&mut self, city: CityNow<'_>, street: (bool, i64), along: (f64, f64)) -> f64 {
        let open = self
            .open
            .get_or_insert_with(street, || Self::count_the_open_tiles(city, street));
        Self::open_before(city, open, street.0, along.1)
            - Self::open_before(city, open, street.0, along.0)
    }

    fn open_before(city: CityNow<'_>, open: &[i64], runs_up: bool, along: f64) -> f64 {
        let crossing = city.map.lattice().cross_streets(runs_up);
        let last = open.len() as i64 - 2;
        let tile = crossing.coordinate_at(along).max(0).min(last);
        let from = crossing.px_of(tile);
        let part = clampf((along - from) / (crossing.px_of(tile + 1) - from), 0.0, 1.0);
        let line = usize::try_from(tile).expect("a street has a tile");
        open[line] as f64 + part * (open[line + 1] - open[line]) as f64
    }

    fn count_the_open_tiles(city: CityNow<'_>, (runs_up, corridor): (bool, i64)) -> Vec<i64> {
        let from = city.map.lattice().streets(runs_up).start_of(corridor);
        let size = city.size_in_tiles();
        let tiles = i64::from(if runs_up { size.y } else { size.x });
        let mut open = vec![0];
        let mut so_far = 0;
        for tile in 0..tiles {
            let lanes = CrowdLanes::walkable_offsets(city.map, runs_up, corridor, tile);
            let is_open = lanes.iter().any(|lane| {
                let (across, along) = ((from + lane) as i32, tile as i32);
                let at = if runs_up {
                    Cell::new(across, along)
                } else {
                    Cell::new(along, across)
                };
                city.is_street(at) && city.tile_at(at) != TileType::Road
            });
            so_far += i64::from(is_open);
            open.push(so_far);
        }
        open
    }

    fn busyness(&mut self, city: CityNow<'_>, street: (bool, i64)) -> f64 {
        *self.weights.get_or_insert_with(street, || {
            CrowdLanes::busyness_for(city.map, street.0, street.1, false)
        })
    }
}
