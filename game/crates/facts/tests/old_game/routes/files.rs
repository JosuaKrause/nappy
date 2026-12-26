//! Reads what the old game wrote of a city, its trees and its lesson walks, in the forms of `facts`.

use base::{Cell, CellRect, Json, OrderedMap, StreetId, StreetLattice};
use facts::{
    AlleyMouth, Bend, CityMap, FoundCorridor, GrownRoutes, LaidLessonWalk, LessonMouth,
    RouteBranch, WalkUnit,
};
use rows::{
    day_spec::TutorialWalk,
    tutorial_lessons::{self, Lesson},
};
use std::hash::Hash;
use std::path::PathBuf;

const LESSONS: [(&str, Lesson); 7] = [
    ("A_SHUT_SIDEWALK", Lesson::AShutSidewalk),
    ("NOISE_WITH_LESS_ROOM", Lesson::NoiseWithLessRoom),
    ("CROSSING_WITH_NO_CARS", Lesson::CrossingWithNoCars),
    ("CROSSING_WITH_CARS", Lesson::CrossingWithCars),
    ("TIMING_THE_YELLER", Lesson::TimingTheYeller),
    ("A_PINCH_ON_HER_SIDEWALK", Lesson::APinchOnHerSidewalk),
    ("CROSSING_IN_TRAFFIC", Lesson::CrossingInTraffic),
];

/// Where the old game's files are.
pub struct Folder {
    at: PathBuf,
}

impl Folder {
    pub fn of_the_old_game() -> Self {
        Self {
            at: std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
                || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
                PathBuf::from,
            ),
        }
    }

    fn read(&self, name: &str) -> String {
        let path = self.at.join(name);
        std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
    }

    /// The seed of each city and the sizes it was made on.
    pub fn cities(&self) -> Vec<(i64, StreetLattice)> {
        self.read("routes.list")
            .lines()
            .map(|line| line.split_once(' ').expect("a seed and its sizes"))
            .map(|(seed, sizes)| (seed.parse().expect("a number"), super::lattice_of(sizes)))
            .collect()
    }

    pub fn city(&self, seed: i64, lattice: &StreetLattice) -> CityMap {
        let file = parsed(&self.read(&format!("city-{seed}.json")));
        CityMap::of_a_file(of(&file, "value"), lattice, &lattice.ground_rule())
            .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why))
    }

    /// The two walks of a city, then the routes of each day asked for.
    pub fn routes(&self, seed: i64) -> Vec<Json> {
        self.read(&format!("routes-{seed}.json"))
            .lines()
            .map(parsed)
            .collect()
    }
}

fn parsed(text: &str) -> Json {
    Json::parse(text).unwrap_or_else(|why| panic!("{why:?}"))
}

fn of<'a>(value: &'a Json, name: &str) -> &'a Json {
    value.get(name).unwrap_or_else(|| panic!("no {name}"))
}

fn whole(value: &Json) -> i64 {
    value.as_i64().expect("a whole number")
}

fn yes(value: &Json) -> bool {
    value.as_bool().expect("yes or no")
}

fn list<T>(value: &Json, each: impl Fn(&Json) -> T) -> Vec<T> {
    value.as_list().expect("a list").iter().map(each).collect()
}

fn maybe<T>(value: &Json, each: impl Fn(&Json) -> T) -> Option<T> {
    (*value != Json::Null).then(|| each(value))
}

fn pairs<K: Hash + Eq, V>(
    value: &Json,
    key: impl Fn(&Json) -> K,
    each: impl Fn(&Json) -> V,
) -> OrderedMap<K, V> {
    list(value, |pair| {
        let pair = pair.as_list().expect("a pair");
        (key(&pair[0]), each(&pair[1]))
    })
    .into_iter()
    .collect()
}

fn numbers<const N: usize>(value: &Json) -> [i32; N] {
    let all = list(value, |number| whole(number) as i32);
    all.try_into().expect("as many numbers as it takes")
}

fn cell(value: &Json) -> Cell {
    let [x, y] = numbers(value);
    Cell::new(x, y)
}

fn tiles(value: &Json) -> CellRect {
    let [x, y, wide, deep] = numbers(value);
    CellRect::new(x, y, wide, deep)
}

fn street(value: &Json) -> StreetId {
    let [x, y, runs_up] = numbers(value);
    StreetId {
        junction: Cell::new(x, y),
        runs_up: runs_up != 0,
    }
}

/// The day a line is of, and its routes.
pub fn day_of(line: &Json) -> (i64, &Json) {
    (whole(of(line, "day")), of(line, "routes"))
}

pub fn routes(value: &Json) -> (GrownRoutes, FoundCorridor) {
    let grown = GrownRoutes {
        branches: list(of(value, "branches"), |branch| RouteBranch {
            area: cell(of(branch, "area")),
            routes: list(of(branch, "routes"), |route| list(route, cell)),
        }),
        parents: pairs(of(value, "parents"), whole, whole),
        branches_of_node: pairs(of(value, "branches_of_node"), whole, |of| list(of, whole)),
        home_nodes: list(of(value, "home_nodes"), whole),
        home_street: maybe(of(value, "home_street"), street),
        streets: list(of(value, "streets"), street),
        adopted: list(of(value, "adopted"), |way| list(way, cell)),
        end_tiles: list(of(value, "end_tiles"), cell).into_iter().collect(),
    };
    let corridor = of(value, "corridor");
    let hex = of(corridor, "node_depth").as_str().expect("bytes in hex");
    let found = FoundCorridor {
        node_depth: (0..hex.len() / 2)
            .map(|at| u8::from_str_radix(&hex[at * 2..at * 2 + 2], 16).expect("a byte in hex"))
            .collect(),
        segment_depth: pairs(of(corridor, "segment_depth"), street, whole),
        gaps: list(of(corridor, "gaps"), street).into_iter().collect(),
        junctions: list(of(corridor, "junctions"), cell),
        home_street: maybe(of(corridor, "home_street"), street),
    };
    (grown, found)
}

/// The lesson walk on `line`; none where the old game laid none.
pub fn walk(line: &Json) -> Option<LaidLessonWalk> {
    let value = maybe(of(line, "walk"), Json::clone)?;
    let which = match whole(of(line, "which")) {
        1 => TutorialWalk::First,
        _ => TutorialWalk::Second,
    };
    let layout = tutorial_lessons::layout_for(which);
    let lesson = |value: &Json| {
        let name = value.as_str().expect("a lesson's name");
        let found = LESSONS.iter().find(|(said, _)| *said == name);
        found.unwrap_or_else(|| panic!("no lesson {name}")).1
    };
    let mouth = |value: &Json| {
        let pair = value.as_list().expect("a street and its end");
        (street(&pair[0]), yes(&pair[1]))
    };
    Some(LaidLessonWalk {
        doorstep_street: street(of(&value, "doorstep_street")),
        junctions: list(of(&value, "junctions"), cell),
        lesson_streets: list(of(&value, "lesson_streets"), street),
        lessons: pairs(of(&value, "lessons"), lesson, whole),
        sides: list(of(&value, "sides"), whole),
        also_open: list(of(&value, "also_open"), street),
        left_open: list(of(&value, "left_open"), tiles),
        park_block: cell(of(&value, "park_block")),
        park_rect: tiles(of(&value, "park_rect")),
        park_street: maybe(of(&value, "park_street"), street),
        remembered_park: tiles(of(&value, "remembered_park")),
        units: list(of(&value, "units"), |unit| WalkUnit {
            rect: tiles(of(unit, "rect")),
            step: cell(of(unit, "step")),
            starts_after: whole(of(unit, "starts_after")),
            is_street: yes(of(unit, "is_street")),
        }),
        // The rows say it, and `rows` holds them to the old game; the file does not.
        slots: layout.slots().to_vec(),
        bend: maybe(of(&value, "bend"), |bend| Bend {
            came: cell(of(bend, "came_by")),
            way_on: cell(of(bend, "way_on")),
            corners: list(of(bend, "corners"), tiles),
            ahead: list(of(bend, "ahead"), tiles),
            ground: list(of(bend, "ground"), tiles),
            beyond: list(of(bend, "beyond"), tiles),
        }),
        side_street_mouths: list(of(&value, "side_street_mouths"), mouth)
            .into_iter()
            .map(|(street, opens_at_a)| LessonMouth { street, opens_at_a })
            .collect(),
        alley_mouths: list(of(&value, "alley_mouths"), |pair| {
            let pair = pair.as_list().expect("an alley and its end");
            AlleyMouth {
                alley: tiles(&pair[0]),
                at_start: yes(&pair[1]),
            }
        }),
        named_mouths: pairs(
            of(&value, "named_mouths"),
            |key| {
                let [x, y, runs_up, at_a] = numbers(key);
                let street = StreetId {
                    junction: Cell::new(x, y),
                    runs_up: runs_up != 0,
                };
                (street, at_a != 0)
            },
            |picture| picture.as_str().expect("a picture's name").to_owned(),
        ),
        kept_ground: list(of(&value, "kept_ground"), cell).into_iter().collect(),
    })
}
