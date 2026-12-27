//! The crowd beside the old game's own answers, to the bit: a day's crowd as it is made and ninety steps of it, while
//! the place its field lies round jumps. What asked the old game is `game/recordings/crowd/`.
//!
//! The answers hold every body of a few snapshots and a checksum of the others. `OLD_GAME_DAYS` names a folder with
//! every body of every snapshot, which `day.sh` writes there.

mod her;

use base::{Cell, CitySizes, Json, OrderedMap, Random, StreetId, StreetLattice, Vec2};
use crowd::{Arcs, Curbs, DayOfTheCrowd, Huts, Keeper, Kit};
use facts::{CityMap, CityNow, Gates, HeldFor, Moves, Today, TrafficSignals};
use ports::{AroundTheCrowd, Crowd, CrowdId, CrowdView, FakePastHer, FakeWays};
use rows::{EventCatalogue, PictureSizes};
use std::path::PathBuf;
use std::rc::Rc;

const SMALL: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/tests/old_game/answers");
const FACTS: &str = concat!(
    env!("CARGO_MANIFEST_DIR"),
    "/../facts/tests/old_game/answers"
);

const PICTURES: &str = concat!(
    env!("CARGO_MANIFEST_DIR"),
    "/../rows/data/picture_sizes.json"
);

/// Before these steps the field jumps to where it first lay and so much besides.
const JUMPS: [(i64, (f64, f64)); 3] = [
    (10, (900.0, 0.0)),
    (40, (0.0, 1100.0)),
    (70, (-700.0, -700.0)),
];

/// One case of the file: a city, a day, where the field lies first, the streets held, and the snapshots.
struct Case {
    seed: i64,
    day: i64,
    from: i64,
    draws_from: i64,
    first: Vec2,
    held: Vec<StreetId>,
    next: i64,
    snapshots: Vec<Snapshot>,
}

struct Snapshot {
    step: i64,
    count: usize,
    sum: i64,
    lines: Vec<String>,
}

fn number<T: std::str::FromStr>(word: &str) -> T
where
    T::Err: std::fmt::Debug,
{
    word.parse().expect("a number")
}

fn from_bits(word: &str) -> f64 {
    let bits = u32::from_str_radix(word, 16).expect("four bytes in hex");
    f64::from(f32::from_bits(bits.swap_bytes()))
}

fn cases(text: &str) -> Vec<Case> {
    let mut found: Vec<Case> = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "case" => found.push(Case {
                seed: number(words[1]),
                day: number(words[2]),
                from: number(words[3]),
                draws_from: number(words[4]),
                first: Vec2::new(from_bits(words[5]), from_bits(words[6])),
                held: Vec::new(),
                next: 0,
                snapshots: Vec::new(),
            }),
            "held" => {
                let junction = Cell::new(number(words[1]), number(words[2]));
                let case = found.last_mut().expect("a case before its streets");
                case.held.push(StreetId {
                    junction,
                    runs_up: words[3] == "1",
                });
            }
            "pockets" => {}
            "next" => found.last_mut().expect("a case").next = number(words[1]),
            "snap" => found.last_mut().expect("a case").snapshots.push(Snapshot {
                step: number(words[1]),
                count: number(words[2]),
                sum: number(words[3]),
                lines: Vec::new(),
            }),
            _ => {
                let case = found.last_mut().expect("a case");
                let snapshot = case
                    .snapshots
                    .last_mut()
                    .expect("a snapshot before its bodies");
                snapshot.lines.push(line.to_owned());
            }
        }
    }
    found
}

fn bits(value: f64) -> String {
    format!("{:08x}", (value as f32).to_bits().swap_bytes())
}

fn all_bits(value: f64) -> String {
    format!("{:016x}", value.to_bits().swap_bytes())
}

/// Every body as `day.gd`'s `_body()` writes it.
fn written(keeper: &Keeper) -> Vec<String> {
    let seen = keeper.seen();
    let bodies = keeper.bodies();
    bodies
        .iter()
        .zip(seen)
        .map(|(body, seen)| {
            let is_a_car = matches!(body.id, CrowdId::Car(_));
            let mut parts = vec![
                if is_a_car { "C" } else { "W" }.to_owned(),
                bits(body.place.x()),
                bits(body.place.y()),
                bits(body.heading.x()),
                bits(body.heading.y()),
                bits(body.velocity.x()),
                bits(body.velocity.y()),
                all_bits(body.speed),
                u8::from(body.runs_up).to_string(),
                all_bits(body.along),
            ];
            if is_a_car {
                parts.push(all_bits(body.nose));
                parts.push(body.junction_ahead.map_or("-".to_owned(), |(at, far)| {
                    format!("{},{},{}", at.x, at.y, all_bits(far))
                }));
                parts.push(body.box_held.map_or("-".to_owned(), |(at, arms)| {
                    format!("{},{},{arms}", at.x, at.y)
                }));
            } else {
                let coat = seen.coat;
                let parts_of_it = [coat.r, coat.g, coat.b, coat.a];
                parts.push(parts_of_it.map(|part| bits(f64::from(part))).concat());
            }
            parts.join(" ")
        })
        .collect()
}

fn sum_of(lines: &[String]) -> i64 {
    let text = lines.iter().flat_map(|line| line.bytes().chain(*b"\n"));
    text.fold(-3_750_763_034_362_895_579, |sum: i64, byte| {
        (sum ^ i64::from(byte)).wrapping_mul(1_099_511_628_211)
    })
}

/// What differs of a snapshot, `None` where nothing does.
fn differs(snapshot: &Snapshot, ours: &[String]) -> Option<String> {
    if ours.len() != snapshot.count {
        return Some(format!(
            "{} bodies, the old game {}",
            ours.len(),
            snapshot.count
        ));
    }
    let apart: Vec<usize> = (0..snapshot.lines.len())
        .filter(|line| snapshot.lines[*line] != ours[*line])
        .collect();
    if let Some(&first) = apart.first() {
        return Some(format!(
            "{} bodies differ, the first is {first}:\n  old {}\n  new {}",
            apart.len(),
            snapshot.lines[first],
            ours[first]
        ));
    }
    (sum_of(ours) != snapshot.sum).then(|| "another checksum".to_owned())
}

fn city(seed: i64) -> (StreetLattice, CityMap) {
    let lattice = StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None);
    let name = format!("city-{seed}.json");
    let file = std::fs::read_to_string(PathBuf::from(FACTS).join(&name))
        .or_else(|_| std::fs::read_to_string(PathBuf::from(SMALL).join(&name)))
        .expect("the city's file");
    let file = Json::parse(&file).expect("the city's file is JSON");
    let value = file.get("value").expect("a file holds a value").clone();
    let map = CityMap::of_a_file(&value, &lattice, &lattice.ground_rule()).expect("a city");
    (lattice, map)
}

/// The first difference of a case, `None` where it is the same to the last step.
fn asked(case: &Case, sizes: &PictureSizes, more: i64) -> Option<String> {
    let (lattice, map) = city(case.seed);
    let mut today = Today::new(&map);
    for &street in &case.held {
        today.hold_segment(street, HeldFor::Wall);
    }
    let shared = Rc::new(lattice.clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &shared);
    let boom = rows.by_id("checkpoint_gate").expect("the gate's row");
    let kit = Kit::new(&map, sizes);
    let mut keeper = Keeper::new(
        &map,
        boom,
        Curbs::new(&map, kit.curb_grounds()),
        Box::new(kit.places_of_cars()),
    );
    let mut lights = TrafficSignals::new(&map);
    let mut gates = Gates::default();
    let mut moves = Moves::default();
    let mut huts = Huts::new(&lattice);
    let ways = FakeWays::default();
    let turns = Arcs::new(&lattice);
    let past_her = FakePastHer::default();
    let view = CrowdView::default();
    let mut focus = case.first;
    macro_rules! around {
        () => {
            AroundTheCrowd {
                city: CityNow {
                    map: &map,
                    today: &today,
                },
                lights: &mut lights,
                gates: &mut gates,
                moves: &mut moves,
                huts: &mut huts,
                ways: &ways,
                turns: &turns,
                past_her: &past_her,
                view: &view,
                focus: Some(&focus),
                shot: None,
                lands: None,
                makes: &kit,
            }
        };
    }
    let day = DayOfTheCrowd {
        day: case.day,
        focus: (case.from != 1).then_some(case.first),
        is_empty: false,
        is_city_view: false,
        walkers_uniformly: false,
        walkers_by: 1.0,
        cars_by: 1.0,
    };
    let mut draws = Random::new(case.draws_from);
    keeper.start_day(&mut around!(), None, &day, &mut draws);
    let at = |step: i64| format!("city {} day {} step {step}", case.seed, case.day);
    if draws.randi() != case.next {
        return Some(format!("{}: the day's stream stands elsewhere", at(0)));
    }
    let mut step = 0;
    let (mut orders, mut told) = (Vec::new(), Vec::new());
    for snapshot in &case.snapshots {
        while step < snapshot.step {
            step += 1;
            if let Some((_, by)) = JUMPS.iter().find(|jump| jump.0 == step) {
                focus = case.first + Vec2::new(by.0, by.1);
            }
            keeper.step(&mut around!(), None, 1.0 / 60.0, &mut orders, &mut told);
        }
        if let Some(how) = differs(snapshot, &written(&keeper)) {
            return Some(format!("{}: {how}", at(step)));
        }
    }
    for _ in 0..more {
        keeper.step(&mut around!(), None, 1.0 / 60.0, &mut orders, &mut told);
    }
    None
}

fn answers() -> (Vec<Case>, PictureSizes) {
    let folder = std::env::var("OLD_GAME_DAYS").unwrap_or_else(|_| SMALL.to_owned());
    let text = std::fs::read_to_string(PathBuf::from(folder).join("day.answers"))
        .expect("the old game's answers");
    let file = std::fs::read_to_string(PICTURES).expect("the table of the pictures' sizes");
    let file = Json::parse(&file).expect("the data file is JSON");
    let sizes = PictureSizes::read(&file).expect("the table of the pictures' sizes");
    (cases(&text), sizes)
}

#[test]
fn a_day_of_the_crowd_is_the_old_game_to_the_bit() {
    let (cases, sizes) = answers();
    assert_eq!(cases.len(), 12, "three cities on four days");
    let found: Vec<String> = cases
        .iter()
        .filter_map(|case| asked(case, &sizes, 0))
        .collect();
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// Run it in a release build with `STEPS=0` and with `STEPS=6000`, and take the one time from the other.
#[test]
#[ignore = "a figure and no rule"]
fn what_a_step_of_the_first_days_crowd_costs() {
    let steps = std::env::var("STEPS")
        .ok()
        .and_then(|word| word.parse().ok());
    let (cases, sizes) = answers();
    assert_eq!(asked(&cases[0], &sizes, steps.unwrap_or(0)), None);
}
