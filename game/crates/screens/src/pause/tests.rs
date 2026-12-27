use super::*;
use crate::text::tests::{drawn, line_of, lines_of, middle_of, pictures_of, texts_of};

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

/// A phone held upright: the box is turned a quarter, so what lies at (x, y) of it lies at (720 - y, x) of the
/// window, and that is where the finger is told to be.
#[test]
fn the_restart_is_reached_on_a_phone_held_upright() {
    let upright = ScreenFit {
        window: screen::ROTATED_SIZE,
        is_turned: true,
        has_touch: true,
    };
    let (mut pause, _, restart) = open(false);
    let presented = Vec2::new(720.0 - restart.y(), restart.x());
    pause.input(&ScreenInput::Down(Pointer::Finger(1), presented), upright);
    assert_eq!(pause.step(1.0), Some(Pressed::Restart));
}

#[test]
fn the_pause_stands_in_the_middle_from_the_run_down_to_its_two_buttons_with_their_words_under_them()
{
    let (mut pause, go_on, restart) = open(false);
    let shown = drawn(|paper, list| pause.draw(paper, list));
    let lines = lines_of(&shown);
    let lesson = texts::WALKING_LESSON_PAUSE.replacen("%s", run_phrase(false), 1);
    let first = lesson.split(',').next().expect("a start");
    let body = lines.iter().position(|line| line.words.starts_with(first));
    let body = body.expect("the lesson");
    let (standing, title) = (
        line_of(&lines, "day 3"),
        line_of(&lines, texts::PAUSE_TITLE),
    );
    for (line, size, color) in [
        (standing, 26.0, STANDING),
        (title, 36.0, TITLE),
        (&lines[body], 32.0, BODY),
    ] {
        assert_eq!((line.size, line.color), (size, color), "{}", line.words);
        assert_eq!(line.edge, None, "{}", line.words);
        assert!((middle_of(line) - 640.0).abs() <= 1.0, "{}", line.words);
    }
    assert!(standing.at.y() < title.at.y() && title.at.y() < lines[body].at.y());
    // The column is in the middle of the screen: what lies over it and under the buttons' words is the same.
    let over = standing.at.y() - crate::text::ascent(26.0);
    let caption = line_of(&lines, texts::BUTTON_CONTINUE);
    let under =
        720.0 - (caption.at.y() - crate::text::ascent(13.0) + crate::text::line_height(13.0));
    assert!((over - under).abs() <= 1.0, "{over} {under}");
    for (word, disc) in [
        (texts::BUTTON_CONTINUE, go_on),
        (texts::BUTTON_HOLD_TO_RESTART, restart),
    ] {
        let line = line_of(&lines, word);
        assert_eq!((line.size, line.color), (13.0, BODY));
        assert!((middle_of(line) - disc.x()).abs() <= 1.0, "{word}");
        assert!(line.at.y() > disc.y() + 46.0, "{word}");
    }
    assert!(go_on.x() < restart.x());
    assert_eq!(go_on.y(), restart.y());
}

#[test]
fn the_lesson_breaks_between_its_sentences() {
    let (mut pause, ..) = open(false);
    let lines = lines_of(&drawn(|paper, list| pause.draw(paper, list)));
    let lesson: Vec<&str> = lines
        .iter()
        .filter(|line| line.size == 32.0)
        .map(|line| line.words.as_str())
        .collect();
    assert!(lesson.len() > 1, "{lesson:?}");
    assert!(lesson.iter().all(|line| line.ends_with('.')), "{lesson:?}");
}

/// The round disc under the point `at`, by its color.
fn disc_at(pause: &mut Pause, at: Vec2) -> Color {
    let shown = drawn(|paper, list| pause.draw(paper, list));
    let disc = shown.iter().find(|one| match &one.what {
        Shape::Outline(points) if points.len() == 64 => (points[0].x() - 46.0 - at.x()).abs() < 1.0,
        _ => false,
    });
    disc.expect("a disc").tint
}

/// A thumb rests on nothing: the mouse a touch device makes up lights no button.
#[test]
fn a_mouse_that_rests_lights_a_button_and_a_touch_devices_does_not() {
    for (has_touch, color) in [
        (false, base::palette::BUTTON_HOVER),
        (true, base::palette::BUTTON_FILL),
    ] {
        let fit = ScreenFit { has_touch, ..FLAT };
        let (mut pause, go_on, _) = open(false);
        pause.input(&ScreenInput::Hovered(go_on), fit);
        assert_eq!(disc_at(&mut pause, go_on), color, "{has_touch}");
    }
}
