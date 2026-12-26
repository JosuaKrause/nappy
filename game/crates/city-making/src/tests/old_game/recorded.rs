//! A try at a city as `game/recordings/city-making/ask.sh` wrote it down, and what the routes and the regions answered
//! then, given again in the order they were asked.

use crate::tests::stand_ins::{a_tree_on, a_walk, sizes_named};
use crate::{CityPins, PinnedDeadEnd, PinnedLot, PinnedStation};
use base::{BlockPurpose, Cell, CellRect, Json, OrderedMap, Random, StreetId, StreetLattice};
use facts::{CityDraft, CityNow, LessonWalk, PrecinctSpan, RouteTree, TutorialRoute};
use ports::CityChecks;
use std::cell::Cell as Counter;

/// One line.
#[derive(Clone)]
pub struct Try {
    pub seed: i64,
    pub sizes: String,
    pub lattice: StreetLattice,
    pub pins: Option<CityPins>,
    /// Every guarantee the city does not keep.
    pub problems: Vec<String>,
    pub city: Json,
    pub answers: Answers,
}

impl Try {
    pub(crate) fn of(line: &str) -> Self {
        let line = Json::parse(line).expect("a line is JSON");
        let sizes = text(at(&line, "sizes"));
        Self {
            seed: whole(at(&line, "seed")),
            lattice: sizes_named(&sizes),
            sizes,
            pins: at(&line, "pins")
                .as_record()
                .map(|_| pins(at(&line, "pins"))),
            problems: list(at(&line, "problems")).iter().map(text).collect(),
            city: at(&line, "city").clone(),
            answers: Answers {
                witness: list(at(&line, "witness")).iter().map(street).collect(),
                regions: list(at(&line, "regions")).iter().map(Regions::of).collect(),
                walks: list(at(&line, "walks")).iter().map(text).collect(),
                regions_asked: Counter::new(0),
                walks_asked: Counter::new(0),
            },
        }
    }
}

/// The old game's answers at one try.
#[derive(Clone)]
pub struct Answers {
    witness: Vec<StreetId>,
    regions: Vec<Regions>,
    walks: Vec<String>,
    regions_asked: Counter<usize>,
    walks_asked: Counter<usize>,
}

#[derive(Clone)]
struct Regions {
    of_junction: Vec<i32>,
    has_calm: Vec<bool>,
    wall_at_a: OrderedMap<StreetId, bool>,
}

impl Answers {
    /// How many power stations were built and taken down again, of a city that `has_one` in the end or none: the regions are
    /// asked for at each, and once at the end.
    pub(crate) fn stations_taken_down(&self, has_one: bool) -> usize {
        self.regions.len() - 1 - usize::from(has_one)
    }
    pub(crate) fn were_all_asked(&self) -> bool {
        self.regions_asked.get() == self.regions.len()
    }
}

impl CityChecks for Answers {
    /// A tree that touches the recorded streets and says nothing else: that is all the maker of a city asks of it.
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        let tree = a_tree_on(city, &self.witness);
        for segment in city.map.street_network().segments() {
            let key = segment.key();
            assert_eq!(tree.is_on_the_tree(key), self.witness.contains(&key));
        }
        tree
    }

    /// A walk that is kept from every other calm area where the old one was, and from none where it was not.
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        let at = self.walks_asked.get();
        self.walks_asked.set(at + 1);
        match self.walks[at % self.walks.len()].as_str() {
            "none" => None,
            answer => Some(a_walk(city, walk, answer == "reaches")),
        }
    }

    fn assign_regions(&self, city: &mut CityDraft, draws: &mut Random) {
        let seed = city.laid().city_seed();
        let stream = Random::new(base::hash::hash_text(&format!("regions:{seed}")));
        assert_eq!(draws.state(), stream.state(), "the regions' own stream");
        let at = self.regions_asked.get();
        self.regions_asked.set(at + 1);
        let regions = self
            .regions
            .get(at)
            .expect("the regions are asked for no oftener than in the old game");
        city.record_junction_regions(&regions.of_junction);
        city.record_calm_regions(&regions.has_calm);
        city.record_wall_ends(&regions.wall_at_a);
    }
}

impl Regions {
    fn of(value: &Json) -> Self {
        let wall = |pair: &Json| (street(&list(pair)[0]), yes(&list(pair)[1]));
        Self {
            of_junction: list(at(value, "of_junction"))
                .iter()
                .map(|region| whole(region) as i32)
                .collect(),
            has_calm: list(at(value, "has_calm")).iter().map(yes).collect(),
            wall_at_a: list(at(value, "wall_at_a")).iter().map(wall).collect(),
        }
    }
}

/// The pins as an authored scene's file has them.
fn pins(value: &Json) -> CityPins {
    let all = |name: &str| value.get(name).map(list).unwrap_or_default();
    let has_any = |name: &str| value.get(name).is_some();
    let span = |span: &Json| {
        let numbers = wholes(span);
        PrecinctSpan {
            runs_up: numbers[0] == 1,
            corridor: numbers[1],
            from_block: numbers[2],
            to_block: numbers[3],
        }
    };
    let lot = |lot: &Json| PinnedLot {
        blocks: cells(at(lot, "blocks")),
        purpose: purpose(&text(at(lot, "purpose"))),
    };
    let end = |end: &Json| PinnedDeadEnd {
        street: street(at(end, "segment")),
        at_a: text(at(end, "end")) == "a",
    };
    let layout = |layout: &Json| (cell(at(layout, "block")), whole(at(layout, "seed")));
    CityPins {
        main_road: value.get("main_road").map(whole),
        precincts: has_any("precincts").then(|| all("precincts").iter().map(span).collect()),
        lots: all("lots").iter().map(lot).collect(),
        layouts: all("layouts").iter().map(layout).collect(),
        dead_ends: has_any("dead_ends").then(|| all("dead_ends").iter().map(end).collect()),
        power_station: value.get("power_station").map(|station| PinnedStation {
            blocks: cells(at(station, "blocks")),
            door_block: cell(at(station, "door_block")),
        }),
    }
}

fn purpose(name: &str) -> BlockPurpose {
    match name {
        "park" => BlockPurpose::Park,
        "forest" => BlockPurpose::Forest,
        "quiet_square" => BlockPurpose::QuietSquare,
        "courtyard" => BlockPurpose::Courtyard,
        "residential" => BlockPurpose::Residential,
        "commercial" => BlockPurpose::Commercial,
        "industrial" => BlockPurpose::Industrial,
        "civic" => BlockPurpose::Civic,
        _ => panic!("no purpose {name:?}"),
    }
}

pub(super) fn list(value: &Json) -> &[Json] {
    value.as_list().expect("a list")
}

pub(super) fn text(value: &Json) -> String {
    value.as_str().expect("a text").to_owned()
}

fn whole(value: &Json) -> i64 {
    value.as_f64().expect("a number") as i64
}

fn yes(value: &Json) -> bool {
    value.as_bool().expect("a yes or a no")
}

fn wholes(value: &Json) -> Vec<i64> {
    list(value).iter().map(whole).collect()
}

fn cell(value: &Json) -> Cell {
    let of = wholes(value);
    Cell::new(of[0] as i32, of[1] as i32)
}

fn cells(value: &Json) -> CellRect {
    let of = wholes(value);
    CellRect::new(of[0] as i32, of[1] as i32, of[2] as i32, of[3] as i32)
}

fn street(value: &Json) -> StreetId {
    let of = wholes(value);
    StreetId {
        junction: Cell::new(of[0] as i32, of[1] as i32),
        runs_up: of[2] == 1,
    }
}

fn at<'a>(record: &'a Json, name: &str) -> &'a Json {
    record.get(name).unwrap_or_else(|| panic!("no {name}"))
}
