//! The city, the day's ground and the lesson walk of a recorded walk, read from what the old game wrote of them.

use base::{Cell, CellRect, CitySizes, Json, OrderedMap, StreetId, StreetLattice};
use facts::ways::tutorial_route::{
    AlleyMouth, Bend, LaidLessonWalk, LessonMouth, TutorialRoute, WalkUnit,
};
use facts::{CityMap, HeldFor, Today};
use rows::tutorial_lessons::Lesson;
use std::{path::Path, rc::Rc};

fn field<'a>(value: &'a Json, name: &str) -> &'a Json {
    value.get(name).unwrap_or_else(|| panic!("no {name}"))
}

fn list(value: &Json) -> &[Json] {
    value.as_list().expect("a list")
}

fn whole(value: &Json) -> i64 {
    value.as_i64().expect("a whole number")
}

fn small(value: &Json) -> i32 {
    i32::try_from(whole(value)).expect("a small number")
}

fn yes(value: &Json) -> bool {
    value.as_bool().expect("yes or no")
}

fn cell(value: &Json) -> Cell {
    let parts = list(value);
    Cell::new(small(&parts[0]), small(&parts[1]))
}

fn cells(value: &Json) -> Vec<Cell> {
    list(value).iter().map(cell).collect()
}

fn rect(value: &Json) -> CellRect {
    let parts = list(value);
    let [x, y, wide, high] = [0, 1, 2, 3].map(|place| small(&parts[place]));
    CellRect::new(x, y, wide, high)
}

fn rects(value: &Json) -> Vec<CellRect> {
    list(value).iter().map(rect).collect()
}

fn street(value: &Json) -> StreetId {
    let parts = list(value);
    StreetId {
        junction: Cell::new(small(&parts[0]), small(&parts[1])),
        runs_up: whole(&parts[2]) == 1,
    }
}

fn value_of(file: &str) -> Json {
    let file = Json::parse(file).expect("a result's file");
    field(&file, "value").clone()
}

/// The city of the walk. Its tiles are those of the walk's day, as the recorder wrote them.
pub fn city(folder: &Path, seed: i64) -> CityMap {
    let path = folder.join(format!("city-{seed}.json"));
    let text = std::fs::read_to_string(&path).expect("the walk's city");
    let lattice = Rc::new(StreetLattice::new(
        &CitySizes::read(&OrderedMap::new()),
        None,
    ));
    CityMap::of_a_file(&value_of(&text), &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why))
}

/// What is shut today, written on the city's ground.
pub fn today(map: &CityMap, file: &str) -> Today {
    let value = value_of(file);
    let mut today = Today::new(map);
    for held in list(field(&value, "held")) {
        let pair = list(held);
        let (key, mask) = (street(&pair[0]), whole(&pair[1]));
        for (bit, why) in [
            HeldFor::Closure,
            HeldFor::Wall,
            HeldFor::Door,
            HeldFor::Home,
            HeldFor::Seal,
            HeldFor::Noise,
        ]
        .into_iter()
        .enumerate()
        {
            if mask & (1 << bit) != 0 {
                today.hold_segment(key, why);
            }
        }
    }
    for tile in cells(field(&value, "soft_sealed_tiles")) {
        today.seal_soft_tile(tile);
    }
    today.shut_as_recorded(
        cells(field(&value, "closed_tiles")).into_iter().collect(),
        cells(field(&value, "fenced_tiles")).into_iter().collect(),
    );
    today
}

/// The lesson walk, as the hints ask it. Its lesson slots and the names of its mouths are left out: no hint asks.
pub fn route(map: &CityMap, file: &str) -> TutorialRoute {
    let value = value_of(file);
    let at = |name: &str| field(&value, name);
    let mut lessons = OrderedMap::new();
    for pair in list(at("lessons")) {
        let lesson = match list(pair)[0].as_str().expect("a lesson's name") {
            "A_SHUT_SIDEWALK" => Lesson::AShutSidewalk,
            "NOISE_WITH_LESS_ROOM" => Lesson::NoiseWithLessRoom,
            "CROSSING_WITH_CARS" => Lesson::CrossingWithCars,
            "CROSSING_WITH_NO_VAN" => Lesson::CrossingWithNoVan,
            "TIMING_THE_YELLER" => Lesson::TimingTheYeller,
            "A_PINCH_ON_HER_SIDEWALK" => Lesson::APinchOnHerSidewalk,
            "CROSSING_IN_TRAFFIC" => Lesson::CrossingInTraffic,
            other => panic!("a lesson nobody knows: {other}"),
        };
        lessons.insert(lesson, whole(&list(pair)[1]));
    }
    let bend = at("bend").as_record().map(|_| {
        let bend = at("bend");
        Bend {
            came: cell(field(bend, "came_by")),
            way_on: cell(field(bend, "way_on")),
            corners: rects(field(bend, "corners")),
            ahead: rects(field(bend, "ahead")),
            ground: rects(field(bend, "ground")),
            beyond: rects(field(bend, "beyond")),
        }
    });
    let laid = LaidLessonWalk {
        doorstep_street: street(at("doorstep_street")),
        junctions: cells(at("junctions")),
        lesson_streets: list(at("lesson_streets")).iter().map(street).collect(),
        lessons,
        sides: list(at("sides")).iter().map(whole).collect(),
        also_open: list(at("also_open")).iter().map(street).collect(),
        left_open: rects(at("left_open")),
        park_block: cell(at("park_block")),
        park_rect: rect(at("park_rect")),
        park_street: at("park_street")
            .as_list()
            .map(|_| street(at("park_street"))),
        remembered_park: rect(at("remembered_park")),
        units: list(at("units"))
            .iter()
            .map(|unit| WalkUnit {
                rect: rect(field(unit, "rect")),
                step: cell(field(unit, "step")),
                starts_after: whole(field(unit, "starts_after")),
                is_street: yes(field(unit, "is_street")),
            })
            .collect(),
        slots: Vec::new(),
        bend,
        side_street_mouths: list(at("side_street_mouths"))
            .iter()
            .map(|mouth| LessonMouth {
                street: street(field(mouth, "street")),
                opens_at_a: yes(field(mouth, "opens_at_a")),
            })
            .collect(),
        alley_mouths: list(at("alley_mouths"))
            .iter()
            .map(|mouth| AlleyMouth {
                alley: rect(field(mouth, "alley")),
                at_start: yes(field(mouth, "at_start")),
            })
            .collect(),
        named_mouths: OrderedMap::new(),
        kept_ground: cells(at("kept_ground")).into_iter().collect(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, map)
}
