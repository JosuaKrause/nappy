//! The trees and the lesson walks of the cities `game/recordings/routes/ask.sh` asks the old game about, days 0, 1, 5, 9
//! and 14, each on the ground its day painted. `OLD_GAME_ANSWERS` names a folder of a large set in place of the small one
//! in `answers/`: that script's, or `game/recordings/facts/ask.sh`'s, whose trees are of 24 cities on days 0 to 14.

use crate::files::{self, of, whole};
use crate::written;
use base::hash::hash_text;
use base::{Cell, Json, OrderedMap, RunTrace, tuning};
use facts::{CityMap, CityNow, CityState, DawnWishes, RouteTree, Today};
use ports::LessonRoutes;
use routes::{LaidWalks, routes_for_day, routes_for_the_run};
use rows::{DaySpec, day_spec::TutorialWalk};
use std::path::PathBuf;

/// What a city asks of its sizes whose streets have tiles of another size than its blocks: `UNEVEN` of the script
/// `game/recordings/facts/city_file.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

#[test]
fn every_tree_and_walk_is_the_old_games() {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    let list = files::text(&folder, "routes.list");
    let (mut cities, mut trees) = (0, 0);
    for line in list.lines() {
        let (seed, word) = line
            .split_once(' ')
            .expect("a seed and the word for its sizes");
        let seed: i64 = seed.parse().expect("a seed");
        let map = files::city(&folder, seed, &sizes(word));
        // The city as its maker leaves it: nothing painted over, and its calm blocks read.
        let mut made = Today::new(&map);
        made.recompute_calm(&map, &CityState::new());
        let made = CityNow {
            map: &map,
            today: &made,
        };
        let laid = LaidWalks::on(made);
        for line in files::text(&folder, &format!("routes-{seed}.json")).lines() {
            let line = Json::parse(line).unwrap_or_else(|why| panic!("{seed}: {why:?}"));
            if let Some(which) = line.get("which") {
                let which = match whole(which) {
                    1 => TutorialWalk::First,
                    2 => TutorialWalk::Second,
                    other => panic!("{seed}: a walk {other}"),
                };
                hold_the_walk(&laid, which, of(&line, "walk"), seed);
                continue;
            }
            let day = whole(of(&line, "day"));
            let tree = if day == 0 {
                routes_for_the_run(made)
            } else {
                let (today, spent) = dawn(&map, seed, day);
                let now = CityNow {
                    map: &map,
                    today: &today,
                };
                hold_the_ground(now, &line, &format!("{seed}, day {day}"));
                let which = DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS).tutorial_walk();
                let walk = laid
                    .route_for(which)
                    .filter(|walk| !walk.has_its_park_among(&spent));
                routes_for_day(now, day, walk)
            };
            hold_the_tree(&tree, &line, &format!("{seed}, day {day}"));
            trees += 1;
        }
        cities += 1;
    }
    assert!(trees > 0, "no tree in the folder");
    println!("{trees} trees of {cities} cities");
}

fn sizes(word: &str) -> Json {
    assert!(["even", "uneven"].contains(&word), "no sizes {word:?}");
    let asked: OrderedMap<String, Json> = UNEVEN
        .iter()
        .filter(|_| word == "uneven")
        .map(|(name, said)| (name.to_string(), Json::Text(said.to_string())))
        .collect();
    Json::Record(asked)
}

/// The walk as `old` has it, which `routes_file.gd` writes without the walk's slots and with each named mouth's street
/// and end as four numbers.
fn hold_the_walk(laid: &LaidWalks, which: TutorialWalk, old: &Json, seed: i64) {
    let found = laid.route_for(which).map_or(Json::Null, |walk| {
        let mut found = written::walk(walk);
        if let Json::Record(fields) = &mut found {
            fields.erase(&"slots".to_string());
            if let Some(Json::List(mouths)) = fields.get_mut(&"named_mouths".to_string()) {
                mouths.iter_mut().for_each(as_four_numbers);
            }
        }
        found
    });
    written::hold(&found, old, &format!("{seed}: the {which:?} walk"));
}

/// `[[x, y, z], at_a, picture]` as `[[x, y, z, at_a], picture]`.
fn as_four_numbers(mouth: &mut Json) {
    let Json::List(parts) = mouth else {
        panic!("a mouth is a list")
    };
    let is_at_a = parts.remove(1) == Json::Bool(true);
    let Json::List(street) = &mut parts[0] else {
        panic!("a street is a list")
    };
    street.push(Json::Number(f64::from(u8::from(is_at_a))));
}

/// The ground of `day`, with the calm areas used up in it: some, and sometimes a park fenced, drawn by the day's name as
/// `_begin()` of `game/recordings/facts/routes_questions.gd` draws them.
fn dawn(map: &CityMap, seed: i64, day: i64) -> (Today, Vec<Cell>) {
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    let act = tuning::act_for_day(day);
    let mut today = Today::new(map);
    let mut wishes = DawnWishes {
        act,
        day,
        ..DawnWishes::default()
    };
    today.repaint(map, &state, &wishes, &mut RunTrace::new());
    let mut draws = Drawn(hash_text(&format!("the dawn {seed} {day}")) as u64);
    let calm = today.calm_blocks_now().to_vec();
    let used = draws.whole(0, 2);
    wishes.spent_calm = calm
        .iter()
        .copied()
        .filter(|_| draws.whole(1, 3) <= used)
        .collect();
    if !calm.is_empty() && draws.whole(0, 3) == 0 {
        let at = draws.whole(0, calm.len() as i64 - 1) as usize;
        wishes.fenced = Some((calm[at], act));
    }
    today.repaint(map, &state, &wishes, &mut RunTrace::new());
    (today, wishes.spent_calm)
}

/// The row of numbers `Inputs` of `game/recordings/base/asking.gd` draws.
struct Drawn(u64);

impl Drawn {
    fn whole(&mut self, least: i64, most: i64) -> i64 {
        self.0 = self
            .0
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1_442_695_040_888_963_407);
        least + (self.0 >> 33) as i64 % (most - least + 1)
    }
}

/// That the ground here is the one the old game grew on, where its file tells it.
fn hold_the_ground(now: CityNow<'_>, line: &Json, at: &str) {
    let Some(old) = line.get("tiles") else { return };
    let tiles: String = now
        .tile_types()
        .iter()
        .map(|kind| format!("{kind:02x}"))
        .collect();
    assert_eq!(&sum(&tiles), old, "{at}: the ground");
}

/// The tree field by field, from its whole text or from the sum of each field's.
fn hold_the_tree(tree: &RouteTree, line: &Json, at: &str) {
    let found = written::routes(tree);
    if let Some(old) = line.get("routes") {
        written::hold(&found, old, at);
        return;
    }
    let found = found.as_record().expect("a tree is a record");
    let old = of(line, "sums").as_record().expect("a sum for each field");
    let names = |of: &OrderedMap<String, Json>| of.keys().cloned().collect::<Vec<String>>();
    assert_eq!(names(found), names(old), "{at}: the fields");
    for (name, old) in old.iter() {
        let text = written::as_the_old_writes(found.get(name).expect("a field just named"));
        assert_eq!(&sum(&text), old, "{at}: {name}");
    }
}

/// The length of a text and its hash, as `_sum()` of `game/recordings/routes/trees.gd` writes them.
fn sum(text: &str) -> Json {
    let length = text.chars().count() as f64;
    let hash = hash_text(text) as f64;
    Json::List(vec![Json::Number(length), Json::Number(hash)])
}
