//! Replaces `src/telemetry/telemetry_map.gd`: the map of the day over the screen, one more layer of the debug view
//! beside the seven number keys ([`crate::Switches`] owns its switch).
//!
//! It shows the grid and not the rendered city, so it says what the day decided rather than what the renderer drew:
//! the ground, the main road, the day's routes, what the day placed, where she walked and ran, what was built over,
//! the calm areas, the closed streets, home, and where she is with the way she faces.
//!
//! **What does not move is drawn once and kept**: the ground and every mark but hers is made anew only when the day or
//! its records change, or something the day placed is laid again. Each picture adds the kept list, her way and her mark
//! and makes nothing else. Off, the layer is not asked at all, and the way she walks is one comparison of distance a
//! step, which the root makes in a debug build alone.
//!
//! **Not carried over**: the white tile in a thing she came near, since no part measures that any more.

mod legend;
mod still;
#[cfg(test)]
mod testing;

use crate::map::still::Still;
use base::screen::{DESIGN_SIZE, to_design_space};
use base::{Cell, CellRect, Color, Rect, Vec2, tuning};
use facts::{CityNow, RoadClosure, WorldMap};
use paint::{DrawList, Drawn, Layer, Shape};
use ports::{DaysPlans, HerNow, Key, ScreenFit};

/// The key that shows the map and takes it away again.
pub const MAP_KEY: Key = Key::Sign('M');

/// The room round the panel and between the map and its words, in px of the screen's design.
const MARGIN: f64 = 8.0;
const GAP: f64 = 16.0;
/// Her mark, from the tip to the back edge and across it, and the black line round it.
const HER_LENGTH: f64 = 22.0;
const HER_WIDTH: f64 = 16.0;
const HER_EDGE: f64 = 2.0;
const HER: Color = Color::hex(0xffffff);

/// What the map is drawn from, lent for one call.
#[derive(Clone, Copy)]
pub struct MapNow<'a> {
    pub city: CityNow<'a>,
    /// The streets closed today.
    pub closures: &'a [RoadClosure],
    /// The cells of the day's routes, asked only when the kept map is made anew.
    pub route_cells: &'a dyn Fn() -> Vec<Cell>,
    pub plans: &'a dyn DaysPlans,
    pub her: &'a HerNow,
}

/// Where the map lies on the screen: its upper left corner and how long a tile's side is.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Frame {
    corner: Vec2,
    scale: f64,
    size: Cell,
}

impl Frame {
    /// As large as the screen's design box holds it beside its words, and in the middle. A phone held upright turns
    /// the whole box when it is painted, so the one layout fits both ways.
    fn of(size: Cell) -> Self {
        let columns = f64::from(size.x.max(1));
        let rows = f64::from(size.y.max(1));
        let room = DESIGN_SIZE - Vec2::new(2.0 * MARGIN + GAP + legend::WIDTH, 2.0 * MARGIN);
        let scale = (room.x() / columns).min(room.y() / rows);
        let taken = Vec2::new(columns * scale + GAP + legend::WIDTH, rows * scale);
        Self {
            corner: (DESIGN_SIZE - taken) * 0.5,
            scale,
            size,
        }
    }

    fn rect(self, tiles: CellRect) -> Rect {
        let at =
            |cell: Cell| self.corner + Vec2::new(f64::from(cell.x), f64::from(cell.y)) * self.scale;
        let from = at(tiles.position);
        Rect::at(from, at(tiles.end()) - from)
    }

    /// The map's own ground, without the words.
    fn map(self) -> Rect {
        self.rect(CellRect::at(Cell::ZERO, self.size))
    }

    /// The map and its words with the room round them: what is darkened behind them, and what a tap takes away.
    fn panel(self) -> Rect {
        let map = self.map();
        let size = map.size + Vec2::new(GAP + legend::WIDTH, 0.0);
        Rect::at(map.position, size).grow(MARGIN)
    }

    /// Where a place of the world lies on the map, to the part of its tile.
    fn place(self, city: CityNow<'_>, at: Vec2) -> Vec2 {
        let tile = city.world_to_tile(at);
        let ground = city.grid().rect_of(CellRect::at(tile, Cell::ONE));
        let into = at - ground.position;
        let part = Vec2::new(into.x() / ground.size.x(), into.y() / ground.size.y());
        self.corner + (Vec2::new(f64::from(tile.x), f64::from(tile.y)) + part) * self.scale
    }
}

/// The map of the day, and the way she has walked since its dawn.
#[derive(Clone, Debug, Default)]
pub struct DayMap {
    /// Where she was each time she had gone a tile further, and whether she was running.
    way: Vec<(Vec2, bool)>,
    still: Option<Still>,
}

impl DayMap {
    /// A day's dawn, the next attempt's too: nothing is walked yet and nothing of the last day is kept.
    pub fn day_begins(&mut self) {
        self.way.clear();
        self.still = None;
    }

    /// She stands here after a step. Her way is kept a tile apart, whether or not the map shows, so that it holds the
    /// whole day when it is first asked for.
    pub fn walked(&mut self, her: &HerNow) {
        let apart = tuning::TILE_SIZE as f64;
        let gone = self
            .way
            .last()
            .is_none_or(|(last, _)| her.place.distance_to(*last) >= apart);
        if gone {
            self.way.push((her.place, her.run_excess > 0.0));
        }
    }

    /// Writes the map over the screen.
    pub fn draw(&mut self, now: MapNow<'_>, list: &mut DrawList) {
        if !self.still.as_ref().is_some_and(|still| still.holds(now)) {
            self.still = Some(Still::of(now, Frame::of(now.city.map.size_in_tiles())));
        }
        let Some(still) = &self.still else { return };
        let frame = still.frame();
        list.add_all(still.under());
        for &(at, is_running) in &self.way {
            let tiles = CellRect::at(now.city.world_to_tile(at), Cell::ONE);
            list.add(filled(frame.rect(tiles), still::trail_color(is_running)));
        }
        list.add_all(still.over());
        her_mark(list, frame.place(now.city, now.her.place), now.her.facing);
    }

    /// Whether a tap at `at`, in px of the box the game is presented in, is on the map last drawn.
    pub fn is_on_the_map(&self, at: Vec2, fit: ScreenFit) -> bool {
        let on_the_design = to_design_space(at, fit.is_turned);
        self.still
            .as_ref()
            .is_some_and(|still| still.frame().panel().has_point(on_the_design))
    }
}

fn filled(on: Rect, color: Color) -> Drawn {
    Drawn::new(Layer::Screen, 0.0, Shape::Filled(on)).tinted(color)
}

/// Her mark: a point the way she faces, its middle where she is.
fn her_mark(list: &mut DrawList, at: Vec2, facing: Vec2) {
    let ahead = if facing == Vec2::ZERO {
        Vec2::DOWN
    } else {
        facing.normalized()
    };
    let across = Vec2::new(-ahead.y(), ahead.x()) * (HER_WIDTH * 0.5);
    let back = at - ahead * (HER_LENGTH / 3.0);
    let tip = at + ahead * (HER_LENGTH * 2.0 / 3.0);
    let points = vec![tip, back + across, back - across];
    let edge = vec![tip, back + across, back - across, tip];
    let line = |shape, color| Drawn::new(Layer::Screen, 0.0, shape).tinted(color);
    list.add(line(Shape::Outline(points), HER));
    list.add(line(Shape::Line(edge, HER_EDGE), Color::BLACK));
}

#[cfg(test)]
mod tests;
