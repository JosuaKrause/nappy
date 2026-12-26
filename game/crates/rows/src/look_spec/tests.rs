//! Which of its look's pictures a thing on a tile is drawn in. Carries over `tests/test_look_spec.gd`.

use super::*;
use crate::event_def::Look;
use base::Cell;

const TILES: i32 = 12;

#[test]
fn a_look_with_one_picture_is_drawn_in_it_everywhere() {
    let look = LookSpec::of(Look::DeliveryVan);
    for tile in [Cell::new(0, 0), Cell::new(-5, 12), Cell::new(4000, 4000)] {
        assert_eq!(look.variant_at(tile), 0);
    }
}

#[test]
fn along_a_street_every_picture_is_seen_and_none_for_long() {
    let look = LookSpec::of(Look::RepairVan).in_variants(3);
    for across in [33, 70, 101, 140] {
        for runs_up in [false, true] {
            let mut seen = [false; 3];
            let (mut run, mut longest, mut last) = (0, 0, -1);
            for i in 60..60 + TILES {
                let tile = if runs_up {
                    Cell::new(across, i)
                } else {
                    Cell::new(i, across)
                };
                let picture = look.variant_at(tile);
                seen[picture as usize] = true;
                run = if picture == last { run + 1 } else { 1 };
                longest = longest.max(run);
                last = picture;
            }
            assert_eq!(seen, [true; 3], "the street at {across}");
            assert!(
                longest <= 4,
                "the street at {across} has {longest} alike in a row"
            );
        }
    }
}

#[test]
fn a_refined_look_keeps_each_tiles_picture() {
    let look = LookSpec::of(Look::RepairVan).in_variants(3);
    let refined = look
        .casting_no_shadow()
        .warning_as(WarningPicture::DogAlert);
    for i in 0..TILES {
        let tile = Cell::new(60 + i, 70);
        assert_eq!(refined.variant_at(tile), look.variant_at(tile));
    }
}
