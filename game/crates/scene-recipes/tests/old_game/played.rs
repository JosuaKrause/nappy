//! Every scene the new game can play, played to its end beside the old game: the verdict and its exit code, each
//! observation on its tick with where she was, and her walk.

use crate::{Checks, answers, file};
use base::{Json, RunTrace, StreetLattice};
use rows::{EventCatalogue, RunConfig};
use scene_recipes::{BuiltWith, Playing, Recipe, ScriptedWalks};
use std::fmt::Write as _;
use std::rc::Rc;
use the_game::{Made, Opens, Plays, RunLog, StandsStill, run_config};

/// The scenes with a task or a bag for her route, and the one of the escape, which wait for their doors in the root.
fn has_a_door(recipe: &Json) -> bool {
    let setup = recipe.get("setup").expect("a setup");
    let is_an_escape = recipe.get("kind").and_then(Json::as_str) == Some("escape");
    setup.get("task").is_none() && setup.get("route_bag").is_none() && !is_an_escape
}

/// A place as its two numbers' bits.
fn place(at: base::Vec2) -> String {
    format!("{:08x} {:08x}", at.x.to_bits(), at.y.to_bits())
}

/// The whole play of the scene `name`, whose file holds `text`, in the lines `played.gd` writes.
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
        let recipe = Json::parse(&text).expect(name);
        if !has_a_door(&recipe) {
            continue;
        }
        let ours = played(name, &text, &made, &config);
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
    let text = file("scene-recipes/power-station-hall.json");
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
