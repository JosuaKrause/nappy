//! The city as the root builds it from its seed, with the real parts: what these hold is the order in which the root asks
//! them, which no part's own suite can see.

use super::*;
use crate::tried::table;
use crate::words::run_config;
use base::floats::clampf;
use base::{Json, Vec2, tuning};
use facts::record::Recorded;
use facts::{DawnWishes, WorldMap};

/// Where the old game's masts stand in the cities of 200 seeds, a city a line: its seed, then each place as the hex of
/// the bits of its two parts. `game/recordings/mast-sites/ask.sh` writes it.
const OLD_GAME: &str = include_str!("tests/mast_sites.txt");

/// Cities whose sixth mast stands in a calm area's hearing where the places are chosen before the calm is known.
const CITIES: [i64; 4] = [90365, 1038389, 1109660, 1299716];

fn city_of(seed: i64, made: &Made) -> City {
    City::of_a_seed(seed, &run_config(""), made, &mut RunTrace::new()).expect("a city")
}

/// The city as the old game writes one of its lines.
fn line_of(seed: i64, city: &City) -> String {
    let hex = |at: Vec2| {
        let bytes = at.x.to_le_bytes().into_iter().chain(at.y.to_le_bytes());
        bytes.map(|byte| format!("{byte:02x}")).collect::<String>()
    };
    let mut line = seed.to_string();
    for (at, site) in city.mast_sites.iter().enumerate() {
        assert_eq!(site.id, format!("mast_{at}"), "city {seed}");
        line = line + " " + &hex(site.foot);
    }
    line
}

#[test]
fn old_game_puts_the_masts_of_200_cities_there() {
    let lines: Vec<&str> = OLD_GAME.lines().collect();
    assert_eq!(lines.len(), 200);
    // What is made once for the page stays on its thread, so each makes its own.
    let differ: Vec<String> = std::thread::scope(|threads| {
        let asked: Vec<_> = lines
            .chunks(50)
            .map(|chunk| {
                threads.spawn(move || {
                    let made = Made::of(&table()).expect("the table is read");
                    let differs = |line: &&str| {
                        let seed = line.split(' ').next().and_then(|word| word.parse().ok());
                        let seed: i64 = seed.expect("a seed");
                        let here = line_of(seed, &city_of(seed, &made));
                        (here != *line).then(|| format!("old {line}\nnew {here}"))
                    };
                    chunk.iter().filter_map(differs).collect::<Vec<_>>()
                })
            })
            .collect();
        let answers = asked
            .into_iter()
            .map(|one| one.join().expect("a city each"));
        answers.flatten().collect()
    });
    assert!(
        differ.is_empty(),
        "{} cities:\n{}",
        differ.len(),
        differ.join("\n")
    );
}

/// The folders of recorded cities: the small set `facts` keeps, and the one `DAWN_ANSWERS` names, where one is named
/// (`game/recordings/dawn/record.sh`; the large set holds 206).
fn recorded() -> Vec<String> {
    let small = "../facts/tests/old_game/dawns".to_owned();
    std::iter::once(small)
        .chain(std::env::var("DAWN_ANSWERS"))
        .collect()
}

/// Of a seed alone, with this game's own routes, regions, trees and lamps: every tile, block and number of the city, and
/// the seed it was made of in the end, where the first one gave no good city.
#[test]
fn old_game_makes_the_same_cities() {
    let made = Made::of(&table()).expect("the table is read");
    let mut compared = 0;
    for folder in recorded() {
        let read = |name: &str| {
            let path = format!("{folder}/{name}");
            std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{path}: {why}"))
        };
        for line in read("cities.list").lines() {
            // Each city's own sizes stand beside its seed.
            let (seed, sizes) = line.split_once(' ').expect("a seed and its sizes");
            let sizes = Json::parse(sizes).expect("the sizes are JSON");
            let words = sizes.as_record().expect("a record").iter();
            let words =
                words.map(|(word, size)| format!("{word}={}", size.as_str().unwrap_or("?")));
            let config = run_config(&words.collect::<Vec<_>>().join("&"));
            let mut trace = RunTrace::new();
            let city = City::laid(seed.parse().expect("a number"), &config, &made, &mut trace);
            // Read as the old one is, so that a number is a number in both.
            let new = Json::parse(&city.laid().to_json().write("", false)).expect("it is JSON");
            let old = Json::parse(&read(&format!("city-{seed}.json"))).expect("it is JSON");
            let old = old.get("value").and_then(Json::as_record);
            for (name, value) in old.expect("a city is a record").iter() {
                assert!(new.get(name) == Some(value), "city {seed}: {name}");
            }
            assert_eq!(trace.take(), Vec::new(), "city {seed}");
            compared += 1;
        }
    }
    assert!(compared >= 2, "{compared}");
}

/// The ground of the run's first day.
fn first_day(city: &City) -> Today {
    let mut today = Today::new(&city.map);
    let wishes = DawnWishes::default();
    today.repaint(&city.map, &CityState::new(), &wishes, &mut RunTrace::new());
    today
}

#[test]
fn a_city_knows_its_calm_areas_before_its_first_day() {
    let made = Made::of(&table()).expect("the table is read");
    let city = city_of(CITIES[0], &made);
    let painted = first_day(&city);
    assert!(!painted.calm_blocks_now().is_empty());
    assert_eq!(
        city.now().today.calm_blocks_now(),
        painted.calm_blocks_now()
    );
}

#[test]
fn no_masts_noise_reaches_into_calm_ground() {
    let made = Made::of(&table()).expect("the table is read");
    for seed in CITIES {
        let city = city_of(seed, &made);
        let painted = first_day(&city);
        assert!(!painted.calm_blocks_now().is_empty(), "city {seed}");
        let reach = city.rows.mast().expect("the masts' row").heard_within();
        assert_eq!(city.mast_sites.len() as i64, tuning::MAST_COUNT);
        for site in &city.mast_sites {
            for &block in painted.calm_blocks_now() {
                // A noise may brush an area's own edge, a tile deep, and no more.
                let lot = city.now().tile_rect_to_world(city.map.lot_rect(block));
                let inside = lot.grow(-(tuning::TILE_SIZE as f64));
                let (low, high) = (inside.position, inside.end());
                let nearest = Vec2::new(
                    clampf(site.foot.x(), low.x(), high.x()),
                    clampf(site.foot.y(), low.y(), high.y()),
                );
                let away = site.foot.distance_to(nearest);
                assert!(
                    away > reach,
                    "city {seed}, {}: {away} px of {block:?}",
                    site.id
                );
            }
        }
    }
}
