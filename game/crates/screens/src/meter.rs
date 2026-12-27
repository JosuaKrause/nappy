//! One labeled bar of 0 to 100 with marks at its thresholds. Replaces `src/ui/meter_bar.gd`.

use crate::text::{Paper, Style, ascent, lay, line};
use base::floats::{clampf, is_equal_approx, minf};
use base::{Color, Rect, Vec2, tuning};
use paint::{DrawList, Shape};

/// The bar's place under its word, and its height.
const BAR_TOP: f64 = 15.0;
const BAR_HEIGHT: f64 = 16.0;
/// The base line of the word and the number.
const BASE_LINE: f64 = 11.0;
const WORD_SIZE: f64 = 11.0;
/// The number stands ragged to the left of this box at the bar's right end.
const NUMBER_FROM_RIGHT: f64 = 32.0;
const NUMBER_BOX: f64 = 30.0;
/// The most the bar may look full before it is: a bar that looks full is full.
const MOST_BEFORE_FULL: f64 = 0.99;

const BACKGROUND: Color = Color::with_alpha(0.06, 0.06, 0.09, 0.72);
const BORDER: Color = Color::with_alpha(1.0, 1.0, 1.0, 0.28);
const MARKER: Color = Color::with_alpha(1.0, 1.0, 1.0, 0.55);
const TEXT: Color = Color::with_alpha(1.0, 1.0, 1.0, 0.85);

#[derive(Clone, Debug)]
pub struct MeterBar {
    label: &'static str,
    fill: Color,
    /// The color the fill goes to as the bar nears full.
    full: Color,
    markers: &'static [f64],
    value: f64,
}

impl MeterBar {
    pub fn new(label: &'static str, fill: Color, full: Color, markers: &'static [f64]) -> Self {
        Self {
            label,
            fill,
            full,
            markers,
            value: 0.0,
        }
    }

    /// Held to the meter's range; a value that is near enough the one shown is not taken.
    pub fn show_value(&mut self, value: f64) {
        let held = clampf(value, 0.0, tuning::METER_MAX);
        if !is_equal_approx(held, self.value) {
            self.value = held;
        }
    }

    /// The number it prints, floored: 100 only when it is full.
    pub(crate) fn displayed_value(value: f64) -> i64 {
        value.floor() as i64
    }

    pub(crate) fn displayed_fraction(value: f64, most: f64) -> f64 {
        if value < most {
            minf(value / most, MOST_BEFORE_FULL)
        } else {
            value / most
        }
    }

    /// With its upper left corner at `at`, `width` wide.
    pub fn draw(&self, at: Vec2, width: f64, paper: &Paper, list: &mut DrawList) {
        let bar = Rect::at(at + Vec2::new(0.0, BAR_TOP), Vec2::new(width, BAR_HEIGHT));
        let fraction = Self::displayed_fraction(self.value, tuning::METER_MAX);
        lay(list, BACKGROUND, Shape::Filled(bar));
        let filled = Rect::at(bar.position, Vec2::new(width * fraction, BAR_HEIGHT));
        lay(
            list,
            self.fill.lerp(self.full, fraction),
            Shape::Filled(filled),
        );
        for marker in self.markers {
            let x = at.x() + width * (marker / tuning::METER_MAX);
            let ends = vec![
                Vec2::new(x, at.y() + BAR_TOP - 2.0),
                Vec2::new(x, at.y() + BAR_TOP + BAR_HEIGHT + 2.0),
            ];
            lay(list, MARKER, Shape::Line(ends, 1.5));
        }
        let (left, top) = (bar.position.x(), bar.position.y());
        let (right, bottom) = (bar.end().x(), bar.end().y());
        let round = vec![
            Vec2::new(left, top),
            Vec2::new(right, top),
            Vec2::new(right, bottom),
            Vec2::new(left, bottom),
            Vec2::new(left, top),
        ];
        lay(list, BORDER, Shape::Line(round, 1.0));
        let style = Style::plain(WORD_SIZE, TEXT);
        let top = at.y() + BASE_LINE - ascent(WORD_SIZE);
        line(list, self.label, at.x() + 1.0, top, style);
        let number = format!("{:>3}", Self::displayed_value(self.value));
        let from =
            at.x() + width - NUMBER_FROM_RIGHT + NUMBER_BOX - paper.width(&number, WORD_SIZE);
        line(list, &number, from, top, style);
    }
}

#[cfg(test)]
mod tests;
