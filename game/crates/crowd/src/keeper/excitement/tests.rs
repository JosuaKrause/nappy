//! What a body gives at a place, what a burst does to it and what of it has landed. Its caret is not held here: it asks
//! `ports::expected_impact`.

use super::Excitement;
use base::{CitySizes, GroundShape, HerGround, StreetLattice, Vec2, field, tuning};
use facts::OpenGround;
use ports::{Burst, CarId, CrowdId, LANDED_WINDOW, LaneBodyNow, WalkerId};

const BUMP: Burst = Burst {
    intensity: 18.0,
    seconds: 1.2,
    inner: 30.0,
    outer: 62.0,
};
const NUDGE: Burst = Burst {
    intensity: 2.0,
    seconds: 0.5,
    inner: 10.0,
    outer: 20.0,
};

#[test]
fn a_burst_runs_out_with_the_steps() {
    let mut walker = Excitement::new(false);
    assert!(!walker.is_startled());
    walker.startle(BUMP);
    walker.advance(1.0);
    assert!(walker.is_startled());
    assert_eq!(walker.burst_left().lasts, 1.2);
    walker.advance(1.0);
    assert!(!walker.is_startled());
    assert_eq!(walker.burst_left().left, 0.0);
}

#[test]
fn a_smaller_burst_does_not_cut_a_larger_one_short_until_that_has_less_left() {
    let mut walker = Excitement::new(false);
    walker.startle(BUMP);
    walker.startle(NUDGE);
    assert_eq!(walker.burst_left().left, 1.2);
    walker.advance(1.15);
    walker.startle(NUDGE);
    assert_eq!(walker.burst_left().left, 0.5);
}

#[test]
fn what_landed_lately_is_forgotten_after_the_window_and_all_of_it_never() {
    let mut car = Excitement::new(true);
    car.take_what_landed(2.0);
    car.take_what_landed(0.0);
    car.advance(LANDED_WINDOW);
    car.take_what_landed(3.0);
    assert_eq!((car.landed().lately, car.landed().ever), (5.0, 5.0));
    car.advance(0.5);
    assert_eq!((car.landed().lately, car.landed().ever), (3.0, 5.0));
}

#[test]
fn only_a_car_that_drives_at_her_strikes() {
    let ahead = HerGround::new(Vec2::new(300.0, 0.0));
    let behind = HerGround::new(Vec2::new(-300.0, 0.0));
    let mut now = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
    let car = Excitement::new(true);
    assert!(!car.strikes(&now, &ahead));
    now.speed = tuning::CAR_STRIKE_MIN_SPEED;
    now.velocity = Vec2::RIGHT * 100.0;
    assert!(car.strikes(&now, &ahead));
    assert!(!car.strikes(&now, &behind));
    now.id = CrowdId::Walker(WalkerId(0));
    assert!(!Excitement::new(false).strikes(&now, &ahead));
}

const HORN: Burst = Burst {
    intensity: 18.0,
    seconds: 0.9,
    inner: 45.0,
    outer: 400.0,
};

fn open_ground() -> OpenGround {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    OpenGround::new(lattice.ground_rule())
}

fn going(speed: f64) -> LaneBodyNow {
    let mut now = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
    now.velocity = Vec2::RIGHT * speed;
    now.speed = speed;
    now
}

/// Nothing that is skipped on the way to what is given changes it: it is the falloff over the distance as the body's
/// pace bends it, out to the farthest place any pace reaches and beyond, a horn's far reach too.
#[test]
fn what_a_body_gives_is_its_falloff_wherever_it_is_asked() {
    let world = open_ground();
    let shape = GroundShape::point(1.0);
    let car = (
        Excitement::CAR_INTENSITY,
        tuning::CAR_INNER_RADIUS,
        tuning::CAR_OUTER_RADIUS,
    );
    let walker = (
        Excitement::PEDESTRIAN_INTENSITY,
        tuning::PEDESTRIAN_INNER_RADIUS,
        tuning::PEDESTRIAN_OUTER_RADIUS,
    );
    let (mut heard, mut silent) = (0, 0);
    for (is_a_car, (intensity, inner, outer)) in [(true, car), (false, walker)] {
        for speed in [0.0, 60.0, 400.0] {
            for is_startled in [false, true] {
                let mut excitement = Excitement::new(is_a_car);
                if is_startled {
                    excitement.startle(HORN);
                }
                let farthest = if is_startled { HORN.outer } else { outer };
                for share in [0.0, 0.5, 1.0, 1.4, 1.9, 1.999, 2.0, 2.001, 3.0] {
                    for way in [Vec2::RIGHT, Vec2::LEFT, Vec2::DOWN] {
                        let at = way * (farthest * share);
                        let now = going(speed);
                        let distance = GroundShape::eccentric_distance(now.place, now.velocity, at);
                        let mut falls = field::falloff(distance, intensity, inner, outer);
                        if is_startled {
                            let height =
                                HORN.intensity * ports::startle_left(HORN.seconds, HORN.seconds);
                            falls += field::falloff(distance, height, HORN.inner, HORN.outer);
                        }
                        let gives = excitement.gives_at(&now, &shape, &world, at, 0.0);
                        assert_eq!(
                            gives, falls,
                            "{is_a_car} {speed} {is_startled} {share} {way:?}"
                        );
                        if gives > 0.0 {
                            heard += 1;
                        } else {
                            silent += 1;
                        }
                    }
                }
            }
        }
    }
    assert!(heard > 0 && silent > 0, "{heard} {silent}");
}

/// What the sums leave out can give nothing: at every moment ahead, however she and it go. And it is no wider than
/// that needs: a px inside the distance it is asked.
#[test]
fn a_body_out_of_reach_gives_nothing_at_any_moment_ahead() {
    let world = open_ground();
    let shape = GroundShape::point(1.0);
    let mut car = Excitement::new(true);
    car.startle(HORN);
    let horizon = tuning::EXPECTED_IMPACT_HORIZON;
    for (speed, hers) in [(0.0, 0.0), (90.0, 0.0), (0.0, 160.0), (90.0, 160.0)] {
        let now = going(speed);
        let silent = HORN.outer / (1.0 - tuning::FIELD_ECCENTRICITY_MAX);
        let far = silent + (speed + hers) * horizon + 1.0;
        let toward_it = Vec2::LEFT * hers;
        let inside = Vec2::RIGHT * (far - 0.5);
        assert!(
            !car.is_out_of_reach(&now, inside, toward_it),
            "{speed} {hers}"
        );
        let outside = Vec2::RIGHT * (far + 0.5);
        assert!(
            car.is_out_of_reach(&now, outside, toward_it),
            "{speed} {hers}"
        );
        for moment in 0..=20 {
            let after = f64::from(moment) * horizon / 20.0;
            let at = outside + toward_it * after;
            assert_eq!(car.gives_at(&now, &shape, &world, at, after), 0.0);
        }
    }
}

/// A car at its speed is foreseen to strike her as far as it comes within the seconds looked ahead, and no farther.
#[test]
fn a_car_strikes_as_far_as_it_comes_within_the_horizon() {
    let speed = 120.0;
    let car = Excitement::new(true);
    let comes = speed * tuning::EXPECTED_IMPACT_HORIZON;
    let strikes = |ahead: f64| car.strikes(&going(speed), &HerGround::new(Vec2::new(ahead, 0.0)));
    assert!(strikes(comes * 0.9));
    assert!(!strikes(comes * 1.2));
}
