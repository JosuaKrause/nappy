//! Where she can walk back to from a barrier she is pressed against.
//!
//! Replaces `src/player/hints/way_back.gd`.

use crate::shut_streets::{is_shut, shuts_its_street};
use base::Cell;
use facts::{CityNow, WorldMap};

/// Where a tile is in no junction box.
pub(crate) const NO_BOX: Cell = Cell::new(-1, -1);

/// **Which of the four screen steps leads from where she stands to ground she can walk and that is no other
/// barrier**, or none. **Back is the street she last walked that the day has not shut.**
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct WayBack {
    her: Option<Cell>,
    street: Option<Cell>,
}

impl WayBack {
    /// Keeps where she stands, and the tile as the last one on an open street when it is one.
    pub(crate) fn walked(&mut self, city: CityNow<'_>, tile: Cell) {
        if self.her == Some(tile) {
            return;
        }
        self.her = Some(tile);
        if city.map.street_runs_along(tile) != Cell::ZERO && !is_shut(city, tile) {
            self.street = Some(tile);
        }
    }

    /// The way back from where she stands for the barrier on `barrier`; zero where there is none.
    pub(crate) fn from(&self, city: CityNow<'_>, barrier: Cell) -> Cell {
        let along = city.map.street_runs_along(barrier);
        let Some(her) = self.her else {
            return Cell::ZERO;
        };
        if along == Cell::ZERO {
            return Cell::ZERO;
        }
        if city.map.street_runs_along(her) != Cell::ZERO {
            return along_its_street(city, her, barrier, along);
        }
        let in_box = city.junction_box_at(her);
        let Some(street) = self.street else {
            return Cell::ZERO;
        };
        if in_box == NO_BOX || !stands_against(city, barrier, along, in_box) {
            return Cell::ZERO;
        }
        arm_from(city, street, in_box)
    }
}

/// She stands on the barrier's own street, on another row of it.
fn along_its_street(city: CityNow<'_>, her: Cell, barrier: Cell, along: Cell) -> Cell {
    if city.map.street_runs_along(her) != along
        || cross_start(city, her, along) != cross_start(city, barrier, along)
    {
        return Cell::ZERO;
    }
    let gap = along_of(her, along) - along_of(barrier, along);
    if gap == 0 {
        return Cell::ZERO;
    }
    let toward = gap.signum();
    let step = along * Cell::new(toward, toward);
    let mut tile = barrier;
    for _ in 0..gap.abs() - 1 {
        tile += step;
        if city.junction_box_at(tile) != NO_BOX {
            return Cell::ZERO;
        }
    }
    if clear_to_the_box(city, her, step) {
        step
    } else {
        Cell::ZERO
    }
}

/// Whether nothing that shuts the street lies on her row or between her and the junction box along `step`: a fence
/// on her own row, in another lane, is the next barrier too.
fn clear_to_the_box(city: CityNow<'_>, her: Cell, step: Cell) -> bool {
    let along = Cell::new(step.x.abs(), step.y.abs());
    let first = cross_start(city, her, along);
    let lattice = city.map.lattice();
    let width = lattice.streets(along.y != 0).width();
    let mut tile = her;
    for _ in 0..lattice.cross_streets(along.y != 0).period() {
        if city.junction_box_at(tile) != NO_BOX {
            return true;
        }
        for across in 0..width {
            let cross = first + i32::try_from(across).expect("a street is a few tiles wide");
            let at = if along == Cell::DOWN {
                Cell::new(cross, tile.y)
            } else {
                Cell::new(tile.x, cross)
            };
            if city.today.is_closed(at) || (city.is_obstructed(at) && shuts_its_street(city, at)) {
                return false;
            }
        }
        tile += step;
    }
    false
}

/// Whether the barrier stands on the first row of an arm of `in_box`.
fn stands_against(city: CityNow<'_>, barrier: Cell, along: Cell, in_box: Cell) -> bool {
    city.junction_box_at(barrier + along) == in_box
        || city.junction_box_at(barrier - along) == in_box
}

/// The step from `in_box` out along the street `tile` is on, when that street is an arm of it.
fn arm_from(city: CityNow<'_>, tile: Cell, in_box: Cell) -> Cell {
    let along = city.map.street_runs_along(tile);
    let period = city.map.lattice().cross_streets(along.y != 0).period();
    for way in [-1, 1] {
        let step = along * Cell::new(way, way);
        let mut at = tile;
        for _ in 0..period {
            at += step;
            let found = city.junction_box_at(at);
            if found == NO_BOX {
                continue;
            }
            if found == in_box {
                return -step;
            }
            break;
        }
    }
    Cell::ZERO
}

/// The coordinate across the street its corridor starts at.
fn cross_start(city: CityNow<'_>, tile: Cell, along: Cell) -> i32 {
    let offsets = city.corridor_offsets(tile);
    if along == Cell::DOWN {
        tile.x - offsets.x
    } else {
        tile.y - offsets.y
    }
}

/// The coordinate of `tile` along the street.
fn along_of(tile: Cell, along: Cell) -> i32 {
    if along == Cell::DOWN { tile.y } else { tile.x }
}

#[cfg(test)]
mod tests;
