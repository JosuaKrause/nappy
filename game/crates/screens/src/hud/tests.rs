use super::*;
use crate::text::tests::{Line, drawn, is_near, line_of, lines_of, texts_of};
use base::{BabyState, CitySizes, Rect, StreetLattice};
use ports::Alert;
use rows::event_catalogue::EventCatalogue;
use std::rc::Rc;

const FLAT: ScreenFit = ScreenFit {
    window: screen::DESIGN_SIZE,
    is_turned: false,
    has_touch: false,
};

fn run_on(day: i64) -> RunState {
    let mut run = RunState::new();
    run.header_mut().set_day(day);
    run
}

fn now<'a>(
    run: &'a RunState,
    baby: &'a BabyNow,
    her: &'a HerNow,
    ground: &'a GroundRule,
) -> HudNow<'a> {
    HudNow {
        run,
        baby: Some(baby),
        her: Some(her),
        ground,
        is_stopped: false,
        time_left: 200.0,
        time_total: 210.0,
        home: None,
        task: None,
        camera: Camera {
            middle: Vec2::ZERO,
            zoom: 2.0,
        },
    }
}

/// What a picture of the HUD says, each line with its top left and size.
fn said(hud: &Hud, run: &RunState, baby: &BabyNow, time_left: f64) -> Vec<(String, f64, f64, f64)> {
    let her = HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0));
    let ground = GroundRule::shipped();
    let now = HudNow {
        time_left,
        ..now(run, baby, &her, &ground)
    };
    texts_of(&drawn(|paper, list| hud.draw(&now, FLAT, paper, list)))
}

fn words(hud: &Hud, run: &RunState) -> String {
    let lines = said(hud, run, &BabyNow::awake(), 200.0);
    let lines: Vec<&str> = lines.iter().map(|line| line.0.as_str()).collect();
    lines.join("|")
}

/// Stands her, moving at `speed`, for `seconds`, with the game stopped or not.
fn stand(hud: &mut Hud, run: &RunState, speed: f64, held_for: f64, is_stopped: bool, seconds: f64) {
    let mut her = HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0));
    her.velocity = Vec2::new(speed, 0.0);
    her.hold.detained_for = held_for;
    her.alert = Alert::None;
    let (baby, ground) = (BabyNow::awake(), GroundRule::shipped());
    let now = HudNow {
        is_stopped,
        ..now(run, &baby, &her, &ground)
    };
    hud.step(seconds, &now);
}

#[test]
fn the_first_day_says_how_to_walk_until_its_seven_seconds_of_play_are_over() {
    for (lessons_learned, is_joystick) in [(false, false), (false, true), (true, false)] {
        let mut hud = Hud::new(HudSetup {
            lessons_learned,
            ..HudSetup::default()
        });
        hud.use_the_day(&DaySpec::for_day(1, 210.0), is_joystick);
        let lesson = texts::WALKING_LESSON.replacen("%s", run_phrase(is_joystick), 1);
        let first = lesson.split(['.', '{']).next().expect("a sentence");
        assert_eq!(
            words(&hud, &run_on(1)).contains(first),
            !lessons_learned,
            "{is_joystick}"
        );
    }
    let mut hud = Hud::new(HudSetup::default());
    hud.use_the_day(&DaySpec::for_day(1, 210.0), false);
    let run = run_on(1);
    stand(&mut hud, &run, 0.0, 0.0, true, 30.0);
    assert!(words(&hud, &run).contains("Tap"), "no clock while stopped");
    stand(&mut hud, &run, 0.0, 0.0, false, 6.9);
    assert!(words(&hud, &run).contains("Tap"));
    stand(&mut hud, &run, 0.0, 0.0, false, 0.2);
    assert!(!words(&hud, &run).contains("Tap"));
}

#[test]
fn the_pause_is_named_once_after_she_has_walked_and_then_stood_three_seconds_of_her_own() {
    let mut hud = Hud::new(HudSetup::default());
    hud.use_the_day(&DaySpec::for_day(2, 210.0), false);
    let run = run_on(2);
    let named = |hud: &Hud| {
        said(hud, &run, &BabyNow::awake(), 200.0)
            .iter()
            .any(|line| line.0.starts_with("Press"))
    };
    let walking = tuning::IDLE_SPEED_THRESHOLD;
    stand(&mut hud, &run, 0.0, 0.0, false, 9.0);
    assert!(!named(&hud), "not before she has walked");
    stand(&mut hud, &run, walking, 0.0, false, 1.0);
    stand(&mut hud, &run, 0.0, 0.0, false, 2.0);
    stand(&mut hud, &run, 0.0, 4.0, false, 9.0);
    stand(&mut hud, &run, 0.0, 0.0, false, 2.0);
    assert!(!named(&hud), "what held her is not her own stand");
    stand(&mut hud, &run, 0.0, 0.0, true, 9.0);
    stand(&mut hud, &run, 0.0, 0.0, false, 2.0);
    assert!(!named(&hud), "nor is what a screen stopped");
    stand(&mut hud, &run, 0.0, 0.0, false, 1.0);
    assert!(named(&hud));
    stand(&mut hud, &run, 0.0, 0.0, false, 8.0);
    stand(&mut hud, &run, walking, 0.0, false, 1.0);
    stand(&mut hud, &run, 0.0, 0.0, false, 3.0);
    assert!(!named(&hud), "once a run");
}

#[test]
fn the_run_lesson_comes_with_the_first_chaser_of_its_day_and_again_on_a_retried_one() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let chaser = rows
        .all()
        .iter()
        .find(|row| row.pursues())
        .expect("a chaser");
    let other = rows
        .all()
        .iter()
        .find(|row| !row.pursues())
        .expect("not one");
    let row = |name: &str| {
        [chaser, other]
            .into_iter()
            .find(|row| row.id() == name)
            .map(|row| EventDef::clone(row))
    };
    let warned = |hud: &mut Hud, run: &RunState, of: &'static EventDef| {
        let id = facts::EventId {
            seat: 1,
            filling: 1,
        };
        hud.hear(&Told::EventTelegraphed(id, of.id()), run, &row);
    };
    let chaser_row: &'static EventDef = Box::leak(Box::new(EventDef::clone(chaser)));
    let other_row: &'static EventDef = Box::leak(Box::new(EventDef::clone(other)));
    let teaching = tuning::RUN_TAUGHT_DAY;
    let taught = |hud: &Hud, run: &RunState| words(hud, run).contains("Double tap to run");
    let mut hud = Hud::new(HudSetup::default());
    let (day, next) = (run_on(teaching), run_on(teaching + 1));
    hud.use_the_day(&DaySpec::for_day(teaching + 1, 210.0), false);
    warned(&mut hud, &next, chaser_row);
    assert!(!taught(&hud, &next), "not another day");
    hud.use_the_day(&DaySpec::for_day(teaching, 210.0), false);
    warned(&mut hud, &day, other_row);
    assert!(!taught(&hud, &day), "not for one that does not chase");
    warned(&mut hud, &day, chaser_row);
    assert!(taught(&hud, &day));
    let seconds = chaser.telegraphs_for() + TEACH_RUN_SECONDS;
    stand(&mut hud, &day, 0.0, 0.0, false, seconds + 0.1);
    warned(&mut hud, &day, chaser_row);
    assert!(!taught(&hud, &day), "once");
    hud.use_the_day(&DaySpec::for_day(teaching, 210.0), false);
    warned(&mut hud, &day, chaser_row);
    assert!(taught(&hud, &day), "a lost day taught nothing");
}

#[test]
fn a_release_build_says_no_developer_line_and_the_last_minute_is_red() {
    let run = run_on(2);
    for (is_debug, is_invincible) in [(false, true), (true, false), (true, true)] {
        let mut hud = Hud::new(HudSetup {
            is_debug,
            is_invincible,
            lessons_learned: true,
        });
        hud.use_the_day(&DaySpec::for_day(2, 210.0), false);
        let shown = words(&hud, &run);
        assert_eq!(shown.contains("nerves"), is_debug);
        assert_eq!(shown.contains("awake"), is_debug);
        assert_eq!(shown.contains("INVINCIBLE"), is_debug && is_invincible);
        hud.hear(&Told::CityWentQuiet, &run, &|_| None);
        assert!(words(&hud, &run).contains(texts::CITY_WENT_QUIET));
        stand(&mut hud, &run, 0.0, 0.0, false, ANNOUNCEMENT_SECONDS);
        assert!(!words(&hud, &run).contains(texts::CITY_WENT_QUIET));
    }
    let hud = Hud::new(HudSetup::default());
    let tint = |left: f64| {
        let her = HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0));
        let (baby, ground) = (BabyNow::awake(), GroundRule::shipped());
        let now = HudNow {
            time_left: left,
            ..now(&run, &baby, &her, &ground)
        };
        let shown = drawn(|paper, list| hud.draw(&now, FLAT, paper, list));
        let clock = shown
            .iter()
            .find(|one| matches!(&one.what, paint::Shape::Text { size, .. } if *size == 22.0));
        clock.expect("the clock").tint
    };
    assert_eq!(tint(60.0), Color::WHITE.faded_to(0.9));
    assert_eq!(tint(59.9), URGENT.faded_to(0.9));
}

#[test]
fn each_meter_shows_its_own_value_low_on_the_left_or_high_under_a_thumb() {
    let mut hud = Hud::new(HudSetup::default());
    let run = run_on(2);
    let her = HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0));
    let mut baby = BabyNow::awake();
    (baby.sleepiness, baby.excitement) = (31.0, 72.0);
    let ground = GroundRule::shipped();
    hud.step(0.1, &now(&run, &baby, &her, &ground));
    for (has_touch, top) in [(false, 584.0), (true, 40.0)] {
        let fit = ScreenFit { has_touch, ..FLAT };
        let shown = texts_of(&drawn(|paper, list| {
            hud.draw(&now(&run, &baby, &her, &ground), fit, paper, list);
        }));
        let row = |word: &str| {
            let line = shown.iter().find(|line| line.0 == word).expect("a meter");
            let number = shown.iter().find(|one| one.2 == line.2 && one.0 != word);
            (number.expect("its number").0.trim().to_owned(), line.2)
        };
        let (sleep, sleep_at) = row(texts::METER_SLEEPINESS);
        let (stir, stir_at) = row(texts::METER_EXCITEMENT);
        assert_eq!((sleep.as_str(), stir.as_str()), ("31", "72"));
        assert_eq!(sleep_at, top + 11.0);
        assert_eq!(stir_at, sleep_at + METER_HEIGHT + METER_GAP);
    }
}

#[test]
fn the_task_is_silent_until_a_mark_was_touched_and_is_cleared_when_it_is_done() {
    let step = resistance_steps::all()
        .into_iter()
        .find(|step| !step.is_pickup && !step.header.is_empty())
        .expect("a task");
    let number = u32::try_from(step.index).expect("small");
    let task = texts::TASK_LINE.replacen("%s", &step.header.to_lowercase(), 1);
    let mut hud = Hud::new(HudSetup::default());
    let mut run = run_on(9);
    hud.use_the_day(&DaySpec::for_day(9, 210.0), false);
    hud.hear(&Told::ResistanceContactAvailable(number), &run, &|_| None);
    assert!(
        !words(&hud, &run).contains(&task),
        "the first mark is not named"
    );
    run.resistance_mut().complete(1, true);
    assert!(words(&hud, &run).contains(&task));
    hud.hear(&Told::ResistanceStepCompleted(number), &run, &|_| None);
    assert!(!words(&hud, &run).contains(&task));
}

#[test]
fn her_words_and_the_arrows_home_and_to_the_task_are_drawn_with_the_hud() {
    let mut hud = Hud::new(HudSetup::default());
    let run = run_on(2);
    let her = HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0));
    let (baby, ground) = (BabyNow::awake(), GroundRule::shipped());
    let thought = ports::Thought {
        hint: "head_home",
        arrow: base::Cell::new(0, 0),
        about: "",
        thing: None,
        called: "",
    };
    hud.hear(&Told::ThoughtPutUp(thought), &run, &|_| None);
    let shown = |home, task| {
        let now = HudNow {
            home,
            task,
            ..now(&run, &baby, &her, &ground)
        };
        let lines = texts_of(&drawn(|paper, list| hud.draw(&now, FLAT, paper, list)));
        lines.into_iter().map(|line| line.0).collect::<Vec<_>>()
    };
    let there = Some(Vec2::new(100.0, 0.0));
    let bare = shown(None, None);
    assert!(bare.iter().any(|line| line == texts::THOUGHT_HEAD_HOME));
    let arrows = [texts::ARROW_HOME, texts::ARROW_TASK];
    assert!(!bare.iter().any(|line| arrows.contains(&line.as_str())));
    for (home, task, word) in [(there, None, arrows[0]), (None, there, arrows[1])] {
        let said = shown(home, task);
        assert_eq!(said.len(), bare.len() + 1);
        assert!(said.iter().any(|line| line == word), "{word}");
    }
    // On a phone held upright the world is turned with the screen, so an arrow stands where it stood.
    let on = |is_turned| {
        let fit = ScreenFit {
            is_turned,
            has_touch: true,
            ..FLAT
        };
        let now = HudNow {
            home: Some(Vec2::new(9000.0, 0.0)),
            task: there,
            ..now(&run, &baby, &her, &ground)
        };
        drawn(|paper, list| hud.draw(&now, fit, paper, list))
    };
    assert_eq!(on(true), on(false));
}

#[test]
fn a_completed_step_that_is_no_touched_mark_puts_nothing_on_the_screen() {
    let steps = resistance_steps::all();
    let run = run_on(9);
    for step in &steps {
        let mut hud = Hud::new(HudSetup::default());
        let number = u32::try_from(step.index).expect("small");
        hud.hear(&Told::ResistanceStepCompleted(number), &run, &|_| None);
        let is_said = step.is_pickup && !step.brief.is_empty();
        assert_eq!(!hud.lines.is_free(), is_said, "{}", step.index);
    }
}

/// Her, standing where the camera of [`now`] stands.
fn standing() -> HerNow {
    HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0))
}

/// What a picture of the HUD draws with her baby at these meters and these things said.
fn picture(hud: &Hud, run: &RunState, baby: &BabyNow) -> Vec<paint::Drawn> {
    let (her, ground) = (standing(), GroundRule::shipped());
    let now = now(run, baby, &her, &ground);
    drawn(|paper, list| hud.draw(&now, FLAT, paper, list))
}

fn a_thought(hud: &mut Hud, run: &RunState) {
    let thought = ports::Thought {
        hint: "head_home",
        arrow: base::Cell::new(0, 0),
        about: "",
        thing: None,
        called: "",
    };
    hud.hear(&Told::ThoughtPutUp(thought), run, &|_| None);
}

/// The dark edge of a line goes with its letters as the line fades, once and no more.
#[test]
fn a_fading_lines_dark_edge_fades_with_its_letters_and_not_twice() {
    let run = run_on(1);
    let lesson = texts::WALKING_LESSON.replacen("%s", run_phrase(false), 1);
    let first = lesson.split(['.', '{']).next().expect("a sentence");
    for (seconds, share) in [(6.5, 0.5), (6.75, 0.25)] {
        let mut hud = Hud::new(HudSetup::default());
        hud.use_the_day(&DaySpec::for_day(1, 210.0), false);
        stand(&mut hud, &run, 0.0, 0.0, false, seconds);
        let lines = lines_of(&picture(&hud, &run, &BabyNow::awake()));
        let line = lines
            .iter()
            .find(|line| line.words.starts_with(first))
            .expect("the lesson");
        assert_eq!(line.color, CREAM.faded_to(share));
        let (width, solid) = line.edge.expect("an edge");
        assert_eq!(width, 3.0);
        assert!(is_near(solid, 0.9 * share), "{solid}");

        let mut hud = Hud::new(HudSetup::default());
        hud.use_the_day(&DaySpec::for_day(2, 210.0), false);
        a_thought(&mut hud, &run_on(2));
        hud.hear(&Told::ThoughtLeaving { seconds: 1.0 }, &run_on(2), &|_| {
            None
        });
        stand(&mut hud, &run_on(2), 0.0, 0.0, false, 1.0 - share);
        let lines = lines_of(&picture(&hud, &run_on(2), &BabyNow::awake()));
        let line = line_of(&lines, texts::THOUGHT_HEAD_HOME);
        assert_eq!(line.color, CREAM.faded_to(share));
        let (width, solid) = line.edge.expect("an edge");
        assert_eq!(width, 2.0);
        assert!(is_near(solid, 0.9 * share), "{solid}");
    }
}

/// The clock's letters and the developer's lines are thinner than their dark edge, which stays as solid as the
/// old label's.
#[test]
fn the_dark_edge_of_the_clock_and_of_the_small_lines_is_not_thinned_by_their_letters() {
    let run = run_with_a_task();
    let mut hud = Hud::new(HudSetup {
        is_debug: true,
        lessons_learned: true,
        ..HudSetup::default()
    });
    hud.use_the_day(&DaySpec::for_day(9, 210.0), false);
    let lines = lines_of(&picture(&hud, &run, &BabyNow::awake()));
    let small = |line: &&Line| line.size <= 22.0 && line.edge.is_some();
    let edged: Vec<&Line> = lines.iter().filter(small).collect();
    assert_eq!(edged.len(), 4, "header, clock, task and state");
    for line in edged {
        assert!(line.color.a < 1.0, "{}", line.words);
        let (width, solid) = line.edge.expect("an edge");
        assert_eq!(width, 1.25, "{}", line.words);
        assert!(is_near(solid, 0.9), "{}: {solid}", line.words);
    }
}

fn run_with_a_task() -> RunState {
    let mut run = run_on(9);
    run.resistance_mut().complete(1, true);
    run
}

/// The developer's lines stand from the top left down, the small two under the meters.
#[test]
fn the_header_the_clock_and_the_lines_under_the_meters_stand_at_their_places() {
    let run = run_with_a_task();
    let mut hud = Hud::new(HudSetup {
        is_debug: true,
        lessons_learned: true,
        ..HudSetup::default()
    });
    hud.use_the_day(&DaySpec::for_day(9, 210.0), false);
    let lines = lines_of(&picture(&hud, &run, &BabyNow::awake()));
    let header = lines
        .iter()
        .find(|line| line.words.starts_with("day 9"))
        .expect("a header");
    assert_eq!(header.at, Vec2::new(18.0, 14.0 + 14.0));
    assert_eq!(header.color, Color::WHITE.faded_to(0.85));
    let clock = lines
        .iter()
        .find(|line| line.size == 22.0)
        .expect("a clock");
    assert!((crate::text::tests::middle_of(clock) - 640.0).abs() <= 1.0);
    assert_eq!(clock.at.y(), 14.0 + 24.0);
    let resistance = lines
        .iter()
        .find(|line| line.words.starts_with("resistance"));
    let resistance = resistance.expect("the task's line");
    let under = 584.0 + 2.0 * (METER_HEIGHT + METER_GAP);
    assert_eq!(resistance.at, Vec2::new(18.0, under + 13.0));
    let state = line_of(&lines, "awake");
    assert_eq!(state.at, Vec2::new(18.0, under + 17.0 + METER_GAP + 13.0));
}

/// A line too wide for its box wraps between its sentences and grows upward from over her words; a short one keeps
/// its top. Her words stand under it.
#[test]
fn a_long_lesson_grows_upward_and_never_into_the_line_of_her_words() {
    let mut hud = Hud::new(HudSetup::default());
    hud.use_the_day(&DaySpec::for_day(2, 210.0), false);
    hud.say_once(
        "A sentence of some thirty letters. Another sentence of that length. And a third.",
    );
    let lines = lines_of(&picture(&hud, &run_on(2), &BabyNow::awake()));
    let lesson: Vec<&Line> = lines
        .iter()
        .filter(|line| line.size == TEACH_SIZE)
        .collect();
    assert!(lesson.len() > 1, "it wraps");
    let height = crate::text::line_height(TEACH_SIZE);
    for two in lesson.windows(2) {
        assert!(two[0].at.y() < two[1].at.y());
    }
    let ascent = crate::text::ascent(TEACH_SIZE);
    let foot = lesson[lesson.len() - 1].at.y() - ascent + height;
    assert_eq!(foot, 574.0);

    let mut hud = Hud::new(HudSetup::default());
    hud.use_the_day(&DaySpec::for_day(2, 210.0), false);
    let run = run_on(2);
    stand(
        &mut hud,
        &run,
        tuning::IDLE_SPEED_THRESHOLD,
        0.0,
        false,
        1.0,
    );
    stand(&mut hud, &run, 0.0, 0.0, false, 3.0);
    let shown = picture(&hud, &run, &BabyNow::awake());
    let lines = lines_of(&shown);
    let first = lines
        .iter()
        .find(|line| line.words.starts_with("Press"))
        .expect("the lesson");
    assert_eq!(
        first.at.y() - ascent,
        514.0,
        "one line stands where its box does"
    );
    // The button's symbol takes a letter's height of room between the words round it.
    let symbol = shown
        .iter()
        .find_map(|one| match &one.what {
            paint::Shape::Picture { on, .. } => Some(*on),
            _ => None,
        })
        .expect("the pause's symbol");
    let after = lines
        .iter()
        .find(|line| line.words == " to pause")
        .expect("the rest");
    assert_eq!(symbol.size, Vec2::new(TEACH_SIZE, TEACH_SIZE));
    assert_eq!(symbol.position.x(), first.at.x() + 6.0 * TEACH_SIZE / 2.0);
    assert_eq!(after.at.x(), symbol.end().x());

    a_thought(&mut hud, &run);
    let lines = lines_of(&picture(&hud, &run, &BabyNow::awake()));
    let words = line_of(&lines, texts::THOUGHT_HEAD_HOME);
    assert_eq!(words.at.y() - crate::text::ascent(THOUGHT_SIZE), 598.0);
}

/// The bar of sleepiness is blue and grows lighter, the bar of excitement is amber and turns red; the marks are on
/// the excitement's alone, at her two thresholds.
#[test]
fn each_meter_has_its_own_colors_and_the_excitement_alone_has_her_marks() {
    let run = run_on(2);
    let bars = |value: f64| {
        let mut hud = Hud::new(HudSetup::default());
        let mut baby = BabyNow::awake();
        (baby.sleepiness, baby.excitement) = (value, value);
        let (her, ground) = (standing(), GroundRule::shipped());
        hud.step(0.1, &now(&run, &baby, &her, &ground));
        let shown = picture(&hud, &run, &baby);
        let rects: Vec<(Rect, Color)> = shown
            .iter()
            .filter_map(|one| match &one.what {
                paint::Shape::Filled(on) => Some((*on, one.tint)),
                _ => None,
            })
            .collect();
        // Each bar is its ground and then its fill.
        assert_eq!(rects.len(), 4);
        let marks: Vec<(Vec2, Vec2)> = shown
            .iter()
            .filter_map(|one| match &one.what {
                paint::Shape::Line(ends, _) if ends.len() == 2 => Some((ends[0], ends[1])),
                _ => None,
            })
            .collect();
        (rects[1], rects[3], marks)
    };
    let (sleep_low, stir_low, marks) = bars(10.0);
    let (sleep_full, stir_full, _) = bars(100.0);
    for (_, color) in [sleep_low, sleep_full] {
        assert!(color.b > color.r, "sleepiness is blue: {color:?}");
    }
    for (_, color) in [stir_low, stir_full] {
        assert!(color.r > color.b, "excitement is warm: {color:?}");
    }
    assert!(sleep_full.1.g > sleep_low.1.g, "it grows lighter");
    assert!(stir_full.1.g < stir_low.1.g, "it turns red");
    assert!(sleep_low.0.position.y() < stir_low.0.position.y());
    let thresholds = [
        tuning::EXCITEMENT_CALM_THRESHOLD,
        tuning::EXCITEMENT_WAKE_THRESHOLD,
    ];
    assert_eq!(marks.len(), 2);
    for ((top, foot), threshold) in marks.iter().zip(thresholds) {
        let bar = stir_low.0;
        assert!(top.y() < bar.position.y() && foot.y() > bar.end().y());
        let x = bar.position.x() + METER_WIDTH * threshold / tuning::METER_MAX;
        assert!((top.x() - x).abs() < 1e-3, "{top:?} {x}");
    }
}

/// The arrow home is the home's blue and the task's is red, each with its word in its own color.
#[test]
fn each_arrow_has_its_own_color() {
    let run = run_on(2);
    let hud = Hud::new(HudSetup {
        lessons_learned: true,
        ..HudSetup::default()
    });
    let (her, baby, ground) = (standing(), BabyNow::awake(), GroundRule::shipped());
    for (home, task, word, color) in [
        (true, false, texts::ARROW_HOME, palette::HOME_ARROW),
        (false, true, texts::ARROW_TASK, palette::TASK_ARROW),
    ] {
        let at = Vec2::new(100.0, 0.0);
        let now = HudNow {
            home: home.then_some(at),
            task: task.then_some(at),
            ..now(&run, &baby, &her, &ground)
        };
        let shown = drawn(|paper, list| hud.draw(&now, FLAT, paper, list));
        assert_eq!(line_of(&lines_of(&shown), word).color, color);
        let chevron = shown
            .iter()
            .find(|one| matches!(one.what, paint::Shape::Outline(_)));
        assert_eq!(chevron.expect("a chevron").tint, color);
    }
}

/// The developer's lines say what the run and the baby are at.
#[test]
fn the_developers_lines_name_the_nerves_the_babys_state_and_the_errands_done() {
    let run = run_with_a_task();
    let mut hud = Hud::new(HudSetup {
        is_debug: true,
        lessons_learned: true,
        ..HudSetup::default()
    });
    hud.use_the_day(&DaySpec::for_day(9, 210.0), false);
    let said = |baby: &BabyNow| {
        let lines = lines_of(&picture(&hud, &run, baby));
        let words: Vec<String> = lines.into_iter().map(|line| line.words).collect();
        words.join("|")
    };
    let stars = texts::nerve_stars(run.header().nerves());
    assert!(said(&BabyNow::awake()).contains(&format!("nerves {stars}")));
    assert!(said(&BabyNow::awake()).contains("resistance *...."));
    for (state, word) in [
        (BabyState::Awake, "|awake"),
        (BabyState::Asleep, "|asleep - go home"),
        (BabyState::Crying, "|crying - day lost"),
    ] {
        let mut baby = BabyNow::awake();
        baby.state = state;
        assert!(said(&baby).ends_with(word), "{word}");
        baby.stall = "too loud";
        assert!(said(&baby).ends_with("(not settling: too loud)"), "{word}");
    }
}

/// The escape's sections are walked against a clock to the hundredth.
#[test]
fn a_section_of_the_escape_counts_its_clock_in_hundredths() {
    let run = run_on(2);
    let mut hud = Hud::new(HudSetup::default());
    let clock = |hud: &Hud| {
        let lines = said(hud, &run, &BabyNow::awake(), 61.5);
        let line = lines.into_iter().find(|line| line.3 == 22.0);
        line.expect("a clock").0
    };
    hud.use_the_day(&DaySpec::for_day(2, 210.0), false);
    assert_eq!(clock(&hud), RunState::format_clock_seconds(61.5));
    hud.use_the_day(&DaySpec::for_section(1, 90.0, "", "full"), false);
    assert_eq!(clock(&hud), RunState::format_clock_hundredths(61.5));
}
