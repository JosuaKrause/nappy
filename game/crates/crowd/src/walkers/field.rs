//! The patch of city round her the crowd lives in: `ports::CrowdField`. Replaces `src/crowd/crowd_field.gd`.

use base::{Cell, CellRect, OrderedSet, Rect, StreetLattice, Vec2, tuning};
use facts::{CityMap, CityNow, CrowdLanes, WorldMap};
use ports::{CrowdField, StretchEnd};

#[derive(Clone, Debug)]
pub struct Field {
    lattice: StreetLattice,
    extent: Vec2,
    center: Vec2,
    radius: f64,
    /// Where nobody can have left the field, for one look that settles nearly everybody.
    inside: Rect,
    looks_at: Vec2,
    is_city_view: bool,
    outruns_its_walkers: bool,
    walkers_uniformly: bool,
    stretch: Rect,
    ends: Vec<StretchEnd>,
}

impl Field {
    pub fn new(map: &CityMap) -> Self {
        let lattice = map.lattice().clone();
        let extent = lattice.grid().start_of(lattice.map_tiles());
        let mut field = Self {
            lattice,
            extent,
            center: Vec2::ZERO,
            radius: tuning::CROWD_FIELD_RADIUS,
            inside: Rect::default(),
            looks_at: Vec2::ZERO,
            is_city_view: false,
            outruns_its_walkers: false,
            walkers_uniformly: false,
            stretch: Rect::default(),
            ends: Vec::new(),
        };
        field.lie_round(Vec2::ZERO);
        field
    }

    /// The streets that lie between two places across them, the first of them whole: what a shot's field comes to.
    pub fn streets_between(&self, runs_up: bool, from: f64, to: f64) -> (i64, i64) {
        let street = self.lattice.streets(runs_up);
        let mut first = street.index_at_px(from);
        if from >= street.end_px(first) {
            first += 1;
        }
        (
            first.max(0),
            street.index_at_px(to).min(Self::last_corridor(runs_up)),
        )
    }
    pub fn corridors_in_the_box(&self, runs_up: bool) -> (i64, i64) {
        let here = if runs_up {
            self.center.x()
        } else {
            self.center.y()
        };
        self.streets_between(runs_up, here - self.radius, here + self.radius)
    }

    fn last_corridor(runs_up: bool) -> i64 {
        let blocks = tuning::CITY_BLOCKS;
        CrowdLanes::corridor_count(i64::from(if runs_up { blocks.x } else { blocks.y })) - 1
    }

    fn lie_round(&mut self, at: Vec2) {
        self.looks_at = at;
        if self.stretch.has_area() {
            self.center = self.stretch.center();
            let size = self.stretch.size;
            self.radius = size.x().max(size.y()) * 0.5 + tuning::TILE_SIZE as f64;
        } else if self.is_city_view {
            self.center = self.extent * 0.5;
            self.radius = self.extent.x().max(self.extent.y()) * 0.5;
        } else {
            self.center = at;
            self.radius = self.grown_for(at);
        }
        let half = Vec2::new(self.radius, self.radius);
        let around = Rect::at(self.center - half, half * 2.0);
        let land = around.intersection(Rect::at(Vec2::ZERO, self.extent));
        self.inside = if land.size.x() > 2.0 && land.size.y() > 2.0 {
            land.grow(-1.0)
        } else {
            Rect::default()
        };
    }

    /// Its half side where the city ends beside it: as much city in it as anywhere else.
    fn grown_for(&self, at: Vec2) -> f64 {
        let side = tuning::CROWD_FIELD_RADIUS * 2.0;
        let want = side * side;
        let mut grown = tuning::CROWD_FIELD_RADIUS;
        for _ in 0..3 {
            let area = self.city_area(at, grown);
            if area <= 0.0 || area >= want {
                break;
            }
            grown *= (want / area).sqrt();
        }
        grown
    }
    fn city_area(&self, at: Vec2, half: f64) -> f64 {
        let across = self.extent.x().min(at.x() + half) - (at.x() - half).max(0.0);
        let down = self.extent.y().min(at.y() + half) - (at.y() - half).max(0.0);
        across.max(0.0) * down.max(0.0)
    }

    fn ends_of(&self, city: CityNow<'_>) -> Vec<StretchEnd> {
        let mut ends = Vec::new();
        let mut seen = OrderedSet::new();
        for tile in CellRect::at(Cell::ZERO, city.size_in_tiles()).cells() {
            if !city.map.in_stretch(tile) {
                continue;
            }
            for runs_up in [true, false] {
                let (across, along) = if runs_up {
                    (i64::from(tile.x), i64::from(tile.y))
                } else {
                    (i64::from(tile.y), i64::from(tile.x))
                };
                if self.lattice.streets(runs_up).offset_at(across) < 0 {
                    continue;
                }
                let step = if runs_up { Cell::DOWN } else { Cell::RIGHT };
                let junction = self.lattice.cross_streets(runs_up).width();
                for outward in [-1, 1] {
                    if !city.is_cut_off(tile + step * outward) {
                        continue;
                    }
                    let runs_on = (1..=junction + 1)
                        .take_while(|run| {
                            let run = i32::try_from(*run).expect("a street's width");
                            city.map.in_stretch(tile - step * outward * run)
                        })
                        .count();
                    if (runs_on as i64) < junction {
                        continue;
                    }
                    let corridor = self.lattice.streets(runs_up).index_at(across);
                    if seen.insert((runs_up, corridor, along, -outward)) {
                        ends.push(StretchEnd {
                            runs_up,
                            corridor,
                            along,
                            inward: f64::from(-outward),
                        });
                    }
                }
            }
        }
        ends
    }
}

impl CrowdField for Field {
    fn center_on(&mut self, _city: CityNow<'_>, at: Vec2) {
        self.lie_round(at);
    }
    fn use_city_view(&mut self, is_on: bool) {
        self.is_city_view = is_on;
    }
    fn use_uniform_walkers(&mut self, is_on: bool) {
        self.walkers_uniformly = is_on;
    }
    fn outrun_the_walkers(&mut self, is_on: bool) {
        self.outruns_its_walkers = is_on;
    }
    fn use_stretch(&mut self, city: CityNow<'_>) {
        let tiles = CellRect::at(Cell::ZERO, city.size_in_tiles()).cells();
        let kept = tiles.filter(|tile| city.map.in_stretch(*tile));
        let all = kept.fold(CellRect::default(), |all, tile| {
            let its = CellRect::at(tile, Cell::ONE);
            if all.has_area() { all.merge(its) } else { its }
        });
        self.stretch = city.tile_rect_to_world(all);
        self.ends = self.ends_of(city);
        self.lie_round(self.looks_at);
    }
    fn is_city_view(&self) -> bool {
        self.is_city_view
    }
    fn weighs_walkers_uniformly(&self) -> bool {
        self.walkers_uniformly
    }
    fn outruns_its_walkers(&self) -> bool {
        self.outruns_its_walkers
    }
    fn has_stretch(&self) -> bool {
        self.stretch.has_area()
    }
    fn ends_of_the_stretch(&self) -> &[StretchEnd] {
        &self.ends
    }
    fn center(&self) -> Vec2 {
        self.center
    }
    fn half_extent(&self) -> f64 {
        self.radius
    }
    fn looks_at(&self) -> Vec2 {
        if self.has_stretch() {
            self.looks_at
        } else {
            self.center
        }
    }
    fn has_left(&self, at: Vec2) -> bool {
        let off = (at - self.center).abs();
        off.x().max(off.y()) > self.radius + self.lattice.widest_street_px()
    }
    fn well_inside(&self) -> Rect {
        self.inside
    }
    fn along_bounds(&self, runs_up: bool) -> (f64, f64) {
        let (here, limit) = if runs_up {
            (self.center.y(), self.extent.y())
        } else {
            (self.center.x(), self.extent.x())
        };
        ((here - self.radius).max(0.0), limit.min(here + self.radius))
    }
    fn corridors(&self, runs_up: bool, here: Option<f64>) -> (i64, i64) {
        let here = here.unwrap_or(if runs_up {
            self.center.x()
        } else {
            self.center.y()
        });
        let street = self.lattice.streets(runs_up);
        let last = Self::last_corridor(runs_up);
        let within = |place: f64| street.index_at_px(place).max(0).min(last);
        (within(here - self.radius), within(here + self.radius))
    }
}

#[cfg(test)]
mod tests;
