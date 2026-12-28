use super::*;

#[test]
fn opposite_keys_cancel_and_a_weak_hold_is_none() {
    assert_eq!(held_way([1.0, 1.0, 0.0, 0.0]), Vec2::ZERO);
    assert_eq!(held_way([0.0, 0.2, 0.0, 0.0]), Vec2::ZERO);
}

#[test]
fn two_keys_are_no_longer_than_one() {
    let way = held_way([0.0, 1.0, 1.0, 0.0]);
    assert!((way.length() - 1.0).abs() < 1e-6);
    assert!(way.x() > 0.0 && way.y() < 0.0);
}

#[test]
fn a_half_hold_is_read_past_the_dead_zone() {
    let way = held_way([0.0, 0.6, 0.0, 0.0]);
    assert!((way.x() - 0.5).abs() < 1e-6);
}
