//! Every scene, played to its end beside the old game: the verdict and its exit code, each
//! observation on its tick with where she was, and her walk.

use crate::{Checks, answers, file};
use base::{RunTrace, StreetLattice};
use ports::{Crowd as _, EventPhase, LiveEvents as _};
use rows::{EventCatalogue, RunConfig};
use scene_recipes::{BuiltWith, Playing, Recipe, ScriptedWalks};
use std::fmt::Write as _;
use std::path::Path;
use std::rc::Rc;
use std::sync::OnceLock;
use the_game::{Made, Opens, Plays, RunLog, StandsStill, run_config};

/// A place as its two numbers' bits.
fn place(at: base::Vec2) -> String {
    format!("{:08x} {:08x}", at.x.to_bits(), at.y.to_bits())
}

/// The scene of a file begun in its city, or why it is refused, handed to `ask`.
fn on_its_city<Answer>(
    name: &str,
    text: &str,
    made: &Rc<Made>,
    config: &RunConfig,
    ask: impl FnOnce(Result<Playing<'_>, Vec<String>>) -> Answer,
) -> Answer {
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
    ask(Playing::begin(
        &recipe,
        &city,
        with,
        config,
        (Rc::clone(made), plays),
    ))
}

/// The whole play of the scene `name`, whose file holds `text`, in the lines `played.gd` writes, and what more there is
/// against it where it came to its end.
fn played(name: &str, text: &str, made: &Rc<Made>, config: &RunConfig) -> String {
    on_its_city(name, text, made, config, |playing| lines_of(name, playing))
}

fn lines_of(name: &str, playing: Result<Playing<'_>, Vec<String>>) -> String {
    let mut lines = format!("== {name}\n");
    let mut playing = match playing {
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

/// Every scene of the repository by its name, played once for all that ask.
fn every_scene() -> &'static [(String, String)] {
    static PLAYED: OnceLock<Vec<(String, String)>> = OnceLock::new();
    PLAYED.get_or_init(|| {
        let table = the_game::table_of_the_checkout();
        let made = Rc::new(Made::of(&table).expect("the table is read"));
        let config = run_config("");
        let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../scene-recipes");
        let files = std::fs::read_dir(folder).expect("the scenes' folder");
        let mut names: Vec<String> = files
            .filter_map(|file| file.ok()?.file_name().into_string().ok())
            .filter_map(|file| Some(file.strip_suffix(".json")?.to_owned()))
            .collect();
        names.sort();
        let scenes = names.into_iter().map(|name| {
            let text = file(&format!("scene-recipes/{name}.json"));
            let ours = played(&name, &text, &made, &config);
            (name, ours)
        });
        scenes.collect()
    })
}

#[test]
fn every_scene_of_the_repository_is_as_its_own_file_asks_for() {
    let scenes = every_scene().iter();
    let ends = scenes.map(|(name, ours)| (name, ours.lines().last().unwrap_or_default()));
    let problems: Vec<_> = ends.filter(|(_, end)| *end != "exit 0").collect();
    assert!(problems.is_empty(), "{problems:#?}");
}

#[test]
fn every_scene_plays_as_the_old_game_plays_it() {
    let theirs = answers("played.lines");
    let mut problems = Vec::new();
    let mut compared = 0;
    for scene in theirs.split("== ").skip(1) {
        let (name, _) = scene.split_once('\n').expect("a scene has lines");
        let ours = every_scene().iter().find(|(one, _)| one == name);
        let (_, ours) = ours.unwrap_or_else(|| panic!("no scene {name}"));
        compared += 1;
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
    assert_eq!(compared, every_scene().len(), "each scene has its record");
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

#[test]
fn how_near_somebody_is_to_her_is_measured_from_where_both_are() {
    let within = |distance: u32| {
        let asked = format!(
            r#"{{"tick": 0, "subject": "dog", "condition": "near_player", "distance": {distance}}}"#
        );
        last(&asked_of("trailer-dog", &asked), 1)[0] == "exit 0"
    };
    // The dog begins 470 px from her.
    assert!(!within(460));
    assert!(within(480));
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

/// The scene `name` with each of `changes` made in its file's text, begun and handed to `ask`.
fn with_changed(name: &str, changes: &[(&str, &str)], ask: impl FnOnce(Playing<'_>)) {
    let mut text = file(&format!("scene-recipes/{name}.json"));
    for (from, to) in changes {
        assert!(text.contains(from), "{name} has {from}");
        text = text.replacen(from, to, 1);
    }
    let table = the_game::table_of_the_checkout();
    let made = Rc::new(Made::of(&table).expect("the table is read"));
    let config = run_config("");
    on_its_city(name, &text, &made, &config, |playing| {
        ask(playing.unwrap_or_else(|why| panic!("{name}: {why:?}")));
    });
}

#[test]
fn a_scene_is_owed_what_its_file_says_and_not_what_its_bag_holds() {
    let bag = |play: &Playing<'_>| play.play().events().owed();
    let own = |playing: Playing<'_>| assert_eq!(bag(&playing), 14);
    with_changed("task-10-neighbor", &[], own);
    let three = [("\"owed\": 14", "\"owed\": 3")];
    with_changed("task-10-neighbor", &three, |playing| {
        assert_eq!(bag(&playing), 3);
    });
}

/// The task is there only once she has read its mark, and that is where a start the day could not draw ends the scene.
#[test]
fn a_scene_whose_task_has_nowhere_to_go_ends_as_she_reads_its_mark() {
    let beside_her_door = [(
        r#""neighbor":{"tile":[74,158]}"#,
        r#""neighbor":{"tile":[86,167]}"#,
    )];
    with_changed("task-10-neighbor", &beside_her_door, |playing| {
        let verdict = playing.to_the_end();
        assert_eq!(verdict.exit_code(), 1);
        let why = verdict.stopped_by.expect("a reason");
        assert!(why.starts_with("setup.task.neighbor "), "{why}");
        assert!(
            why.ends_with("the mark's task has nowhere to go in this scene"),
            "{why}"
        );
    });
}

#[test]
fn a_scene_ends_on_the_tick_its_seconds_come_to_and_fails_where_her_day_ends_first() {
    with_changed("power-station-hall", &[], |playing| {
        let verdict = playing.to_the_end();
        assert_eq!((verdict.tick, verdict.exit_code()), (60, 0));
    });
    // Her own run is over after two seconds, and then she stands still for the guards.
    let caught = [(r#""duration": 1.89"#, r#""duration": 9"#)];
    with_changed("trailer-chase", &caught, |playing| {
        let verdict = playing.to_the_end();
        assert_eq!(verdict.exit_code(), 1);
        assert!(verdict.observed.iter().all(|seen| seen.is_met));
        assert!(verdict.tick < 270);
        assert!(verdict.stopped_by.is_some());
    });
}

/// The scene moves a held dog itself, and as fast as the dog runs.
#[test]
fn a_held_event_is_walked_on_at_its_own_pace() {
    with_changed("trailer-dog", &[], |mut playing| {
        let dog = |playing: &Playing<'_>| {
            let living = playing.play().events().living();
            let mut all = living.ids().iter().filter_map(|id| living.now(*id));
            all.find(|now| now.row.id() == "charging_dog")
                .map(|now| (now.place, now.row.departure_speed(), now.phase))
        };
        let mut led = 0;
        while playing.tick() < 100 {
            let was = dog(&playing);
            assert!(playing.step().is_none());
            let is = dog(&playing);
            let (Some((from, pace, before)), Some((to, _, after))) = (was, is) else {
                continue;
            };
            if before == EventPhase::Leaving && after == EventPhase::Leaving {
                led += 1;
                let went = from.distance_to(to) * 30.0;
                assert!((went - pace).abs() < pace * 0.2, "{went} of {pace}");
            }
        }
        assert!(led > 10, "{led}");
    });
}

#[test]
fn only_somebody_who_hunts_her_and_has_begun_to_pursues_her() {
    let dog = [
        ("dog", "visible", false),
        ("dog", "pursuing", false),
        ("player", "pursuing", false),
        // Its sleep is full in the file, and it begins asleep.
        ("player", "asleep", true),
    ];
    answers_of("trailer-dog", 0, &dog);
    answers_of("trailer-dog", 46, &[("dog", "pursuing", true)]);
    let shouting = [("shouting", "pursuing", false)];
    answers_of("walk-into-people", 60, &shouting);
    answers_of("walk-into-people", 170, &shouting);
}

#[test]
fn an_actor_begins_at_the_pace_its_file_says() {
    with_changed("task-10-neighbor", &[], |playing| {
        let at = base::Vec2::new(2708.0, 5615.17);
        let bodies = playing.play().people().crowd().bodies();
        let one = bodies.iter().find(|body| body.place.distance_to(at) < 1.0);
        let pace = one.expect("the seventh walker").velocity.length();
        assert!((pace - 59.897).abs() < 0.001, "{pace}");
    });
}

#[test]
fn a_stretch_has_no_sheets_but_those_of_its_file() {
    with_changed("task-08-burnt-shell", &[], |playing| {
        let sheets = playing.play().run().posters().cells();
        assert_eq!(sheets.iter().count(), 2);
    });
}

#[test]
fn whoever_was_never_in_the_picture_has_not_appeared() {
    // The picture of this scene is 914 px wide: the fixed camera stands so far to the side of her that she is
    // wholly inside it at one place and wholly beyond its edge at the other.
    let appeared = |beside: i64| {
        let camera = format!(
            r#""camera":{{"zoom":0.7,"fixed":true,"fixed_offset":[{beside},0]}},"observations":[{{"tick":2,"subject":"player","condition":"appeared"}}]"#
        );
        let mut answer = None;
        with_changed(
            "power-station-hall",
            &[(r#""camera":{"zoom":0.7}"#, &camera)],
            |playing| answer = Some(playing.to_the_end().exit_code()),
        );
        answer.expect("it was played")
    };
    assert_eq!(appeared(420), 0);
    assert_eq!(appeared(500), 1);
}

/// The crowd has had no step on tick 0, so every body's velocity is its pace there, whether or not it will move.
#[test]
fn the_crowd_is_watched_from_the_first_tick_it_has_stepped_on() {
    let asked = r#"{"subject":"player","condition":"crowd","walkers":1},
      {"tick":11,"subject":"player","condition":"moving"},"#;
    with_changed(
        "trailer-dog",
        &[(
            r#"{"tick":11,"subject":"player","condition":"moving"},"#,
            asked,
        )],
        |playing| {
            let verdict = playing.to_the_end();
            let mut observed = verdict.observed.iter();
            let crowd = observed.find(|seen| seen.condition == "crowd");
            let said = crowd.and_then(|seen| seen.said.as_deref());
            let said = said.expect("what the watch met");
            // The scene's 3.71 s are 111 ticks, and the one it begins on is not among them.
            assert!(said.starts_with("over 111 ticks, "), "{said}");
        },
    );
}
