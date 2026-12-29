//! How a number that is taken again and again is spread.

/// A tenth of a unit: as fine as a browser's clock tells the time.
const FINE: f64 = 10.0;
/// What is as large as this or larger is kept as this.
const MOST: f64 = 1000.0;

/// **How often each value came, in tenths**: so that the file can say what the middle one was and which only one in a
/// hundred passed, over a walk of any length, with nothing kept of the single ones.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Spread {
    how_often: Vec<u32>,
    all: u32,
}

impl Spread {
    pub(crate) fn take(&mut self, value: f64) {
        // Never below 0 and never past the end, so the number fits.
        let line = (value.clamp(0.0, MOST) * FINE).round() as usize;
        if self.how_often.len() <= line {
            self.how_often.resize(line + 1, 0);
        }
        self.how_often[line] += 1;
        self.all += 1;
    }

    /// The value that `share` of all were at or below, to the tenth: 0.5 for the middle one. 0 where none was taken.
    pub(crate) fn at(&self, share: f64) -> f64 {
        let wanted = (f64::from(self.all) * share).ceil().max(1.0);
        let mut so_far = 0.0;
        for (tenths, often) in (0_u32..).zip(&self.how_often) {
            so_far += f64::from(*often);
            if so_far >= wanted {
                return f64::from(tenths) / FINE;
            }
        }
        0.0
    }
}

#[cfg(test)]
mod tests;
