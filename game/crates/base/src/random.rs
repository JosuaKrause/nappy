//! Random draws that come out as Godot's `RandomNumberGenerator` gives them.
//!
//! Follows the engine's `core/math/random_pcg.cpp` and `thirdparty/misc/pcg.cpp`; their notices stand in the crate's `LICENSE-godot.txt` and `LICENSE-pcg.txt`.

const MULTIPLIER: u64 = 6_364_136_223_846_793_005;
/// Which of the many rows of PCG32 it is: the engine gives every generator the same.
const INCREMENT: u64 = (1_442_695_040_888_963_407 << 1) | 1;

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
        let mut row = Self { seed, state: 0 };
        row.next();
        row.state = row.state.wrapping_add(seed as u64);
        row.next();
        row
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
        i64::from(self.next())
    }

    /// A whole number from `least` to `most`, both in. Takes nothing from the row where the two are one number, and
    /// takes them in either order. Both are narrowed to 32 bits.
    pub fn randi_range(&mut self, least: i64, most: i64) -> i64 {
        let (least, most) = (least as i32, most as i32);
        if least == most {
            return i64::from(least);
        }
        let (least, most) = (least.min(most), least.max(most));
        let spread = most.abs_diff(least);
        let drawn = match spread.checked_add(1) {
            Some(bound) => self.below(bound),
            None => self.next(),
        };
        i64::from(least) + i64::from(drawn)
    }

    /// A float from 0 to 1, a 32-bit one widened.
    pub fn randf(&mut self) -> f64 {
        f64::from(self.next_float())
    }

    /// A float from `least` to `most`: worked out in 32 bits, both narrowed first.
    pub fn randf_range(&mut self, least: f64, most: f64) -> f64 {
        let (least, most) = (least as f32, most as f32);
        f64::from(self.next_float() * (most - least) + least)
    }

    /// The next 32 bits of the row: PCG's step and its output, `pcg32_random_r()`.
    fn next(&mut self) -> u32 {
        let old = self.state;
        self.state = old.wrapping_mul(MULTIPLIER).wrapping_add(INCREMENT);
        let shifted = (((old >> 18) ^ old) >> 27) as u32;
        shifted.rotate_right((old >> 59) as u32)
    }

    /// A number under `bound`, each as likely: what falls in the uneven rest is drawn again.
    fn below(&mut self, bound: u32) -> u32 {
        let uneven = bound.wrapping_neg() % bound;
        loop {
            let drawn = self.next();
            if drawn >= uneven {
                return drawn % bound;
            }
        }
    }

    /// The zeros at the front of one draw say how small it is, and a second draw is its digits.
    fn next_float(&mut self) -> f32 {
        let size = self.next();
        if size == 0 {
            return 0.0;
        }
        let digits = (self.next() | 0x8000_0001) as f32;
        // 2 to the power of -(32 + the zeros), written as the bits of its float.
        digits * f32::from_bits((127 - 32 - size.leading_zeros()) << 23)
    }
}

#[cfg(test)]
mod tests;
