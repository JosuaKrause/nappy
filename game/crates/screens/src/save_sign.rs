//! The small disk that shows while a save is kept and a moment after. Replaces `src/ui/save_indicator.gd`.
//!
//! Every change of the save shows it from its start, fully for at least a second and as long as any change is
//! unanswered. A change that was not kept shows the disk struck through, at least ten seconds; only the newest
//! change decides which picture it is. It stands over every screen.

use crate::text::{Paper, lay};
use base::floats::maxf;
use base::{Color, Rect, Vec2};
use paint::{DrawList, Shape};
use ports::Told;

const LEAST_SHOWN_SECONDS: f64 = 1.0;
const LEAST_STRUCK_SECONDS: f64 = 10.0;
const FADE_SECONDS: f64 = 1.5;
const PEAK_ALPHA: f64 = 0.9;
/// In the lower right of the design box, clear of the pause button and the meters.
const MARGIN: f64 = 24.0;
const SIZE: f64 = 48.0;

#[derive(Clone, Copy, Debug, Default, PartialEq)]
enum Phase {
    #[default]
    Hidden,
    Full,
    Fading(f64),
}

/// What it shows and for how long still. It lives as long as the sitting, over every new start of the scene.
#[derive(Clone, Debug, Default)]
pub struct SaveSign {
    phase: Phase,
    /// The changes not yet answered, by their number, and the newest one begun.
    unanswered: Vec<u32>,
    newest: u32,
    is_struck: bool,
    shown_left: f64,
    struck_left: f64,
}

impl SaveSign {
    pub fn hear(&mut self, told: &Told) {
        match told {
            Told::SaveWritten(operation) | Told::SaveDeleted(operation) => self.begin(*operation),
            Told::SaveSettled { operation, kept }
            | Told::SaveDeletionSettled { operation, kept } => self.settle(*operation, *kept),
            _ => {}
        }
    }

    fn begin(&mut self, operation: u32) {
        self.unanswered.push(operation);
        self.newest = self.newest.max(operation);
        if self.phase != Phase::Full {
            self.phase = Phase::Full;
            self.shown_left = LEAST_SHOWN_SECONDS;
        }
    }

    /// An answer to a change not begun here, or answered already, is let pass.
    fn settle(&mut self, operation: u32, kept: bool) {
        let Some(at) = self.unanswered.iter().position(|one| *one == operation) else {
            return;
        };
        self.unanswered.remove(at);
        if operation == self.newest {
            self.is_struck = !kept;
            self.struck_left = if kept { 0.0 } else { LEAST_STRUCK_SECONDS };
        }
        if self.phase == Phase::Full && self.unanswered.is_empty() && self.owed() <= 0.0 {
            self.phase = Phase::Fading(FADE_SECONDS);
        }
    }

    pub fn step(&mut self, delta: f64) {
        match self.phase {
            Phase::Full => {
                let owed = self.owed();
                if !self.unanswered.is_empty() || delta < owed {
                    self.shown_left = maxf(self.shown_left - delta, 0.0);
                    self.struck_left = maxf(self.struck_left - delta, 0.0);
                    return;
                }
                self.shown_left = 0.0;
                self.struck_left = 0.0;
                self.fade(FADE_SECONDS, delta - owed);
            }
            Phase::Fading(left) => self.fade(left, delta),
            Phase::Hidden => {}
        }
    }

    fn fade(&mut self, left: f64, delta: f64) {
        if left - delta <= 0.0 {
            self.phase = Phase::Hidden;
            self.is_struck = false;
        } else {
            self.phase = Phase::Fading(left - delta);
        }
    }

    /// The seconds still owed of being fully shown, a pending change aside.
    fn owed(&self) -> f64 {
        let struck = if self.is_struck {
            self.struck_left
        } else {
            0.0
        };
        maxf(self.shown_left, struck)
    }

    #[cfg(test)]
    pub(crate) fn is_struck(&self) -> bool {
        self.is_struck
    }

    #[cfg(test)]
    pub(crate) fn is_idle(&self) -> bool {
        self.phase == Phase::Hidden
    }

    pub(crate) fn alpha(&self) -> f64 {
        match self.phase {
            Phase::Hidden => 0.0,
            Phase::Full => 1.0,
            Phase::Fading(left) => left / FADE_SECONDS,
        }
    }

    pub fn draw(&self, paper: &Paper, list: &mut DrawList) {
        if self.phase == Phase::Hidden {
            return;
        }
        let name = if self.is_struck {
            "ui/save_unavailable"
        } else {
            "ui/save"
        };
        let Some(picture) = paper.pictures.find(name) else {
            return;
        };
        let corner = base::screen::DESIGN_SIZE - Vec2::new(MARGIN + SIZE, MARGIN + SIZE);
        let on = Rect::at(corner, Vec2::new(SIZE, SIZE));
        let tint = Color::WHITE.faded_to(PEAK_ALPHA * self.alpha());
        lay(list, tint, Shape::picture(picture, on));
    }
}

#[cfg(test)]
mod tests;
