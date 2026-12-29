//! How long a press waits for the pictures of its day, and when it goes on without them.

use shell::DaySheets;

/// The most a day waits for a line of which nothing comes, all its sheets together: long enough for one that was gone for a
/// moment to be back, and for a sheet that failed to be asked for again. What is arriving, however slowly, is waited for.
const AT_MOST_MS: f64 = 20_000.0;
/// Two pieces of a file no further apart than this came one after the other. A longer silence counts for good.
const BREATH_MS: f64 = 2_000.0;
/// One picture counts for no more: a page that was hidden or stood still itself heard of nothing meanwhile.
const A_PICTURE_AT_MOST_MS: f64 = 1_000.0;

/// The wait for the sheets one day needs, from when they are asked for: a line that was silent while the player read the
/// title has been waited for already.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct Wait {
    last: Option<f64>,
    /// What was here and how many pieces had come.
    heard: (usize, u32),
    /// How long nothing has come.
    quiet: f64,
    /// How long somebody has stood waiting while nothing came.
    stood: f64,
}

impl Wait {
    /// Asked at every picture. Whether everything the day needs is here, or was waited for long enough. `stands` is
    /// whether anybody waits.
    pub fn is_over(&mut self, sheets: &dyn DaySheets, stands: bool, now: f64) -> bool {
        let (here, of) = sheets.ready();
        let gone = now - self.last.replace(now).unwrap_or(now);
        if here >= of {
            self.quiet = 0.0;
            return true;
        }
        let heard = (here, sheets.pieces());
        if heard != self.heard {
            self.quiet = 0.0;
        }
        self.heard = heard;
        let gone = gone.clamp(0.0, A_PICTURE_AT_MOST_MS);
        self.quiet += gone;
        if stands && self.quiet > BREATH_MS {
            self.stood += gone;
        }
        self.quiet >= AT_MOST_MS || self.stood >= AT_MOST_MS
    }
}

#[cfg(test)]
mod tests;
