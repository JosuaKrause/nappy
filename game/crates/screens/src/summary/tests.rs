use super::*;
use crate::text::tests::{drawn, line_of, lines_of, middle_of, pictures_of, texts_of};
use ports::Pointer;
use rows::texts;

const FLAT: ScreenFit = ScreenFit {
    window: screen::DESIGN_SIZE,
    is_turned: false,
    has_touch: false,
};

fn model() -> Summary {
    Summary {
        heading: String::new(),
        title: "The title".into(),
        is_the_title_a_sentence: false,
        note: "A note.".into(),
        body_prose: "Prose.".into(),
        body: "\nday 3 of 14".into(),
        brief: "A brief.".into(),
        offers_to_continue: true,
        tells_of_a_loss: false,
    }
}

fn shown(model: Summary) -> (SummaryScreen, Vec<paint::Drawn>) {
    let mut summary = SummaryScreen::default();
    summary.show(model, 7);
    let list = drawn(|paper, list| summary.draw(paper, list));
    (summary, list)
}

fn key(key: Key) -> ScreenInput {
    ScreenInput::Key {
        key,
        is_down: true,
        is_repeat: false,
        has_modifier: false,
    }
}

#[test]
fn every_part_of_the_summary_is_laid_from_the_top_down_and_a_hidden_one_is_left_out() {
    let whole = Summary {
        heading: "GAME OVER".into(),
        ..model()
    };
    let (_, list) = shown(whole);
    let lines = texts_of(&list);
    let words: Vec<&str> = lines.iter().map(|line| line.0.as_str()).collect();
    assert_eq!(
        words,
        [
            "GAME OVER",
            "The title",
            "A note.",
            "Prose.",
            "day 3 of 14",
            "A brief.",
            texts::BUTTON_CONTINUE,
            texts::BUTTON_HOLD_TO_RESTART,
        ]
    );
    assert!(lines.windows(2).take(6).all(|two| two[0].2 < two[1].2));
    let bare = Summary {
        note: String::new(),
        brief: String::new(),
        ..model()
    };
    assert_eq!(texts_of(&shown(bare).1).len(), 5);
}

#[test]
fn a_press_or_space_goes_on_with_the_number_it_was_raised_with() {
    let on = Some(Pressed::GoOn { raised_in: 7 });
    for way in [Key::Space, Key::Enter] {
        let (mut summary, _) = shown(model());
        assert_eq!(summary.input(&key(way), FLAT), on);
    }
    let (mut summary, _) = shown(model());
    assert_eq!(summary.input(&key(Key::Escape), FLAT), None);
    let press = ScreenInput::Down(Pointer::Mouse, Vec2::new(5.0, 5.0));
    assert_eq!(summary.input(&press, FLAT), None);
    assert_eq!(summary.step(0.02), None);
    assert_eq!(
        summary.input(&press, FLAT),
        None,
        "a double tap goes on once"
    );
    assert_eq!(summary.step(0.02), on);
    assert_eq!(summary.step(0.02), None);
    assert!(summary.is_showing());
    summary.dismiss();
    assert!(!summary.is_showing());
    assert_eq!(summary.input(&key(Key::Space), FLAT), None);
}

#[test]
fn an_ending_has_no_way_on_and_the_held_restart_starts_again() {
    let ending = Summary {
        offers_to_continue: false,
        ..model()
    };
    let (mut summary, list) = shown(ending);
    let buttons = pictures_of(&list);
    assert_eq!(buttons.len(), 1);
    assert_eq!(buttons[0].0, "ui/restart");
    assert!(
        (buttons[0].1.x() - 640.0).abs() < 1.0,
        "alone, in the middle"
    );
    summary.input(&ScreenInput::Down(Pointer::Mouse, buttons[0].1), FLAT);
    assert_eq!(summary.step(1.0), Some(Pressed::Restart));
}

#[test]
fn a_loss_lets_more_of_the_world_through_and_its_sentence_stands_where_the_screen_will_show_it() {
    let loss = Summary {
        heading: "GAME OVER".into(),
        tells_of_a_loss: true,
        ..model()
    };
    let (summary, list) = shown(loss.clone());
    assert!(summary.shows_a_loss());
    assert!(!shown(model()).0.shows_a_loss());
    assert_eq!(list[0].tint, BASE.faded_to(LOSS_DIM));
    assert_eq!(shown(model()).1[0].tint, BASE.faded_to(DIM));
    let before = drawn(|paper, list| SummaryScreen::draw_the_reason(&loss, paper, list));
    let reason = texts_of(&before);
    assert_eq!(reason.len(), 1);
    assert_eq!(reason[0], texts_of(&list)[1]);
}

/// A loss's heading is a lighter red inside a black outline, over a world still to be seen; an ending's is the red
/// alone. The sentence has its outline only while it stands on the world itself.
#[test]
fn each_line_of_the_summary_has_its_own_color_and_only_a_loss_outlines_its_heading() {
    let whole = |tells_of_a_loss| Summary {
        heading: "GAME OVER".into(),
        tells_of_a_loss,
        ..model()
    };
    for (is_loss, color, edge) in [
        (true, palette::GAME_OVER_ON_GREY, Some((2.5, 1.0))),
        (false, palette::GAME_OVER, None),
    ] {
        let lines = lines_of(&shown(whole(is_loss)).1);
        let heading = line_of(&lines, "GAME OVER");
        assert_eq!((heading.color, heading.edge), (color, edge));
        assert_eq!(heading.size, 88.0);
        for (words, size, color) in [
            ("The title", 40.0, TITLE),
            ("A note.", 22.0, NOTE),
            ("Prose.", 17.0, BODY),
            ("day 3 of 14", 17.0, BODY),
            ("A brief.", 26.0, palette::CHALK_DONE),
        ] {
            let line = line_of(&lines, words);
            assert_eq!((line.size, line.color), (size, color), "{words}");
            assert_eq!(line.edge, None, "{words}");
            assert!((middle_of(line) - 640.0).abs() <= 1.0, "{words}");
        }
    }
    let before = drawn(|paper, list| SummaryScreen::draw_the_reason(&whole(true), paper, list));
    let reason = lines_of(&before);
    assert_eq!(reason[0].color, TITLE);
    assert_eq!(reason[0].edge, Some((2.0, 1.0)));
}

/// The two buttons share the pause's rules: a finger's own emulated click presses nothing, a second finger does
/// not carry on from under the hold, and the restart comes as the disc fills, on a phone held upright too.
#[test]
fn the_summarys_restart_is_held_by_one_finger_and_nothing_else_goes_on_meanwhile() {
    for is_turned in [false, true] {
        let fit = ScreenFit {
            is_turned,
            has_touch: true,
            ..FLAT
        };
        let (mut summary, list) = shown(model());
        let restart = pictures_of(&list)
            .into_iter()
            .find(|one| one.0 == "ui/restart")
            .expect("a restart")
            .1;
        let at = if is_turned {
            Vec2::new(720.0 - restart.y(), restart.x())
        } else {
            restart
        };
        summary.input(&ScreenInput::Down(Pointer::Mouse, at), fit);
        assert_eq!(summary.step(1.0), None, "the click a finger sends");
        summary.input(&ScreenInput::Down(Pointer::Finger(1), at), fit);
        assert_eq!(summary.step(0.5), None);
        let elsewhere = Vec2::new(20.0, 20.0);
        summary.input(&ScreenInput::Down(Pointer::Finger(2), elsewhere), fit);
        assert_eq!(summary.step(0.02), None);
        assert_eq!(summary.step(0.02), None, "the second finger did not go on");
        assert_eq!(summary.step(0.46), Some(Pressed::Restart), "{is_turned}");
        summary.input(&ScreenInput::Up(Pointer::Finger(1), at), fit);
        assert_eq!(summary.step(0.02), None);
        assert_eq!(summary.step(0.02), None, "nor does the release");
    }
}

/// The line the old label of hints keeps, though it says nothing here, holds its height between the brief and the
/// buttons.
#[test]
fn the_buttons_stand_under_the_brief_and_the_empty_line_under_it() {
    let (_, list) = shown(model());
    let lines = lines_of(&list);
    let brief = line_of(&lines, "A brief.");
    let under = brief.at.y() - crate::text::ascent(26.0) + crate::text::line_height(26.0);
    let restart = pictures_of(&list)
        .into_iter()
        .find(|one| one.0 == "ui/restart")
        .expect("a restart")
        .1;
    assert_eq!(
        restart.y() - 46.0,
        under + 2.0 * GAP + crate::text::line_height(13.0)
    );
}

#[test]
fn a_key_held_down_does_not_go_on_again() {
    for way in [Key::Space, Key::Enter] {
        let (mut summary, _) = shown(model());
        let repeat = ScreenInput::Key {
            key: way,
            is_down: true,
            is_repeat: true,
            has_modifier: false,
        };
        assert_eq!(summary.input(&repeat, FLAT), None);
    }
}

/// A reason for a loss that does not fit the column breaks after a sentence, and so does nothing else of the column
/// reach past it.
#[test]
fn a_long_title_breaks_after_a_sentence_and_no_line_is_wider_than_the_column() {
    // Every letter is 20 px wide at this size: each sentence fits the column and the two together do not.
    let first = "A first sentence of the reason.";
    let second = "Another one that says what comes now.";
    let long = Summary {
        title: format!("{first} {second}"),
        is_the_title_a_sentence: true,
        note: "word ".repeat(120).trim().to_owned(),
        ..model()
    };
    let (_, list) = shown(long);
    let lines = lines_of(&list);
    assert_eq!(line_of(&lines, first).size, 40.0);
    assert_eq!(line_of(&lines, second).size, 40.0);
    for line in &lines {
        let wide = 2.0 * (middle_of(line) - line.at.x());
        assert!(wide <= 900.0, "{}: {wide}", line.words);
    }
}

/// The view of a loss that no one thing caused stands her below the sentence, so the row it ends at is the bottom of
/// its last line, with the heading over it or without, on one line or two.
#[test]
fn the_reason_ends_under_its_last_line_where_the_screen_shows_it() {
    let two = "A first sentence of the reason. Another one that says what comes now.";
    for heading in ["", "GAME OVER"] {
        for (title, last) in [
            ("The title", "The title"),
            (two, "Another one that says what comes now."),
        ] {
            let loss = Summary {
                heading: heading.to_owned(),
                title: title.to_owned(),
                is_the_title_a_sentence: true,
                tells_of_a_loss: true,
                ..model()
            };
            let (_, list) = shown(loss.clone());
            let line = line_of(&lines_of(&list), last).clone();
            let bottom = line.at.y() - crate::text::ascent(40.0) + crate::text::line_height(40.0);
            let mut ends = 0.0;
            drawn(|paper, _| ends = SummaryScreen::reason_ends_at(&loss, paper));
            assert_eq!(ends, bottom, "{heading}: {title}");
        }
    }
}

/// The morning's line, the note of what a load cost and an ending's paragraph are prose as the title is: two sentences
/// that do not fit one line stand on two.
#[test]
fn a_brief_a_note_and_a_paragraph_break_after_a_sentence() {
    let first = "A first sentence that fills much of the line it stands on here.";
    let second = "And a second one that does not fit beside it on the same line.";
    let both = format!("{first} {second}");
    for model in [
        Summary {
            brief: both.clone(),
            ..model()
        },
        Summary {
            note: both.clone(),
            ..model()
        },
        Summary {
            body_prose: both.clone(),
            ..model()
        },
    ] {
        let (_, list) = shown(model);
        let lines = lines_of(&list);
        let above = line_of(&lines, first).at.y();
        assert!(line_of(&lines, second).at.y() > above);
    }
}
