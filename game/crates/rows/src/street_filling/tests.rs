//! Carried over from `tests/test_street_filling.gd`: how the pieces are cut and stood, and what their pictures show
//! of it. The pieces show all of a picture and no part twice, and on a street running across each stands where its
//! own feet are, so that whoever walks up from the side is over what stands further away and under what stands
//! nearer.

use super::*;
use crate::city_kit::drawn_art::{self, Picture as Art, SOLID};
use crate::test_art;
use base::tuning;
use std::collections::BTreeMap;
use std::rc::Rc;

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

/// How far a piece's lowest pixel may lie from where it stands, in px: the plates the sign's posts stand on reach
/// that far before them.
const NEAR_ITS_FEET: f64 = 8.0;

fn art_of(shown: &Picture) -> Rc<Art> {
    drawn_art::picture(&shown.picture())
}

/// Left, top, width and height of the pixels a part of a canvas takes, all of the canvas for one with no area.
fn pixels_of(part: Rect, art: &Art) -> (i64, i64, i64, i64) {
    if !part.has_area() {
        return (0, 0, art.width(), art.height());
    }
    (
        part.position.x() as i64,
        part.position.y() as i64,
        part.size.x() as i64,
        part.size.y() as i64,
    )
}

/// Which piece of `shown` each pixel of its canvas is in, by its place in the list.
fn piece_at(shown: &Picture, art: &Art) -> BTreeMap<(i64, i64), usize> {
    let mut at = BTreeMap::new();
    for (n, piece) in shown.pieces().iter().enumerate() {
        for &part in piece.parts() {
            let (left, top, wide, high) = pixels_of(part, art);
            for y in top..top + high {
                for x in left..left + wide {
                    at.insert((x, y), n);
                }
            }
        }
    }
    at
}

#[test]
fn the_pieces_show_every_pixel_of_their_picture() {
    for shown in every() {
        let art = art_of(&shown);
        let at = piece_at(&shown, &art);
        let lost: Vec<(i64, i64)> = (0..art.height())
            .flat_map(|y| (0..art.width()).map(move |x| (x, y)))
            .filter(|&(x, y)| art.shows(x, y, 1) && !at.contains_key(&(x, y)))
            .collect();
        assert!(
            lost.is_empty(),
            "{}: {} pixels are shown by no piece, the first at {:?}",
            shown.picture(),
            lost.len(),
            lost.first()
        );
    }
}

fn stands_at_its_feet(shown: &Picture, piece: &Piece) {
    let art = art_of(shown);
    let lowest = piece
        .parts()
        .iter()
        .filter_map(|&part| art.rect_within(pixels_of(part, &art), 1))
        .map(|used| used.end().y() - shown.middle().y())
        .fold(f64::NEG_INFINITY, base::floats::maxf);
    assert!(
        (lowest - piece.foot()).abs() <= NEAR_ITS_FEET,
        "{}: what is drawn at {:?} has its lowest pixel at {lowest} and stands at {}",
        shown.picture(),
        piece.parts(),
        piece.foot()
    );
}

#[test]
fn each_piece_of_a_row_going_away_stands_at_its_feet() {
    for at_a in [false, true] {
        let shown = barrier(false, at_a);
        for piece in shown.pieces() {
            stands_at_its_feet(&shown, piece);
        }
    }
}

/// The columns of the picture of the road dug up that lie beside the trench: what is there stands on the street.
const BEFORE_THE_TRENCH: i64 = 16;
const BEHIND_THE_TRENCH: i64 = 100;

#[test]
fn what_lies_beside_the_trench_stands_and_the_trench_is_under_all() {
    let shown = roadworks(false);
    let far_wall = shown.ground().position.y();
    let (mut standing, mut lying) = (0, 0);
    for piece in shown.pieces() {
        let beside = piece.parts().iter().all(|part| {
            part.end().x() <= BEFORE_THE_TRENCH as f64
                || part.position.x() >= BEHIND_THE_TRENCH as f64
        });
        if beside {
            standing += 1;
            stands_at_its_feet(&shown, piece);
        } else if piece.foot() <= far_wall {
            lying += 1;
        }
    }
    assert!(
        standing > 2,
        "the cones and the heaps stand ({standing} pieces)"
    );
    assert!(lying > 0, "the trench lies under whoever leans over it");
}

/// Which piece of a row is the sign's: the one that reaches over the feet of several trestles.
fn the_sign_of(shown: &Picture) -> usize {
    let height = |n: usize| shown.pieces()[n].parts()[0].size.y();
    (0..shown.pieces().len()).fold(0, |tallest, n| {
        if height(n) > height(tallest) {
            n
        } else {
            tallest
        }
    })
}

/// **The sign is in one piece whole**, and so no trestle's piece has a pixel of it. The two rows are the same
/// trestles with the sign on the other side, so what a trestle's piece shows is on the other row too, at the same
/// place from the middle of the street, or under the sign there.
#[test]
fn the_sign_of_a_row_is_whole_in_one_piece() {
    // How much lighter or darker a pixel is than the same one of the other row where it is of another thing; two
    // renders of one thing lie closer.
    const ANOTHER_THING: f64 = 0.12;
    for at_a in [false, true] {
        let (shown, other) = (barrier(false, at_a), barrier(false, !at_a));
        let (art, beside) = (art_of(&shown), art_of(&other));
        let (at, at_beside) = (piece_at(&shown, &art), piece_at(&other, &beside));
        let (sign_here, sign_beside) = (the_sign_of(&shown), the_sign_of(&other));
        let (mut strangers, mut of_the_sign) = (0, 0);
        for y in 0..art.height() {
            for x in 0..art.width() {
                if !art.shows(x, y, SOLID) {
                    continue;
                }
                if at.get(&(x, y)) == Some(&sign_here) {
                    of_the_sign += 1;
                    continue;
                }
                let there = Vec2::new(x as f64, y as f64) - shown.middle() + other.middle();
                let (tx, ty) = (there.x() as i64, there.y() as i64);
                if at_beside.get(&(tx, ty)) == Some(&sign_beside) {
                    continue;
                }
                let same = beside.shows(tx, ty, SOLID)
                    && (beside.luminance(tx, ty) - art.luminance(x, y)).abs() <= ANOTHER_THING;
                strangers += i32::from(!same);
            }
        }
        assert!(
            of_the_sign > 500 && strangers == 0,
            "{}: a trestle has {strangers} pixels of the sign, which has {of_the_sign} of its own",
            shown.picture()
        );
    }
}

/// **No cut goes through a thing she can come up to**: in the columns her stroller reaches over the edge of the
/// closed ground, what is on one side of a cut does not go on on the other.
#[test]
fn no_cut_goes_through_what_she_comes_up_to() {
    // How far over the edge of the closed ground her stroller reaches where she is stopped by it, in px.
    const THE_STROLLER_REACHES_IN: i64 = 24;
    let shown = roadworks(false);
    let art = art_of(&shown);
    let at = piece_at(&shown, &art);
    let from = (shown.middle().x() + shown.ground().end().x()) as i64 - THE_STROLLER_REACHES_IN;
    let mut through = Vec::new();
    let mut looked_at = 0;
    for y in 0..art.height() - 1 {
        for x in (0..BEFORE_THE_TRENCH).chain(from..art.width()) {
            if !art.shows(x, y, SOLID) {
                continue;
            }
            looked_at += 1;
            if art.shows(x, y + 1, SOLID) && at.get(&(x, y)) != at.get(&(x, y + 1)) {
                through.push((x, y));
            }
        }
    }
    assert!(looked_at > 0);
    assert!(
        through.is_empty(),
        "a cut goes through a cone, a bag, a heap or a piece of the road at {through:?}"
    );
}
