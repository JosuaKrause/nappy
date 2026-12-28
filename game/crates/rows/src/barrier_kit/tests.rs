//! Carried over from `tests/test_barrier_kit.gd`: what its pictures owe as data and what they show (where a man's boots
//! are, which way a sign faces, that a boom that is down leaves no gap, that nothing of it stands in the road or where
//! its counterweight sinks to). The pixels are those of the PNGs the pages are baked from.

use super::*;
use crate::city_kit::drawn_art::{self, SOLID};
use crate::event_boxes;
use crate::sidewalk_filling::Place;
use crate::test_art;
use base::floats::roundi;
use base::{CitySizes, StreetLattice, tuning};

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// A place on a picture, in whole pixels.
fn pixel_of(at: Vec2) -> (i64, i64) {
    (roundi(at.x()), roundi(at.y()))
}

#[test]
fn every_picture_and_its_shadow_is_on_the_kits_page() {
    let members = drawn_art::members_of(PAGE);
    for its in every_picture() {
        for named in [its.picture(), its.shadow()] {
            assert!(members.contains(&named), "{named} is not on the kit's page");
        }
    }
}

/// Beside a row that lies down the screen a man stands level with the middle of the body he belongs to: a shut
/// street's in the middle of the road, an open row's half a sidewalk from it to either side. No wire, foot or post
/// is where his boots are, whichever side he is on ("also the guards are on top of the barrier?", PLAYTEST-135).
#[test]
fn a_piece_down_the_screen_leaves_a_man_his_place() {
    let beside = lattice().streets(false).sidewalk_px() * 0.5;
    let places: [(Piece, &[f64]); 5] = [
        (Piece::Road, &[0.0]),
        (Piece::RoadOpen, &[-beside, beside]),
        (Piece::Sidewalk, &[0.0]),
        (Piece::SidewalkBeyond, &[0.0]),
        (Piece::Alley, &[0.0]),
    ];
    for force in [Force::Police, Force::Army] {
        for (of_it, along) in places {
            let its = piece(force, of_it, false);
            let art = drawn_art::picture(&its.picture());
            let mut under = Vec::new();
            for &along in along {
                for side in [-1, 1] {
                    let feet = its.middle()
                        + event_boxes::guard_post_offset(true, side)
                        + Vec2::new(0.0, along);
                    for x in -7..7 {
                        for y in -5..0 {
                            let (x, y) = pixel_of(feet + Vec2::new(f64::from(x), f64::from(y)));
                            if art.has(x, y) && art.pixel(x, y)[3] >= SOLID {
                                under.push((x, y));
                            }
                        }
                    }
                }
            }
            assert!(
                under.is_empty(),
                "{}: it lies where a man beside it has his boots, at {under:?}",
                its.picture()
            );
        }
    }
}

/// On a street running across a sign stands on either side of the row that shuts it, turned to the people who
/// come from that side ("nobody from that side would be able to read their side's sign"): the plate's edge nearer
/// to the row is the one nearer to the viewer, so its top runs down toward the row.
#[test]
fn a_sign_beside_a_row_faces_whoever_comes_from_there() {
    // How far beside the middle of a row its own pieces reach no more and a sign may stand.
    const CLEAR_OF_THE_ROW: i64 = 12;
    for force in [Force::Police, Force::Army] {
        let its = piece(force, Piece::Road, false);
        let art = drawn_art::picture(&its.picture());
        let row = roundi(its.middle().x());
        for (side, from, to) in [
            (-1, 0, row - CLEAR_OF_THE_ROW),
            (1, row + CLEAR_OF_THE_ROW, art.width()),
        ] {
            let used = art
                .rect_within((from, 0, to - from, art.height()), 1)
                .expect("a sign beside the row");
            let (left, top) = (used.position.x() as i64, used.position.y() as i64);
            let middle = top + used.size.y() as i64 / 2;
            // From its edge away from the row to the one beside it, its feet left out.
            let mut tops: Vec<i64> = (left..used.end().x() as i64)
                .filter_map(|x| (top..middle).find(|&y| art.pixel(x, y)[3] >= SOLID))
                .collect();
            if side > 0 {
                tops.reverse();
            }
            assert!(
                tops.len() > 2 && tops[0] < tops[tops.len() - 1],
                "{}: the sign on side {side} of the row does not face that way, its top {tops:?}",
                its.picture()
            );
        }
    }
}

/// Down, the arm is wide above and narrow below, and hangs so close over the road that nothing goes under it ("the
/// trapezoid narrows to the bottom (since the boom closes off the street almost without gap ...)"): its lowest row
/// is shorter than its topmost at both ends and lies within a few px of the road.
#[test]
fn a_boom_that_is_down_leaves_no_gap() {
    // From the middle of the road along the arm, between where the cabinet and the fork of a lowered boom begin.
    const BETWEEN_THE_POSTS: (i64, i64) = (-64, 50);
    for powered in [true, false] {
        let its = boom(true, 0, powered);
        let art = drawn_art::picture(&its.picture());
        let (mx, my) = pixel_of(its.middle());
        // The first and the last column of each row that has something of the arm.
        let rows: Vec<(i64, i64, i64)> = (0..art.height())
            .filter_map(|y| {
                let mut across = (mx + BETWEEN_THE_POSTS.0..mx + BETWEEN_THE_POSTS.1)
                    .filter(|&x| art.has(x, y) && art.pixel(x, y)[3] >= SOLID);
                let first = across.next()?;
                Some((y, first, across.next_back().unwrap_or(first)))
            })
            .collect();
        let (top, lowest) = (rows[0], rows[rows.len() - 1]);
        assert!(
            top.1 < lowest.1 && top.2 > lowest.2,
            "{}: the arm is not shorter below than above at both ends ({top:?} above, {lowest:?} below)",
            its.picture()
        );
        assert!(
            (my - lowest.0).abs() <= 4,
            "{}: its lowest edge, row {}, is not a hand's breadth over the road, row {my}",
            its.picture(),
            lowest.0
        );
    }
}

/// With the arm up the road is free from curb to curb, since no body stands there: whatever of the boom is beside
/// its arm and on the ground, the cabinet, the signal's post and the fork, begins at the curb.
#[test]
fn nothing_of_a_boom_stands_in_the_road() {
    let lattice = lattice();
    for runs_up in [false, true] {
        let curb = roundi(lattice.streets(runs_up).road_px() * 0.5);
        // The road's ground beside the arm and nearer to the viewer than it, from curb to curb; and beside a shut
        // arm the foot of what stands farther, the signal's. Left, top, width and height from the middle.
        let beside: &[(i64, i64, i64, i64)] = if runs_up {
            &[(-curb, 1, 2 * curb, 40)]
        } else {
            &[(-20, -curb, 15, 2 * curb), (5, -curb, 15, 2 * curb)]
        };
        for step in 0..boom_steps() {
            let its = boom(runs_up, step, true);
            let art = drawn_art::picture(&its.picture());
            let (mx, my) = pixel_of(its.middle());
            let shut = (runs_up && step == 0).then_some((curb - 14, -10, 14, 11));
            for &(x, y, wide, high) in beside.iter().chain(shut.iter()) {
                let taken = art.rect_within((mx + x, my + y, wide, high), 1);
                assert_eq!(taken, None, "{}: it stands in the road", its.picture());
            }
        }
    }
}

/// Beside the boom nothing of the booth, no sandbag above all, lies on the ground its counterweight sinks to
/// ("how is the anchor and counterweight in front of the sand bags?"), and on a street running up it never reaches
/// the guard before the booth, who stands nearer to the viewer.
#[test]
fn a_counterweight_has_ground_of_its_own() {
    // Half as wide as a guard at a booth is drawn with his arms at his sides.
    const HALF_A_GUARD: i64 = 11;
    // Where the counterweight sinks to beside the booth, from the middle of the booth's ground: at the right one's
    // corner on a street running up, and beside the upper one's cabinet on one running across.
    for (place, (x, y, wide, high)) in [
        (Place::Right, (-36, 10, 20, 24)),
        (Place::Upper, (14, 18, 6, 16)),
    ] {
        for open in [false, true] {
            let its = booth(place, open, true);
            let art = drawn_art::picture(&its.picture());
            let (mx, my) = pixel_of(its.middle());
            let taken = art.rect_within((mx + x, my + y, wide, high), 1);
            assert_eq!(
                taken,
                None,
                "{}: it stands where the counterweight sinks to",
                its.picture()
            );
        }
    }
    let street = lattice();
    let street = street.streets(true);
    let guard = roundi((street.road_px() + street.sidewalk_px()) * 0.5) - HALF_A_GUARD;
    for step in 0..boom_steps() {
        let its = boom(true, step, true);
        let used = drawn_art::picture(&its.picture())
            .drawn_rect()
            .expect("a boom");
        let reaches = used.end().x() as i64 - roundi(its.middle().x());
        assert!(
            reaches <= guard,
            "{}: it reaches {reaches} px, past the {guard} px where the guard before the booth stands",
            its.picture()
        );
    }
}

fn every_picture() -> Vec<Picture> {
    [
        event_def::Look::Roadblock,
        event_def::Look::CheckpointHut,
        event_def::Look::CheckpointGate,
    ]
    .into_iter()
    .flat_map(drawn_as)
    .collect()
}

#[test]
fn every_picture_and_its_shadow_is_there_and_holds_its_ground() {
    let every = every_picture();
    assert!(!every.is_empty());
    for its in every {
        assert!(
            test_art::lies_on(its.middle(), &its.picture()),
            "{}",
            its.picture()
        );
        assert!(
            test_art::lies_on(its.middle_of_the_shadow(), &its.shadow()),
            "{}",
            its.shadow()
        );
    }
}

#[test]
fn each_piece_has_a_picture_of_the_polices_and_another_of_the_armys() {
    for of_it in [
        Piece::Sidewalk,
        Piece::SidewalkBeyond,
        Piece::Road,
        Piece::Alley,
        Piece::RoadOpen,
    ] {
        for runs_up in [false, true] {
            assert_ne!(
                piece(Force::Police, of_it, runs_up).picture(),
                piece(Force::Army, of_it, runs_up).picture()
            );
        }
    }
}

/// "only the barrier doesn't actually reach the full width/height is that intentional?"
#[test]
fn a_piece_reaches_over_its_part_of_the_street() {
    for of_it in [
        Piece::Sidewalk,
        Piece::SidewalkBeyond,
        Piece::Road,
        Piece::RoadOpen,
    ] {
        for runs_up in [false, true] {
            let road = matches!(of_it, Piece::Road | Piece::RoadOpen);
            let length = match (road, runs_up) {
                (true, true) => tuning::ROAD_PX_UP,
                (true, false) => tuning::ROAD_PX_ACROSS,
                (false, true) => tuning::SIDEWALK_PX_UP,
                (false, false) => tuning::SIDEWALK_PX_ACROSS,
            } as f64;
            for force in [Force::Police, Force::Army] {
                let its = piece(force, of_it, runs_up);
                let size = test_art::size(&its.picture());
                let (before, whole) = if runs_up {
                    (its.middle().x(), size.x())
                } else {
                    (its.middle().y(), size.y())
                };
                assert!(
                    before >= length * 0.5 && whole - before >= length * 0.5,
                    "{} covers {length} px of the street",
                    its.picture()
                );
            }
        }
    }
}

#[test]
fn the_polices_roadblocks_become_the_armys_once_and_for_good() {
    let changes = (2..=tuning::RUN_LENGTH_DAYS + 1)
        .filter(|&day| force_on(day) != force_on(day - 1))
        .count();
    assert_eq!(force_on(1), Force::Police);
    assert_eq!(force_on(tuning::RUN_LENGTH_DAYS + 1), Force::Army);
    assert_eq!(changes, 1);
}

#[test]
fn a_boom_with_no_power_has_its_lamps_out_and_the_same_shadow() {
    for runs_up in [false, true] {
        for step in 0..boom_steps() {
            let lit = boom(runs_up, step, true);
            let dark = boom(runs_up, step, false);
            assert_ne!(lit.picture(), dark.picture());
            assert_eq!(lit.shadow(), dark.shadow());
            assert!(test_art::exists(&dark.picture()), "{}", dark.picture());
        }
    }
}
