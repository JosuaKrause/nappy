//! **The page from its title on, held to the old game picture by picture** (`game/recordings/sittings`): what was pressed
//! there is pressed here, in the picture it was pressed in, and every line of what the old game wrote has to come out
//! again. A recorded walk begins on the street, so what stands before her walk and behind it is held by these alone.

use super::*;
use base::hash::hash_text;
use facts::EventPlan;
use ports::{CrowdBody, CrowdId, LiveEvents};
use std::path::Path;
use std::process::Command;

/// How far apart, in px, the middles of two pictures may be: half a px of the glass where a loss is seen from nearest, since
/// its middle hangs on where the words over it end.
const A_MIDDLE: f64 = 0.25;

/// How far apart where she stands and how she is turned may be: a last digit, since the page turns by its own angles and not
/// by those of the machine the old game ran on.
const A_TURN: f64 = 1e-6;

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

/// A column of the line the table has for a sitting.
fn column(name: &str, column: usize) -> String {
    let table = crate::tried::read("../recordings/sittings/sittings.tsv");
    let line = table
        .lines()
        .find(|line| line.split('\t').next() == Some(name));
    let line = line.expect("the table has it");
    line.split('\t').nth(column).expect("a column").to_owned()
}

fn flags_of(name: &str) -> String {
    let flags = column(name, 2);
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
            "Move" => ScreenInput::Moved(Pointer::Mouse, at),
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
        "R" => Key::Sign('R'),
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

/// **Where the old game's mouse stood while this one waits at the wall its dash begins at**: at the place its plan names,
/// on the line of the dash (tawny-tapir, nobody appears or goes before her eyes). A sitting keeps one number for all events
/// of a picture, so a mouse cannot be left out of it; this place is written for it instead, and every other event is held.
/// `None` for all else, a mouse that waits anywhere but at that wall among it: `an-event` holds where it waits.
fn where_the_old_mouse_stood(
    plans: &[EventPlan],
    row: &str,
    place: Vec2,
    ways: &[Vec2],
) -> Option<Vec2> {
    let [wall, across] = ways else {
        return None;
    };
    if row != "alley_mouse" || place != *wall {
        return None;
    }
    let along = (*across - *wall).normalized();
    let mice = plans.iter().filter(|plan| plan.row().id() == row);
    mice.map(EventPlan::placed_at)
        .filter(|at| (*at - *wall).cross(along).abs() < 1.0)
        .min_by(|one, other| one.distance_to(*wall).total_cmp(&other.distance_to(*wall)))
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
    let plans = play.events().plans().plans();
    let events: Vec<String> = living
        .ids()
        .iter()
        .filter_map(|id| {
            Some((
                LiveEvents::seen(living, *id)?,
                LiveEvents::now(living, *id)?,
            ))
        })
        .map(|(seen, now)| {
            let old = where_the_old_mouse_stood(plans, seen.row.id(), seen.place, &now.ways);
            let at = old.unwrap_or(seen.place);
            hex(seen.row.id().bytes()) + &bits(&[at.x(), at.y(), seen.age])
        })
        .collect();
    // Before the title and a saved run's first screen are left she is in no picture; later she waits behind her door, hidden
    // or out of the picture.
    let pictures = play.pictures();
    let stands_before_the_day = page.front.stands() == Stands::Title
        || page.front.stands() == Stands::Summary && !play.has_been_met();
    let is_she_there = if stands_before_the_day {
        let mut drawn = play.last_drawn().drawn().iter();
        drawn.any(|drawn| match &drawn.what {
            paint::Shape::Picture { picture, .. } => pictures.name(*picture).contains("mother/"),
            _ => false,
        })
    } else {
        !her.hold.is_hidden
    };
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
        u8::from(page.front.shows_the_badges(play)).to_string(),
        play.rims_now().len().to_string(),
        format!("{:.4}", page.arrival.share()),
        match page.controls.now() {
            now if !now.is_a_joystick => "tap",
            now if now.is_left_handed => "left",
            _ => "right",
        }
        .to_owned(),
    ]
}

const COLUMNS: [&str; 17] = [
    "screen", "mode", "day", "nerves", "hard", "her", "is there", "view", "left", "baby",
    "walkers", "cars", "events", "edge", "glowing", "meters", "steers",
];

/// Columns in which one game may be a picture behind the other: the engine draws a camera that leaves her where it stood a
/// picture ago, and the step that hands her over is this game's first of the day, where the old one had one of its own.
const A_PICTURE_APART: [&str; 4] = ["view", "mode", "edge", "meters"];

/// The step she comes to rest in before her door: the old game puts her there and hands her over at the end of a step and this
/// one as the next begins, so that she stands under two px too low in one picture before she turns.
const AT_REST: &str = "her";
/// Behind the evening's screen the people of the day that comes are out already, where nobody sees them.
const OUT_BEHIND_THE_EVENING: [&str; 2] = ["walkers", "cars"];

/// A column that is not the same to the end: the first picture in which it may differ, and in how many it may at most.
/// **A line of `events` lets any fault of any event pass in its pictures**, since all events of a picture are one number.
type Differs = (&'static str, usize, usize);

/// Where the page keeps the run in the browser.
pub(super) const SAVE: &str = "nappy-game/save";
/// How many pictures the two games may be apart in what they keep: the same step stands in the picture before or after it.
const KEPT_APART: usize = 2;

/// Something that outlived a picture: a change of the save, or a name that was counted.
#[derive(Clone, Debug)]
struct KeptThen {
    picture: usize,
    /// `save`, `gone` or `count`.
    what: String,
    text: Option<String>,
}

fn kept_by_the_old(name: &str) -> Vec<KeptThen> {
    let lines = recorded(&format!("{name}.kept"));
    let lines = lines.iter().map(|line| {
        let mut parts = line.splitn(3, '\t');
        let picture = parts.next().and_then(|part| part.parse().ok());
        KeptThen {
            picture: picture.expect("a picture"),
            what: parts.next().expect("what").to_owned(),
            text: parts.next().map(str::to_owned),
        }
    });
    lines.collect()
}

/// A page opened in this browser, up to its first picture that is played. One that `keeps` a save does so and counts as the
/// released page does, whatever flags the day is played with.
fn open(browser: &Browser, query: &str, keeps: bool) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_in(browser.clone(), table(), query, WIDE, false);
    if keeps {
        let config = RunConfig::parse(&[], "", false, false, None, false);
        let build = BuildInfo {
            channel: BuildInfo::RELEASE,
            ..BUILD
        };
        let gate = Gate::of(&config, &build, true);
        // The old game has no other save to look for, so the page under it is one that looks for none.
        page.kept = KeptRun::new(&BUILD, String::new(), &config, gate);
    }
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    (page, desk)
}

impl Desk {
    fn take_what_was_kept(&mut self, picture: usize, kept: &mut Vec<KeptThen>) {
        for (name, text) in self.browser.changes_of_the_save() {
            assert_eq!(name, SAVE);
            let what = if text.is_some() { "save" } else { "gone" };
            kept.push(KeptThen {
                picture,
                what: what.to_owned(),
                text,
            });
        }
        for name in self.page.counts.drain(..) {
            kept.push(KeptThen {
                picture,
                what: "count".to_owned(),
                text: Some(name),
            });
        }
    }
}

/// Every value of a save by the names that lead to it. The old game writes a whole number as a broken one once it was read.
fn values(text: &str) -> BTreeMap<String, String> {
    fn walk(at: String, value: &base::Json, into: &mut BTreeMap<String, String>) {
        if let Some(record) = value.as_record() {
            for (name, value) in record.iter() {
                walk(format!("{at}/{name}"), value, into);
            }
        } else if let Some(list) = value.as_list() {
            for (line, value) in list.iter().enumerate() {
                walk(format!("{at}/{line}"), value, into);
            }
        } else {
            let said = value.as_f64().map(|number| number.to_string());
            into.insert(at, said.unwrap_or_else(|| value.write("", false)));
        }
    }
    let mut into = BTreeMap::new();
    let read = base::Json::parse(text).expect("a save is JSON");
    walk(String::new(), &read, &mut into);
    into
}

/// What the two kept otherwise: the changes of the save one by one with every value in it, and the names counted.
fn kept_otherwise(old: &[KeptThen], new: &[KeptThen]) -> Vec<String> {
    let mut found = Vec::new();
    let old_first = usize::from(
        old.first()
            .is_some_and(|one| one.what == "save" && one.picture == 0),
    );
    for is_count in [false, true] {
        let of = |all: &[KeptThen], from: usize| -> Vec<KeptThen> {
            let all = all.iter().filter(|one| (one.what == "count") == is_count);
            all.skip(from).cloned().collect()
        };
        let (old, new) = (of(old, if is_count { 0 } else { old_first }), of(new, 0));
        if old.len() != new.len() {
            let said = |all: &[KeptThen]| -> Vec<String> {
                let named = |one: &KeptThen| {
                    one.text
                        .as_deref()
                        .map_or("", |text| text.get(..60).unwrap_or(text))
                        .to_owned()
                };
                all.iter()
                    .map(|one| format!("{} {} {}", one.picture, one.what, named(one)))
                    .collect()
            };
            found.push(format!("kept: {:#?} {:#?}", said(&old), said(&new)));
        }
        for (old, new) in old.iter().zip(&new) {
            if old.what != new.what || old.picture.abs_diff(new.picture) > KEPT_APART {
                found.push(format!(
                    "{} {} and {} {}",
                    old.picture, old.what, new.picture, new.what
                ));
            }
            if is_count {
                if old.text != new.text {
                    found.push(format!("{}: {:?} {:?}", old.picture, old.text, new.text));
                }
                continue;
            }
            let (Some(old_text), Some(new_text)) = (&old.text, &new.text) else {
                continue;
            };
            let (old_values, new_values) = (values(old_text), values(new_text));
            let names: BTreeSet<&String> = old_values.keys().chain(new_values.keys()).collect();
            for name in names {
                let (one, other) = (old_values.get(name), new_values.get(name));
                if one != other {
                    found.push(format!("save at {}: {name} {one:?} {other:?}", old.picture));
                }
            }
        }
    }
    found
}

/// The old game's lines beside this game's, from the title on, where they differ.
fn differing(name: &str, but_for: &[Differs]) -> Vec<String> {
    let query = flags_of(name);
    let keeps = column(name, 4) != "-";
    let old_kept = if keeps {
        kept_by_the_old(name)
    } else {
        Vec::new()
    };
    let browser = Browser::default();
    if let [first, ..] = &old_kept[..]
        && column(name, 4) != "none"
    {
        let text = first.text.clone().expect("the save that was there");
        browser.kept.borrow_mut().insert(SAVE.to_owned(), text);
    }
    let (mut page, mut desk) = open(&browser, &query, keeps);
    let mut kept: Vec<KeptThen> = Vec::new();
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
        desk.take_what_was_kept(picture, &mut kept);
        if old[COLUMNS.len()] == "Close" {
            before = None;
            (page, desk) = open(&browser, &query, keeps);
            continue;
        }
        let input: Vec<ScreenInput> = input.map(pressed).collect();
        desk.show_after(&mut page, 1.0 / 30.0, (1, 1.0), &input);
        // The city is made anew for a restart and for a run back at its checkpoint, and nothing is played meanwhile.
        while !matches!(page.stage, Some(Stage::Walked(_))) {
            before = None;
            desk.show(&mut page, 0, 0.0, &[]);
        }
    }
    if keeps {
        found.extend(kept_otherwise(&old_kept, &kept));
    }
    if !found.is_empty() {
        found.push(format!("{counted:?}"));
    }
    found
}

fn is_the_same(column: &str, old: &str, new: &str) -> bool {
    let (numbers, apart): (fn(&str) -> Vec<f64>, f64) = match column {
        "view" => (
            |said| said.split(',').filter_map(|one| one.parse().ok()).collect(),
            A_MIDDLE,
        ),
        "her" => (of_bits, A_TURN),
        _ => return old == new,
    };
    let (old, new) = (numbers(old), numbers(new));
    old.len() == new.len()
        && old.len() >= 3
        && old
            .iter()
            .zip(&new)
            .all(|(old, new)| (old - new).abs() <= apart)
}

/// The numbers whose bits a line has.
fn of_bits(said: &str) -> Vec<f64> {
    let halves = said.as_bytes().chunks(16);
    let number = |half: &[u8]| {
        let half = std::str::from_utf8(half).ok()?;
        let bits = u64::from_str_radix(half, 16).ok()?;
        Some(f64::from_bits(bits.swap_bytes()))
    };
    halves.filter_map(number).collect()
}

/// The stick at the title in hard mode, the view on the park to its end, her door, a pause, dusk, the evening's screen, and
/// the same day from her door.
#[test]
fn a_lost_first_day_is_the_old_games_from_the_title_to_the_same_day_again() {
    let [walkers, cars] = OUT_BEHIND_THE_EVENING;
    // The last car, far off, is parked as she is handed over, which is a picture later here.
    let but_for = [(AT_REST, 537, 1), (walkers, 785, 76), (cars, 541, 1)];
    let found = differing("lost", &but_for);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// A press cuts the view to her door and a second one brings her out, steered by the stick on the right: the knob drawn aside
/// and drawn elsewhere, let go, and the other half's disc while she walks by a key.
#[test]
fn a_walk_by_the_right_stick_is_the_old_games_from_the_title_on() {
    let found = differing("right", &[]);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// The same steered by the tap: a press beside her, a doubled one, one on herself, and the pause by its button.
#[test]
fn a_walk_by_taps_is_the_old_games_from_the_title_on() {
    // She comes by a mouse. The old game's set off in picture 148; this one waits at the wall, 16 px from where that one
    // stood, and sets off in picture 214 (tawny-tapir, nobody appears or goes before her eyes). So until both have run the
    // events are another number, and **any fault of any event passes in those pictures**.
    let sets_off_later = ("events", 148, 73);
    // It is heard from where it now runs, and a walker makes room for it.
    let heard = [("baby", 207, 14), ("glowing", 207, 14), ("walkers", 207, 2)];
    let found = differing("tap", &[&[sets_off_later], &heard[..]].concat());
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// The baby falls asleep on the way, she comes home, and the evening leads to day 2, whose morning she walks into.
#[test]
fn a_won_day_leads_into_the_next_as_the_old_games_does() {
    let [walkers, cars] = OUT_BEHIND_THE_EVENING;
    // The word `meters` in the address is carried out as she sets out here, and was as the city stood.
    let asked_for = ("baby", 0, 61);
    let but_for = [
        asked_for,
        (AT_REST, 347, 1),
        (walkers, 235, 56),
        (cars, 235, 56),
    ];
    let found = differing("won", &but_for);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// A run five days in, with two nerves left, gone on with: its brief, her door, and a walk down her street.
#[test]
fn a_saved_run_goes_on_as_the_old_games_does() {
    let found = differing("continued", &[(AT_REST, 81, 1)]);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// The first day closed while she walks and opened again, twice: a nerve each time and never two, the view on the park behind
/// the brief, the stick the second time and the keys the third, and all of it counted once.
#[test]
fn a_page_closed_in_the_middle_of_a_day_is_opened_again_as_the_old_games_is() {
    let found = differing("closed", &[]);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// The last nerve of a normal run lost at dusk: back to the checkpoint, in a city made anew and out of her door there, and
/// that day closed on its evening's screen and gone on with.
#[test]
fn a_run_back_at_its_checkpoint_goes_on_as_the_old_games_does() {
    let found = differing("last-nerve", &[(AT_REST, 81, 3)]);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// A hard run closed in its fifth day: a nerve for that, the last one for closing it again, and its ending in the place of
/// the day. A new run follows at the title, which may be a hard one, and is closed in turn.
#[test]
fn a_hard_run_closed_twice_ends_as_the_old_games_does() {
    let found = differing("hard", &[(AT_REST, 81, 1)]);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// The first day stopped by the pause and begun again from there: the title, and a new run walked into.
#[test]
fn a_run_begun_again_in_the_pause_is_the_old_games_from_the_title_on() {
    let found = differing("begun-again", &[(AT_REST, 97, 2)]);
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// The last night won with nothing done for the resistance: the ending that is neither good nor bad, and the title after it.
#[test]
fn the_last_night_without_a_task_ends_the_run_as_in_the_old_game() {
    // As in the won first day, the word `meters` is carried out as she sets out.
    let asked_for = ("baby", 0, 155);
    // One mouse in an alley far from her comes as the title goes, and here in the picture after it: it is a step younger
    // until the night is over. So the events are held only before and after that night, and **any fault of any event passes
    // in the pictures of this line**.
    let a_mouse = ("events", 12, 339);
    // Behind the evening's screen the still picture lies half a px beside the old one.
    let half_a_px = ("view", 163, 188);
    // At the title after the run the old game is back at the taps and this one still at the stick, until the answer sets it.
    let not_answered = ("steers", 351, 60);
    let but_for = [
        asked_for,
        a_mouse,
        half_a_px,
        not_answered,
        (AT_REST, 53, 2),
    ];
    let found = differing("the-last-night", &but_for);
    assert!(found.is_empty(), "{}", found.join("\n"));
}
