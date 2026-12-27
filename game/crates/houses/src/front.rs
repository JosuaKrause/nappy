//! The front of one house, put together from the kit's parts: which part is laid where, in the order they cover each other.
//! Replaces `src/city/house_front.gd`.
//!
//! [`crate::house::House`] chooses what its front has and hands it over; this knows how a front is laid and nothing of why a
//! house has what it has. Places are measured from the front's foot, the west end of the wall's ground line.
//!
//! **The order:** the bricks, the stone at the foot, a band at each floor's line, the rain pipes, the dark line down each side,
//! the whole windows, what is carved in a public building's wall, the roof's ledge with its shade on them; then what stands out
//! farther than the ledge or stains it, from the burnt windows to the ground floor's doors and shops; what is pasted and
//! sprayed on the ground floor; and the fire escapes before all of it. A public building's smooth stone lies on the bricks,
//! with its own foot and its own line over it in place of the band there, and the stone round a window right after that window.

use crate::laid::Laid;
use crate::stone::Stone;
use base::{Cell, Color, FrontGrid, Vec2};
use rows::city_kit::{self, Part, StoneStrip, Strip};

/// How many bays and floors the bricks' picture covers.
const BRICK_BAYS: i64 = 4;
const BRICK_FLOORS: i64 = 3;

/// What a house's front has.
#[derive(Clone, Debug)]
pub(crate) struct Front<'a> {
    pub(crate) grid: FrontGrid,
    pub(crate) width: f64,
    pub(crate) floors: i64,
    /// The floors under this one lie behind another house's roof, so no wall is laid there.
    pub(crate) from_floor: i64,
    pub(crate) color: Color,
    pub(crate) burnt: bool,
    /// The stretches of the wall's head with a ledge, each its west and its east end.
    pub(crate) ledge: Vec<Vec2>,
    /// The ends with a rain pipe down them, `false` for the west one.
    pub(crate) pipes: Vec<bool>,
    /// By bay and floor.
    pub(crate) windows: Vec<(Cell, Part)>,
    /// What the ground floor has besides windows, each by its first bay.
    pub(crate) ground_floor: Vec<(i64, Part)>,
    pub(crate) stone: Option<&'a Stone>,
    /// What is pasted and sprayed on the ground floor, in the order it is laid.
    pub(crate) on_the_wall: Vec<Laid>,
    /// Each fire escape by its first bay, its pieces from the lowest landing up.
    pub(crate) escapes: Vec<(i64, Vec<Part>)>,
}

impl Front<'_> {
    /// Every part of the front, in the order it is laid.
    pub(crate) fn laid(&self) -> Vec<Laid> {
        let mut found = Vec::new();
        self.lay_the_wall(&mut found);
        self.lay_the_windows(&mut found, false);
        if let Some(stone) = self.stone {
            found.extend(stone.in_the_wall(self.burnt));
        }
        let is_notched = self.stone.is_some_and(Stone::is_notched);
        let edge = if is_notched {
            Strip::Notched
        } else {
            Strip::Ledge
        };
        let wide = self.grid.bay_width();
        for stretch in &self.ledge {
            for bay in 0..self.bays_begun() {
                let west = bay as f64 * wide;
                if west < stretch.y() && west + wide > stretch.x() {
                    let part = city_kit::strip(edge, self.burnt, bay);
                    found.push(Laid::new(part, self.on_floor(bay, self.floors), *stretch));
                }
            }
        }
        self.lay_the_windows(&mut found, true);
        if let Some(stone) = self.stone {
            found.extend(stone.on_the_ledge(self.burnt));
        }
        for (bay, part) in &self.ground_floor {
            found.push(self.one(part.clone(), self.on_floor(*bay, 0)));
        }
        found.extend(self.on_the_wall.iter().cloned());
        found.extend(self.standing_out());
        found
    }

    /// The fire escapes' pieces, in the order they are laid: what a fire in the windows burns behind.
    pub(crate) fn standing_out(&self) -> Vec<Laid> {
        let mut found = Vec::new();
        for (bay, pieces) in &self.escapes {
            for (level, piece) in (1..).zip(pieces) {
                found.push(self.one(piece.clone(), self.on_floor(*bay, level)));
            }
        }
        found
    }

    /// How many bays the wall is wide, a part of one counted whole.
    fn bays_begun(&self) -> i64 {
        (self.width / self.grid.bay_width()).ceil() as i64
    }

    fn lay_the_wall(&self, found: &mut Vec<Laid>) {
        let bays = self.bays_begun();
        for level in (self.from_floor..self.floors).step_by(BRICK_FLOORS as usize) {
            for bay in (0..bays).step_by(BRICK_BAYS as usize) {
                let floors = BRICK_FLOORS.min(self.floors - level);
                found.push(
                    self.one(city_kit::bricks(), self.on_floor(bay, level))
                        .tinted(self.color)
                        .no_higher_than(floors as f64 * self.grid.floor_height()),
                );
            }
        }
        self.lay_smooth_stone(found, bays);
        for bay in 0..bays {
            if self.from_floor == 0 {
                let foot = city_kit::strip(Strip::Foot, self.burnt, 0);
                self.on_bricks(found, foot, bay, 0);
            }
            for level in self.from_floor.max(1)..self.floors {
                let band = city_kit::strip(Strip::Band, self.burnt, bay + level);
                self.on_bricks(found, band, bay, level - 1);
            }
        }
        for level in self.from_floor..self.floors {
            for east in &self.pipes {
                if level > 0 || !self.a_shop_is_at_the_end(*east) {
                    let pipe = city_kit::pipe(level == 0, self.burnt);
                    self.lay_at_the_end(found, pipe, *east, level);
                }
            }
            for east in [false, true] {
                self.lay_at_the_end(found, city_kit::edge(), east, level);
            }
        }
        self.lay_the_stones_foot(found, bays);
    }

    /// The floors of smooth stone, and at the uppermost of them the line where the brick begins.
    fn lay_smooth_stone(&self, found: &mut Vec<Laid>, bays: i64) {
        let Some((stone, stretches)) = self.smooth_stone() else {
            return;
        };
        for stretch in stretches {
            for level in 0..stone.stone_floors() {
                for bay in (0..bays).step_by(BRICK_BAYS as usize) {
                    let part = city_kit::smooth_stone(self.burnt);
                    self.on_stone(found, part, bay, level, stretch);
                }
            }
            for bay in 0..bays {
                let line = city_kit::stone_strip(stone.line_over_the_stone(), self.burnt);
                self.on_stone(found, line, bay, stone.stone_floors() - 1, stretch);
            }
        }
    }

    /// The stones of its corners and, after them, its round foot, which stands out farther and runs on under them.
    fn lay_the_stones_foot(&self, found: &mut Vec<Laid>, bays: i64) {
        let Some((stone, stretches)) = self.smooth_stone() else {
            return;
        };
        for stretch in stretches {
            if stone.has_corner_stones() {
                for level in 0..stone.stone_floors() {
                    for east in [false, true] {
                        let part = city_kit::corner_stones(east, self.burnt);
                        self.lay_at_the_end(found, part, east, level);
                    }
                }
            }
            for bay in 0..bays {
                let foot = city_kit::stone_strip(StoneStrip::RoundFoot, self.burnt);
                self.on_stone(found, foot, bay, 0, stretch);
            }
        }
    }

    fn smooth_stone(&self) -> Option<(&Stone, Vec<Vec2>)> {
        let stone = self.stone.filter(|stone| stone.stone_floors() > 0)?;
        Some((stone, stone.stone_stretches()))
    }

    /// Lays `part` from `bay` on, on floor `level`, as much of it as lies in `stretch`.
    fn on_stone(&self, found: &mut Vec<Laid>, part: Part, bay: i64, level: i64, stretch: Vec2) {
        let at = self.on_floor(bay, level);
        let end = at.x() + part.bays() as f64 * self.grid.bay_width();
        if at.x() < stretch.y() && end > stretch.x() {
            found.push(Laid::new(part, at, stretch));
        }
    }

    /// Lays `part` in `bay` on floor `level`, but where the wall there is smooth stone.
    fn on_bricks(&self, found: &mut Vec<Laid>, part: Part, bay: i64, level: i64) {
        if let Some((stone, stretches)) = self.smooth_stone()
            && level < stone.stone_floors()
        {
            let middle = self.grid.width_of(bay) + 1.0;
            let is_on = |stretch: &Vec2| middle > stretch.x() && middle < stretch.y();
            if stretches.iter().any(is_on) {
                return;
            }
        }
        found.push(self.one(part, self.on_floor(bay, level)));
    }

    fn lay_at_the_end(&self, found: &mut Vec<Laid>, part: Part, east: bool, level: i64) {
        let along = part.at_the_end(east, self.width);
        let at = Vec2::new(along, -level as f64 * self.grid.floor_height());
        found.push(self.one(part, at));
    }

    /// Whether the ground floor's part at one end of the house is two bays wide: a pipe ends on its roof.
    fn a_shop_is_at_the_end(&self, east: bool) -> bool {
        self.ground_floor.iter().any(|(bay, part)| {
            let is_at_it = if east {
                self.grid.width_of(bay + part.bays()) >= self.width
            } else {
                *bay == 0
            };
            part.bays() > 1 && is_at_it
        })
    }

    fn lay_the_windows(&self, found: &mut Vec<Laid>, over_the_ledge: bool) {
        for (window, part) in &self.windows {
            if part.goes_over_the_ledge() != over_the_ledge {
                continue;
            }
            let by = self
                .stone
                .map(|stone| stone.shift_of_a_window(*window))
                .unwrap_or_default();
            let at = self.on_floor(i64::from(window.x), i64::from(window.y)) + by;
            found.push(self.one(part.clone(), at));
            let round_it = self
                .stone
                .and_then(|stone| stone.surround_at(*window, self.burnt));
            found.extend(round_it.map(|round_it| self.one(round_it, at)));
        }
    }

    fn one(&self, part: Part, at: Vec2) -> Laid {
        Laid::new(part, at, Vec2::new(0.0, self.width))
    }

    /// Where the west end of a bay meets the line of a floor.
    fn on_floor(&self, bay: i64, level: i64) -> Vec2 {
        Vec2::new(
            bay as f64 * self.grid.bay_width(),
            -level as f64 * self.grid.floor_height(),
        )
    }
}

#[cfg(test)]
mod tests;
