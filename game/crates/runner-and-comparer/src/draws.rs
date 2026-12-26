//! How many draws a generator has taken, from where it stands.

/// PCG32's step, as the engine sets every generator up: `state * MULTIPLIER + INCREMENT`.
const MULTIPLIER: u64 = 6_364_136_223_846_793_005;
const INCREMENT: u64 = 2_885_390_081_777_926_815;

/// How many numbers of its row lie between two states of a generator (`rng.state`, [`base::random::Random::state`]): the
/// draws since it was seeded, where `from` is the state its seed put it in. The low 32 bits, since a generator that was
/// set back stands nearly a whole round of 2^64 further.
///
/// Found bit by bit: the row's lowest n bits come round every 2^n steps, so each bit of the state says one bit of the
/// distance.
pub fn draws_between(from: i64, to: i64) -> u32 {
    let (mut state, to) = (from as u64, to as u64);
    let (mut by, mut plus) = (MULTIPLIER, INCREMENT);
    let mut distance = 0u64;
    for bit in 0..64 {
        if (state ^ to) >> bit & 1 == 1 {
            state = state.wrapping_mul(by).wrapping_add(plus);
            distance |= 1 << bit;
        }
        // Two steps of this size are one of the next.
        plus = by.wrapping_add(1).wrapping_mul(plus);
        by = by.wrapping_mul(by);
    }
    distance as u32
}

#[cfg(test)]
mod tests;
