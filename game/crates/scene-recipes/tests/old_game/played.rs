//! Every scene, played to its end beside the old game: the verdict and its exit code, each
//! observation on its tick with where she was, and her walk.

use crate::{Checks, answers, file};
use base::{RunTrace, StreetLattice};
use rows::{EventCatalogue, RunConfig};
use scene_recipes::{BuiltWith, Playing, Recipe, ScriptedWalks};
use std::fmt::Write as _;
use std::rc::Rc;
use the_game::{Made, Opens, Plays, RunLog, StandsStill, run_config};

/// A place as its two numbers' bits.
fn place(at: base::Vec2) -> String {
    format!("{:08x} {:08x}", at.x.to_bits(), at.y.to_bits())
}

/// The whole play of the scene `name`, whose file holds `text`, in the lines `played.gd` writes, and what more there is
/// against it where it came to its end.
fn played(name: &str, text: &str, made: &Rc<Made>, config: &RunConfig) -> String {
    let lattice = Rc::new(StreetLattice::new(
        config.city_sizes(),
        Some(config.ground_rule()),
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let args = ["--recipe-mode".to_owned(), "scripted".to_owned()];
    let recipe = Recipe::read(&rows, &ScriptedWalks, name, Some(text), &args).expect(name);
    let with = BuiltWith {
        rows: &rows,
        sizes: made.sizes(),
        checks: &Checks,
    };
    let city = recipe.build(with, &mut RunTrace::new()).expect(name);
    let plays = Plays {
        opens: Opens::OnHerWalk,
        clock: Rc::new(StandsStill),
        steps_before: 0,
        log: RunLog::default(),
    };
    let mut lines = format!("== {name}\n");
    let mut playing = match Playing::begin(&recipe, &city, with, config, (Rc::clone(made), plays)) {
        Ok(playing) => playing,
        Err(why) => return format!("{lines}refused {}\n", why.join("; ")),
    };
    let mut told = 0;
    let verdict = loop {
        let her = playing.play().day().her().now().place;
        writeln!(lines, "{} {}", playing.tick(), place(her)).expect("a text takes a line");
        told += 1;
        assert!(told < 10_000, "{name} does not end");
        if let Some(verdict) = playing.step() {
            break verdict.clone();
        }
    };
    let her = playing.play().day().her().now().place;
    writeln!(lines, "{} {}", verdict.tick, place(her)).expect("a text takes a line");
    for seen in &verdict.observed {
        let met = if seen.is_met { "met" } else { "missed" };
        writeln!(
            lines,
            "{met} {} {} {}",
            seen.tick, seen.subject, seen.condition
        )
        .expect("a text takes a line");
    }
    writeln!(lines, "exit {}", verdict.exit_code()).expect("a text takes a line");
    if verdict.is_whole && !verdict.passes() {
        let (waits, jumps) = (&verdict.in_the_void, &verdict.seen_to_jump);
        writeln!(lines, "gives itself away {waits:?} {jumps:?}").expect("a text takes a line");
    }
    lines
}

#[test]
fn every_scene_plays_as_the_old_game_plays_it() {
    let made = Rc::new(Made::of(&the_game::table_of_the_checkout()).expect("the table is read"));
    let config = run_config("");
    let theirs = answers("played.lines");
    let mut problems = Vec::new();
    for scene in theirs.split("== ").skip(1) {
        let (name, _) = scene.split_once('\n').expect("a scene has lines");
        let text = file(&format!("scene-recipes/{name}.json"));
        let ours = played(name, &text, &made, &config);
        // Whatever the old game did: a scene of the repository is as its own file asks for.
        if !ours.ends_with("exit 0\n") {
            let end = ours.lines().last().unwrap_or_default();
            problems.push(format!("{name} does not pass: {end}"));
        }
        // The small set holds every so many ticks of her walk, so what it lacks is passed over.
        let mut lines = ours.lines();
        let differs = format!("== {scene}");
        let differs = differs.lines().find(|line| !lines.any(|one| one == *line));
        if let Some(line) = differs {
            let tick = line.split(' ').next().unwrap_or_default();
            let there = ours.lines().find(|one| one.split(' ').next() == Some(tick));
            let end = ours.lines().last().unwrap_or_default();
            problems.push(format!(
                "{name}: the old game has {line:?}, here {there:?}, {end}"
            ));
        }
    }
    assert!(problems.is_empty(), "{}", problems.join("\n"));
}

/// What comes of the scene `power-station-hall` with `observations` in its file: she stands there for two seconds.
fn asked_for(observations: &str) -> String {
    asked_of("power-station-hall", observations)
}

/// What comes of the scene `name` with `observations` in place of its own.
fn asked_of(name: &str, observations: &str) -> String {
    let text = file(&format!("scene-recipes/{name}.json"));
    let from = text.find("\"observations\":");
    let text = match from {
        Some(from) => {
            let end = from + text[from..].find(']').expect("a list ends") + 1;
            let end = end + usize::from(text[end..].starts_with(','));
            format!("{}{}", &text[..from], &text[end..])
        }
        None => text,
    };
    let changed = text.replacen(
        "\"playback\": {",
        &format!("\"playback\": {{\"observations\": [{observations}],"),
        1,
    );
    assert_ne!(text, changed, "the file has a playback");
    let made = Rc::new(Made::of(&the_game::table_of_the_checkout()).expect("the table is read"));
    played("a changed scene", &changed, &made, &run_config(""))
}

fn last(lines: &str, count: usize) -> Vec<&str> {
    let all: Vec<&str> = lines.lines().collect();
    all[all.len() - count..].to_vec()
}

#[test]
fn the_first_thing_that_is_not_seen_ends_the_play_with_1() {
    let ours = asked_for(
        r#"{"tick": 2, "subject": "player", "condition": "visible"},
           {"tick": 5, "subject": "player", "condition": "running"},
           {"tick": 9, "subject": "player", "condition": "visible"}"#,
    );
    let end = ["met 2 player visible", "missed 5 player running", "exit 1"];
    assert_eq!(last(&ours, 3), end);
}

#[test]
fn what_is_asked_of_her_is_answered_by_what_she_does() {
    // Every observation of a tick is answered, also behind one that is not met. No key is held, and
    // she still comes a little way off the place she was put down at.
    let asked = [
        ("moving", "", true),
        ("awake", "", true),
        ("near", r#", "at": [0, 0], "distance": 10000"#, true),
        ("beyond", r#", "at": [0, 0], "distance": 10"#, true),
        ("near_player", r#", "distance": 0"#, true),
        ("visible", "", true),
        ("near", r#", "at": [0, 0], "distance": 10"#, false),
        ("beyond", r#", "at": [0, 0], "distance": 10000"#, false),
        ("running", "", false),
        ("carrying", "", false),
        ("asleep", "", false),
        ("pursuing", "", false),
        ("off_screen", "", false),
        ("clear_of_both_views", r#", "half": [10, 10]"#, false),
    ];
    let checks = asked.map(|(word, more, _)| {
        format!(r#"{{"tick": 3, "subject": "player", "condition": "{word}"{more}}}"#)
    });
    let answers = asked.map(|(word, _, is_met)| {
        let met = if is_met { "met" } else { "missed" };
        format!("{met} 3 player {word}")
    });
    let ours = asked_for(&checks.join(","));
    assert_eq!(last(&ours, answers.len() + 1)[..answers.len()], answers);
    assert!(ours.ends_with("exit 1\n"));
}

/// The answers to `asked` (a subject, a condition and whether it is met), all on tick `tick` of the scene `name`.
fn answers_of(name: &str, tick: i64, asked: &[(&str, &str, bool)]) {
    let checks: Vec<String> = asked
        .iter()
        .map(|(whom, word, _)| {
            format!(r#"{{"tick": {tick}, "subject": "{whom}", "condition": "{word}"}}"#)
        })
        .collect();
    let expected: Vec<String> = asked
        .iter()
        .map(|(whom, word, is_met)| {
            let met = if *is_met { "met" } else { "missed" };
            format!("{met} {tick} {whom} {word}")
        })
        .collect();
    let ours = asked_of(name, &checks.join(","));
    assert_eq!(last(&ours, expected.len() + 1)[..expected.len()], expected);
}

#[test]
fn a_mark_is_on_offer_with_no_arrow_until_she_reads_it_and_its_task_is_from_then_on() {
    let before = [
        ("mark", "offered", true),
        ("mark", "unarrowed", true),
        ("mark", "done", false),
        ("mark", "arrowed", false),
        ("task", "offered", false),
        ("task", "unarrowed", false),
    ];
    answers_of("task-08-burnt-shell", 1, &before);
    let after = [
        ("mark", "done", true),
        ("mark", "offered", false),
        ("task", "offered", true),
        ("task", "arrowed", true),
        ("task", "unarrowed", false),
        ("task", "done", false),
        ("mark", "arrowed", false),
        ("rider", "visible", false),
    ];
    answers_of("task-08-burnt-shell", 69, &after);
}

#[test]
fn the_last_nights_task_is_there_from_the_start_for_who_has_met_the_goal() {
    let asked = [
        ("task", "offered", true),
        ("task", "arrowed", true),
        ("task", "done", false),
    ];
    answers_of("task-14-last-night", 0, &asked);
}

#[test]
fn a_mark_that_may_not_stand_where_it_is_pinned_refuses_the_scene() {
    let text = file("scene-recipes/task-06-note.json");
    let mark = "[4000, 3072]";
    let changed = {
        let at = text.find("\"task\": {").expect("a task");
        let end = at + text[at..].find('}').expect("its end");
        format!(
            "{}\"task\": {{\"mark\": {mark}{}",
            &text[..at],
            &text[end..]
        )
    };
    let made = Rc::new(Made::of(&the_game::table_of_the_checkout()).expect("the table is read"));
    let ours = played("a changed scene", &changed, &made, &run_config(""));
    assert!(
        ours.contains("refused setup.task.mark (4000.0, 3072.0) is not "),
        "{ours}"
    );
}
