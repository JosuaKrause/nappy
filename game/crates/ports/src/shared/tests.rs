use super::{HerCrossing, HerOnTheStreet, WarningClock};
use base::{HerGround, Rect, Vec2, tuning};

#[test]
fn a_warning_that_is_held_is_over_as_much_later() {
    let mut clock = WarningClock::default();
    assert!(!clock.has_run(100.0), "one that never began is never over");
    clock.start(10.0, 2.0);
    clock.hold(0.5);
    assert!(!clock.has_run(12.25));
    assert!((clock.left(12.25) - 0.25).abs() < 1e-12);
    assert!(clock.has_run(12.5));
}

/// Her at (100, 100) with no stroller, going `going`, with the crosswalks of `crossings`.
fn her(going: Vec2, crossings: &[Rect]) -> HerOnTheStreet {
    let crossing = |ground: &Rect| HerCrossing {
        ground: *ground,
        road_runs_up: false,
        hers_in: 0.0,
        wants_to_cross: false,
        steps_out: false,
    };
    HerOnTheStreet {
        ground: HerGround::new(Vec2::new(100.0, 100.0)),
        going,
        crossings: crossings.iter().map(crossing).collect(),
        horn_seconds: 1.0,
    }
}

#[test]
fn she_comes_as_far_as_she_reaches_touches_and_walks_in_six_tenths_of_a_second() {
    let stands = her(Vec2::ZERO, &[]);
    assert_eq!(stands.comes_to(), tuning::PLAYER_BODY_RADIUS + 1.0);
    let walks = her(Vec2::new(0.0, -100.0), &[]);
    assert_eq!(
        walks.comes_to(),
        tuning::PLAYER_BODY_RADIUS + 1.0 + 100.0 * 0.6
    );
    let mut with_stroller = stands;
    with_stroller.ground =
        HerGround::with_stroller(Vec2::new(100.0, 100.0), Vec2::new(130.0, 100.0), 10.0);
    assert_eq!(with_stroller.comes_to(), 41.0);
}

#[test]
fn a_crosswalk_of_hers_reaches_as_far_round_as_she_leans_and_a_car_stands_short() {
    let crossing = Rect::new(0.0, 0.0, 64.0, 32.0);
    let her = her(Vec2::new(100.0, 0.0), &[crossing]);
    // Her reach and the 6 px a vehicle stands short, on all four sides; how fast she goes does not count.
    let out = tuning::PLAYER_BODY_RADIUS + 6.0;
    assert_eq!(
        her.leans_over(&her.crossings[0]),
        Rect::new(-out, -out, 64.0 + 2.0 * out, 32.0 + 2.0 * out)
    );
}

#[test]
fn a_way_is_near_her_where_it_shares_ground_with_the_box_round_all_that_is_hers() {
    let alone = her(Vec2::ZERO, &[]);
    let out = alone.comes_to();
    let beside = |from: f64| Rect::new(from, 90.0, 20.0, 20.0);
    assert!(alone.is_near(beside(100.0 + out - 1.0)));
    assert!(
        !alone.is_near(beside(100.0 + out)),
        "an edge in common is not on it"
    );
    assert!(!alone.is_near(beside(300.0)));
    // A crosswalk far east of her: what lies between the two is in the one box round both.
    let crossing = Rect::new(400.0, 90.0, 32.0, 32.0);
    let with_one = her(Vec2::ZERO, &[crossing]);
    assert!(with_one.is_near(beside(250.0)));
    assert!(
        with_one.is_near(beside(432.0 + 19.0)),
        "what she leans over it counts"
    );
    assert!(!with_one.is_near(beside(432.0 + 20.0)));
    assert!(
        with_one.is_near(beside(100.0 - out - 19.0)),
        "and she herself still does"
    );
}
