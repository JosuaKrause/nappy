use super::*;

#[test]
fn the_titles_answer_is_read_back_from_its_word() {
    for (mode, side) in [
        (Mode::Tap, Side::Left),
        (Mode::Joystick, Side::Left),
        (Mode::Joystick, Side::Right),
    ] {
        let word = word_for(mode, side);
        assert_eq!((from_word(word), side_from_word(word)), (mode, side));
    }
}

#[test]
fn a_word_nobody_knows_is_the_tap_and_a_bare_joystick_steers_from_the_left() {
    assert_eq!(from_word(""), Mode::Tap);
    assert_eq!(from_word("stick"), Mode::Tap);
    assert_eq!(from_word("joystick"), Mode::Joystick);
    assert_eq!(side_from_word("joystick"), Side::Left);
}
