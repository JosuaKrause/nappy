//! Every sack and heap stands on its ground point: what `tests/test_trash_kit.gd` asks of the pictures that lie
//! here.

use super::*;
use crate::test_art;

#[test]
fn every_picture_holds_its_ground_point() {
    for thing in [
        "sack_a",
        "sack_b",
        "sack_torn",
        "sacks_two",
        "heap_small_across",
        "heap_small_up",
        "heap_boards_across",
        "heap_boards_up",
        "heap_large_across",
        "heap_large_up",
    ] {
        assert!(
            test_art::lies_on(ground_point(thing), &picture(thing)),
            "{thing}"
        );
        assert!(
            test_art::lies_on(shadow_ground_point(thing), &shadow(thing)),
            "{thing}"
        );
        assert!(covers(thing).has_area(), "{thing}");
    }
}
