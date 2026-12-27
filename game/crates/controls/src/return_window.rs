//! Replaces `src/ui/return_window.gd`.

/// How long nothing is heard after a return, in milliseconds.
const DEAF_FOR: f64 = 500.0;

/// **The half second after the game is come back to, in which no press is heard** (inbox #534 in misty-toad): the tap that brings the page back is one the
/// game reads too, and it would go on from the pause before the player has seen it. The keys that are held are followed
/// all the same ([`crate::Controls::take`]).
///
/// It is measured on the clock of the device and not of the world, and read anew each time, so nothing can leave the game
/// deaf.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct ReturnWindow {
    /// **A return needs a leaving**: the page's own first focus as it loads is none, and the first tap after it has to
    /// reach the game.
    has_left: bool,
    deaf_until: Option<f64>,
    is_off: bool,
}

impl ReturnWindow {
    /// `is_off` for a rig, a run by `--no-focus-pause` and a picture taken by a script, which are never slowed by it.
    pub fn new(is_off: bool) -> Self {
        Self {
            is_off,
            ..Self::default()
        }
    }

    /// The page lost the keyboard or was hidden.
    pub fn leave(&mut self) {
        self.has_left = true;
    }

    /// The page has the keyboard again or is seen again, at `now` in milliseconds. A browser tells both, and the second
    /// finds the leaving spent.
    pub fn come_back(&mut self, now: f64) {
        if self.is_off || !self.has_left {
            return;
        }
        self.has_left = false;
        self.deaf_until = Some(now.trunc() + DEAF_FOR);
    }

    /// Whether what comes in at `now` is heard.
    pub fn hears(&self, now: f64) -> bool {
        self.deaf_until.is_none_or(|until| now.trunc() >= until)
    }
}

#[cfg(test)]
mod tests;
