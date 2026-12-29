//! A whole dawn over a city made from its seed: the planners of nine parts meet here for the first time, so this holds
//! their answers to each other to the day the old game planned. What each part answers is its own suite's.
//!
//! The small set is the one `facts` keeps; `DAWN_ANSWERS` names a folder of `game/recordings/dawn/record.sh` for more.

use crate::tried::table;
use crate::{City, Day, Made, words};
use base::{Json, Rect, RunTrace, Vec2, tuning};
use facts::{EventPlan, RunState};
use ports::Fronts as _;
use std::path::Path;

/// What stands in the day's list, in words: the row, and the bits of where and how it stands.
fn said(plan: &EventPlan) -> String {
    let place = |at: Vec2| format!("{:016x},{:016x}", at.x().to_bits(), at.y().to_bits());
    let path: Vec<String> = plan.walks().iter().copied().map(place).collect();
    format!(
        "{} at {} body {} facing {} path [{}]",
        plan.row().id(),
        place(plan.placed_at()),
        place(plan.body_at()),
        place(plan.faces()),
        path.join(" ")
    )
}

fn written(plan: &Json) -> String {
    let texts = |list: Option<&Json>| {
        let list = list.and_then(Json::as_list).unwrap_or(&[]);
        let texts: Vec<String> = list
            .iter()
            .map(|part| part.as_str().unwrap_or("?").to_owned())
            .collect();
        texts.join(",")
    };
    let path = plan.get("path").and_then(Json::as_list).unwrap_or(&[]);
    let path: Vec<String> = path.iter().map(|at| texts(Some(at))).collect();
    let row = plan.get("row").and_then(|row| row.get("id"));
    format!(
        "{} at {} body {} facing {} path [{}]",
        row.and_then(Json::as_str).unwrap_or("?"),
        texts(plan.get("position")),
        texts(plan.get("body_at")),
        texts(plan.get("facing")),
        path.join(" ")
    )
}

/// A recorded dawn by its seed and its day, and the folder its files stand in.
struct Recorded {
    folder: String,
    seed: i64,
    day: i64,
    /// The sizes of its city, as words of a page's address.
    sizes: String,
}

impl Recorded {
    fn value(&self, of: &str) -> Json {
        let path = format!("{}/{of}-{}.json", self.folder, self.seed);
        let path = if of == "tags" {
            path
        } else {
            path.replace(".json", &format!("-{}.json", self.day))
        };
        let text = std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{path}: {why}"));
        let file = Json::parse(&text).expect("the file is JSON");
        file.get("value").expect("it holds one").clone()
    }

    /// The run as it was before this dawn.
    fn run(&self) -> RunState {
        let value = self.value("run");
        let data = value.get("data").and_then(Json::as_str).expect("a run");
        let mut run = RunState::new();
        run.restore_run_data(&Json::parse(data).expect("the run is JSON"));
        run
    }
}

/// The city of the days recorded so far, with the last of them in it.
struct Stands {
    city: City,
    seed: i64,
    day: i64,
}

/// What of a morning is another than the old game's: the first plan of the day's list that differs, the ground before the
/// sheets that hang, and the tiles a tag may be sprayed before.
fn differs(recorded: &Recorded, made: &Made, stands: &mut Option<Stands>) -> Vec<String> {
    let Recorded {
        seed, day, sizes, ..
    } = recorded;
    let config = words::run_config(&format!("?{sizes}"));
    let mut trace = RunTrace::new();
    let (mut city, before) = stands
        .take()
        .filter(|stands| stands.seed == *seed && stands.day < *day)
        .map_or_else(
            || {
                let city = City::of_a_seed(*seed, &config, made, &mut trace);
                (city.expect("a city"), 0)
            },
            |stands| (stands.city, stands.day),
        );
    let mut run = recorded.run();
    let begun = Day::dawn(&mut city, &mut run, &config, made, None, &mut trace);
    let ours: Vec<String> = begun.planned.plan.plans().iter().map(said).collect();
    let value = recorded.value("day-plan");
    let theirs = value.get("plans").and_then(Json::as_list);
    let theirs: Vec<String> = theirs.expect("plans").iter().map(written).collect();
    assert!(theirs.len() > 20, "the old day has something in it");
    let mut wrong = Vec::new();
    let first = (0..ours.len().max(theirs.len())).find(|at| ours.get(*at) != theirs.get(*at));
    if let Some(first) = first {
        let missing = theirs.iter().filter(|plan| !ours.contains(plan)).count();
        wrong.push(format!(
            "{seed} day {day}: {} plans for {}, {missing} of the old game's are nowhere; the first that differs is {first}:\n  old {:?}\n  new {:?}",
            ours.len(),
            theirs.len(),
            theirs.get(first),
            ours.get(first)
        ));
    }
    let tags = recorded.value("tags");
    let cells = tags.get("cells").and_then(Json::as_list).expect("cells");
    let cells: Vec<String> = cells.iter().map(tile).collect();
    let ours = city.papered.for_tags().iter();
    let ours: Vec<String> = ours.map(|at| format!("{},{}", at.x, at.y)).collect();
    if cells != ours {
        let (ours, theirs) = (ours.len(), cells.len());
        wrong.push(format!("{seed}: {ours} tiles for tags, not the {theirs}"));
    }
    let bits = |number: f64| format!("{:016x}", number.to_bits());
    let area = |on: &Rect| {
        let (at, size) = (on.position, on.size);
        [at.x(), at.y(), size.x(), size.y()].map(bits).join(",")
    };
    // The old day asks for it only from the day of the large heaps on.
    let value = recorded.value("dressing");
    let standing = value.get("tags_standing").and_then(Json::as_i64);
    if standing != i64::try_from(city.dressing.standing()).ok() {
        wrong.push(format!("{seed} day {day}: {standing:?} tags stand"));
    }
    let kept = value.get("kept_open").and_then(Json::as_list);
    let kept: Vec<String> = kept.expect("areas").iter().map(numbers).collect();
    let hangs: Vec<String> = city
        .houses
        .sheet_ground(run.posters())
        .iter()
        .map(area)
        .collect();
    if !kept.is_empty() && kept != hangs && before + 1 == *day {
        wrong.push(format!(
            "{seed} day {day}: before {} sheets for {}, old {:?}, new {:?}",
            hangs.len(),
            kept.len(),
            kept.iter()
                .filter(|at| !hangs.contains(at))
                .collect::<Vec<_>>(),
            hangs
                .iter()
                .filter(|at| !kept.contains(at))
                .collect::<Vec<_>>()
        ));
    }
    let seed = *seed;
    let day = *day;
    *stands = Some(Stands { city, seed, day });
    wrong
}

/// The parts of a place or an area as they are written.
fn numbers(list: &Json) -> String {
    let list = list.as_list().unwrap_or(&[]).iter();
    let part = |part: &Json| {
        part.as_str()
            .map_or_else(|| part.write("", false), str::to_owned)
    };
    list.map(part).collect::<Vec<_>>().join(",")
}

/// A tile as it is written, its two numbers.
fn tile(list: &Json) -> String {
    let list = list.as_list().unwrap_or(&[]).iter();
    let part = |part: &Json| {
        part.as_i64()
            .map_or("?".to_owned(), |part| part.to_string())
    };
    list.map(part).collect::<Vec<_>>().join(",")
}

/// The days of the small set, and of the folder `DAWN_ANSWERS` names, where one is named, from the second on: **day 1's plans
/// are not the old game's**, since what shuts the ways off its walk is this game's own (inbox #3053 in mossy-elk, #3111 in
/// breezy-llama), and what is drawn after that lands elsewhere. `tests/real_days/where_arrows_point.rs` holds its rules.
fn recorded() -> Vec<Recorded> {
    let crates = Path::new(env!("CARGO_MANIFEST_DIR")).parent();
    let small = crates.expect("a crate stands beside the others");
    let small = small.join("facts/tests/old_game/dawns");
    let mut folders = vec![small.display().to_string()];
    folders.extend(std::env::var("DAWN_ANSWERS"));
    let mut all = Vec::new();
    for folder in folders {
        // Each city's own sizes stand beside its seed.
        let cities = std::fs::read_to_string(format!("{folder}/cities.list")).expect("its cities");
        for line in cities.lines() {
            let (seed, sizes) = line.split_once(' ').expect("a seed and its sizes");
            let sizes = Json::parse(sizes).expect("the sizes are JSON");
            let words = sizes.as_record().expect("a record").iter();
            let sizes: String = words
                .map(|(word, size)| format!("&{word}={}", size.as_str().unwrap_or("?")))
                .collect();
            let days = (2..=tuning::RUN_LENGTH_DAYS)
                .filter(|day| Path::new(&format!("{folder}/day-plan-{seed}-{day}.json")).exists());
            all.extend(days.map(|day| Recorded {
                folder: folder.clone(),
                seed: seed.parse().expect("a number"),
                day,
                sizes: sizes.clone(),
            }));
        }
    }
    all
}

/// On the run as the days before left it: what is spent, the scars, the parks she settled in, the tasks and the sheets.
#[test]
fn a_day_is_planned_as_the_old_game_planned_it() {
    let days = recorded();
    assert!(days.len() >= 5, "{}", days.len());
    let made = Made::of(&table()).expect("the table is read");
    let mut stands = None;
    let wrong = days.iter().flat_map(|day| differs(day, &made, &mut stands));
    let wrong: Vec<String> = wrong.collect();
    assert!(
        wrong.is_empty(),
        "{} days: {}",
        days.len(),
        wrong.join("\n")
    );
}
