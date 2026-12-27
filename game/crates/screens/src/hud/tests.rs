use super::*;
use crate::text::tests::{drawn, texts_of};
use base::{CitySizes, StreetLattice};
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
    stand(&mut hud, &run, 0.0, 0.0, false, 9.0);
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
