//! Random draws that come out as Godot's `RandomNumberGenerator` gives them.

/// A row of draws from a seed: PCG32 as Godot sets it up, so a seed gives the city and the days it gives in the old
/// game. The names are the engine's, since the order and the kind of every draw is what a port has to keep.
///
/// Each whole draw takes one number of the row, more where it falls in the uneven rest (`randi_range`), and each
/// float two, or one where the first is 0. A copy goes on from where the first stood.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Random {
    seed: i64,
    state: u64,
}

impl Random {
    /// Set to `seed`, as `rng.seed = seed` sets a fresh one.
    pub fn new(seed: i64) -> Self {
        todo!()
    }

    /// The seed it was set to.
    pub fn seed(&self) -> i64 {
        self.seed
    }

    /// Where in its row it stands: `rng.state`, its 64 bits read as a script reads them, so it may be negative. The crowd
    /// dresses everybody by it. A generator set to go on from another's state is that one's `clone()`.
    pub fn state(&self) -> i64 {
        self.state as i64
    }

    /// The next number, from 0 to 4,294,967,295.
    pub fn randi(&mut self) -> i64 {
        todo!()
    }

    /// A whole number from `least` to `most`, both in. Takes nothing from the row where the two are one number, and
    /// takes them in either order. Both are narrowed to 32 bits.
    pub fn randi_range(&mut self, least: i64, most: i64) -> i64 {
        todo!()
    }

    /// A float from 0 to 1, a 32-bit one widened.
    pub fn randf(&mut self) -> f64 {
        todo!()
    }

    /// A float from `least` to `most`: worked out in 32 bits, both narrowed first.
    pub fn randf_range(&mut self, least: f64, most: f64) -> f64 {
        todo!()
    }
}
