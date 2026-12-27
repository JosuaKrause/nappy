use super::*;
use crate::text::tests::{drawn, pictures_of, texts_of};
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
