use super::*;
use base::Cell;

fn thought() -> Thought {
    Thought {
        hint: "head_home",
        arrow: Cell::new(0, 0),
        about: "",
        thing: None,
        called: "",
    }
}

#[test]
fn one_line_stands_at_a_time_the_run_lesson_over_her_words_over_the_teaching_line() {
    let mut lines = HudLines::default();
    lines.say("teach".into(), 7.0, Teach::Plain);
    lines.the_thought_stands(&thought());
    assert_eq!(lines.teaching_line(), "");
    assert!(!lines.words_line().is_empty());
    lines.say("run".into(), 3.0, Teach::Run);
    assert_eq!(
        (lines.teaching_line(), lines.words_line().as_str()),
        ("run", "")
    );
    // A covered line's clock runs on.
    lines.step(3.0);
    lines.say("teach".into(), 7.0, Teach::Plain);
    lines.step(6.5);
    lines.the_thought_is_down();
    assert_eq!(
        (lines.teaching_line(), lines.teaching_alpha()),
        ("teach", 0.5)
    );
}

#[test]
fn her_words_fade_with_the_cloud_and_go_on_fading_when_said_again() {
    let mut lines = HudLines::default();
    lines.the_thought_stands(&thought());
    lines.the_cloud_is_leaving(0.4);
    lines.step(0.1);
    lines.the_thought_stands(&thought());
    assert!((lines.words_alpha() - 0.75).abs() < 1e-9);
}

#[test]
fn a_lesson_may_start_only_with_nothing_standing_and_a_new_day_clears_both_lines() {
    let mut lines = HudLines::default();
    assert!(lines.is_free());
    lines.the_thought_stands(&thought());
    assert!(!lines.is_free());
    lines.the_thought_is_down();
    lines.say("teach".into(), 5.0, Teach::Plain);
    assert!(!lines.is_free());
    lines.step(5.1);
    assert!(lines.is_free());
    lines.say("teach".into(), 5.0, Teach::Plain);
    lines.the_thought_stands(&thought());
    lines.begin_day();
    assert_eq!(
        (lines.teaching_line(), lines.words_line().as_str()),
        ("", "")
    );
    assert!(lines.is_free());
}

#[test]
fn the_cloud_over_another_thing_stands_whole() {
    let mut lines = HudLines::default();
    lines.the_thought_stands(&thought());
    lines.the_cloud_is_leaving(0.4);
    lines.step(0.2);
    lines.the_thought_stands(&Thought {
        called: "another",
        ..thought()
    });
    assert_eq!(lines.words_alpha(), 1.0);
}
