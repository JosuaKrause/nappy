//! What the engine's answers cannot show, since hardly any outline comes to it.

use super::{Spot, closest_on};
use crate::Vec2;

/// Clipper2 cuts nothing that reaches past a quarter of what an `i64` holds, which is 2^44 px.
#[test]
fn a_place_is_taken_up_to_the_farthest_step_and_not_past_it() {
    let edge = 17_592_186_044_416.0_f32;
    let farthest = 1_i64 << 61;
    for (sign, step) in [(1.0, farthest), (-1.0, -farthest)] {
        let (at, past) = (sign * edge, sign * edge.next_up());
        let taken = |x, y| Spot::of(Vec2 { x, y });
        assert_eq!(taken(at, 0.0), Some(Spot { x: step, y: 0 }));
        assert_eq!(taken(0.0, at), Some(Spot { x: 0, y: step }));
        assert_eq!(taken(past, 0.0), None);
        assert_eq!(taken(0.0, past), None);
    }
}

/// As `nearbyint()` does, which Clipper2 asks.
#[test]
fn the_nearest_place_of_a_line_is_rounded_to_the_even_step_at_a_half() {
    let (from, to) = (Spot { x: 0, y: 0 }, Spot { x: 2, y: 2 });
    assert_eq!(closest_on(Spot { x: 1, y: 0 }, from, to), from);
    assert_eq!(closest_on(Spot { x: 2, y: 1 }, from, to), to);
}
