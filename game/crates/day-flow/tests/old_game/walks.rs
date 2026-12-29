//! The lesson walks `facts`' tests keep of the old game, read as `TutorialRoute::laid()` takes them: the form is
//! `LESSON_WALK_FORM`, and `facts`' own reader is its tests' alone.

use std::hash::Hash;

use base::{Cell, CellRect, Json, OrderedMap, StreetId};
use facts::{AlleyMouth, Bend, LaidLessonWalk, LessonMouth, WalkUnit};
use rows::day_spec::TutorialWalk;
use rows::tutorial_lessons::{self, Lesson};

const LESSONS: [(&str, Lesson); 7] = [
    ("A_SHUT_SIDEWALK", Lesson::AShutSidewalk),
    ("NOISE_WITH_LESS_ROOM", Lesson::NoiseWithLessRoom),
    ("CROSSING_WITH_CARS", Lesson::CrossingWithCars),
    ("CROSSING_WITH_NO_VAN", Lesson::CrossingWithNoVan),
    ("TIMING_THE_YELLER", Lesson::TimingTheYeller),
    ("A_PINCH_ON_HER_SIDEWALK", Lesson::APinchOnHerSidewalk),
    ("CROSSING_IN_TRAFFIC", Lesson::CrossingInTraffic),
];

/// The walk on `line` of a city's file; none where the old game laid none.
pub fn walk(line: &str) -> Option<LaidLessonWalk> {
    let line = Json::parse(line).unwrap_or_else(|why| panic!("{why:?}"));
    let value = maybe(of(&line, "walk"), Json::clone)?;
    let which = match whole(of(&line, "which")) {
        1 => TutorialWalk::First,
        _ => TutorialWalk::Second,
    };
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
        slots: tutorial_lessons::layout_for(which).slots().to_vec(),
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
        shut_across: Default::default(),
        roads_out: Default::default(),
    })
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
    let all = list(value, |number| {
        i32::try_from(whole(number)).expect("a small number")
    });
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
