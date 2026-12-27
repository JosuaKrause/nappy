//! The cities the old game makes, made here from the same seeds and beside them: every tile, block, purpose, arc, hole, park
//! and number the same, tries that were given up among them, with the words for why.
//!
//! `game/recordings/city-making/ask.sh` wrote them down. `OLD_GAME_ANSWERS` names the file of the larger set. What only the
//! routes and the regions can answer is given from the recording (`recorded.rs`).

mod recorded;

use crate::{attempt_at, generate, validation_problems};
use base::{Json, Random, RunTrace};
use facts::record::Recorded;
use facts::{CityDraft, CityNow, LessonWalk, RouteTree, TutorialRoute};
use ports::CityChecks;
use recorded::{Try, text};
use std::path::PathBuf;

fn tries() -> Vec<Try> {
    let path = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/answers/small.lines"),
        PathBuf::from,
    );
    let lines =
        std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()));
    lines.lines().map(Try::of).collect()
}

/// Everything the old game wrote of a city, compared by name, so that the first thing that differs is named.
fn assert_the_same(made: &CityDraft, old: &Json, which: &str) {
    // Read as the old one is, so that a number is a number in both.
    let new = made.laid().to_json().write("", false);
    let new = Json::parse(&new).expect("what is written can be read");
    for (name, value) in old.as_record().expect("a city is a record").iter() {
        if name == "tiles" {
            let tiles = made.laid().laid_tiles().iter();
            let digits: String = tiles.map(|tile| format!("{tile:x}")).collect();
            let old = text(value);
            let at = digits.chars().zip(old.chars()).position(|(a, b)| a != b);
            let wide = made.laid().size_in_tiles().x as usize;
            let at = at.map(|index| (index % wide, index / wide));
            assert_eq!(at, None, "{which}: the first tile that differs");
            assert_eq!(digits.len(), old.len(), "{which}: as many tiles");
        } else {
            let written = new.get(name);
            assert_eq!(written, Some(value), "{which}: {name}");
        }
    }
}

#[test]
fn every_try_gives_the_old_games_city_and_its_words() {
    let (mut compared, mut given_up, mut taken_down) = (0, 0, 0);
    for old in tries() {
        let which = format!("seed {} on {}, pins {:?}", old.seed, old.sizes, old.pins);
        let trace = &mut RunTrace::new();
        let (pins, checks) = (old.pins.as_ref(), &old.answers);
        let made = attempt_at(old.seed, &old.lattice, pins, checks, trace);
        assert_the_same(&made, &old.city, &which);
        assert!(checks.were_all_asked(), "{which}: the regions");
        let problems = validation_problems(made.so_far(), checks);
        assert_eq!(problems, old.problems, "{which}");
        compared += 1;
        given_up += usize::from(old.pins.is_none() && !old.problems.is_empty());
        taken_down += checks.stations_taken_down(made.laid().has_power_station());
    }
    println!("{compared} cities, {given_up} given up, {taken_down} stations taken down again");
    assert!(compared > 0 && given_up > 0 && taken_down > 0);
}

/// The answers of every try of one search, each asked by the seed of the city that is being tried.
struct Search(Vec<Try>);

impl Search {
    fn at(&self, seed: i64) -> &dyn CityChecks {
        let found = self.0.iter().find(|old| old.seed == seed);
        &found
            .expect("no seed is tried that the old game did not")
            .answers
    }
}

impl CityChecks for Search {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        self.at(city.map.city_seed()).runs_routes(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        self.at(city.map.city_seed()).lesson_route(city, walk)
    }
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut Random) {
        self.at(city.laid().city_seed()).assign_regions(city, draws);
    }
}

#[test]
fn the_search_ends_at_the_seed_the_old_one_ended_at() {
    let mut longest = 0;
    let mut search = Search(Vec::new());
    for old in tries().into_iter().filter(|old| old.pins.is_none()) {
        let is_the_last = old.problems.is_empty();
        search.0.push(old);
        if is_the_last {
            let (first, last) = (&search.0[0], &search.0[search.0.len() - 1]);
            let mut trace = RunTrace::new();
            let made = generate(first.seed, &first.lattice, &search, &mut trace);
            assert_eq!(made.laid().city_seed(), last.seed);
            assert_eq!(trace.take(), Vec::new());
            longest = longest.max(search.0.len());
            search.0.clear();
        }
    }
    assert!(longest > 1, "some seed was given up for the next");
}
