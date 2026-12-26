//! The rooms behind a house's windows: which room each column is, what each window shows, and what moves behind some.
//! Replaces `src/city/window_deal.gd` and `room_mover.gd`.

use crate::lights::LightTurns;
use base::{Cell, OrderedMap, Random};
use ports::{WindowPlace, Windows, WindowsAsk};
use rows::city_kit::{self, Cage, WindowLook};
use rows::{cooling_machines, room_moves, window_rooms};
use window_rooms::{Kind, Look, Room};

const TALL_WINDOW_CHANCE: f64 = 0.45;
const TWO_HOMES_FROM: i32 = 4;
const ANOTHER_ROOM: f64 = 0.5;
const KINDS: [Kind; 4] = [
    Kind::Kitchen,
    Kind::Bathroom,
    Kind::LivingRoom,
    Kind::Bedroom,
];
const MOVES: [room_moves::Kind; 6] = [
    room_moves::Kind::Television,
    room_moves::Kind::Pot,
    room_moves::Kind::Shower,
    room_moves::Kind::Cat,
    room_moves::Kind::Curtains,
    room_moves::Kind::Light,
];

struct Column {
    kind: Kind,
    first: i32,
    bays: i32,
    mirrored: bool,
}

/// What moves in one room.
struct Mover {
    kind: room_moves::Kind,
    cells: Vec<Cell>,
    looks: Vec<Look>,
    began: f64,
    light: LightTurns,
    /// Where only the light moves: the glass laid over each of its windows, the one for a lit window and the one for a
    /// dark one. Made with the deal and lent to each picture.
    glass: Vec<[room_moves::Piece; 2]>,
}

/// One house's rooms. A window is its column and its floor, the ground floor 0.
struct Deal {
    places: OrderedMap<Cell, WindowPlace>,
    looks: OrderedMap<Cell, Look>,
    lights_with: OrderedMap<Cell, Cell>,
    tall: Vec<Cell>,
    cage: Cage,
    to_the_west: Vec<(i32, room_moves::Kind)>,
    movers: OrderedMap<Cell, usize>,
    moving: Vec<Mover>,
}

/// The rooms of every house that was dealt, by the house's number.
#[derive(Default)]
pub struct WindowDeals {
    houses: OrderedMap<u32, Deal>,
}

impl WindowDeals {
    pub fn new() -> Self {
        Self::default()
    }

    fn house(&self, house: u32) -> &Deal {
        self.houses
            .get(&house)
            .expect("a house is dealt as it is put up, before it is asked about")
    }
}

impl Windows for WindowDeals {
    fn deal(&mut self, house: u32, asked: &WindowsAsk, draws: &mut Random) {
        self.houses.insert(house, Deal::new(asked, draws));
    }

    fn cage(&self, house: u32) -> Cage {
        self.house(house).cage
    }

    fn moving_windows(&self, house: u32) -> Vec<Cell> {
        self.house(house).movers.keys().copied().collect()
    }

    fn moving_in_column(&self, house: u32, column: i32) -> Vec<(i32, room_moves::Kind)> {
        let deal = self.house(house);
        deal.movers
            .iter()
            .filter(|(cell, _)| cell.x == column)
            .map(|(cell, &at)| (cell.y, deal.moving[at].kind))
            .collect()
    }

    fn look_at(&self, house: u32, window: Cell, is_lit: bool) -> Option<WindowLook> {
        let look = self.house(house).looks.get(&window)?;
        Some(if is_lit { look.lit() } else { look.dark() })
    }

    fn is_tall(&self, house: u32, window: Cell) -> bool {
        self.house(house).tall.contains(&window)
    }

    fn lights_with(&self, house: u32, window: Cell) -> Cell {
        self.house(house).lights_with(window)
    }

    fn mover_at(
        &self,
        house: u32,
        window: Cell,
        is_lit: bool,
        seconds: f64,
    ) -> Option<&room_moves::Piece> {
        let deal = self.house(house);
        let mover = &deal.moving[*deal.movers.get(&window)?];
        let at = mover.cells.iter().position(|&cell| cell == window)?;
        let look = &mover.looks[at];
        let barred = window.y == 0;
        if mover.kind == room_moves::Kind::Light {
            if !mover.light.is_changed(is_lit, seconds) {
                return None;
            }
            let [over_lit, over_dark] = &mover.glass[at];
            return Some(if is_lit { over_lit } else { over_dark });
        }
        if !is_lit {
            return None;
        }
        room_moves::piece_at(look.lit(), barred, seconds + mover.began)
    }
}

fn bays_of(kind: Kind) -> i32 {
    window_rooms::rooms(kind, false)[0].looks().len() as i32
}

fn shuffled(draws: &mut Random) -> Vec<Kind> {
    let mut kinds = Vec::new();
    for kind in KINDS {
        let at = draws.randi_range(0, kinds.len() as i64) as usize;
        kinds.insert(at, kind);
    }
    kinds
}

/// One home's columns, from `from` up to `to`: the rooms in a shuffled order, no room twice side by side.
fn lay_out_a_home(
    from: i32,
    to: i32,
    mirrored: bool,
    columns: &mut Vec<Column>,
    draws: &mut Random,
) {
    let mut left: Vec<Kind> = Vec::new();
    let mut bay = from;
    while bay < to {
        let next = left.iter().copied().find(|&kind| bays_of(kind) <= to - bay);
        let is_beside_its_like =
            bay > from && next.is_some_and(|kind| columns.last().is_some_and(|c| c.kind == kind));
        let Some(kind) = next.filter(|_| !is_beside_its_like) else {
            left = shuffled(draws);
            continue;
        };
        if let Some(at) = left.iter().position(|&other| other == kind) {
            left.remove(at);
        }
        columns.push(Column {
            kind,
            first: bay,
            bays: bays_of(kind),
            mirrored,
        });
        bay += bays_of(kind);
    }
}

fn round(cell: Cell) -> [Cell; 4] {
    [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN].map(|way| cell + way)
}

impl Deal {
    fn new(asked: &WindowsAsk, draws: &mut Random) -> Self {
        let bays = asked.columns as i32;
        let floors = asked.floors as i32;
        let mut places = OrderedMap::new();
        for &(cell, place) in &asked.windows {
            places.insert(cell, place);
        }
        let cage = cooling_machines::cage(draws.randf());
        let mut deal = Self {
            places,
            looks: OrderedMap::new(),
            lights_with: OrderedMap::new(),
            tall: Vec::new(),
            cage,
            to_the_west: asked.to_the_west.clone(),
            movers: OrderedMap::new(),
            moving: Vec::new(),
        };
        // Two homes of a wide house, one mirrored, with the stairs between them.
        let stairs = if bays >= TWO_HOMES_FROM {
            bays / 2
        } else {
            bays
        };
        let mirrored = draws.randi_range(0, 1) == 1;
        let mut columns = Vec::new();
        lay_out_a_home(0, stairs, mirrored, &mut columns, draws);
        lay_out_a_home(stairs, bays, !mirrored, &mut columns, draws);
        let mut cooled: Vec<bool> = Vec::new();
        for bay in 0..bays.max(0) as usize {
            let rolled = draws.randf() < cooling_machines::COLUMNS;
            cooled.push(rolled && !(bay > 0 && cooled[bay - 1]));
        }
        let tall_floor = if floors > 1 && draws.randf() < TALL_WINDOW_CHANCE {
            draws.randi_range(1, i64::from(floors) - 1) as i32
        } else {
            -1
        };
        for level in 0..floors {
            // The dark looks of this floor, each used once while it can be.
            let mut on_this_floor = Vec::new();
            for column in &columns {
                deal.deal(
                    column,
                    level,
                    &cooled,
                    level == tall_floor,
                    &mut on_this_floor,
                    draws,
                );
            }
        }
        if asked.has_rooms {
            deal.let_rooms_move(floors, draws);
        }
        deal
    }

    fn lights_with(&self, cell: Cell) -> Cell {
        self.lights_with.get(&cell).copied().unwrap_or(cell)
    }

    fn place(&self, cell: Cell) -> WindowPlace {
        self.places.get(&cell).copied().unwrap_or_default()
    }

    fn deal(
        &mut self,
        column: &Column,
        level: i32,
        cooled: &[bool],
        tall: bool,
        on_this_floor: &mut Vec<WindowLook>,
        draws: &mut Random,
    ) {
        let mut free: Vec<Cell> = (column.first..column.first + column.bays)
            .map(|bay| Cell::new(bay, level))
            .filter(|cell| self.places.has(cell))
            .collect();
        if tall
            && self.put_one_of(
                window_rooms::tall_rooms(),
                &free,
                on_this_floor,
                draws,
                false,
            )
        {
            self.tall.extend(free);
            return;
        }
        free.retain(|&cell| {
            let cools = cooled[cell.x as usize]
                && self.place(cell) != WindowPlace::BehindALanding
                && draws.randf() < window_rooms::stays_in_its_column(Kind::Cooled);
            if cools {
                let look = window_rooms::rooms(Kind::Cooled, false)[0].looks()[0].clone();
                self.looks.insert(cell, look);
            }
            !cools
        });
        for kind in kinds_to_try(column, draws) {
            let rooms = window_rooms::rooms(kind, column.mirrored);
            if self.put_one_of(rooms, &free, on_this_floor, draws, false) {
                return;
            }
            let other_way = window_rooms::rooms(kind, !column.mirrored);
            if self.put_one_of(other_way, &free, on_this_floor, draws, false) {
                return;
            }
        }
        let covered = window_rooms::rooms(Kind::Covered, false);
        for cell in free {
            if !self.put_one_of(covered, &[cell], on_this_floor, draws, false) {
                self.put_one_of(covered, &[cell], on_this_floor, draws, true);
            }
        }
    }

    fn put_one_of(
        &mut self,
        rooms: &[Room],
        cells: &[Cell],
        on_this_floor: &mut Vec<WindowLook>,
        draws: &mut Random,
        again: bool,
    ) -> bool {
        let fitting: Vec<&Room> = rooms
            .iter()
            .filter(|room| self.fits(room, cells, on_this_floor, again))
            .collect();
        if fitting.is_empty() {
            return false;
        }
        let room = fitting[draws.randi_range(0, fitting.len() as i64 - 1) as usize];
        for (i, &cell) in cells.iter().enumerate() {
            let look = room.looks()[i].clone();
            on_this_floor.push(look.dark());
            self.looks.insert(cell, look);
            self.lights_with.insert(cell, cells[0]);
        }
        true
    }

    fn fits(&self, room: &Room, cells: &[Cell], on_this_floor: &[WindowLook], again: bool) -> bool {
        let looks = room.looks();
        if looks.len() != cells.len() {
            return false;
        }
        cells.iter().zip(looks).all(|(&cell, look)| {
            let dark = look.dark();
            (again || !on_this_floor.contains(&dark))
                && (self.place(cell) == WindowPlace::Open
                    || city_kit::stands_behind_an_escape(dark))
                && [cell + Cell::LEFT, cell + Cell::UP].iter().all(|beside| {
                    self.looks
                        .get(beside)
                        .is_none_or(|there| there.dark() != dark)
                })
        })
    }

    fn let_rooms_move(&mut self, floors: i32, draws: &mut Random) {
        let mut wanted = 0.5;
        for level in 0..floors {
            let rooms = self.rooms_of(level, draws);
            for &first in &rooms {
                wanted += self.room_at(first).len() as f64 / room_moves::WINDOWS_TO_A_ROOM as f64;
            }
            while wanted >= 1.0 && self.let_one_move(&rooms, draws) {
                wanted -= 1.0;
            }
        }
        for level in 0..floors {
            while wanted >= 1.0 {
                let rooms = self.rooms_of(level, draws);
                if !self.let_one_move(&rooms, draws) {
                    break;
                }
                wanted -= 1.0;
            }
        }
        if draws.randf() < room_moves::HOUSES_WITH_A_LIGHT {
            for level in 0..floors {
                for first in self.rooms_of(level, draws) {
                    let looks = self.looks_of(first);
                    if !self.movers.has(&first)
                        && self.stands_free(first)
                        && room_moves::has_a_light(&looks)
                    {
                        self.let_it_move(first, looks, room_moves::Kind::Light, draws);
                        return;
                    }
                }
            }
        }
    }

    /// The first windows of the rooms of a floor, in a drawn order.
    fn rooms_of(&self, level: i32, draws: &mut Random) -> Vec<Cell> {
        let mut rooms = Vec::new();
        for &cell in self.looks.keys() {
            if cell.y == level && self.lights_with(cell) == cell {
                let at = draws.randi_range(0, rooms.len() as i64) as usize;
                rooms.insert(at, cell);
            }
        }
        rooms
    }

    /// Lets the one of `rooms` move whose kind is seen least, keeping its windows where it can.
    fn let_one_move(&mut self, rooms: &[Cell], draws: &mut Random) -> bool {
        let mut best = Cell::new(-1, -1);
        let mut least = f64::INFINITY;
        let mut becomes: Vec<Look> = Vec::new();
        for &first in rooms {
            if self.movers.has(&first) || !self.stands_free(first) {
                continue;
            }
            let there = self.looks_of(first);
            for room in window_rooms::of_the_kind_of(&there) {
                let Some(kind) = moving_kind(room.looks()) else {
                    continue;
                };
                if !self.is_alone_in(first, kind) {
                    continue;
                }
                let stays = room.looks()[0].dark() == there[0].dark();
                let cost = 2.0 * self.moving_of(kind) as f64 + if stays { 0.0 } else { 1.0 };
                if cost < least && (stays || self.may_become(first, room)) {
                    best = first;
                    least = cost;
                    becomes = room.looks().to_vec();
                }
            }
        }
        let Some(kind) = moving_kind(&becomes) else {
            return false;
        };
        self.let_it_move(best, becomes, kind, draws);
        true
    }

    fn moving_of(&self, kind: room_moves::Kind) -> usize {
        self.movers
            .iter()
            .filter(|&(&cell, &at)| self.lights_with(cell) == cell && self.moving[at].kind == kind)
            .count()
    }

    fn let_it_move(
        &mut self,
        first: Cell,
        looks: Vec<Look>,
        kind: room_moves::Kind,
        draws: &mut Random,
    ) {
        let there = self.room_at(first);
        for (i, &cell) in there.iter().enumerate() {
            let look = if kind == room_moves::Kind::Light {
                looks[i].clone()
            } else {
                room_moves::stands_as(looks[i].clone())
            };
            self.looks.insert(cell, look);
        }
        let standing = self.looks_of(first);
        let mut turn = 0.0_f64;
        for look in &standing {
            turn = base::floats::maxf(turn, room_moves::turn_of(look.lit()));
        }
        let began = draws.randf() * turn;
        let light = LightTurns::new(draws.randi());
        let glass = if kind == room_moves::Kind::Light {
            there
                .iter()
                .zip(&standing)
                .map(|(cell, look)| {
                    [look.dark(), look.lit()].map(|other| room_moves::glass_of(other, cell.y == 0))
                })
                .collect()
        } else {
            Vec::new()
        };
        let at = self.moving.len();
        for &cell in &there {
            self.movers.insert(cell, at);
        }
        self.moving.push(Mover {
            kind,
            cells: there,
            looks: standing,
            began,
            light,
            glass,
        });
    }

    fn stands_free(&self, first: Cell) -> bool {
        self.room_at(first).into_iter().all(|cell| {
            let is_under_a_landing =
                cell.y == 0 && self.place(cell + Cell::new(0, 1)) == WindowPlace::BehindALanding;
            !self.tall.contains(&cell)
                && self.place(cell) != WindowPlace::BehindALanding
                && !is_under_a_landing
        })
    }

    /// Whether nothing of this kind moves beside the room, in this house or the one to the west.
    fn is_alone_in(&self, first: Cell, kind: room_moves::Kind) -> bool {
        self.room_at(first).into_iter().all(|cell| {
            let in_the_west = cell.x == 0
                && self
                    .to_the_west
                    .iter()
                    .any(|&(floor, other)| floor == cell.y && other == kind);
            !in_the_west
                && round(cell).iter().all(|beside| {
                    self.movers
                        .get(beside)
                        .is_none_or(|&at| self.moving[at].kind != kind)
                })
        })
    }

    fn may_become(&self, first: Cell, room: &Room) -> bool {
        let there = self.room_at(first);
        there.iter().enumerate().all(|(i, &own)| {
            let dark = room.looks()[i].dark();
            if self.place(own) != WindowPlace::Open && !city_kit::stands_behind_an_escape(dark) {
                return false;
            }
            !self.looks.iter().any(|(&cell, look)| {
                (cell.y == first.y || round(own).contains(&cell))
                    && !there.contains(&cell)
                    && look.dark() == dark
            })
        })
    }

    fn room_at(&self, first: Cell) -> Vec<Cell> {
        let mut cells = vec![first];
        let mut next = first + Cell::RIGHT;
        while self.lights_with.get(&next) == Some(&first) {
            cells.push(next);
            next += Cell::RIGHT;
        }
        cells
    }

    fn looks_of(&self, first: Cell) -> Vec<Look> {
        self.room_at(first)
            .iter()
            .map(|cell| {
                self.looks
                    .get(cell)
                    .expect("a room's windows are dealt")
                    .clone()
            })
            .collect()
    }
}

fn moving_kind(looks: &[Look]) -> Option<room_moves::Kind> {
    usize::try_from(room_moves::loop_in(looks))
        .ok()
        .and_then(|at| MOVES.get(at).copied())
}

fn kinds_to_try(column: &Column, draws: &mut Random) -> Vec<Kind> {
    let mut kinds = Vec::new();
    if draws.randf() < window_rooms::stays_in_its_column(column.kind) {
        kinds.push(column.kind);
    } else if draws.randf() >= ANOTHER_ROOM {
        return kinds;
    }
    kinds.extend(
        KINDS
            .into_iter()
            .filter(|&kind| kind != column.kind && bays_of(kind) == column.bays),
    );
    kinds
}

#[cfg(test)]
mod tests;
