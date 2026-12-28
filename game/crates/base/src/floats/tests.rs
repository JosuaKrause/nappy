use super::*;
use crate::angles::PI;

#[test]
fn no_number_gives_the_second() {
    assert_eq!((maxf(f64::NAN, 2.0), minf(f64::NAN, 2.0)), (2.0, 2.0));
    assert!(maxf(2.0, f64::NAN).is_nan());
}

#[test]
fn what_is_left_is_never_a_negative_zero() {
    assert!(fposmod(-6.0, 3.0).is_sign_positive());
    assert_eq!(fposmod(-1.0, 3.0), 2.0);
}

/// `f64::clamp` stops the program there; the least is asked first.
#[test]
fn ends_the_wrong_way_round_are_held_to_one_of_them() {
    assert_eq!(clampf(5.0, 10.0, 0.0), 10.0);
    assert_eq!(clampf(50.0, 10.0, 0.0), 0.0);
}

#[test]
fn half_way_goes_away_from_zero_and_a_multiple_goes_up() {
    assert_eq!((roundi(2.5), roundi(-2.5)), (3, -3));
    assert_eq!((snappedf(-2.5, 1.0), snappedf(7.0, 0.0)), (-2.0, 7.0));
}

#[test]
fn a_step_never_goes_past_where_it_goes() {
    assert_eq!(move_toward(0.0, 5.0, 3.0), 3.0);
    assert_eq!(move_toward(0.0, -5.0, 3.0), -3.0);
    assert_eq!(move_toward(0.0, 5.0, 9.0), 5.0);
}

#[test]
fn a_slow_start_and_end_is_a_step_where_the_two_are_one() {
    assert_eq!(smoothstep(0.0, 10.0, 5.0), 0.5);
    assert_eq!(
        (smoothstep(4.0, 4.0, 4.0), smoothstep(4.0, 4.0, 4.1)),
        (0.0, 1.0)
    );
}

#[test]
fn the_shortest_turn_goes_over_the_seam() {
    let turn = angle_difference(0.9 * PI, -0.9 * PI);
    assert!((turn - 0.2 * PI).abs() < 1e-12, "{turn}");
    assert!((wrapf(1.5 * PI, -PI, PI) + 0.5 * PI).abs() < 1e-12);
}

/// A tolerance that grew with the number alone would tell 0 from every other number.
#[test]
fn small_numbers_are_held_to_a_tolerance_that_stays() {
    assert!(is_equal_approx(0.0, 0.000009));
    assert!(is_equal_approx(100_000.0, 100_000.9));
    assert!(!is_equal_approx(1.0, 1.00002));
}

#[test]
fn a_number_no_64_bits_hold_cuts_to_the_least_whole_number() {
    let least = i64::MIN;
    assert_eq!((floori(1e300), floori(-1e300)), (least, least));
    assert_eq!((ceili(f64::INFINITY), roundi(f64::NAN)), (least, least));
    assert_eq!(to_whole(9_223_372_036_854_775_808.0), least);
    assert_eq!(to_whole(-9_223_372_036_854_775_808.0), least);
    assert_eq!(to_whole(-2.7), -2);
}
