//! The files the old game wrote of its dawns (`game/recordings/dawn/`), read back: every one holds its form's fields and
//! no other and is written by `base`'s JSON to the letter, and every city is read into a `CityMap` that writes the same
//! file again.

use base::{CitySizes, Json, OrderedMap, StreetLattice};
use facts::CityMap;
use facts::record::{
    CITY_FORM, FileHead, Form, RESULTS, TODAY_FORM, TODAY_MOMENTS, read_file, write_file,
};
use std::collections::BTreeSet;
use std::path::PathBuf;

/// The folder of the small set, or another's with `DAWN_ANSWERS`.
fn folder() -> PathBuf {
    std::env::var_os("DAWN_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game_dawn/answers"),
        PathBuf::from,
    )
}

fn read(name: &str) -> String {
    let path = folder().join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

/// The form of the result `result`, which the ground's moments share.
fn form_of(result: &str) -> &'static Form {
    if TODAY_MOMENTS.contains(&result) {
        return &TODAY_FORM;
    }
    RESULTS
        .iter()
        .find(|form| form.name == result)
        .unwrap_or_else(|| panic!("no result is called {result}"))
}

/// The result, the seed and the day a file's name says: `<result>-<seed>.json` or `<result>-<seed>-<day>.json`.
fn named(file_name: &str) -> (String, i64, i64) {
    let stem = file_name.strip_suffix(".json").expect("a file of the set");
    let mut parts: Vec<&str> = stem.split('-').collect();
    let mut numbers = Vec::new();
    while let Some(number) = parts.last().and_then(|part| part.parse::<i64>().ok()) {
        numbers.insert(0, number);
        parts.pop();
    }
    let result = parts.join("-");
    match numbers[..] {
        [seed] => (result, seed, 0),
        [seed, day] => (result, seed, day),
        _ => panic!("{file_name}: a seed, or a seed and a day"),
    }
}

/// The names of the set's files.
fn files() -> Vec<String> {
    let mut names: Vec<String> = std::fs::read_dir(folder())
        .expect("the folder of the set")
        .map(|entry| entry.expect("an entry of the folder").file_name())
        .map(|name| name.into_string().expect("a name in letters"))
        .filter(|name| name.ends_with(".json"))
        .collect();
    names.sort();
    names
}

/// `value` with every number whole, as every number in these files is: a number with a point is written by its bits.
fn whole_again(value: &Json) -> Json {
    match value {
        Json::Number(number) => {
            assert_eq!(*number, (*number as i64) as f64, "a number with a point");
            Json::Whole(*number as i64)
        }
        Json::List(entries) => Json::List(entries.iter().map(whole_again).collect()),
        Json::Record(entries) => Json::Record(
            entries
                .iter()
                .map(|(key, value)| (key.clone(), whole_again(value)))
                .collect(),
        ),
        other => other.clone(),
    }
}

#[test]
fn every_file_holds_its_form_and_is_written_to_the_letter() {
    let mut results = BTreeSet::new();
    for name in files() {
        let (result, seed, day) = named(&name);
        let text = read(&name);
        let (head, _) = read_file(&text, &result, form_of(&result))
            .unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why));
        assert_eq!(
            head,
            FileHead {
                result: result.clone(),
                seed,
                day,
            },
            "{name}"
        );
        let parsed = Json::parse(&text).unwrap_or_else(|why| panic!("{name}: {why:?}"));
        assert!(whole_again(&parsed).write("", false) == text, "{name}");
        results.insert(result);
    }
    let all: BTreeSet<String> = RESULTS
        .iter()
        .map(|form| form.name)
        .filter(|name| *name != TODAY_FORM.name)
        .chain(TODAY_MOMENTS)
        .map(str::to_owned)
        .collect();
    assert_eq!(results, all, "a result the set does not have");
}

#[test]
fn every_city_is_read_and_written_again_to_the_letter() {
    let mut cities = 0;
    for line in read("cities.list").lines() {
        let (seed, asked) = line.split_once(' ').expect("a seed and its sizes");
        let asked: OrderedMap<String, String> = Json::parse(asked)
            .expect("the sizes are a record")
            .as_record()
            .expect("the sizes are a record")
            .iter()
            .map(|(name, said)| {
                let said = said.as_str().expect("a size is said in words");
                (name.clone(), said.to_owned())
            })
            .collect();
        let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
        let text = read(&format!("city-{seed}.json"));
        let (head, value) = read_file(&text, CITY_FORM.name, &CITY_FORM)
            .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
        let map = CityMap::of_a_file(&value, &lattice, &lattice.ground_rule())
            .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
        assert!(write_file(&map, &head) == text, "{seed}");
        cities += 1;
    }
    assert!(cities > 0, "no city to read");
}
