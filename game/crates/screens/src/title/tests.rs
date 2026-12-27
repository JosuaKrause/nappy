use super::*;
use crate::text::tests::{drawn, pictures_of, texts_of};

const FLAT: ScreenFit = ScreenFit {
    window: screen::DESIGN_SIZE,
    is_turned: false,
    has_touch: false,
};
const HELD_UPRIGHT: ScreenFit = ScreenFit {
    window: screen::ROTATED_SIZE,
    is_turned: true,
    has_touch: true,
};

fn open(opens: TitleOpens) -> Title {
    let mut title = Title::new(false);
    title.open(opens);
    title
}

fn give(title: &mut Title, input: ScreenInput, fit: ScreenFit) -> Option<Pressed> {
    let mut said = None;
    drawn(|paper, _| said = title.input(&input, fit, paper));
    said
}

fn key(key: Key) -> ScreenInput {
    ScreenInput::Key {
        key,
        is_down: true,
        is_repeat: false,
        has_modifier: false,
    }
}

/// What a press at `at` begins, after the button has been shown pressed for its pictures.
fn pressed_at(at: Vec2, fit: ScreenFit) -> Option<Pressed> {
    let mut title = open(TitleOpens {
        new_game: true,
        ..TitleOpens::default()
    });
    let presented = if fit.is_turned {
        // A quarter turn: what lies at (x, y) of the box lies at (720 - y, x) of the upright window.
        Vec2::new(720.0 - at.y(), at.x())
    } else {
        at
    };
    let pointer = if fit.has_touch {
        Pointer::Finger(0)
    } else {
        Pointer::Mouse
    };
    assert_eq!(
        give(&mut title, ScreenInput::Down(pointer, presented), fit),
        None
    );
    assert_eq!(title.step(0.02), None, "shown pressed first");
    title.step(0.02)
}

fn begins(mode: Mode, is_right: bool, by_key: bool) -> Option<Pressed> {
    Some(Pressed::Begin {
        mode,
        is_right,
        by_key,
        is_hard: false,
    })
}

#[test]
fn each_of_the_three_buttons_starts_in_its_own_way_and_the_bare_screen_in_none() {
    for fit in [FLAT, HELD_UPRIGHT] {
        let at = |x, y| pressed_at(Vec2::new(x, y), fit);
        assert_eq!(at(240.0, 480.0), begins(Mode::Joystick, false, false));
        assert_eq!(at(640.0, 480.0), begins(Mode::Tap, false, false));
        assert_eq!(at(1040.0, 480.0), begins(Mode::Joystick, true, false));
        // The disc is 46 px round with a margin of 5%, inside a square a third of that larger.
        assert_eq!(at(640.0 + 61.0, 480.0), begins(Mode::Tap, false, false));
        assert_eq!(at(640.0 + 62.0, 480.0), None);
        assert_eq!(at(640.0, 480.0 - 62.0), None);
        assert_eq!(at(440.0, 480.0), None);
        assert_eq!(at(640.0, 200.0), None);
    }
}

#[test]
fn every_walking_key_and_space_begins_with_tap_and_q_quits_where_it_can() {
    for walking in [
        Key::Space,
        Key::Enter,
        Key::Up,
        Key::Down,
        Key::Left,
        Key::Right,
        Key::Sign('W'),
        Key::Sign('A'),
        Key::Sign('S'),
        Key::Sign('D'),
    ] {
        let mut title = open(TitleOpens::default());
        assert_eq!(
            give(&mut title, key(walking), FLAT),
            begins(Mode::Tap, false, true)
        );
    }
    let mut title = open(TitleOpens::default());
    assert_eq!(give(&mut title, key(Key::Sign('X')), FLAT), None);
    assert_eq!(give(&mut title, key(Key::Escape), FLAT), None);
    assert_eq!(give(&mut title, key(Key::Sign('Q')), FLAT), None);
    let mut title = Title::new(true);
    title.open(TitleOpens::default());
    assert_eq!(
        give(&mut title, key(Key::Sign('Q')), FLAT),
        Some(Pressed::Quit)
    );
    title.close();
    assert_eq!(give(&mut title, key(Key::Space), FLAT), None);
    assert!(!title.is_open());
}

#[test]
fn a_press_right_after_a_restart_is_swallowed() {
    let after = |since| {
        open(TitleOpens {
            since_restart: Some(since),
            ..TitleOpens::default()
        })
    };
    assert_eq!(give(&mut after(0.34), key(Key::Space), FLAT), None);
    assert!(give(&mut after(0.35), key(Key::Space), FLAT).is_some());
    let mut title = after(0.3);
    title.step(0.1);
    assert!(give(&mut title, key(Key::Space), FLAT).is_some());
}

#[test]
fn a_box_with_round_corners_comes_near_each_of_its_corners_and_touches_none() {
    let points = rounded(Rect::new(10.0, 20.0, 40.0, 30.0), 6.0);
    for (x, y) in [(10.0, 20.0), (50.0, 20.0), (50.0, 50.0), (10.0, 50.0)] {
        let corner = Vec2::new(x, y);
        let nearest = points
            .iter()
            .map(|point| point.distance_to(corner))
            .fold(f64::INFINITY, f64::min);
        assert!((1.0..6.0).contains(&nearest), "{corner:?}: {nearest}");
        for side in [x, y] {
            assert!(points.iter().any(|point| {
                (point.x() - side).abs() < 1e-3 || (point.y() - side).abs() < 1e-3
            }));
        }
    }
}

#[test]
fn hard_mode_is_offered_for_a_new_game_only_and_its_press_begins_nothing() {
    let new_game = TitleOpens {
        new_game: true,
        ..TitleOpens::default()
    };
    let mut title = open(new_game);
    let words = texts_of(&drawn(|paper, list| title.draw(paper, list)));
    assert!(words.iter().any(|line| line.0 == texts::TITLE_HARD_MODE));
    // An empty box is darkened and a checked one holds the pressed buttons' color, never both.
    let looks = |title: &Title| {
        let shown = drawn(|paper, list| title.draw(paper, list));
        let has = |color| shown.iter().any(|one| one.tint == color);
        (has(CHECK_EMPTY), has(palette::BUTTON_PRESSED))
    };
    assert_eq!(looks(&title), (true, false));
    // The box low on the screen: a plate whose corners are cut round, under a rim of the hovered buttons' color.
    let shown = drawn(|paper, list| title.draw(paper, list));
    let plate = shown
        .iter()
        .find_map(|one| match &one.what {
            Shape::Outline(points) if one.tint == palette::BUTTON_FILL && points[0].y() > 600.0 => {
                Some(points)
            }
            _ => None,
        })
        .expect("the box's plate");
    let least = |of: fn(&Vec2) -> f64| plate.iter().map(of).fold(f64::INFINITY, f64::min);
    let corner = Vec2::new(least(|point| point.x()), least(|point| point.y()));
    assert!(plate.iter().all(|point| point.distance_to(corner) > 1.0));
    assert!(shown.iter().any(|one| {
        matches!(&one.what, Shape::Line(points, _) if points[0].y() > 600.0)
            && one.tint == palette::BUTTON_HOVER
    }));
    let box_at = Vec2::new(640.0, 650.0);
    let press = ScreenInput::Down(Pointer::Mouse, box_at);
    assert_eq!(give(&mut title, press, FLAT), None);
    assert!(title.is_checked());
    assert_eq!(looks(&title), (false, true));
    let said = give(&mut title, key(Key::Space), FLAT);
    assert!(matches!(said, Some(Pressed::Begin { is_hard: true, .. })));
    give(&mut title, key(Key::Sign('H')), FLAT);
    assert!(!title.is_checked());
    let decided = TitleOpens {
        mode_decided: true,
        in_hard_mode: true,
        ..TitleOpens::default()
    };
    let mut title = open(decided);
    give(&mut title, press, FLAT);
    give(&mut title, key(Key::Sign('H')), FLAT);
    assert!(!title.is_checked());
    let words = texts_of(&drawn(|paper, list| title.draw(paper, list)));
    let named = words.iter().find(|line| line.0 == texts::TITLE_MODE_HARD);
    assert_eq!(
        named.map(|line| line.3),
        Some(22.0),
        "a name, not the box's words"
    );
}

#[test]
fn it_shows_three_buttons_their_captions_and_its_words_and_lights_the_one_the_mouse_rests_on() {
    let mut title = open(TitleOpens {
        again: true,
        ..TitleOpens::default()
    });
    let shown = drawn(|paper, list| title.draw(paper, list));
    let names: Vec<String> = pictures_of(&shown).into_iter().map(|one| one.0).collect();
    assert_eq!(names, ["ui/joystick", "ui/tap", "ui/joystick"]);
    let words = texts_of(&shown);
    for said in [
        texts::TITLE_NAME,
        texts::TITLE_HINT_AGAIN,
        texts::TITLE_LETTER_LEFT,
        texts::TITLE_LETTER_RIGHT,
    ] {
        assert!(words.iter().any(|line| line.0 == said), "{said}");
    }
    let tints = |title: &Title| -> Vec<base::Color> {
        let shown = drawn(|paper, list| title.draw(paper, list));
        let discs = shown
            .iter()
            .filter(|one| matches!(&one.what, Shape::Outline(points) if points.len() == 64));
        discs.map(|one| one.tint).collect()
    };
    assert_eq!(tints(&title), [palette::BUTTON_FILL; 3]);
    give(
        &mut title,
        ScreenInput::Hovered(Vec2::new(240.0, 480.0)),
        FLAT,
    );
    assert_eq!(tints(&title)[0], palette::BUTTON_HOVER);
    assert_eq!(tints(&title)[1], palette::BUTTON_FILL);
    give(
        &mut title,
        ScreenInput::Down(Pointer::Mouse, Vec2::new(640.0, 480.0)),
        FLAT,
    );
    assert_eq!(tints(&title)[1], palette::BUTTON_PRESSED);
}

#[test]
fn the_click_a_touch_device_sends_with_a_finger_presses_nothing() {
    let mut title = open(TitleOpens::default());
    let touch = ScreenFit {
        has_touch: true,
        ..FLAT
    };
    let click = ScreenInput::Down(Pointer::Mouse, Vec2::new(640.0, 480.0));
    give(&mut title, click, touch);
    assert_eq!(title.step(0.02), None);
    assert_eq!(title.step(0.02), None);
}
