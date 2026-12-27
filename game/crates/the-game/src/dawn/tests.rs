//! A whole dawn over a city made from its seed: the planners of nine parts meet here for the first time, so this holds
//! their answers to each other to the day the old game planned. What each part answers is its own suite's.
//!
//! The small set is the one `facts` keeps; `DAWN_ANSWERS` names a folder of `game/recordings/dawn/record.sh` for more.

use crate::play::run_of;
use crate::tried::{read, table};
use crate::{City, Day, Made, words};
use base::{Json, RunTrace, Vec2};
use facts::EventPlan;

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

/// The first thing of the day's list that differs, and how many do.
fn differs(seed: i64, (day, words_of): (i64, &str), text: &str) -> Option<String> {
    let made = Made::of(&table()).expect("the table is read");
    let config = words::run_config(&format!("?day={day}{words_of}"));
    let mut trace = RunTrace::new();
    let mut city = City::of_a_seed(seed, &config, &made, &mut trace).expect("a city");
    let mut run = run_of(seed, &config);
    let day = Day::dawn(&mut city, &mut run, &config, &made, None, &mut trace);
    let ours: Vec<String> = day.planned.plan.plans().iter().map(said).collect();
    let file = Json::parse(text).expect("the file is JSON");
    let plans = file.get("value").and_then(|value| value.get("plans"));
    let theirs = plans.and_then(Json::as_list).expect("the day's plans");
    let theirs: Vec<String> = theirs.iter().map(written).collect();
    assert!(theirs.len() > 20, "the old day has something in it");
    let first = (0..ours.len().max(theirs.len())).find(|at| ours.get(*at) != theirs.get(*at))?;
    let missing = theirs.iter().filter(|plan| !ours.contains(plan)).count();
    Some(format!(
        "{seed} day: {} plans for {}, {missing} of the old game's are nowhere; the first that differs is {first}:\n  old {:?}\n  new {:?}",
        ours.len(),
        theirs.len(),
        theirs.get(first),
        ours.get(first)
    ))
}

#[test]
fn the_first_day_is_planned_as_the_old_game_planned_it() {
    let small = "facts/tests/old_game/dawns/day-plan-1000-1.json";
    let mut wrong: Vec<String> = differs(1000, (1, ""), &read(small)).into_iter().collect();
    if let Ok(folder) = std::env::var("DAWN_ANSWERS") {
        // Each city's own sizes stand beside its seed.
        let cities = std::fs::read_to_string(format!("{folder}/cities.list")).expect("its cities");
        for line in cities.lines() {
            let (seed, sizes) = line.split_once(' ').expect("a seed and its sizes");
            let sizes = Json::parse(sizes).expect("the sizes are JSON");
            let words = sizes.as_record().expect("a record").iter();
            let words: String = words
                .map(|(word, size)| format!("&{word}={}", size.as_str().unwrap_or("?")))
                .collect();
            let path = format!("{folder}/day-plan-{seed}-1.json");
            if let Ok(text) = std::fs::read_to_string(path) {
                let seed = seed.parse().expect("a number");
                wrong.extend(differs(seed, (1, &words), &text));
            }
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
