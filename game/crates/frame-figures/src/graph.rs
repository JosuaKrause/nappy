//! Replaces `src/ui/frame_graph.gd`: the lengths of the last pictures as bars.
//!
//! **A bar's class is decided when its picture is pushed and never again**, against the two fixed lines of 60 and 30
//! pictures a second and not against the mean, so a second of slow pictures shows every one as slow. Fed only while
//! its layer is on and emptied as it goes off.

use crate::{DebugLayer, Switches};
use base::{Color, Rect, Vec2, palette};
use paint::{DrawList, Drawn, Layer, Shape};

/// How many pictures the graph shows, one px each.
pub const GRAPH_PICTURES: usize = 240;

const HEIGHT: f64 = 48.0;
/// The line of 60 a second, and the top of the box, in milliseconds.
const COSTLY_MS: f64 = 16.7;
const TOP_MS: f64 = 33.3;

/// What a bar says of its picture.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PictureClass {
    Normal,
    Costly,
    Lethal,
}

impl PictureClass {
    fn of(seconds: f64) -> Self {
        let ms = seconds * 1000.0;
        if ms > TOP_MS {
            Self::Lethal
        } else if ms > COSTLY_MS {
            Self::Costly
        } else {
            Self::Normal
        }
    }
}

/// The bars, oldest first.
#[derive(Clone, Debug, Default)]
pub struct Graph {
    bars: std::collections::VecDeque<(f64, PictureClass)>,
}

impl Graph {
    /// A picture took `seconds`. Nothing is recorded while the graph is not shown, so that one switched off and on
    /// again, or behind the title, holds no picture nobody saw.
    pub fn push(&mut self, seconds: f64, switches: &Switches) {
        if !switches.shows(DebugLayer::Graph) {
            return;
        }
        self.bars.push_back((seconds, PictureClass::of(seconds)));
        if self.bars.len() > GRAPH_PICTURES {
            self.bars.pop_front();
        }
    }

    pub fn clear(&mut self) {
        self.bars.clear();
    }

    pub fn classes(&self) -> impl Iterator<Item = PictureClass> {
        self.bars.iter().map(|bar| bar.1)
    }

    /// In seconds, 0 with no bar.
    pub fn mean(&self) -> f64 {
        let total = self.bars.iter().fold(0.0, |total, bar| total + bar.0);
        total / self.bars.len().max(1) as f64
    }

    /// The box with its upper left corner at `corner` on the screen, the newest bar at its right. `text` is the
    /// readout's color.
    pub fn draw(&self, corner: Vec2, text: Color, list: &mut DrawList) {
        let width = GRAPH_PICTURES as f64;
        let mut fill = |x: f64, y: f64, w: f64, h: f64, color: Color| {
            let on = Rect::at(corner + Vec2::new(x, y), Vec2::new(w, h));
            list.add(Drawn::new(Layer::Screen, 0.0, Shape::Filled(on)).tinted(color));
        };
        let tall = |ms: f64| (ms / TOP_MS).clamp(0.0, 1.0) * HEIGHT;
        let up = |ms: f64| HEIGHT - tall(ms);
        fill(
            0.0,
            0.0,
            width,
            HEIGHT,
            Color::with_alpha(0.0, 0.0, 0.0, 0.75),
        );
        let half = Color::with_alpha(
            text.r.into(),
            text.g.into(),
            text.b.into(),
            f64::from(text.a) * 0.5,
        );
        for (i, (seconds, class)) in self.bars.iter().enumerate() {
            let height = tall(seconds * 1000.0);
            let color = match class {
                PictureClass::Lethal => palette::MARK_LETHAL,
                PictureClass::Costly => palette::MARK_COSTLY,
                PictureClass::Normal => half,
            };
            let x = width - self.bars.len() as f64 + i as f64;
            fill(x, HEIGHT - height, 1.0, height, color);
        }
        let mean = (!self.bars.is_empty()).then(|| up(self.mean() * 1000.0));
        for (ms, words) in [(COSTLY_MS, "60"), (TOP_MS, "30")] {
            line_across(list, corner, up(ms), text);
            let words = Shape::Text {
                words: words.to_owned(),
                at: corner + Vec2::new(2.0, up(ms) + 9.0),
                size: 9.0,
                outline: None,
            };
            list.add(Drawn::new(Layer::Screen, 0.0, words).tinted(text));
        }
        if let Some(mean) = mean {
            line_across(list, corner, mean, text);
        }
    }
}

/// A line of one px across the box, its middle `y` under the box's upper edge.
fn line_across(list: &mut DrawList, corner: Vec2, y: f64, color: Color) {
    let on = Rect::at(
        corner + Vec2::new(0.0, y - 0.5),
        Vec2::new(GRAPH_PICTURES as f64, 1.0),
    );
    list.add(Drawn::new(Layer::Screen, 0.0, Shape::Filled(on)).tinted(color));
}

#[cfg(test)]
mod tests;
