//! Carried over from `tests/test_car_crash.gd`. That the crash's closed disc holds everybody is asked of the row of
//! the catalogue, which is not this module's.

use super::*;
use crate::test_art;
use base::{CitySizes, StreetLattice, tuning};

#[test]
fn the_red_cars_driver_is_face_to_face_with_the_blue_ones() {
    for runs_up in [false, true] {
        let scene = on(runs_up);
        let apart = scene.feet()[0] - scene.feet()[1];
        assert!(apart.x() > 20.0 && apart.y().abs() < 4.0, "{apart:?}");
    }
}

/// The cars leave less than she needs on either side of the road, and reach onto neither sidewalk.
#[test]
fn the_cars_shut_the_road_and_no_sidewalk() {
    for runs_up in [false, true] {
        let (rects, road) = if runs_up {
            (CARS_UP, CitySizes::of_the_game().streets(true).road_px())
        } else {
            (
                CARS_ACROSS,
                CitySizes::of_the_game().streets(false).road_px(),
            )
        };
        let curb = road as f64 * 0.5;
        let across = |rect: &Rect| {
            if runs_up {
                (rect.position.x(), rect.end().x())
            } else {
                (rect.position.y(), rect.end().y())
            }
        };
        let low = rects
            .iter()
            .map(|rect| across(rect).0)
            .fold(curb, base::floats::minf);
        let high = rects
            .iter()
            .map(|rect| across(rect).1)
            .fold(-curb, base::floats::maxf);
        assert!(low >= -curb && high <= curb, "the cars are on the road");
        assert!(
            low + curb < 2.0 * tuning::PLAYER_BODY_RADIUS
                && curb - high < 2.0 * tuning::PLAYER_BODY_RADIUS,
            "and leave no way past on it"
        );
    }
}

/// How far from where to where `piece` reaches across its street, from the middle of the road.
fn across(piece: &BodyPiece, runs_up: bool) -> (f64, f64) {
    let shape = piece.shape_on(runs_up);
    let half = if shape.is_rect() {
        shape.rect_half_extents()
    } else {
        Vec2::ONE * shape.reach()
    };
    let middle = piece.middle_on(runs_up);
    if runs_up {
        (middle.x() - half.x(), middle.x() + half.x())
    } else {
        (middle.y() - half.y(), middle.y() + half.y())
    }
}

#[test]
fn nobody_stands_in_a_car_or_in_another() {
    for runs_up in [false, true] {
        let people = people();
        for (n, one) in people.iter().enumerate() {
            let at = one.middle_on(runs_up);
            let stance = one.shape_on(runs_up).reach();
            for car in cars() {
                let half = car.shape_on(runs_up).rect_half_extents();
                let off = (at - car.middle_on(runs_up)).abs() - half;
                let outside = Vec2::new(
                    base::floats::maxf(off.x(), 0.0),
                    base::floats::maxf(off.y(), 0.0),
                );
                assert!(outside.length() > stance, "somebody at {at:?} in a car");
            }
            for (m, other) in people.iter().enumerate() {
                if n != m {
                    assert!(other.middle_on(runs_up).distance_to(at) > 2.0 * stance);
                }
            }
        }
    }
}

#[test]
fn each_sidewalk_keeps_a_way_past_whoever_looks_on() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    for runs_up in [false, true] {
        let street = lattice.streets(runs_up);
        let curb = street.road_px() * 0.5;
        let mut looking_on = [0, 0];
        for one in people() {
            let (from, to) = across(&one, runs_up);
            if from < curb && to > -curb {
                continue;
            }
            looking_on[usize::from(to >= 0.0)] += 1;
            let beside = base::floats::maxf(-to, from) - curb;
            assert!(beside >= 2.0 * tuning::PLAYER_BODY_RADIUS, "{beside}");
            assert!(
                base::floats::maxf(-from, to) <= street.width_px() * 0.5,
                "he is in no house"
            );
            // Whoever stands takes the tile under his feet, so the crowd needs the other lane of the sidewalk.
            let stands = one.middle_on(runs_up);
            let along = if runs_up { stands.x() } else { stands.y() };
            let lane = street.offset_at(street.coordinate_at(street.middle_px(0) + along));
            assert!(
                lane == 0 || lane == street.width() - 1,
                "he takes the lane along the houses ({lane})"
            );
        }
        assert_eq!(looking_on, [1, 1], "somebody looks on from each sidewalk");
    }
}

#[test]
fn every_picture_and_shadow_is_there() {
    for runs_up in [false, true] {
        let scene = on(runs_up);
        let mut names = scene.pictures();
        names.push(scene.shadow());
        for one in scene.people() {
            assert!(one.has_shadows(), "everybody has a shadow of their own");
            names.extend(
                one.pictures()
                    .iter()
                    .map(|picture| format!("{picture}_shadow")),
            );
        }
        for name in names {
            assert!(test_art::exists(&name), "{name}");
        }
    }
}

#[test]
fn everybody_goes_round_in_the_same_time_and_nobody_stands_still_through_it() {
    for runs_up in [false, true] {
        let scene = on(runs_up);
        let long = scene.people()[0].round_seconds();
        for one in scene.people() {
            assert!(base::floats::is_equal_approx(one.round_seconds(), long));
            assert!(one.pictures().len() > 1);
        }
    }
}
