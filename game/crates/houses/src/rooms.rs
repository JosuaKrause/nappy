//! Which rooms run: what moves behind the windows in view. Replaces `src/city/room_runner.gd`.
//!
//! Only the windows near the view are asked, and which they are is looked for a few times a second. What is seen in one is the
//! house's to say ([`House::seen_moving_in`]), asked for every picture, so a window that goes dark is dark and still in the
//! same one.

use crate::house::{House, Light};
use crate::put_up::Standing;
use base::hash::hash_text;
use base::{Cell, Random, Rect, Vec2, sort};
use paint::{DrawList, Drawn, Layer, Pictures, Shape};
use ports::Windows;
use rows::room_moves::Kind;

/// How often it is looked which windows are near the view, in seconds, and how far past the view that reaches: she covers no
/// such distance in that time.
const LOOKS_EVERY: f64 = 0.4;
const BEYOND_THE_VIEW: f64 = 160.0;
const WINDOW: Vec2 = Vec2 { x: 64.0, y: 64.0 };
/// The most rooms with a loop that run at once, where more houses than usual are in view.
const MOST_ROOMS: usize = 6;
/// Within how many seconds a city's time begins.
const BEGINS_WITHIN: f64 = 3600.0;

/// The windows that run now, and the city's own time for them.
#[derive(Clone, Debug)]
pub(crate) struct Rooms {
    running: Vec<(u32, Cell)>,
    /// When this city's time began: the houses round her home are the same in every run, and with one beginning for all their
    /// lights would go on in the same second each time.
    began: f64,
    /// The scenery's second it was last looked, `None` before the first time.
    looked_at: Option<f64>,
}

/// One room near the view: its windows there, and how much it matters that it runs.
#[derive(Clone, Debug)]
struct RoomInView {
    house: u32,
    windows: Vec<Cell>,
    is_a_loop: bool,
    rank: u8,
}

impl Rooms {
    pub(crate) fn of(city_seed: i64) -> Self {
        let mut draws = Random::new(hash_text(&format!("rooms:{city_seed}")));
        Self {
            running: Vec::new(),
            began: draws.randf() * BEGINS_WITHIN,
            looked_at: None,
        }
    }

    /// Looks which rooms run, where it is time to. `seconds` is the scenery's clock, which stands while the game does.
    pub(crate) fn follow(&mut self, houses: &[Standing], light: Light, seconds: f64, view: Rect) {
        let is_early = |at: f64| seconds >= at && seconds - at < LOOKS_EVERY;
        if self.looked_at.is_some_and(is_early) {
            return;
        }
        self.looked_at = Some(seconds);
        let running = self.to_run(houses, light, view);
        self.running = running
            .into_iter()
            .flat_map(|room| room.windows.into_iter().map(move |cell| (room.house, cell)))
            .collect();
    }

    /// The rooms with a window near the view, at most [`MOST_ROOMS`] of those with a loop: first the ones that run already and
    /// are in view, then the others in it, then those round it. A room that is left out is as the front has it.
    fn to_run(&self, houses: &[Standing], light: Light, view: Rect) -> Vec<RoomInView> {
        let near = view.grow(BEYOND_THE_VIEW);
        let mut found: Vec<RoomInView> = Vec::new();
        for (house, line) in houses.iter().map(|it| &it.house).zip(0..) {
            let first_of_house = found.len();
            for (cell, kind) in house.moving() {
                let at = house.place + house.place_of_a_window(*cell, light);
                let place = Rect::at(at, WINDOW);
                if !near.intersects(place) {
                    continue;
                }
                let rank = match (
                    view.intersects(place),
                    self.running.contains(&(line, *cell)),
                ) {
                    (false, _) => 0,
                    (true, false) => 1,
                    (true, true) => 2,
                };
                let room = house.room_of(*cell);
                let its = found[first_of_house..]
                    .iter_mut()
                    .find(|other| house.room_of(other.windows[0]) == room);
                if let Some(its) = its {
                    its.windows.push(*cell);
                    its.rank = its.rank.max(rank);
                } else {
                    found.push(RoomInView {
                        house: line,
                        windows: vec![*cell],
                        is_a_loop: *kind != Kind::Light,
                        rank,
                    });
                }
            }
        }
        sort::sort_custom(&mut found, |one, other| one.rank > other.rank);
        let mut loops = 0;
        found.retain(|room| {
            loops += usize::from(room.is_a_loop);
            !room.is_a_loop || loops <= MOST_ROOMS
        });
        found
    }

    /// Lays what is seen in the windows of this house that run, right over its front.
    pub(crate) fn draw(
        &self,
        number: u32,
        house: &House,
        light: Light,
        windows: &dyn Windows,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let seconds = self.began + list.now().seconds;
        for (_, cell) in self.running.iter().filter(|(of, _)| *of == number) {
            let seen = house.seen_moving_in(number, *cell, light, seconds, windows);
            let Some((piece, corner)) = seen else {
                continue;
            };
            let Some(picture) = pictures.find(piece.picture()) else {
                continue;
            };
            let part = if piece.part().has_area() {
                piece.part()
            } else {
                Rect::at(Vec2::default(), pictures.region(picture).size)
            };
            let on = Rect::at(house.place + corner + piece.corner(), part.size);
            let what = Shape::Part { picture, part, on };
            list.add(Drawn::new(Layer::Entities, house.place.y(), what));
        }
    }
}

#[cfg(test)]
mod tests;
