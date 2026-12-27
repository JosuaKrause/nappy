use super::*;

#[test]
fn an_arrow_and_its_letter_hold_the_same_way() {
    let mut held = Held::default();
    held.key(Key::Left, true);
    held.key(Key::Sign('A'), true);
    held.key(Key::Left, false);
    assert_eq!(held.way(), Vec2::LEFT, "the letter still holds it");
    held.key(Key::Sign('A'), false);
    assert_eq!(held.way(), Vec2::ZERO);
}

#[test]
fn every_key_of_the_game_moves_her_its_own_way() {
    let ways = [
        (Key::Left, 'A', Vec2::LEFT),
        (Key::Right, 'D', Vec2::RIGHT),
        (Key::Up, 'W', Vec2::UP),
        (Key::Down, 'S', Vec2::DOWN),
    ];
    for (arrow, letter, way) in ways {
        for key in [arrow, Key::Sign(letter)] {
            let mut held = Held::default();
            held.key(key, true);
            assert_eq!(held.way(), way);
            assert!(!held.is_pressed(Action::Run));
        }
    }
}

#[test]
fn two_keys_at_once_are_no_faster_than_one() {
    let mut held = Held::default();
    held.key(Key::Right, true);
    held.key(Key::Down, true);
    assert!((held.way().length() - 1.0).abs() < 1.0e-6);
}

#[test]
fn what_is_let_go_of_by_the_controls_the_keyboard_has_to_say_again() {
    let mut held = Held::default();
    held.key(Key::Shift, true);
    held.release(Action::Run);
    assert!(!held.is_pressed(Action::Run));
    held.key(Key::Shift, true);
    assert!(held.is_pressed(Action::Run));
}

#[test]
fn a_push_too_weak_is_none() {
    let mut held = Held::default();
    held.press(Action::Right, 0.2);
    assert_eq!(held.way(), Vec2::ZERO);
    held.press(Action::Right, 0.6);
    assert!(
        (held.way().x() - 0.5).abs() < 1.0e-6,
        "from there it grows evenly"
    );
}

#[test]
fn a_key_let_go_takes_what_the_controls_held_of_it_with_it() {
    let mut held = Held::default();
    held.press(Action::Right, 1.0);
    held.key(Key::Right, true);
    held.key(Key::Right, false);
    assert_eq!(held.way(), Vec2::ZERO);
}
