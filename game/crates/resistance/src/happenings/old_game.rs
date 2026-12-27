//! The happenings beside the old game's, to the bit: what is sent as a day starts, the same with her street shut beside
//! the door, and, on the raid's and the column's days, what each step of her walk toward the main road brings.
//! `game/recordings/resistance/ask.sh` asks the old game and says how these are held to a larger set, with
//! `cargo test --release -p resistance --lib old_game`.
//!
//! What another part answers is taken from the recording: the room along her street, how far ahead the ground is drawn,
//! which of the raid's places she would see, and her view.

mod ground;

use crate::ResistanceHappenings;
use crate::testing::Stage;
use base::{Json, Rect, ShutLanes, Vec2};
use facts::{BodyOwner, Today};
use ground::{bits, cells, list, place, text, whole};
use ports::{EventWord, SeenGround, Spawn};
use rows::PictureSizes;

fn of<'a>(value: &'a Json, name: &str) -> &'a Json {
    value
        .get(name)
        .unwrap_or_else(|| panic!("no field {name:?}"))
}

/// A place by its bits, as a figure that keeps 32 of them holds it.
fn bits_of(at: Vec2) -> [u64; 2] {
    [at.x().to_bits(), at.y().to_bits()]
}

/// Holds what was spawned to the old game's events, `said` in their order.
fn check_events(spawned: &[Spawn], said: &[Json], label: &str) {
    let names: Vec<&str> = spawned.iter().map(|spawn| spawn.row.id()).collect();
    let old: Vec<&str> = said
        .iter()
        .map(|it| of(it, "row").as_str().expect("a row"))
        .collect();
    assert_eq!(names, old, "{label}: whom");
    for (spawn, old) in spawned.iter().zip(said) {
        assert_eq!(
            bits_of(spawn.at),
            bits_of(place(of(old, "at"))),
            "{label}: where"
        );
        let facing = bits_of(place(of(old, "facing")));
        assert_eq!(bits_of(spawn.facing), facing, "{label}: facing");
        let route: Vec<[u64; 2]> = spawn.route.iter().map(|&at| bits_of(at)).collect();
        let old_route: Vec<[u64; 2]> = list(old, "route")
            .iter()
            .map(|it| bits_of(place(it)))
            .collect();
        assert_eq!(route, old_route, "{label}: by which way");
    }
}

fn spawned_since(stage: &Stage, from: usize) -> Vec<Spawn> {
    let new = stage.events.spawned[from..].iter();
    new.map(|(_, spawn)| spawn.clone()).collect()
}

fn notes(value: &Json) -> Vec<String> {
    let all = value.as_list().expect("lines");
    all.iter()
        .map(|line| line.as_str().expect("a line").to_owned())
        .collect()
}

/// The day's start over again, against what the old game's sent.
fn check_start(
    stage: &mut Stage,
    happenings: &mut ResistanceHappenings,
    day: i64,
    old: &Json,
    label: &str,
) {
    let room = of(old, "room").as_list().expect("two");
    stage.builds.east = whole(&room[0]) as u32;
    stage.builds.west = whole(&room[1]) as u32;
    stage.draw.draw_ahead = bits(of(old, "draw_ahead"));
    let from = stage.events.spawned.len();
    stage.events.told.clear();
    stage.said();
    stage.lend(|around, beside| happenings.begin_day(day, true, around, beside));
    let sent = match of(old, "neighbor") {
        Json::Null => Vec::new(),
        one => vec![one.clone()],
    };
    check_events(&spawned_since(stage, from), &sent, label);
    let goes_in = stage
        .events
        .told
        .iter()
        .filter(|(_, word)| matches!(word, EventWord::GoInAt(_)));
    assert_eq!(goes_in.count(), sent.len(), "{label}: in at the door");
    assert_eq!(stage.said(), notes(of(old, "notes")), "{label}: the log");
    check_draws(happenings, old, "state", label);
    let vans: Vec<[u64; 2]> = happenings.raid.vans.iter().map(|&at| bits_of(at)).collect();
    let old_vans: Vec<[u64; 2]> = list(old, "vans")
        .iter()
        .map(|it| bits_of(place(it)))
        .collect();
    assert_eq!(vans, old_vans, "{label}: the vans");
    let beat: Vec<[u64; 2]> = happenings.raid.beat.iter().map(|&at| bits_of(at)).collect();
    let old_beat: Vec<[u64; 2]> = list(old, "beat")
        .iter()
        .map(|it| bits_of(place(it)))
        .collect();
    assert_eq!(beat, old_beat, "{label}: the beat");
}

fn check_draws(happenings: &ResistanceHappenings, old: &Json, name: &str, label: &str) {
    let state: i64 = of(old, name)
        .as_str()
        .expect("a state")
        .parse()
        .expect("a number");
    let now = happenings.chance.as_ref().expect("a day has begun").state();
    assert_eq!(now, state, "{label}: the draws");
}

/// Her walk, step by step.
fn check_walk(stage: &mut Stage, happenings: &mut ResistanceHappenings, old: &Json, label: &str) {
    let half = place(of(old, "view_half"));
    let steps = list(old, "steps");
    stage.lend(|around, beside| happenings.begin_day(happenings.day, true, around, beside));
    stage.said();
    let start = stage.events.spawned.len();
    let mut brought = 0;
    for (number, step) in steps.iter().enumerate() {
        let label = format!("{label} step {number}");
        stage.her.place = place(of(step, "her"));
        stage.her.velocity = place(of(step, "velocity"));
        stage.view = SeenGround {
            picture: Rect::at(stage.her.place - half, half * 2.0),
            margin: 0.0,
            covered: None,
        };
        stage.ways.refused = list(step, "refused").iter().map(place).collect();
        let from = stage.events.spawned.len();
        let warned = stage.warnings.badges().len();
        stage.lend(|around, beside| happenings.step(0.5, around, beside));
        check_events(&spawned_since(stage, from), list(step, "raid"), &label);
        let up = stage.warnings.badges().len() > warned;
        match of(step, "warning") {
            Json::Null => assert!(!up, "{label}: no warning"),
            at => {
                assert!(up, "{label}: a warning");
                let warning = stage.warnings.get(ports::WarningId(1)).expect("up").clone();
                assert_eq!(
                    bits_of(warning.place),
                    bits_of(place(at)),
                    "{label}: where it is"
                );
                let ports::ComesBy::ItsLane { going, .. } = warning.way else {
                    panic!("{label}: in its lane");
                };
                let from = stage.events.spawned.len();
                stage.lend(|around, _| {
                    ResistanceHappenings::bring_the_column_at(warning.place, going.y(), around)
                });
                check_events(&spawned_since(stage, from), list(old, "trucks"), &label);
            }
        }
        assert_eq!(stage.said(), notes(of(step, "notes")), "{label}: the log");
        brought = stage.events.spawned.len() - start;
    }
    assert!(brought > 0, "{label}: the walk brought something");
    check_draws(happenings, old, "state_after", label);
}

#[test]
fn the_new_game_sends_what_the_old_one_sent() {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let file = std::fs::read_to_string(file).expect("the baked sizes");
    let sizes = Json::parse(&file).expect("JSON");
    let sizes = PictureSizes::read(&sizes).expect("the pictures' sizes");
    let mut compared = 0;
    for line in text("days.list").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let [seed, day, which] = words[..] else {
            panic!("a seed, a day and its sizes: {line:?}");
        };
        let seed: i64 = seed.parse().expect("a seed");
        let day: i64 = day.parse().expect("a day");
        let label = format!("{seed} day {day}");
        let asked = ground::json(&format!("{seed}-{day}-answers.json"));
        let laid = ground::laid(seed, day, which);
        let mut stage = Stage::on(laid.map);
        stage.city.today = laid.today;
        stage.sizes = sizes.clone();
        stage.run.start_run(seed);
        let mut happenings = ResistanceHappenings::new();
        check_start(
            &mut stage,
            &mut happenings,
            day,
            of(&asked, "start"),
            &label,
        );
        if let Some(shut) = asked.get("shut") {
            let open: Today = stage.city.today.clone();
            let tiles = cells(of(&asked, "shut_tiles"));
            let lanes = ShutLanes::new(stage.city.map.lattice());
            stage
                .city
                .today
                .obstruct_body(BodyOwner::Garbage(900_001), &tiles, &lanes);
            check_start(
                &mut stage,
                &mut happenings,
                day,
                shut,
                &format!("{label}, shut"),
            );
            stage.city.today = open;
        }
        if asked.get("steps").is_some() {
            check_walk(&mut stage, &mut happenings, &asked, &label);
        }
        compared += 1;
    }
    println!("{compared} days");
}
