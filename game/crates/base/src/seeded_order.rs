//! **An order of things drawn from their names**: each gets a value of its own from the text that names it (the
//! city's seed and which thing it is), and they come by it, the lowest first. So one more thing or one fewer
//! changes no other's value, and the same names come in the same order.
//!
//! **The value is the first number of a generator seeded with the text's hash, never the hash itself.** The
//! engine's hash of two texts that differ only in their last characters is nearly the same number, whatever
//! stands before them: by the raw hash the two sides of a street always follow each other, and the same few
//! things come first in every city. Generators seeded with neighboring numbers give first numbers that have
//! nothing to do with each other.
//!
//! Replaces `src/seeded_order.gd`.

/// The places in `names` in the order drawn, the lowest value first.
pub fn of(names: &[String]) -> Vec<usize> {
    todo!()
}
