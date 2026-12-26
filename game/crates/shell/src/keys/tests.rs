use super::*;

#[test]
fn every_key_the_game_has_a_use_for_is_known_by_its_place() {
    let known = [
        ("ArrowUp", Key::Up),
        ("ArrowDown", Key::Down),
        ("ArrowLeft", Key::Left),
        ("ArrowRight", Key::Right),
        ("KeyW", Key::Sign('W')),
        ("Digit7", Key::Sign('7')),
        ("ShiftLeft", Key::Shift),
        ("ShiftRight", Key::Shift),
        ("Escape", Key::Escape),
        ("Enter", Key::Enter),
        ("NumpadEnter", Key::Enter),
        ("Space", Key::Space),
        ("F9", Key::Function(9)),
        ("F12", Key::Function(12)),
    ];
    for (code, key) in known {
        assert_eq!(key_of(code), Some(key), "{code}");
    }
}

#[test]
fn whatever_else_a_keyboard_says_is_none() {
    for code in [
        "",
        "Tab",
        "Key",
        "KeyAB",
        "Digit",
        "F",
        "F0",
        "F13",
        "Fn",
        "KeyÄ",
        "Unidentified",
    ] {
        assert_eq!(key_of(code), None, "{code}");
    }
}

#[test]
fn only_what_would_scroll_the_page_is_taken_from_the_browser() {
    assert!(is_taken_from_the_browser(Key::Down) && is_taken_from_the_browser(Key::Space));
    assert!(
        !is_taken_from_the_browser(Key::Sign('R')) && !is_taken_from_the_browser(Key::Function(5))
    );
}
