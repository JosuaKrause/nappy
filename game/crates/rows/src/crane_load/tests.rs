//! What hangs from the crane goes over into itself (`tests/test_crane_load_sprite.gd` holds the drawing of it).

use super::*;
use crate::test_art;

#[test]
fn every_picture_of_a_swing_is_there() {
    for a_loop in [tank(), shadow()] {
        for number in 0..PICTURES {
            let named = a_loop.picture(number);
            assert!(test_art::exists(&named), "{named}");
        }
    }
}

#[test]
fn a_swing_later_it_shows_the_picture_it_began_with() {
    assert_eq!(tank().number_at(0.0), tank().number_at(lasts()));
    assert_eq!(tank().number_at(lasts() - 0.001), PICTURES - 1);
}
