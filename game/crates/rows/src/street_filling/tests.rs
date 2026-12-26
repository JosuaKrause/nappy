//! Carried over from `tests/test_street_filling.gd`: how the pieces are cut and stood. What it reads off the pixels
//! (each piece standing on its lowest pixel, the sign whole) waits for a part that reads pictures.

use super::*;
use crate::test_art;
use base::tuning;

fn every() -> Vec<Picture> {
    let mut shown = Vec::new();
    for runs_up in [false, true] {
        shown.push(barrier(runs_up, false));
        shown.push(barrier(runs_up, true));
        shown.push(roadworks(runs_up));
    }
    shown.push(crane());
    shown
}

#[test]
fn every_picture_and_shadow_is_there_and_holds_the_middle_of_the_street() {
    for shown in every() {
        assert!(
            test_art::lies_on(shown.middle(), &shown.picture()),
            "{}",
            shown.picture()
        );
        assert!(
            test_art::lies_on(shown.middle_of_the_shadow(), &shown.shadow()),
            "{}",
            shown.shadow()
        );
    }
}

#[test]
fn the_furthest_piece_comes_first_and_no_two_show_the_same_part() {
    for shown in every() {
        let pieces = shown.pieces();
        for pair in pieces.windows(2) {
            assert!(pair[0].foot() <= pair[1].foot(), "{}", shown.picture());
        }
        let size = test_art::size(&shown.picture());
        let whole = Rect::new(0.0, 0.0, size.x(), size.y());
        let parts: Vec<Rect> = pieces
            .iter()
            .flat_map(|piece| piece.parts())
            .map(|&part| if part.has_area() { part } else { whole })
            .collect();
        for (n, one) in parts.iter().enumerate() {
            for other in &parts[n + 1..] {
                assert!(
                    !one.intersects(*other),
                    "{}: {one:?} {other:?}",
                    shown.picture()
                );
            }
        }
    }
}

#[test]
fn a_row_going_away_stands_wall_to_wall_in_pieces_no_further_apart_than_a_tile() {
    for at_a in [false, true] {
        let feet: Vec<f64> = barrier(false, at_a)
            .pieces()
            .iter()
            .map(Piece::foot)
            .collect();
        let tile = tuning::TILE_SIZE as f64;
        assert!(feet.len() > 1);
        assert!(feet.windows(2).all(|pair| pair[1] - pair[0] <= tile));
        assert!(feet[feet.len() - 1] - feet[0] > 6.0 * tile);
    }
}

/// The cut takes out what is taken and nothing else: what is left and what is taken make up the part.
#[test]
fn a_part_with_a_hole_cut_out_of_it_keeps_the_rest() {
    let part = Rect::new(0.0, 0.0, 10.0, 10.0);
    let hole = Rect::new(2.0, 2.0, 3.0, 3.0);
    let left = without(&[part], &[hole]);
    assert_eq!(
        left.iter().map(|rest| rest.area()).sum::<f64>(),
        100.0 - 9.0
    );
    assert!(left.iter().all(|rest| !rest.intersects(hole)));
}
