//! The files the old game wrote of its dawns (`game/recordings/dawn/`), read back: every one holds its form's fields, in
//! the form's order and no other, and is written by `base`'s JSON to the letter. Every city is read into a `CityMap` and
//! every run into a `RunState`, which write the same file again; no other result has a reader yet.

use crate::files::{dawn_results, dawn_text};
use base::{CitySizes, Json, OrderedMap, StreetLattice};
use facts::record::{
    CITY_FORM, Dawn, FileHead, Form, RESULTS, RUN_FORM, Reading, Recorded, TODAY_FORM,
    TODAY_MOMENTS, Written, read_file, write_file,
};
use facts::{CityMap, RunState};
use rows::EventCatalogue;
use std::collections::BTreeSet;
use std::rc::Rc;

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

/// Holds the fields of the record `value` to the order `form` names them in, and so on inside them. `read_file` holds
/// which fields there are, not their order, and whoever writes a result has to write them in this one.
fn in_order(value: &Json, form: &Form, at: &str) {
    let found: Vec<&str> = value
        .as_record()
        .unwrap_or_else(|| panic!("{at}: no record"))
        .keys()
        .map(String::as_str)
        .collect();
    let named: Vec<&str> = form.fields.iter().map(|field| field.name).collect();
    assert_eq!(found, named, "{at}");
    for field in form.fields {
        let inner = value.get(field.name).expect("a field just found");
        in_order_inside(inner, field.written, &format!("{at}.{}", field.name));
    }
}

fn in_order_inside(value: &Json, written: Written, at: &str) {
    let entries = || value.as_list().unwrap_or_else(|| panic!("{at}: no list"));
    match written {
        Written::Of(form) => in_order(value, form, at),
        Written::Maybe(one) => {
            if *value != Json::Null {
                in_order_inside(value, *one, at);
            }
        }
        Written::List(one) => entries()
            .iter()
            .for_each(|entry| in_order_inside(entry, *one, at)),
        Written::Pairs(first, second) => {
            for pair in entries() {
                let pair = pair.as_list().unwrap_or_else(|| panic!("{at}: no pair"));
                in_order_inside(&pair[0], *first, at);
                in_order_inside(&pair[1], *second, at);
            }
        }
        Written::YesNo
        | Written::Whole
        | Written::Bits
        | Written::Text
        | Written::Named(_)
        | Written::Place
        | Written::Tile
        | Written::Area
        | Written::Tiles
        | Written::Street
        | Written::Disc
        | Written::Bytes => {}
    }
}

/// The sizes each seed of the set was made on.
fn sizes_of_the_seeds() -> Vec<(i64, CitySizes)> {
    dawn_text("cities.list")
        .lines()
        .map(|line| {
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
            (seed.parse().expect("a seed"), CitySizes::read(&asked))
        })
        .collect()
}

#[test]
fn every_file_holds_its_form_and_is_written_to_the_letter() {
    let mut results = BTreeSet::new();
    for name in dawn_results() {
        let (result, seed, day) = named(&name);
        let text = dawn_text(&name);
        let (head, value) = read_file(&text, &result, form_of(&result))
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
        in_order(&value, form_of(&result), &name);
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
fn every_city_of_a_dawn_is_read_and_written_again_to_the_letter() {
    let mut cities = 0;
    for (seed, sizes) in sizes_of_the_seeds() {
        let lattice = StreetLattice::new(&sizes, None);
        let text = dawn_text(&format!("city-{seed}.json"));
        let (head, value) = read_file(&text, CITY_FORM.name, &CITY_FORM)
            .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
        let map = CityMap::of_a_file(&value, &lattice, &lattice.ground_rule())
            .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
        assert!(write_file(&map, &head) == text, "{seed}");
        cities += 1;
    }
    assert!(cities > 0, "no city to read");
}

#[test]
fn every_run_of_a_dawn_is_read_and_written_again_to_the_letter() {
    let dawn = Dawn::default();
    let sizes = sizes_of_the_seeds();
    let mut runs = 0;
    for name in dawn_results() {
        let (result, seed, day) = named(&name);
        if result != RUN_FORM.name {
            continue;
        }
        let (_, sizes) = sizes
            .iter()
            .find(|(of, _)| *of == seed)
            .expect("the seed is in the list");
        let lattice = Rc::new(StreetLattice::new(sizes, None));
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let over = Reading {
            made: &dawn,
            rows: &rows,
            sizes,
            lattice: &lattice,
            ground_rule: &lattice.ground_rule(),
            seed,
            day,
        };
        let text = dawn_text(&name);
        let (head, value) = read_file(&text, &result, &RUN_FORM)
            .unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why));
        let run = RunState::from_json(&value, &over)
            .unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why));
        assert_eq!(write_file(&run, &head), text, "{name}");
        runs += 1;
    }
    assert!(runs > 0, "no run to read");
}
