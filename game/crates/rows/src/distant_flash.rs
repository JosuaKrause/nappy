//! How long the building's windows stay dark between two flashes far off.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/interior/interior_scene.gd`.

use base::angles;

/// The longest the windows stay dark between two flashes, in seconds.
pub const FINALE_DISTANT_FLASH_MAX_SECONDS: f64 = 5.0;

/// The shortest, in seconds: shorter than a flash lasts, so two may overlap, which reads as a double flash.
pub const FINALE_DISTANT_FLASH_MIN_SECONDS: f64 = 0.1;

/// The shape of the curve the waits are drawn from, solved so that their mean is
/// `tuning::FINALE_DISTANT_FLASH_MEAN_SECONDS`.
pub const FINALE_DISTANT_FLASH_SHAPE_B: f64 = 12.343;

/// The wait a uniform draw `u` in `[0, 1)` gives: a scaled Kumaraswamy draw, short-biased and smooth, bounded
/// by `FINALE_DISTANT_FLASH_MIN_SECONDS` and `_MAX_SECONDS` with its mean set by the shape constant — see that
/// constant's own doc for the formula and for why `B` is not a number to edit by feel. **Its inverse CDF is
/// closed form**, which is why this is one expression and not a rejection loop: a loop would draw a variable
/// number of values from the stream and make how many times the windows flash depend on how many times the dice
/// were rolled, so a seed would stop replaying the same night. Static and pure so that the curve is a function
/// of the draw alone; the night's waits are this applied to each next draw of its own stream.
pub fn distant_flash_wait(u: f64) -> f64 {
    let span = FINALE_DISTANT_FLASH_MAX_SECONDS - FINALE_DISTANT_FLASH_MIN_SECONDS;
    FINALE_DISTANT_FLASH_MIN_SECONDS
        + span * (1.0 - angles::pow(1.0 - u, 1.0 / FINALE_DISTANT_FLASH_SHAPE_B)).sqrt()
}

#[cfg(test)]
mod tests;
