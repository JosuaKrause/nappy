//! Carries over `tests/test_unshortened_ground.gd`: the ground before it is shortened up the screen, at the shares a
//! run may be given.

use super::*;
use crate::angles::TAU;
use crate::floats::is_equal_approx;

const SHARES: [f64; 4] = [1.0, 0.8, 0.643, 0.4];

fn way(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

#[test]
fn what_is_shown_is_put_back() {
    for share in SHARES {
        let ground = UnshortenedGround::new(share);
        let there = way(37.0, -90.0);
        assert!(ground.of_seen(ground.seen(there)).distance_to(there) < 0.0001);
        let up = ground.seen(way(0.0, 100.0));
        assert!(
            is_equal_approx(up.y(), f64::from((100.0 * share) as f32)),
            "{share}"
        );
        for vertical in [true, false] {
            let along = if vertical {
                way(0.0, 50.0)
            } else {
                way(50.0, 0.0)
            };
            let length = ground.length_of_seen(vertical, 50.0);
            assert!(is_equal_approx(length, ground.length(along)), "{share}");
            let seen = ground.seen_length(vertical, 50.0);
            assert!(
                is_equal_approx(seen, ground.seen(along).length()),
                "{share}"
            );
        }
    }
}

#[test]
fn a_way_turned_a_quarter_on_the_ground_is_as_long() {
    for share in SHARES {
        let ground = UnshortenedGround::new(share);
        for there in [way(80.0, 0.0), way(30.0, 40.0), way(-12.0, 65.0)] {
            let turned = ground.seen(ground.of_seen(there).orthogonal());
            let (one, other) = (ground.length(turned), ground.length(there));
            assert!((one - other).abs() < 0.001, "{share}: {one} and {other}");
        }
    }
}

#[test]
fn a_step_covers_what_it_was_asked_along_its_heading() {
    for share in SHARES {
        let ground = UnshortenedGround::new(share);
        assert!(is_equal_approx(ground.pace(Vec2::RIGHT), 1.0));
        assert!(is_equal_approx(ground.pace(Vec2::UP), share), "{share}");
        for turn in 0..16 {
            let heading = Vec2::RIGHT.rotated(TAU * f64::from(turn) / 16.0);
            let step = ground.step(heading, 92.0);
            assert!(
                (ground.length(step) - 92.0).abs() < 0.001,
                "{share}: {step:?}"
            );
            assert!(heading.angle_to(step).abs() < 0.0001, "{share}: {step:?}");
        }
        let half = ground.length(ground.step(way(0.3, -0.4), 92.0));
        assert!(
            (half - 46.0).abs() < 0.001,
            "a heading half as long covers half: {half}"
        );
        assert_eq!(ground.step(Vec2::ZERO, 92.0), Vec2::ZERO);
    }
}

#[test]
fn a_heading_goes_to_the_ground_and_back() {
    for share in SHARES {
        let ground = UnshortenedGround::new(share);
        for heading in [Vec2::UP, way(1.0, 1.0).normalized(), way(-0.2, 0.5)] {
            let there = ground.heading_of_seen(heading);
            assert!(
                (there.length() - heading.length()).abs() < 0.0001,
                "{share}"
            );
            assert!(
                there.angle_to(ground.of_seen(heading)).abs() < 0.0001,
                "{share}"
            );
            assert!(
                ground.heading_seen(there).distance_to(heading) < 0.0001,
                "{share}"
            );
        }
        assert_eq!(ground.heading_seen(Vec2::ZERO), Vec2::ZERO);
        assert_eq!(ground.heading_of_seen(Vec2::ZERO), Vec2::ZERO);
    }
}

/// What is played at a share of 1 is the plain px on every tick, to the bit.
#[test]
fn a_share_of_one_changes_no_bit() {
    let ground = UnshortenedGround::new(1.0);
    for turn in 0..64 {
        let there = way(0.873, 0.0).rotated(TAU * f64::from(turn) / 64.0 + 0.1);
        assert_eq!((ground.of_seen(there), ground.seen(there)), (there, there));
        assert_eq!(
            (ground.length(there), ground.pace(there)),
            (there.length(), 1.0)
        );
        assert_eq!(ground.step(there, 168.0), there * 168.0);
        assert_eq!(ground.heading_seen(there), there);
        assert_eq!(ground.heading_of_seen(there), there);
    }
}
