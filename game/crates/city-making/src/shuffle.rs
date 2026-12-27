//! The one way everything here is put in a drawn order.

use base::Random;

/// Puts `items` in a drawn order, from the last place down. Each place takes one draw, and the first none.
pub(crate) fn shuffle<T>(items: &mut [T], draws: &mut Random) {
    for last in (1..items.len()).rev() {
        let other = draws.randi_range(0, last as i64);
        items.swap(last, other as usize);
    }
}

#[cfg(test)]
mod tests;
