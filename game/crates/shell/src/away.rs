//! How long the page waits for a drawing surface the browser took.

/// What the page says while the surface is gone, so that it never stands still with nothing said.
pub(crate) const AWAY_SENTENCE: &str = "Waiting for the picture to come back";
/// After this much of it the page gives up: a browser that refuses to give the surface back never says so.
const GIVES_UP_AFTER_MS: f64 = 5_000.0;
/// The most one picture adds to the wait. A tab nobody sees asks for no picture, and its time is not waited.
const MOST_A_PICTURE_MS: f64 = 250.0;

/// The wait for a surface.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(crate) struct Away {
    waited: f64,
    last: Option<f64>,
}

impl Away {
    /// The picture at `now` found no surface. True once it has been away too long.
    pub fn wait(&mut self, now: f64) -> bool {
        if let Some(last) = self.last.replace(now) {
            self.waited += (now - last).clamp(0.0, MOST_A_PICTURE_MS);
        }
        self.waited >= GIVES_UP_AFTER_MS
    }

    /// The surface is there: the next time it goes, the wait is a new one.
    pub fn is_back(&mut self) {
        *self = Self::default();
    }
}

#[cfg(test)]
mod tests;
