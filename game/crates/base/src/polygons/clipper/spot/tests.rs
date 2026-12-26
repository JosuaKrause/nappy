//! What the engine's answers cannot show, since hardly any outline comes to it.

use super::{Spot, closest_on};

/// As `nearbyint()` does, which Clipper2 asks.
#[test]
fn the_nearest_place_of_a_line_is_rounded_to_the_even_step_at_a_half() {
    let (from, to) = (Spot { x: 0, y: 0 }, Spot { x: 2, y: 2 });
    assert_eq!(closest_on(Spot { x: 1, y: 0 }, from, to), from);
    assert_eq!(closest_on(Spot { x: 2, y: 1 }, from, to), to);
}
