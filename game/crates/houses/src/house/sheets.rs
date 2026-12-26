//! Where a sheet may hang on a ground floor, and what is pasted and sprayed there. Replaces the sheets of
//! `src/city/building.gd`.

use super::{Condition, HAIR, House};
use crate::laid::Laid;
use crate::roof_units::TILE;
use crate::stone::Stone;
use base::{Vec2, floats, sort};
use facts::{PosterCell, PosterState};
use ports::TagNow;
use rows::city_kit::{self, Ground, Part, Trade};
use rows::{picture_names, poster_art};

/// One place a sheet may hang: its ground point from the front's foot, what is behind it, and what room a sign has there, in
/// px of the same ground on each side of it; `None` where no sign goes.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct SheetPlace {
    pub(crate) at: Vec2,
    pub(crate) ground: Ground,
    pub(crate) room: Option<f64>,
}

impl SheetPlace {
    /// The tile column of the front it hangs over, which names it.
    pub(crate) fn column(&self) -> i64 {
        (self.at.x() / TILE).floor() as i64
    }

    /// Whether a sign may be sprayed there: on a wall where it stays on the bricks, on a shop at the one place its part has.
    pub(crate) fn takes_a_sign(&self) -> bool {
        self.room.is_some_and(|room| room >= 0.0)
    }

    pub(crate) fn is_glass(&self) -> bool {
        self.ground == Ground::Glass
    }

    /// `shift` px along the wall, or as much of it as leaves a sign on the ground it is sprayed on.
    fn shift_of_a_sign(&self, shift: f64) -> f64 {
        let room = floats::maxf(0.0, self.room.unwrap_or(0.0));
        floats::clampf(shift, -room, room)
    }

    /// Whether it is the next place to `other` in one row on the same ground, with nothing between their two sheets.
    fn is_beside(&self, other: &Self) -> bool {
        self.ground == other.ground && (self.at.x() - other.at.x()).abs() <= TILE
    }
}

impl House {
    /// **Where a sheet may hang on this ground floor**, from the west: beside each other along every stretch of bare brick, on a
    /// shop where its part has the places, and over the boards of a window or a door that is boarded up today, a window but
    /// where the wall beside it has the sheet of the same tile. Never on a window with glass, bars or a cage in sight or a door
    /// somebody uses. None on the power station, on her block, which no crew pastes on, and before a front nobody can stand at.
    pub(crate) fn sheet_places(&self) -> Vec<SheetPlace> {
        let mut found = Vec::new();
        if self.is_the_power_station() || self.is_on_her_block() {
            return found;
        }
        let mut over_boards = Vec::new();
        let pipes = self.pipe_ends();
        let corners = if self.stone.as_ref().is_some_and(Stone::has_corner_stones) {
            city_kit::HALF_BAY * 0.5
        } else {
            0.0
        };
        let beside_the_end = |east: bool| {
            let pipe = if pipes.contains(&east) {
                city_kit::BESIDE_A_PIPE
            } else {
                0.0
            };
            floats::maxf(corners, pipe)
        };
        let mut bare_from = beside_the_end(false);
        let mut bay = 0;
        while bay < self.bays() {
            let west = self.grid.width_of(bay);
            let Some(here) = self.ground_floor_part(bay) else {
                bay += 1;
                if !self.bay_is_open(bay - 1) {
                    sheets_along(bare_from, west, &mut found);
                    bare_from = self.grid.width_of(bay);
                }
                continue;
            };
            sheets_along(bare_from, west + here.bare_west(), &mut found);
            let is_a_shop = here.bays() == self.grid.shop_bays() && self.shop_is_drawn(bay);
            for place in here.sheet_places() {
                let at = place + Vec2::new(west, 0.0);
                if is_a_shop {
                    let has_a_sign = place.x == here.sign_place().x;
                    found.push(SheetPlace {
                        at,
                        ground: self.ground_of_shop(bay),
                        room: has_a_sign.then_some(picture_names::MOST_SHIFT as f64),
                    });
                    continue;
                }
                let place = SheetPlace {
                    at,
                    ground: Ground::Boards,
                    room: None,
                };
                if self.has_a_window_at(0, bay) {
                    over_boards.push(place);
                } else {
                    found.push(place);
                }
            }
            bay += here.bays();
            bare_from = self.grid.width_of(bay) - here.bare_east();
        }
        let last = self.columns() - 1;
        let end =
            if self.is_covered(last) || self.is_partly_covered(last) || self.is_at_an_alley(last) {
                self.grid.width_of(self.bays())
            } else {
                self.footprint.x()
            };
        sheets_along(bare_from, end - beside_the_end(true), &mut found);
        for place in over_boards {
            if !found.iter().any(|other| other.column() == place.column()) {
                found.push(place);
            }
        }
        sort::sort_custom(&mut found, |one, other| one.at.x < other.at.x);
        found
    }

    /// What stands on the ground floor in this bay, as the part that begins there: none on bare brick, in the rest of a shop or
    /// an entrance, and in a bay behind another house's roof.
    fn ground_floor_part(&self, bay: i64) -> Option<Part> {
        if self.has_a_window_at(0, bay) {
            let window = crate::stone::window_at(bay, 0);
            let round_it = self
                .stone
                .as_ref()
                .and_then(|stone| stone.surround_at(window, false));
            return Some(round_it.unwrap_or_else(|| {
                // How it is lit moves no place: a room's two looks have one frame.
                let look = self.window_look(bay, 0, false);
                city_kit::window(look, true, self.cage)
            }));
        }
        if self.drawn_door_bay() == Some(bay) {
            return Some(self.door(true));
        }
        if let Some(stone) = &self.stone
            && self.civic_entrance() == Some(bay)
        {
            return Some(stone.way_in(false));
        }
        let begins_a_shop = bay % self.grid.shop_bays() == 0 && self.shop_is_drawn(bay);
        begins_a_shop.then(|| self.shop_at(bay, true))
    }

    fn ground_of_shop(&self, first: i64) -> Ground {
        match self.trade_at(first) {
            Trade::Shut => Ground::Shutter,
            Trade::Boarded => Ground::Boards,
            Trade::Awning | Trade::Board => Ground::Glass,
        }
    }

    /// What is pasted and sprayed on the ground floor, in the order it is laid: the tags under a sheet, the sheets, an older one
    /// first, and the tags over them, each on what it is sprayed on and again on the paper over that. A fire takes all of it
    /// with the paint, and nothing hangs at a place the front no longer has.
    pub(super) fn on_the_wall(&self) -> Vec<Laid> {
        let mut found = Vec::new();
        let hung = &self.today.hung;
        let is_bare = hung.posters.is_empty() && hung.over.is_empty() && hung.under.is_empty();
        if self.today.condition == Condition::Burnt || is_bare {
            return found;
        }
        let places = self.sheet_places();
        // Of two places over one column the later counts.
        let there = |column: i64| places.iter().rposition(|place| place.column() == column);
        for (column, tag) in &hung.under {
            if let Some(line) = there(*column) {
                self.spray(&mut found, tag, &places[line], places[line].ground);
            }
        }
        for (column, cell) in &hung.posters {
            if let Some(line) = there(*column) {
                let is_in_a_row = line > 0
                    && line + 1 < places.len()
                    && places[line].is_beside(&places[line - 1])
                    && places[line].is_beside(&places[line + 1]);
                self.paste(&mut found, *cell, places[line].at, is_in_a_row);
            }
        }
        for (column, tag) in &hung.over {
            if let Some(line) = there(*column) {
                self.spray(&mut found, tag, &places[line], places[line].ground);
                if hung.posters.iter().any(|(pasted, _)| pasted == column) {
                    self.spray(&mut found, tag, &places[line], Ground::Paper);
                }
            }
        }
        found
    }

    /// Sprays a tag as paint on `on`. On an open shop's glass there is no paint, and on the sheet before it only the small
    /// sprout, which stays on the paper.
    fn spray(&self, found: &mut Vec<Laid>, tag: &TagNow, place: &SheetPlace, on: Ground) {
        let picture = i64::from(tag.picture);
        if place.ground == Ground::Glass {
            if on == Ground::Paper {
                found.push(self.pinned(city_kit::small_sprout(picture), place.at));
            }
            return;
        }
        let by = Vec2::new(place.shift_of_a_sign(tag.shift), 0.0);
        found.push(self.pinned(city_kit::sprayed(&tag.sign, picture, on), place.at + by));
    }

    /// Lays the sheets of one place: the newer one, and beside its edge the older one it was pasted over only in a row, with a
    /// sheet's place next to it on each side, where the two lie whole on the ground of the row. In a gap between two windows,
    /// before a window's boards and at the end of a row the newer one covers the older.
    fn paste(&self, found: &mut Vec<Laid>, cell: PosterCell, at: Vec2, is_in_a_row: bool) {
        let side = Vec2::new(cell.side as f64, 1.0);
        let taken = self.today.hung.neighbor_was_taken;
        let mut over = Vec2::default();
        if is_in_a_row && cell.under != PosterState::NONE {
            let under = poster_art::part_for(cell.under, cell.under_tear, taken);
            found.push(self.pinned(under, at + poster_art::UNDER_OFFSET * side));
            over = poster_art::OVER_OFFSET * side;
        }
        let part = poster_art::part_for(cell.kind, cell.tear, taken);
        found.push(self.pinned(part, at + over));
    }

    fn pinned(&self, part: Part, at: Vec2) -> Laid {
        Laid::new(part, at, Vec2::new(0.0, self.footprint.x()))
    }
}

/// Puts into `found` the sheets that fit side by side on the bare brick from `from` to `to`, as a crew pastes them: so far from
/// middle to middle or a little more that each hangs over a tile column of its own, and the row of them in the middle of the
/// wall where their columns stay theirs. One alone, as between two windows, hangs in the middle.
pub(super) fn sheets_along(from: f64, to: f64, found: &mut Vec<SheetPlace>) {
    let half = city_kit::WALL_FOR_A_SHEET * 0.5;
    let mut middles: Vec<f64> = Vec::new();
    for column in ((from + half) / TILE).floor() as i64..(to / TILE).ceil() as i64 {
        let mut middle = floats::maxf(from + half, column as f64 * TILE);
        if let Some(last) = middles.last() {
            middle = floats::maxf(middle, last + city_kit::SHEETS_APART);
        }
        if middle < (column + 1) as f64 * TILE && middle <= to - half + HAIR {
            middles.push(middle);
        }
    }
    if middles.is_empty() {
        return;
    }
    if middles.len() == 1 {
        middles = vec![((from + to) * 0.5).round()];
    }
    middles = evenly_apart(middles);
    let mut slack = if middles.len() > 1 {
        ((to - half - middles[middles.len() - 1]) * 0.5).floor()
    } else {
        0.0
    };
    for middle in &middles {
        slack = floats::minf(slack, ((middle / TILE).floor() + 1.0) * TILE - 1.0 - middle);
    }
    for middle in middles {
        let at = middle + slack;
        let room = floats::minf(at - from, to - at) - city_kit::WALL_FOR_A_SIGN * 0.5;
        found.push(SheetPlace {
            at: Vec2::new(at, 0.0),
            ground: Ground::Wall,
            room: Some(room),
        });
    }
}

/// The same first and last and the ones between them as far from each other, as long as each stays over its own tile column.
fn evenly_apart(middles: Vec<f64>) -> Vec<f64> {
    let first = middles[0];
    let last = middles[middles.len() - 1];
    let steps = middles.len().saturating_sub(1).max(1);
    let apart = (last - first) / steps as f64;
    let even: Vec<f64> = (0..middles.len())
        .map(|line| (first + line as f64 * apart).round())
        .collect();
    let stays = |(one, other): (&f64, &f64)| (one / TILE).floor() == (other / TILE).floor();
    if even.iter().zip(&middles).all(stays) {
        even
    } else {
        middles
    }
}
