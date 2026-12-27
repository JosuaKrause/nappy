//! The morning fade from the title to day 1's park: the cover goes to black over the title, and then comes up from
//! black through morning colors to the normal picture. At black the title is closed and the opening shot is put up, so
//! that nothing appears during the fade. Replaces `src/day/morning_fade_clock.gd` and `morning_fade.gd`.

use base::{Color, Rect, floats::clampf};
use paint::{DrawList, Drawn, Layer, Shape};

/// Seconds the title takes to go to black.
const OUT_SECONDS: f64 = 0.4;
/// Seconds the park takes to come up from black: the opening shot's rest is counted from their end.
pub(crate) const IN_SECONDS: f64 = 1.2;
const BLACK: Color = Color::new(0.0, 0.0, 0.0);
/// The warm morning color the cover has turned to by [`MORNING_AT`] of the way in.
const MORNING: Color = Color::new(1.0, 0.9, 0.7);
const MORNING_AT: f64 = 0.5;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Phase {
    Out,
    In,
    Done,
}

/// The timing of the fade, and nothing else.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct MorningFadeClock {
    phase: Phase,
    elapsed: f64,
}

impl Default for MorningFadeClock {
    fn default() -> Self {
        Self {
            phase: Phase::Out,
            elapsed: 0.0,
        }
    }
}

impl MorningFadeClock {
    pub fn is_done(&self) -> bool {
        self.phase == Phase::Done
    }

    /// Moves on `delta` seconds. True on the call that reaches black. A step that runs past a phase's end does not
    /// carry the rest into the next one.
    pub fn advance(&mut self, delta: f64) -> bool {
        self.elapsed += delta;
        match self.phase {
            Phase::Out => {
                if self.elapsed >= OUT_SECONDS {
                    self.phase = Phase::In;
                    self.elapsed = 0.0;
                    return true;
                }
            }
            Phase::In => {
                if self.elapsed >= IN_SECONDS {
                    self.phase = Phase::Done;
                }
            }
            Phase::Done => {}
        }
        false
    }

    /// A press during the park's coming up: the normal picture at once. Nothing while the title goes to black, since
    /// there is no park under it yet.
    pub fn skip(&mut self) {
        if self.phase == Phase::In {
            self.phase = Phase::Done;
        }
    }

    /// The cover now, its strength as its alpha.
    pub fn cover(&self) -> Color {
        match self.phase {
            Phase::Out => BLACK.faded_to(clampf(self.elapsed / OUT_SECONDS, 0.0, 1.0)),
            Phase::In => {
                let along = clampf(self.elapsed / IN_SECONDS, 0.0, 1.0);
                let color = BLACK.lerp(MORNING, clampf(along / MORNING_AT, 0.0, 1.0));
                color.faded_to(1.0 - along)
            }
            Phase::Done => BLACK.faded_to(0.0),
        }
    }
}

/// The cover as it is drawn over the whole screen, the title included.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct MorningFade(pub MorningFadeClock);

impl MorningFade {
    /// Over `screen`, in the screen's own px; nothing once it is done.
    pub fn draw(&self, screen: Rect, list: &mut DrawList) {
        if !self.0.is_done() {
            let cover = Drawn::new(Layer::Screen, 0.0, Shape::Filled(screen));
            list.add(cover.tinted(self.0.cover()));
        }
    }
}

#[cfg(test)]
mod tests;
