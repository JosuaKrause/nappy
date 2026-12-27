//! The lanes no car can get out of today. Replaces `src/crowd/crowd_pockets.gd`.

use base::{Cell, CellRect, Rect, Vec2};
use facts::{CityNow, WorldMap};
use ports::Pockets;

#[cfg(test)]
mod tests;

#[derive(Clone, Debug, Default)]
pub struct CrowdPockets {
    /// By tile, row by row: whether it is in a pocket. Built anew only when the day's record has changed.
    is_in_one: Vec<bool>,
    /// The ground round all of them, for a quick no.
    round_them: Rect,
    size: Cell,
    built_from: Option<i64>,
}

/// A tile while the lanes are gone over.
#[derive(Clone, Copy, PartialEq)]
enum Lane {
    None,
    Open,
    Seen,
}

impl CrowdPockets {
    pub fn refresh(&mut self, city: CityNow<'_>) {
        let (version, size) = (city.day_record_version(), city.size_in_tiles());
        if self.built_from == Some(version) && self.size == size {
            return;
        }
        self.built_from = Some(version);
        self.size = size;
        self.is_in_one = Self::flood(city);
        let all = CellRect::at(Cell::ZERO, size).cells();
        let theirs = all.filter(|tile| self.holds(*tile));
        let round = theirs.fold(CellRect::default(), |round, tile| {
            let its = CellRect::at(tile, Cell::ONE);
            if round.has_area() {
                round.merge(its)
            } else {
                its
            }
        });
        self.round_them = city.tile_rect_to_world(round);
    }

    /// The lanes that lead to no second junction: a car in one has nowhere to come from and nowhere to go.
    fn flood(city: CityNow<'_>) -> Vec<bool> {
        let size = city.size_in_tiles();
        let whole = CellRect::at(Cell::ZERO, size);
        let line_of = |tile: Cell| {
            let is_on_it = whole.has_cell(tile);
            is_on_it.then(|| usize::try_from(tile.y * size.x + tile.x).expect("both are above 0"))
        };
        let mut lanes: Vec<Lane> = Vec::with_capacity(whole.area().max(0) as usize);
        for y in 0..size.y {
            for x in 0..size.x {
                let is_one = Self::is_a_lane(city, Cell::new(x, y));
                lanes.push(if is_one { Lane::Open } else { Lane::None });
            }
        }
        let holds = city.today.held_streets();
        for street in holds.keys() {
            if holds.is_crossable(street) {
                continue;
            }
            if let Some(segment) = city.map.street_network().by_key(street) {
                for tile in segment.tile_rect().cells() {
                    if let Some(line) = line_of(tile) {
                        lanes[line] = Lane::None;
                    }
                }
            }
        }
        for &tile in city.today.closed_tile_set().iter() {
            if let Some(line) = line_of(tile) {
                lanes[line] = Lane::None;
            }
        }

        let mut pockets = vec![false; lanes.len()];
        let mut queue: Vec<Cell> = Vec::new();
        for y in 0..size.y {
            for x in 0..size.x {
                let start = Cell::new(x, y);
                let line = line_of(start).expect("it is on the map");
                if lanes[line] != Lane::Open {
                    continue;
                }
                lanes[line] = Lane::Seen;
                queue.clear();
                queue.push(start);
                let mut first = None;
                let mut leads_out = false;
                let mut head = 0;
                while let Some(&tile) = queue.get(head) {
                    head += 1;
                    let junction = city.map.lattice().junction_at(tile);
                    if junction.x >= 0 {
                        leads_out |= *first.get_or_insert(junction) != junction;
                    }
                    for step in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
                        if let Some(line) = line_of(tile + step)
                            && lanes[line] == Lane::Open
                        {
                            lanes[line] = Lane::Seen;
                            queue.push(tile + step);
                        }
                    }
                }
                if !leads_out {
                    for line in queue.iter().filter_map(|tile| line_of(*tile)) {
                        pockets[line] = true;
                    }
                }
            }
        }
        pockets
    }

    fn is_a_lane(city: CityNow<'_>, tile: Cell) -> bool {
        // Only the streets that run up are asked whether a car may drive there, as in the old game.
        if !city.is_street(tile) || !city.map.is_driveable_at(true, tile) {
            return false;
        }
        let offsets = city.map.corridor_offsets(tile);
        match (offsets.x >= 0, offsets.y >= 0) {
            (true, true) => true,
            (false, false) => false,
            (is_up, _) => {
                let offset = if is_up { offsets.x } else { offsets.y };
                let street = city.map.lattice().streets(is_up);
                street.is_road(i64::from(offset))
            }
        }
    }
}

impl Pockets for CrowdPockets {
    fn may_hold(&self, place: Vec2) -> bool {
        self.round_them.has_point(place)
    }
    fn holds(&self, tile: Cell) -> bool {
        if !CellRect::at(Cell::ZERO, self.size).has_cell(tile) {
            return false;
        }
        let line = usize::try_from(tile.y * self.size.x + tile.x).expect("both are above 0");
        self.is_in_one.get(line) == Some(&true)
    }
}
