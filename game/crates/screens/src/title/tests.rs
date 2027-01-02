use super::*;
use crate::text::tests::{drawn, line_of, lines_of, middle_of, pictures_of, texts_of};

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
    // An empty box is darkened; a chosen one is filled light, never both, and holds the check mark.
    let looks = |title: &Title| {
        let shown = drawn(|paper, list| title.draw(paper, list));
        let has = |color| shown.iter().any(|one| one.tint == color);
        let mark = pictures_of(&shown)
            .into_iter()
            .find(|one| one.0 == CHECK_PICTURE);
        (has(CHECK_EMPTY), has(palette::BUTTON_PRESSED), mark)
    };
    assert_eq!(looks(&title), (true, false, None));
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
    let most = |of: fn(&Vec2) -> f64| plate.iter().map(of).fold(0.0, f64::max);
    let far_corner = Vec2::new(most(|point| point.x()), most(|point| point.y()));
    let plates_middle = (corner + far_corner) * 0.5;
    assert!(shown.iter().any(|one| {
        matches!(&one.what, Shape::Line(points, _) if points[0].y() > 600.0)
            && one.tint == palette::BUTTON_HOVER
    }));
    let box_at = Vec2::new(640.0, 650.0);
    let press = ScreenInput::Down(Pointer::Mouse, box_at);
    assert_eq!(give(&mut title, press, FLAT), None);
    assert!(title.is_checked());
    let (is_darkened, is_filled, mark) = looks(&title);
    assert_eq!((is_darkened, is_filled), (false, true));
    let (_, marks_middle) = mark.expect("the check mark");
    assert!(marks_middle.distance_to(plates_middle) < 0.1);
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

fn everything(opens: TitleOpens) -> Vec<paint::Drawn> {
    let title = open(opens);
    drawn(|paper, list| title.draw(paper, list))
}

#[test]
fn the_name_the_premise_and_the_controls_stand_in_the_middle_of_the_upper_half() {
    let shown = everything(TitleOpens::default());
    // Two scrims cover the whole city, one a half.
    let scrims: Vec<Rect> = shown
        .iter()
        .filter_map(|one| match &one.what {
            Shape::Filled(on) if one.tint == SCRIM => Some(*on),
            _ => None,
        })
        .collect();
    assert_eq!(
        scrims,
        [
            Rect::new(0.0, 0.0, 1280.0, 360.0),
            Rect::new(0.0, 360.0, 1280.0, 360.0)
        ]
    );
    let lines = lines_of(&shown);
    let first_of = |words: &str| {
        let first = words.split('\n').next().expect("a line");
        line_of(&lines, first)
    };
    let name = first_of(texts::TITLE_NAME);
    let premise = first_of(texts::TITLE_PREMISE);
    let body = first_of(texts::TITLE_BODY);
    assert_eq!((name.size, name.color), (64.0, palette::TITLE_TEXT));
    assert_eq!(name.edge, Some((2.0, 1.0)));
    assert_eq!(
        (premise.size, premise.color, premise.edge),
        (18.0, PREMISE, None)
    );
    assert_eq!((body.size, body.color, body.edge), (32.0, BODY, None));
    for line in [name, premise, body] {
        assert!((middle_of(line) - 640.0).abs() <= 1.0, "{}", line.words);
    }
    assert!(name.at.y() < premise.at.y() && premise.at.y() < body.at.y());
    assert!(body.at.y() < 360.0);
    let top = name.at.y() - crate::text::ascent(64.0);
    let last = texts::TITLE_BODY.split('\n').count();
    let foot = body.at.y() - crate::text::ascent(32.0) + block_height(last, 32.0);
    assert!(top > 0.0);
    assert!((top - (360.0 - foot)).abs() <= 40.0, "{top} {foot}");
}

#[test]
fn each_button_has_its_own_word_under_it_and_the_joysticks_their_side() {
    let lines = lines_of(&everything(TitleOpens::default()));
    let under: Vec<&crate::text::tests::Line> = lines
        .iter()
        .filter(|line| line.size == 15.0 && line.color == BODY)
        .collect();
    let near = |x: f64| -> String {
        let mine = under
            .iter()
            .filter(|line| (middle_of(line) - x).abs() <= 1.0);
        let words: Vec<&str> = mine.map(|line| line.words.as_str()).collect();
        words.join(" ")
    };
    assert_eq!(near(240.0), texts::TITLE_CAPTION_JOYSTICK);
    assert_eq!(near(640.0), texts::TITLE_CAPTION_TAP);
    assert_eq!(near(1040.0), texts::TITLE_CAPTION_JOYSTICK);
    assert!(under.iter().all(|line| line.at.y() > 480.0 + 46.0));
    for (letter, x) in [
        (texts::TITLE_LETTER_LEFT, 240.0),
        (texts::TITLE_LETTER_RIGHT, 1040.0),
    ] {
        let line = line_of(&lines, letter);
        assert_eq!(line.color, palette::BUTTON_SYMBOL);
        assert!(line.at.x() > x && line.at.x() < x + 46.0, "{letter}");
        assert!(
            line.at.y() > 480.0 && line.at.y() < 480.0 + 46.0,
            "{letter}"
        );
    }
}

#[test]
fn the_hint_and_the_mode_stand_at_the_foot() {
    let again = TitleOpens {
        again: true,
        ..TitleOpens::default()
    };
    for (opens, words) in [
        (TitleOpens::default(), texts::TITLE_HINT_BEGIN),
        (again, texts::TITLE_HINT_AGAIN),
    ] {
        let lines = lines_of(&everything(opens));
        let hint = line_of(&lines, words);
        assert_eq!((hint.size, hint.color), (13.0, HINT));
        assert_eq!(hint.at.y(), 596.0 + crate::text::ascent(13.0));
        assert!((middle_of(hint) - 640.0).abs() <= 1.0);
    }
    // A run brought back shows no box, and no name of a mode it was not told.
    let lines = lines_of(&everything(TitleOpens::default()));
    let named = [
        texts::TITLE_HARD_MODE,
        texts::TITLE_MODE_NORMAL,
        texts::TITLE_MODE_HARD,
    ];
    assert!(
        !lines
            .iter()
            .any(|line| named.contains(&line.words.as_str()))
    );
    let decided = TitleOpens {
        mode_decided: true,
        ..TitleOpens::default()
    };
    let lines = lines_of(&everything(decided));
    let mode = line_of(&lines, texts::TITLE_MODE_NORMAL);
    assert_eq!((mode.size, mode.color), (22.0, PREMISE));
    assert_eq!(mode.at.y(), 643.0 + crate::text::ascent(22.0));
    let new_game = TitleOpens {
        new_game: true,
        ..TitleOpens::default()
    };
    let lines = lines_of(&everything(new_game));
    let words = line_of(&lines, texts::TITLE_HARD_MODE);
    assert_eq!(words.color, PREMISE);
    assert!(words.at.y() > 640.0 && words.at.y() < 720.0);
}

/// A thumb does not land on a small box to the pixel: a press a little past it still counts.
#[test]
fn hard_mode_catches_a_press_past_its_box_and_no_further() {
    let new_game = TitleOpens {
        new_game: true,
        ..TitleOpens::default()
    };
    let shown = everything(new_game);
    let plate = shown
        .iter()
        .find_map(|one| match &one.what {
            Shape::Outline(points) if one.tint == palette::BUTTON_FILL && points[0].y() > 600.0 => {
                Some(points)
            }
            _ => None,
        })
        .expect("the box's plate");
    let least = plate.iter().map(|at| at.x()).fold(f64::INFINITY, f64::min);
    // The box stands a margin of 6 px in from the left of what it is drawn on, which reaches 28 px past that.
    let checked_at = |x: f64| {
        let mut title = open(new_game);
        let press = ScreenInput::Down(Pointer::Mouse, Vec2::new(x, 658.0));
        give(&mut title, press, FLAT);
        title.is_checked()
    };
    assert!(checked_at(least - 6.0 - 27.0));
    assert!(!checked_at(least - 6.0 - 29.0));
}

/// The first button pressed is the one that begins, and a press the restart's guard swallows leaves nothing lit.
#[test]
fn a_second_press_changes_nothing_and_a_swallowed_one_leaves_no_button_lit() {
    let mouse = |x| ScreenInput::Down(Pointer::Mouse, Vec2::new(x, 480.0));
    let mut title = open(TitleOpens::default());
    give(&mut title, mouse(240.0), FLAT);
    give(&mut title, mouse(1040.0), FLAT);
    assert_eq!(title.step(0.02), None);
    assert_eq!(title.step(0.02), begins(Mode::Joystick, false, false));
    let mut title = open(TitleOpens {
        since_restart: Some(0.0),
        ..TitleOpens::default()
    });
    give(&mut title, mouse(640.0), FLAT);
    assert_eq!(title.step(0.02), None);
    assert_eq!(title.step(0.02), None, "swallowed");
    let shown = drawn(|paper, list| title.draw(paper, list));
    let lit = shown.iter().any(|one| one.tint == palette::BUTTON_PRESSED);
    assert!(!lit);
}

#[test]
fn a_title_opened_again_has_its_box_as_the_run_has_it_and_not_as_it_was_left() {
    let new_game = TitleOpens {
        new_game: true,
        ..TitleOpens::default()
    };
    let mut title = open(new_game);
    give(&mut title, key(Key::Sign('H')), FLAT);
    assert!(title.is_checked());
    title.open(new_game);
    assert!(!title.is_checked());
    title.open(TitleOpens {
        in_hard_mode: true,
        ..new_game
    });
    assert!(title.is_checked());
}

/// As `scenes/ui/title_screen.tscn` has its label: its right end 8 px in from the screen's side and its top 22 px up
/// from the foot, which puts the base line of letters of 11 at 710.
#[test]
fn the_builds_version_stands_in_the_lower_right_corner_where_one_is_handed_in() {
    let mut title = open(TitleOpens::default());
    let without = texts_of(&drawn(|paper, list| title.draw(paper, list)));
    title.shows_the_version("v0.31.0");
    let with = texts_of(&drawn(|paper, list| title.draw(paper, list)));
    assert_eq!(with.len(), without.len() + 1);
    let (_, left, base_line, size) = with
        .into_iter()
        .find(|line| line.0 == "v0.31.0")
        .expect("the version");
    let mut wide = 0.0;
    drawn(|paper, _| wide = paper.width("v0.31.0", size));
    assert_eq!((left + wide, base_line, size), (1272.0, 710.0, 11.0));
    title.close();
    assert!(drawn(|paper, list| title.draw(paper, list)).is_empty());
}
