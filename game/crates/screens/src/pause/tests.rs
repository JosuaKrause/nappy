use super::*;
use crate::text::tests::{drawn, pictures_of, texts_of};

const FLAT: ScreenFit = ScreenFit {
    window: screen::DESIGN_SIZE,
    is_turned: false,
    has_touch: false,
};

/// A pause that has been drawn once, so its buttons stand, with where the way on and the restart are.
fn open(can_quit: bool) -> (Pause, Vec2, Vec2) {
    let mut pause = Pause::new(can_quit);
    pause.open("day 3".into(), false, false);
    let shown = drawn(|paper, list| pause.draw(paper, list));
    let found = pictures_of(&shown);
    let at = |name: &str| found.iter().find(|one| one.0 == name).expect("a button").1;
    let (go_on, restart) = (at("ui/continue"), at("ui/restart"));
    (pause, go_on, restart)
}

fn key(key: Key, is_repeat: bool) -> ScreenInput {
    ScreenInput::Key {
        key,
        is_down: true,
        is_repeat,
        has_modifier: false,
    }
}

fn after_two_pictures(pause: &mut Pause) -> Option<Pressed> {
    assert_eq!(pause.step(0.02), None, "shown pressed first");
    pause.step(0.02)
}

#[test]
fn space_enter_escape_and_a_press_anywhere_carry_on() {
    for way in [Key::Space, Key::Enter, Key::Escape] {
        let (mut pause, ..) = open(false);
        assert_eq!(pause.input(&key(way, true), FLAT), None);
        assert_eq!(pause.input(&key(way, false), FLAT), Some(Pressed::Resume));
        assert!(!pause.is_open());
        assert_eq!(pause.input(&key(way, false), FLAT), None);
    }
    let (mut pause, go_on, _) = open(false);
    for at in [go_on, Vec2::new(5.0, 5.0)] {
        pause.open(String::new(), false, false);
        assert_eq!(
            pause.input(&ScreenInput::Down(Pointer::Mouse, at), FLAT),
            None
        );
        assert_eq!(after_two_pictures(&mut pause), Some(Pressed::Resume));
        assert!(!pause.is_open());
    }
}

#[test]
fn the_restart_is_held_and_a_second_finger_neither_carries_on_nor_breaks_the_hold() {
    let touch = ScreenFit {
        has_touch: true,
        ..FLAT
    };
    let (mut pause, _, restart) = open(false);
    let finger = |number| ScreenInput::Down(Pointer::Finger(number), restart);
    // The engine's own click, sent with a finger, is the same finger twice.
    assert_eq!(
        pause.input(&ScreenInput::Down(Pointer::Mouse, restart), touch),
        None
    );
    pause.input(&finger(1), touch);
    assert_eq!(pause.step(0.5), None);
    pause.input(
        &ScreenInput::Down(Pointer::Finger(2), Vec2::new(5.0, 5.0)),
        touch,
    );
    assert_eq!(pause.step(0.02), None);
    assert_eq!(pause.step(0.02), None, "the second finger did not carry on");
    assert_eq!(pause.step(0.46), Some(Pressed::Restart));
    assert_eq!(pause.step(1.0), None, "once");
    pause.input(&ScreenInput::Up(Pointer::Finger(1), restart), touch);
    assert!(pause.is_open());
    let (mut pause, _, restart) = open(false);
    pause.input(&ScreenInput::Down(Pointer::Mouse, restart), FLAT);
    pause.step(0.9);
    pause.input(&ScreenInput::Up(Pointer::Mouse, restart), FLAT);
    assert_eq!(pause.step(1.0), None, "let go too soon");
    assert!(pause.is_open());
}

#[test]
fn r_restarts_and_q_quits_only_where_the_game_can() {
    let (mut pause, ..) = open(false);
    assert_eq!(
        pause.input(&key(Key::Sign('R'), false), FLAT),
        Some(Pressed::Restart)
    );
    assert_eq!(pause.input(&key(Key::Sign('Q'), false), FLAT), None);
    let (mut pause, ..) = open(true);
    assert_eq!(
        pause.input(&key(Key::Sign('Q'), false), FLAT),
        Some(Pressed::Quit)
    );
}

#[test]
fn it_says_where_the_run_stands_and_how_to_run_and_covers_a_screen_under_it() {
    for (is_joystick, is_over, alpha) in [(false, false, 0.78), (true, true, 1.0)] {
        let mut pause = Pause::new(false);
        pause.open("day 3 of 14".into(), is_over, is_joystick);
        let shown = drawn(|paper, list| pause.draw(paper, list));
        let words: Vec<String> = texts_of(&shown).into_iter().map(|line| line.0).collect();
        for said in [
            "day 3 of 14",
            texts::PAUSE_TITLE,
            texts::BUTTON_CONTINUE,
            texts::BUTTON_HOLD_TO_RESTART,
        ] {
            assert!(words.iter().any(|line| line == said), "{said}");
        }
        // A thumb on the joystick is shown the run button; tapping has none.
        let has_a_run_button = pictures_of(&shown).iter().any(|one| one.0 == "ui/run");
        assert_eq!(has_a_run_button, is_joystick);
        assert_eq!(shown[0].tint, DIM.faded_to(alpha));
        assert_eq!(
            shown[0].what,
            Shape::Filled(Rect::at(Vec2::ZERO, screen::DESIGN_SIZE))
        );
    }
}
