//! Carried over from `tests/test_car_crash.gd`. What it asks of the ground under somebody (nobody stands in a car,
//! the sidewalks keep a way past) waits for `base`'s ground shapes; `tests/old_game_street.rs` holds the places and
//! sizes to the old game's.

use super::*;
use crate::test_art;
use base::tuning;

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
            (CARS_UP, tuning::ROAD_PX_UP)
        } else {
            (CARS_ACROSS, tuning::ROAD_PX_ACROSS)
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
