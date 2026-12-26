//! Carried over from `tests/test_lead_growth.gd`.

use super::*;

const STEP: f64 = 1.0 / 30.0;
const EAST: Vec2 = Vec2::new(1.0, 0.0);
const SOUTH: Vec2 = Vec2::new(0.0, 1.0);

fn growing() -> LeadGrowth {
    LeadGrowth::new(Vec2::new(60.0, 40.0))
}

fn walk(growth: &mut LeadGrowth, way: Vec2, seconds: f64) -> Vec2 {
    for _ in 0..(seconds / STEP).round() as usize {
        growth.step(way, STEP);
    }
    growth.offset()
}

#[test]
fn it_begins_late_grows_and_is_whole_and_no_more() {
    let mut growth = growing();
    assert_eq!(walk(&mut growth, EAST, BEGINS_AFTER - STEP), Vec2::ZERO);
    let some = walk(&mut growth, EAST, WHOLE_AFTER * 0.5);
    assert!(some.x() > 0.0 && some.x() < 60.0);
    let whole = walk(&mut growth, EAST, WHOLE_AFTER);
    assert!((whole.x() - 60.0).abs() < 0.001 && whole.y() == 0.0);
}

#[test]
fn up_the_screen_it_grows_by_less_than_down_and_one_with_no_reach_never_leads() {
    let down = walk(&mut growing(), SOUTH, WHOLE_AFTER * 1.5).y();
    let up = walk(&mut growing(), SOUTH * -1.0, WHOLE_AFTER * 1.5).y();
    assert!(down > 0.0 && up < 0.0 && -up < down, "{down} {up}");
    let mut none = LeadGrowth::default();
    assert_eq!(walk(&mut none, EAST, WHOLE_AFTER * 2.0), Vec2::ZERO);
}

#[test]
fn a_short_stop_and_a_jitter_change_nothing_and_a_long_stop_drains_it() {
    let mut growth = growing();
    let whole = walk(&mut growth, EAST, WHOLE_AFTER * 1.5);
    assert_eq!(walk(&mut growth, Vec2::ZERO, HOLD_SECONDS * 0.8), whole);
    let jitter = walk(&mut growth, EAST.rotated(0.1), STEP);
    assert!(jitter.distance_to(whole) < 7.0);
    let gone = walk(&mut growth, Vec2::ZERO, HOLD_SECONDS + LETS_GO_IN + STEP);
    assert_eq!(gone, Vec2::ZERO);
}

#[test]
fn a_turn_carries_it_over_without_a_gap() {
    let mut growth = growing();
    walk(&mut growth, EAST, WHOLE_AFTER * 1.5);
    let turning = walk(&mut growth, SOUTH, HOLD_SECONDS + LETS_GO_IN * 0.4);
    assert!(turning.x() > 0.0);
    let turned = walk(&mut growth, SOUTH, WHOLE_AFTER * 1.5);
    assert!(turned.x().abs() < 0.001 && (turned.y() - 40.0).abs() < 0.001);
}

#[test]
fn turned_right_round_it_drains_before_it_grows_the_other_way() {
    let mut growth = growing();
    walk(&mut growth, EAST, WHOLE_AFTER * 1.5);
    let west = EAST * -1.0;
    let half = walk(&mut growth, west, HOLD_SECONDS + LETS_GO_IN * 0.4);
    assert!(half.x() > 0.0, "{half:?}");
    let round = walk(&mut growth, west, LETS_GO_IN + WHOLE_AFTER);
    assert!((round.x() + 60.0).abs() < 0.001, "{round:?}");
}

#[test]
fn forgotten_it_begins_anew() {
    let mut growth = growing();
    walk(&mut growth, EAST, WHOLE_AFTER * 1.5);
    growth.forget();
    assert_eq!(growth.offset(), Vec2::ZERO);
}

/// How long her walk takes over `px`.
fn walking(px: f64) -> f64 {
    px / tuning::WALK_SPEED
}

/// Half grown: gone east for 138 of the 276 px it is whole after.
fn half_grown() -> LeadGrowth {
    let mut growth = growing();
    growth.step(EAST, walking(138.0));
    growth
}

#[test]
fn a_way_is_let_go_in_the_time_of_138_px_of_her_walk() {
    let mut let_go = growing();
    let_go.step(EAST, walking(276.0));
    let_go.step(Vec2::ZERO, walking(69.0));
    let left = let_go.offset().distance_to(half_grown().offset());
    assert!(left < 0.01, "{left}");
}

#[test]
fn nothing_drains_until_she_has_gone_another_way_for_four_tenths_of_a_second() {
    let mut growth = half_grown();
    let before = growth.offset();
    growth.step(Vec2::ZERO, 0.39);
    assert_eq!(growth.offset(), before);
    growth.step(Vec2::ZERO, 0.02);
    assert!(growth.offset().x() < before.x());
}

#[test]
fn ten_degrees_either_side_is_still_the_way_she_goes() {
    let gone = |degrees: f64| {
        let mut growth = half_grown();
        growth.step(EAST.rotated(degrees * std::f64::consts::PI / 180.0), 0.1);
        growth.offset() != half_grown().offset()
    };
    assert!(gone(9.0) && gone(-9.0));
    assert!(!gone(11.0) && !gone(-11.0));
}
