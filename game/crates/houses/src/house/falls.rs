//! A wall of a house that falls into the street before it: which of its walls can, about which pier its front can, and what is
//! left of the house while the heap lies there. Replaces the falls of `src/city/building.gd`, `_add_the_falls_of` of
//! `src/city/city_fronts.gd` and `src/city/fallen_wall.gd`.
//!
//! **The heap is no part of it**, only the house: the gap in its roof's side or back edge, or its front open floor by floor with
//! empty windows beside the break. The houses say which walls can fall ([`rows::WallFall`]), what shuts a street with one asks
//! for it, and the dawn tells which house lost one.

use super::{Condition, House};
use crate::roof_units::TILE;
use base::{BlockPurpose, Color, Rect, StreetId, Vec2, floats, palette};
use facts::FallPlaces;
use rows::WallFall;
use rows::city_kit::{self, WindowLook};
use rows::wall_fall::{HALF_A_GAP, Wall};

/// The most floors there is an open front for, and at which a torn edge reaches from the gap of a side wall down to its heap.
/// The gap of a back wall says nothing of how high the house is, so one of any height can lose that one.
const MOST_FLOORS: i64 = 3;
/// The floors at which the gap of a side wall and its heap do not meet, so that the edge between them is torn.
const TORN_AT: i64 = 3;
/// How far apart the places are that are asked of a wall that is no front.
const STEP_ALONG_A_WALL: f64 = 16.0;
/// How far a back wall's gap keeps from the house's sides, and the ground of its roof it needs clear of things: half of it
/// across, how far past the lot it reaches and how large it is.
const NORTH_FROM_A_SIDE: f64 = 74.0;
const NORTH_HALF_CLEAR: f64 = 88.0;
const NORTH_CLEAR_PAST: f64 = 96.0;
const NORTH_CLEAR: Vec2 = Vec2 { x: 176.0, y: 192.0 };
/// How far a roof reaches past its lot over the sidewalk behind it, where a side wall's gap may begin and a back wall's gap is.
const PAST_THE_LOT: f64 = 16.0;
/// The ground of the roof a side wall's gap needs clear of things: how wide from the house's edge, and how far past the gap.
const SIDE_CLEAR_WIDE: f64 = 72.0;
const SIDE_CLEAR_BELOW: f64 = 70.0;

const FOLDER: &str = "illustrated/house-falls/";
/// Where on each gap's picture the roof's edge in the middle of the gap lies.
const NORTH_FOOT: Vec2 = Vec2 { x: 74.0, y: 8.0 };
const WEST_FOOT: Vec2 = Vec2 { x: 4.0, y: 70.0 };
const EAST_FOOT: Vec2 = Vec2 { x: 58.0, y: 70.0 };
/// The middle of an open front on its picture, and how far over the head of the wall the picture begins, where the roof is
/// torn back.
const OPEN_MIDDLE: f64 = 100.0;
const OVER_THE_WALL: f64 = 40.0;
/// The windows with nothing left in them beside an open front, dealt in turn.
const EMPTY_WINDOWS: [&str; 3] = ["window_a", "window_b", "window_c"];

/// One picture of what is left of a wall, where its corner lies from the house's origin, and its color.
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Left {
    pub(super) picture: String,
    pub(super) at: Vec2,
    pub(super) tint: Color,
}

impl House {
    /// Deals this front so that it can fall about the pier west of this bay. It is told before the house is settled, so
    /// before its windows, door and fire escapes are dealt: the door stands in another bay than the four at the pier, and no
    /// escape hangs over them.
    pub(crate) fn deal_for_a_fall(&mut self, bay: i64) {
        self.falls_at = Some(bay);
    }

    /// Whether this bay is one of the four its front keeps free of a door and a fire escape, since it may fall there.
    pub(super) fn is_kept_bare(&self, bay: i64) -> bool {
        self.falls_at
            .is_some_and(|at| (at - 2..at + 2).contains(&bay))
    }

    /// The x of the world of the pier west of this bay.
    pub(crate) fn pier_at(&self, bay: i64) -> f64 {
        self.place.x() + self.bay_west(bay)
    }

    /// Whether this house may lose this wall at all: not hers, a public building (in stone or not), the power station or a
    /// yard, not one that burnt, which a task leads to, and none too high for the pictures of a house without that wall.
    fn may_lose(&self, side: Wall) -> bool {
        (side == Wall::North || self.floors() <= MOST_FLOORS)
            && !self.is_the_power_station()
            && !self.is_a_yard()
            && !self.is_hers()
            && self.today.condition != Condition::Burnt
            && self.district != BlockPurpose::Civic
    }

    /// The bays west of which there is a pier this front could be dealt to fall about: the two bays on each side of it in the
    /// open, and another open bay for the door. None on a house of shops and on one that may not lose its front.
    pub(crate) fn piers_to_fall_at(&self) -> Vec<i64> {
        if !self.may_lose(Wall::South) || self.district == BlockPurpose::Commercial {
            return Vec::new();
        }
        let open = self.open_bays();
        (2..self.bays() - 1)
            .filter(|bay| {
                (bay - 2..bay + 2).all(|one| open.contains(&one))
                    && open.iter().any(|one| *one < bay - 2 || *one > bay + 1)
            })
            .collect()
    }

    /// The x of the world its front may fall about: its pier, where both bays at it show a window on every floor.
    fn where_its_front_may_fall(&self) -> Option<f64> {
        let at = self.falls_at.filter(|_| self.may_lose(Wall::South))?;
        let shows = |level| {
            [at - 1, at]
                .iter()
                .all(|bay| self.has_a_window_at(level, *bay))
        };
        (0..self.floors()).all(shows).then(|| self.pier_at(at))
    }

    /// Whether this wall, no front, can fall with its heap's middle at this place of the world: gap and heap both lie on this
    /// house and nothing on its roof stands in the gap or right before it.
    fn can_lose(&self, side: Wall, middle: Vec2) -> bool {
        if !self.may_lose(side) {
            return false;
        }
        let size = self.footprint;
        let lot = Rect::at(self.place - Vec2::new(size.x() * 0.5, size.y()), size);
        if side == Wall::North {
            let clear = Rect::at(
                Vec2::new(
                    middle.x() - NORTH_HALF_CLEAR,
                    lot.position.y() - NORTH_CLEAR_PAST,
                ),
                NORTH_CLEAR,
            );
            return middle.x() > lot.position.x() + NORTH_FROM_A_SIDE
                && middle.x() < lot.end().x() - NORTH_FROM_A_SIDE
                && !self.has_a_unit_in(clear);
        }
        // A roof is drawn as much farther up the screen than the ground as the house is high.
        let gap = middle.y() - self.wall_rows() as f64 * TILE;
        if gap - HALF_A_GAP < lot.position.y() - PAST_THE_LOT
            || middle.y() + HALF_A_GAP > lot.end().y()
        {
            return false;
        }
        let west = if side == Wall::West {
            lot.position.x()
        } else {
            lot.end().x() - SIDE_CLEAR_WIDE
        };
        let clear = Rect::new(
            west,
            gap - HALF_A_GAP,
            SIDE_CLEAR_WIDE,
            HALF_A_GAP * 2.0 + SIDE_CLEAR_BELOW,
        );
        !self.has_a_unit_in(clear)
    }

    /// Whether something on the roof has its foot in this ground of the world.
    fn has_a_unit_in(&self, part: Rect) -> bool {
        self.units
            .iter()
            .any(|unit| part.has_point(self.place + self.foot_of(unit)))
    }

    /// Adds the places at which this wall of the house, whose lot lies on `lot` in the world, could fall into the street
    /// `key`, their heaps' middles in the ground `inner`: none where the wall does not border it.
    pub(crate) fn add_the_falls(
        &self,
        side: Wall,
        lot: Rect,
        inner: Rect,
        key: StreetId,
        found: &mut FallPlaces,
    ) {
        let middle = inner.center();
        let bricks = palette::color_of_brick(self.tinted_as());
        let mut add = |place: Vec2| {
            if inner.has_point(place) && (side == Wall::South || self.can_lose(side, place)) {
                let fall = WallFall::new(self.lot, side, place, self.floors(), bricks);
                found.add(key, fall);
            }
        };
        match side {
            Wall::South => {
                if floats::is_equal_approx(lot.end().y(), inner.position.y())
                    && let Some(x) = self.where_its_front_may_fall()
                {
                    add(Vec2::new(x, middle.y()));
                }
            }
            Wall::North => {
                if floats::is_equal_approx(lot.position.y(), inner.end().y()) {
                    let mut x = floats::maxf(lot.position.x(), inner.position.x());
                    while x < floats::minf(lot.end().x(), inner.end().x()) {
                        add(Vec2::new(x, middle.y()));
                        x += STEP_ALONG_A_WALL;
                    }
                }
            }
            Wall::West | Wall::East => {
                let (edge, curb) = if side == Wall::East {
                    (lot.end().x(), inner.position.x())
                } else {
                    (lot.position.x(), inner.end().x())
                };
                if floats::is_equal_approx(edge, curb) {
                    let mut y = floats::minf(lot.end().y() - HALF_A_GAP, inner.end().y());
                    while y > floats::maxf(lot.position.y(), inner.position.y()) {
                        add(Vec2::new(middle.x(), y));
                        y -= STEP_ALONG_A_WALL;
                    }
                }
            }
        }
    }

    /// Whether its front lies in the street today.
    fn has_an_open_front(&self) -> bool {
        self.today
            .fall
            .is_some_and(|fall| fall.side() == Wall::South)
    }

    /// Whether this bay is one of the two beside its open front, whose windows have nothing left in them.
    fn is_beside_the_break(&self, bay: i64) -> bool {
        self.has_an_open_front()
            && self
                .falls_at
                .is_some_and(|at| bay == at - 2 || bay == at + 1)
    }

    /// What a window shows while the front lies in the street, for one of the four bays at the break: boards on the lowest
    /// floor beside it and broken panes elsewhere. `None` anywhere else.
    pub(super) fn window_at_the_break(&self, bay: i64, level: i64) -> Option<WindowLook> {
        (self.has_an_open_front() && self.is_kept_bare(bay)).then(|| {
            if level == 0 && self.is_beside_the_break(bay) {
                WindowLook::Boarded
            } else {
                WindowLook::Broken
            }
        })
    }

    /// What is left of the wall that lies in the street, in the order it is drawn: the bricks in the house's color, what
    /// lies over them, and beside an open front the empty windows of the floors over the ground.
    pub(super) fn what_is_left_of(&self, fall: WallFall) -> Vec<Left> {
        let side = fall.side();
        let middle = fall.middle() - self.place;
        let high = fall.floors() as f64 * city_kit::FLOOR;
        let size = self.footprint;
        let (name, at) = match side {
            Wall::South => (
                format!("open_front_{}", fall.floors()),
                Vec2::new(middle.x() - OPEN_MIDDLE, -high - OVER_THE_WALL),
            ),
            Wall::North => (
                "gap_front_north".to_owned(),
                Vec2::new(middle.x(), -size.y() - PAST_THE_LOT) - NORTH_FOOT,
            ),
            Wall::West | Wall::East => {
                let torn = if fall.floors() >= TORN_AT {
                    "_torn"
                } else {
                    ""
                };
                let (half, foot) = if side == Wall::East {
                    (0.5, EAST_FOOT)
                } else {
                    (-0.5, WEST_FOOT)
                };
                (
                    format!("gap_front_{}{torn}", side.word()),
                    Vec2::new(size.x() * half, middle.y() - high) - foot,
                )
            }
        };
        let piece = |picture: String, at, tint| Left {
            picture: format!("{FOLDER}{picture}"),
            at,
            tint,
        };
        let mut found = vec![
            piece(
                format!("{name}_bricks"),
                at,
                palette::building_wall(fall.bricks()),
            ),
            piece(format!("{name}_rest"), at, Color::WHITE),
        ];
        let empty = (1..self.floors())
            .flat_map(|level| (0..self.bays()).map(move |bay| (level, bay)))
            .filter(|(level, bay)| {
                self.is_beside_the_break(*bay) && self.has_a_window_at(*level, *bay)
            });
        for ((level, bay), name) in empty.zip(EMPTY_WINDOWS.iter().cycle()) {
            let at = self.ground_point_in(bay, level) + Vec2::new(self.west(), -city_kit::FLOOR);
            found.push(piece((*name).to_owned(), at, Color::WHITE));
        }
        found
    }
}

#[cfg(test)]
mod tests;
