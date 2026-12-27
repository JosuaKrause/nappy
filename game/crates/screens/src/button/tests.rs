use super::*;

#[test]
fn a_hold_fills_once_at_a_second_and_a_second_finger_takes_no_hold() {
    let mut button = ModeButton::new(Symbol::Restart, "", Vec2::new(100.0, 100.0));
    assert!(button.begin_hold(Pointer::Finger(1)));
    assert!(!button.begin_hold(Pointer::Finger(2)));
    assert!(!button.step(0.9));
    assert!(button.step(0.1));
    assert!(!button.step(1.0));
    button.end_hold(Pointer::Finger(2));
    assert!(button.is_held());
    button.end_hold(Pointer::Finger(1));
    assert!(!button.is_held());
}
