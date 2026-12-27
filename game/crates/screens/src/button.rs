//! A round button with a symbol and no words, and the hold that fills it. Replaces `src/ui/mode_button.gd`.
//!
//! Every button has one neutral fill, since a hue means something elsewhere; the symbol carries the difference.

use crate::text::{Paper, Style, disc, lay, line, line_height};
use base::floats::{clampf, minf};
use base::{Color, Rect, Vec2, palette, screen};
use paint::{DrawList, Shape};
use ports::Pointer;

/// The disc's radius.
pub(crate) const RADIUS: f64 = 46.0;
/// The symbol is half as wide as the disc.
const ICON: f64 = RADIUS;
/// The seconds a restart is held for.
const HOLD_SECONDS: f64 = 1.0;
const HOLD_FILL: Color = Color::with_alpha(1.0, 1.0, 1.0, 0.4);
/// The sweep's parts for a whole round.
const HOLD_PARTS: f64 = 48.0;
const LETTER_SIZE: f64 = 18.0;
const LETTER_INSET: f64 = 12.0;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Symbol {
    Restart,
    Continue,
    Joystick,
    Tap,
}

impl Symbol {
    fn picture(self) -> &'static str {
        match self {
            Self::Restart => "ui/restart",
            Self::Continue => "ui/continue",
            Self::Joystick => "ui/joystick",
            Self::Tap => "ui/tap",
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct ModeButton {
    symbol: Symbol,
    /// A letter in the disc's lower right, empty for none.
    letter: &'static str,
    middle: Vec2,
    is_pressed_look: bool,
    is_hovered: bool,
    /// Who holds it, for how long, and whether it has filled.
    held: Option<(Pointer, f64, bool)>,
}

impl ModeButton {
    pub fn new(symbol: Symbol, letter: &'static str, middle: Vec2) -> Self {
        Self {
            symbol,
            letter,
            middle,
            is_pressed_look: false,
            is_hovered: false,
            held: None,
        }
    }

    pub(crate) fn middle(&self) -> Vec2 {
        self.middle
    }

    pub(crate) fn stand_at(&mut self, middle: Vec2) {
        self.middle = middle;
    }

    /// The disc's margin of 5%, and the square a third of the radius past the button's own, whichever catches:
    /// a thumb does not land on a disc to the pixel.
    pub fn contains(&self, point: Vec2) -> bool {
        let own = Rect::at(
            self.middle - Vec2::new(RADIUS, RADIUS),
            Vec2::new(RADIUS, RADIUS) * 2.0,
        );
        screen::contains(point, self.middle, RADIUS) || own.grow(RADIUS / 3.0).has_point(point)
    }

    /// Starts a hold, unless somebody already holds it.
    pub fn begin_hold(&mut self, by: Pointer) -> bool {
        if self.held.is_some() {
            return false;
        }
        self.held = Some((by, 0.0, false));
        self.is_pressed_look = true;
        true
    }

    pub fn is_held_by(&self, by: Pointer) -> bool {
        self.held.is_some_and(|held| held.0 == by)
    }

    pub fn is_held(&self) -> bool {
        self.held.is_some()
    }

    /// Lets go of what `by` holds.
    pub fn end_hold(&mut self, by: Pointer) {
        if self.is_held_by(by) {
            self.cancel_hold();
        }
    }

    pub fn cancel_hold(&mut self) {
        self.held = None;
        self.is_pressed_look = false;
    }

    /// Answers true once, the moment the disc is full, not at the release.
    pub fn step(&mut self, delta: f64) -> bool {
        let Some((_, held_for, filled)) = &mut self.held else {
            return false;
        };
        *held_for += delta;
        // The pressed flash gives way to the sweep as soon as there is one.
        if *held_for > 0.0 {
            self.is_pressed_look = false;
        }
        let fills = !*filled && *held_for >= HOLD_SECONDS;
        *filled |= fills;
        fills
    }

    pub(crate) fn progress(&self) -> f64 {
        self.held
            .map_or(0.0, |held| clampf(held.1 / HOLD_SECONDS, 0.0, 1.0))
    }

    pub fn force_pressed_look(&mut self) {
        self.is_pressed_look = true;
    }

    /// Ends the look of a press; what the mouse rests on stays lit.
    pub fn release_the_look(&mut self) {
        self.is_pressed_look = false;
    }

    /// Back to rest, and to nothing hovered.
    pub fn rest(&mut self) {
        self.cancel_hold();
        self.is_hovered = false;
    }

    pub fn set_hovered(&mut self, is_hovered: bool) {
        self.is_hovered = is_hovered;
    }

    pub fn draw(&self, paper: &Paper, list: &mut DrawList) {
        let fill = if self.is_pressed_look {
            palette::BUTTON_PRESSED
        } else if self.is_hovered || self.is_held() {
            palette::BUTTON_HOVER
        } else {
            palette::BUTTON_FILL
        };
        lay(list, fill, disc(self.middle, RADIUS));
        if let Some(picture) = paper.pictures.find(self.symbol.picture()) {
            let size = paper.pictures.region(picture).size;
            let fit = minf(ICON / size.x(), ICON / size.y());
            let size = size * fit;
            let on = Rect::at(self.middle - size * 0.5, size);
            lay(list, palette::BUTTON_SYMBOL, Shape::picture(picture, on));
        }
        if !self.letter.is_empty() {
            let right = self.middle.x() + RADIUS - LETTER_INSET;
            let bottom = self.middle.y() + RADIUS - LETTER_INSET * 0.5;
            let left = right - paper.width(self.letter, LETTER_SIZE);
            let style = Style::plain(LETTER_SIZE, palette::BUTTON_SYMBOL);
            line(
                list,
                self.letter,
                left,
                bottom - line_height(LETTER_SIZE),
                style,
            );
        }
        let progress = self.progress();
        if self.symbol == Symbol::Restart && progress > 0.0 {
            // From twelve o'clock, clockwise.
            let parts = (HOLD_PARTS * progress).ceil().max(1.0) as u32;
            let mut points = vec![self.middle];
            points.extend((0..=parts).map(|part| {
                let share = f64::from(part) / f64::from(parts);
                let angle = -std::f64::consts::FRAC_PI_2 + std::f64::consts::TAU * progress * share;
                self.middle + Vec2::new(base::angles::cos(angle), base::angles::sin(angle)) * RADIUS
            }));
            lay(list, HOLD_FILL, Shape::Outline(points));
        }
    }
}

#[cfg(test)]
mod tests;
