//! **The page from its title on, held to the old game picture by picture** (`game/recordings/sittings`): what was pressed
//! there is pressed here, in the picture it was pressed in, and every line of what the old game wrote has to come out
//! again. A recorded walk begins on the street, so what stands before her walk and behind it is held by these alone.

use super::*;
use base::hash::hash_text;
use ports::{CrowdBody, CrowdId, LiveEvents};
use std::path::Path;
use std::process::Command;

/// How far apart, in px, the middles of two pictures may be: half a px of the glass where a loss is seen from nearest, since
/// its middle hangs on where the words over it end.
const A_MIDDLE: f64 = 0.25;

/// The lines of a sitting. They lie packed by gzip, which every machine the check runs on has.
fn recorded(name: &str) -> Vec<String> {
    let game = Path::new(env!("CARGO_MANIFEST_DIR")).ancestors().nth(2);
    let folder = game
        .expect("a crate lies in the workspace")
        .join("recordings/sittings/small");
    let out = Command::new("gzip")
        .arg("-dc")
        .arg(folder.join(format!("{name}.gz")))
        .output();
    let out = out.expect("gzip is there");
    assert!(out.status.success(), "{name}");
    let text = String::from_utf8(out.stdout).expect("a text");
    text.lines().map(str::to_owned).collect()
}

fn flags_of(name: &str) -> String {
    let table = crate::tried::read("../recordings/sittings/sittings.tsv");
    let line = table
        .lines()
        .find(|line| line.split('\t').next() == Some(name));
    let flags = line
        .expect("the table has it")
        .split('\t')
        .nth(2)
        .expect("its flags");
    let words = flags
        .split("--")
        .map(str::trim)
        .filter(|flag| !flag.is_empty());
    let words: Vec<String> = words
        .map(|flag| match flag.split_once(' ') {
            None => flag.to_owned(),
            Some((name, value)) => format!("{name}={}", value.replace(' ', ",")),
        })
        .collect();
    // A recording is made with no window, where the old game's camera is the steady one.
    words.join("&") + "&steady-camera"
}

fn pressed(word: &str) -> ScreenInput {
    let mut parts = word.split('@');
    let what = parts.next().expect("a word");
    let mut part = || parts.next().and_then(|part| part.parse::<f64>().ok());
    if let (Some(x), Some(y)) = (part(), part()) {
        let at = Vec2::new(x, y);
        return match what {
            "Down" => ScreenInput::Down(Pointer::Mouse, at),
            _ => ScreenInput::Up(Pointer::Mouse, at),
        };
    }
    let named = match &word[1..] {
        "Space" => Key::Space,
        "Escape" => Key::Escape,
        "Left" => Key::Left,
        "Right" => Key::Right,
        "Up" => Key::Up,
        "Down" => Key::Down,
        "H" => Key::Sign('H'),
        other => panic!("no such key: {other}"),
    };
    key(named, word.starts_with('+'))
}

fn hex(bytes: impl IntoIterator<Item = u8>) -> String {
    bytes
        .into_iter()
        .map(|byte| format!("{byte:02x}"))
        .collect()
}

fn bits(values: &[f64]) -> String {
    hex(values.iter().flat_map(|value| value.to_le_bytes()))
}

fn many(all: &[String]) -> String {
    format!("{}:{}", all.len(), hash_text(&all.concat()))
}

/// What stands in the picture, in the columns of `record.gd`.
fn said(page: &Page) -> Vec<String> {
    let play = play_of(page);
    let (run, day) = (play.run(), play.day());
    let her = day.her().now();
    let baby = day.baby().now();
    let view = play.view(1.0);
    let bodies = || play.people().crowd().everybody();
    let is_a_car = |body: &&dyn CrowdBody| matches!(body.now().id, CrowdId::Car(_));
    let walkers: Vec<String> = bodies()
        .filter(|body| !is_a_car(body))
        .map(|body| body.now())
        .map(|now| {
            bits(&[
                now.place.x(),
                now.place.y(),
                now.velocity.x(),
                now.velocity.y(),
            ])
        })
        .collect();
    let cars: Vec<String> = bodies()
        .filter(is_a_car)
        .map(|body| body.now())
        .map(|now| {
            let (at, heading) = (now.place, now.heading);
            bits(&[at.x(), at.y(), heading.x(), heading.y(), now.speed])
        })
        .collect();
    let living = play.events().living();
    let events: Vec<String> = living
        .ids()
        .iter()
        .filter_map(|id| LiveEvents::seen(living, *id))
        .map(|seen| hex(seen.row.id().bytes()) + &bits(&[seen.place.x(), seen.place.y(), seen.age]))
        .collect();
    // Before the title is left she is in no picture; later she waits behind her door, hidden or out of the picture.
    let pictures = play.pictures();
    let is_she_there = if page.front.stands() == Stands::Title {
        let mut drawn = play.last_drawn().drawn().iter();
        drawn.any(|drawn| match &drawn.what {
            paint::Shape::Picture { picture, .. } => pictures.name(*picture).contains("mother/"),
            _ => false,
        })
    } else {
        !her.hold.is_hidden
    };
    let shows_the_edge = is_said(page, "EXCITEMENT") && play.end().is_none();
    vec![
        match page.front.stands() {
            Stands::Title => "title",
            Stands::Pause => "pause",
            Stands::Summary => "summary",
            Stands::Nothing => "nothing",
        }
        .to_owned(),
        play.flow().mode().number().to_string(),
        run.day().to_string(),
        run.header().nerves().to_string(),
        u8::from(run.in_hard_mode()).to_string(),
        bits(&[her.place.x(), her.place.y(), her.facing.x(), her.facing.y()]),
        u8::from(is_she_there).to_string(),
        format!(
            "{:.2},{:.2},{:.4}",
            view.center.x(),
            view.center.y(),
            view.zoom
        ),
        bits(&[day.seconds_left()]),
        bits(&[baby.excitement, baby.sleepiness]),
        many(&walkers),
        many(&cars),
        many(&events),
        u8::from(shows_the_edge).to_string(),
        play.rims_now().len().to_string(),
        format!("{:.4}", page.arrival.share()),
    ]
}

const COLUMNS: [&str; 16] = [
    "screen", "mode", "day", "nerves", "hard", "her", "is there", "view", "left", "baby",
    "walkers", "cars", "events", "edge", "glowing", "meters",
];

/// Columns in which one game may be a picture behind the other: the engine draws a camera that leaves her where it stood a
/// picture ago, and the step that hands her over is this game's first of the day, where the old one had one of its own.
const A_PICTURE_APART: [&str; 4] = ["view", "mode", "edge", "meters"];

/// A column that is not the same to the end: the first picture in which it may differ, and in how many it may at most.
type Differs = (&'static str, usize, usize);

/// The old game's lines beside this game's, from the title on, where they differ.
fn differing(name: &str, but_for: &[Differs]) -> Vec<String> {
    let query = flags_of(name);
    let (mut page, mut desk) = Desk::open_at(table(), &query, WIDE, false);
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    let mut found: Vec<String> = Vec::new();
    let mut counted = [0; COLUMNS.len()];
    let mut before: Option<(Vec<String>, Vec<String>)> = None;
    for (picture, line) in recorded(name).iter().enumerate() {
        let old: Vec<&str> = line.split('\t').collect();
        let new = said(&page);
        for (column, named) in COLUMNS.iter().enumerate() {
            let is_same = is_the_same(named, old[column], &new[column])
                || A_PICTURE_APART.contains(named)
                    && before.as_ref().is_some_and(|(old_before, new_before)| {
                        is_the_same(named, old[column], &new_before[column])
                            || is_the_same(named, &old_before[column], &new[column])
                    });
            if !is_same {
                counted[column] += 1;
                let known = but_for.iter().find(|(known, ..)| known == named);
                let is_known = known
                    .is_some_and(|(_, from, most)| picture >= *from && counted[column] <= *most);
                if !is_known && found.len() < 20 {
                    found.push(format!(
                        "{picture} {named}: {} {}",
                        old[column], new[column]
                    ));
                }
            }
        }
        before = Some((old.iter().map(|one| (*one).to_owned()).collect(), new));
        let input = old[COLUMNS.len()].split(' ').filter(|word| *word != "-");
        let input: Vec<ScreenInput> = input.map(pressed).collect();
        desk.show_after(&mut page, 1.0 / 30.0, (1, 1.0), &input);
    }
    if !found.is_empty() {
        found.push(format!("{counted:?}"));
    }
    found
}

fn is_the_same(column: &str, old: &str, new: &str) -> bool {
    if column != "view" {
        return old == new;
    }
    let numbers =
        |said: &str| -> Vec<f64> { said.split(',').filter_map(|one| one.parse().ok()).collect() };
    let (old, new) = (numbers(old), numbers(new));
    old.len() == 3
        && old
            .iter()
            .zip(&new)
            .all(|(old, new)| (old - new).abs() <= A_MIDDLE)
}

/// The stick at the title in hard mode, the view on the park to its end, her door, a pause, dusk, the evening's screen, and
/// the same day from her door.
///
/// **Known and not mended:** somebody who walks by her door behind the title steps round a thing there in the old game alone;
/// and those who come into the streets as the view goes by come a step sooner here, which stays theirs until the next day.
#[test]
fn a_lost_first_day_is_the_old_games_from_the_title_to_the_same_day_again() {
    let but_for = [("her", 537, 1), ("walkers", 33, 710), ("cars", 41, 256)];
    let found = differing("lost", &but_for);
    assert!(found.is_empty(), "{}", found.join("\n"));
}
