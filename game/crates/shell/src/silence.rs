//! How long a fetch may say nothing before it is given up.

/// How far two looks at a fetch are apart.
pub(crate) const LOOK_EVERY_MS: i32 = 1_000;
/// A fetch of which nothing comes for so many looks is given up and counts as one that failed, so that it is asked for
/// again. The wait begins anew with each piece: a sheet on a slow line, which the day's others share, is left to arrive.
/// `index.html` waits for the program as long.
const SILENT_AFTER: u32 = 30;

/// The wait for one fetch. **It is counted in looks and not read off a clock**: while the page itself stands still, as it
/// does while a slow machine makes the city, what has come lies unheard, and a clock would take the page's own silence for
/// the server's. A page that stood still looks once when it goes on, and hears what has come before it looks again.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(crate) struct Silence {
    looks: u32,
}

impl Silence {
    /// Nothing came since the last look. True once that has been so for too long.
    pub fn look(&mut self) -> bool {
        self.looks += 1;
        self.looks >= SILENT_AFTER
    }

    /// Something came: the wait begins anew.
    pub fn is_broken(&mut self) {
        *self = Self::default();
    }

    /// How many seconds a fetch was given.
    pub fn seconds() -> i64 {
        i64::from(SILENT_AFTER) * i64::from(LOOK_EVERY_MS) / 1000
    }
}

#[cfg(test)]
mod tests;
