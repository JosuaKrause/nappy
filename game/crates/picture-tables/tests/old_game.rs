//! The part's tables held to the old game's own answers, to the bit: every line `game/recordings/picture-tables/ask.sh`
//! wrote down is asked of the new tables here. The small set stands beside this file; `OLD_GAME_ANSWERS` names the folder
//! of a large one. The cities are the ones recorded beside `facts`.

use base::{CitySizes, Json, OrderedMap, Rect, StreetLattice, Vec2};
use facts::{CityMap, DrawnBox, EventPlan, hut_doorway};
use picture_tables::{
    LookFamily, PlacementPictures, can_paint_faded, look_family, modelled, pursuer_pose,
    roadblock_man, scenery_layers, thought_picture_of,
};
use ports::{
    DrawnBoxes, EventIs, EventNow, EventPhase, EventSeen, FakeCity, FigurePose, ModelledFigure,
};
use rows::event_def::Look;
use rows::{EventCatalogue, PictureSizes, barrier_kit};
use std::path::PathBuf;
use std::rc::Rc;

fn crate_file(path: &str) -> String {
    let file = format!("{}/{path}", env!("CARGO_MANIFEST_DIR"));
    std::fs::read_to_string(&file).unwrap_or_else(|error| panic!("{file}: {error}"))
}

fn answers_folder() -> PathBuf {
    match std::env::var_os("OLD_GAME_ANSWERS") {
        Some(folder) => folder.into(),
        None => PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
    }
}

fn answers(name: &str) -> String {
    let file = answers_folder().join(name);
    std::fs::read_to_string(&file).unwrap_or_else(|error| panic!("{}: {error}", file.display()))
}

fn baked() -> Rc<PictureSizes> {
    let text = crate_file("../rows/data/picture_sizes.json");
    let read = PictureSizes::read(&Json::parse(&text).expect("JSON"));
    Rc::new(read.expect("a whole table"))
}

fn catalogue(lattice: &Rc<StreetLattice>) -> EventCatalogue {
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), lattice)
}

/// The words of one line, taken one after another.
struct Words<'a> {
    line: &'a str,
    rest: std::str::Split<'a, char>,
}

impl<'a> Words<'a> {
    fn of(line: &'a str) -> Self {
        Self {
            line,
            rest: line.split('\t'),
        }
    }

    fn word(&mut self) -> &'a str {
        let word = self.rest.next();
        word.unwrap_or_else(|| panic!("the line ends early: {}", self.line))
    }

    fn whole(&mut self) -> i64 {
        self.word().parse().expect("a whole number")
    }

    fn number(&mut self) -> f64 {
        f64::from_bits(u64::from_str_radix(self.word(), 16).expect("a number by its bits"))
    }

    fn place(&mut self) -> Vec2 {
        let x = self.number();
        Vec2::new(x, self.number())
    }

    fn rect(&mut self) -> Rect {
        let position = self.place();
        Rect::at(position, self.place())
    }

    fn drawn(&mut self) -> DrawnBox {
        let bounds = self.rect();
        let sorts_at = self.number();
        DrawnBox::new(bounds, sorts_at, self.number())
    }
}

/// The word the old game calls a figure by, which the folder of its pictures carries.
fn word_of(figure: ModelledFigure) -> String {
    let picture = figure.picture(FigurePose::Walking, 0, 0.0, None);
    picture.split('/').nth(1).expect("a folder").to_owned()
}

/// The old class that draws each family.
fn class_of(family: LookFamily) -> &'static str {
    match family {
        LookFamily::Figure => "FigureLook",
        LookFamily::Rat => "RatLook",
        LookFamily::Steam => "SteamLook",
        LookFamily::DogWalker => "DogWalkerLook",
        LookFamily::LooseDog => "LooseDogLook",
        LookFamily::ChargingDog => "ChargingDogLook",
        LookFamily::LeafBlower => "LeafBlowerLook",
        LookFamily::Vehicle => "EventVehicleLook",
        LookFamily::Pursuer => "PursuerLook",
        LookFamily::Flock => "FlockLook",
        LookFamily::Spread => "SpreadLook",
        LookFamily::Crash => "CrashLook",
        LookFamily::SidewalkFilling => "SidewalkFillingLook",
        LookFamily::StreetLoop => "StreetLoopLook",
        LookFamily::Rank => "RankLook",
        LookFamily::Roadblock => "RoadblockLook",
        LookFamily::Fire => "FireLook",
        LookFamily::Checkpoint => "CheckpointLook",
        LookFamily::Boom => "BoomLook",
        LookFamily::Plain => "EventLook",
    }
}

fn look_named(name: &str) -> Look {
    Look::named(name).unwrap_or_else(|| panic!("no look is called {name}"))
}

const POSES: &[(&str, FigurePose)] = &[
    ("STANDING", FigurePose::Standing),
    ("ALERT", FigurePose::Alert),
    ("LUNGING", FigurePose::Lunging),
    ("RUNNING", FigurePose::Running),
    ("HOLDING", FigurePose::Holding),
    ("CREEPING", FigurePose::Creeping),
    ("FLEEING", FigurePose::Fleeing),
    ("JOGGING", FigurePose::Jogging),
];

fn pose_named(name: &str) -> FigurePose {
    let found = POSES.iter().find(|(named, _)| *named == name);
    found
        .unwrap_or_else(|| panic!("no pose is called {name}"))
        .1
}

/// The pose under the eight answers of `bits`, in the order `pose_event.gd` has them.
fn pose_of(bits: i64, leaving: FigurePose) -> FigurePose {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let row = catalogue(&lattice).by_id("alley_robbery").expect("a row");
    let mut seen = EventSeen::of(&EventNow::standing(&row, Vec2::ZERO));
    let is = EventIs {
        holding_somebody: bits & 1 != 0,
        at_her: bits & 4 != 0,
        stopping_her: bits & 16 != 0,
        ..EventIs::default()
    };
    seen.is_telegraphing = bits & 2 != 0;
    seen.is_waiting = bits & 8 != 0;
    seen.covered_last_step = if bits & 32 != 0 { 1.0 } else { 0.0 };
    seen.phase = if bits & 64 != 0 {
        EventPhase::Leaving
    } else {
        EventPhase::Running
    };
    seen.is_standing_for_its_notice = bits & 128 != 0;
    pursuer_pose(&is, &seen, leaving)
}

#[test]
fn every_table_answers_as_the_old_game_did() {
    let sizes = baked();
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = catalogue(&lattice);
    let mut asked: OrderedMap<&str, usize> = OrderedMap::new();
    let text = answers("tables.answers");
    for line in text.lines() {
        let mut words = Words::of(line);
        let subject = words.word();
        match subject {
            "row" => {
                let id = words.word();
                let guards_walk = words.whole() != 0;
                let row = rows.by_id(id).unwrap_or_else(|| panic!("no row {id}"));
                let family = look_family(row.look().picture());
                assert_eq!(class_of(family), words.word(), "{line}");
                let man = if family == LookFamily::Roadblock {
                    word_of(roadblock_man(guards_walk))
                } else {
                    "-".to_owned()
                };
                assert_eq!(man, words.word(), "{line}");
            }
            "modelled" => {
                let figures = modelled(look_named(words.word()));
                assert_eq!(figures.len() as i64, words.whole(), "{line}");
                for &figure in figures {
                    assert_eq!(word_of(figure), words.word(), "{line}");
                }
            }
            "thought" => {
                let look = look_named(words.word());
                let force =
                    [barrier_kit::Force::Police, barrier_kit::Force::Army][words.whole() as usize];
                let picture = thought_picture_of(&sizes, look, force);
                assert_eq!(picture.size(), words.place(), "{line}");
                let parts = words.whole();
                assert_eq!(picture.names().count() as i64, parts, "{line}");
                for (at, name) in picture.names().enumerate() {
                    assert_eq!(name, words.word(), "{line}");
                    assert_eq!(picture.rect(at), words.rect(), "{line}");
                }
            }
            "layers" => {
                let picture = words.word();
                let turned = if words.whole() != 0 { -1.0 } else { 1.0 };
                let layers = scenery_layers(&sizes, picture);
                assert_eq!(layers.len() as i64, words.whole(), "{line}");
                for layer in layers {
                    assert_eq!(layer.picture, words.word(), "{line}");
                    let second = layer.picture_b.as_deref().unwrap_or("-");
                    assert_eq!(second, words.word(), "{line}");
                    assert_eq!(layer.rect, words.rect(), "{line}");
                    assert_eq!(words.number(), turned, "{line}");
                }
            }
            "pose" => {
                let bits = words.whole();
                let leaving = pose_named(words.word());
                assert_eq!(pose_of(bits, leaving), pose_named(words.word()), "{line}");
            }
            "whole" => {
                let picture = words.word();
                let held_whole = words.whole() != 0;
                assert_eq!(can_paint_faded(&sizes, picture), held_whole, "{line}");
            }
            _ => panic!("an answer of no subject: {line}"),
        }
        match asked.get_mut(&subject) {
            Some(count) => *count += 1,
            None => {
                asked.insert(subject, 1);
            }
        }
    }
    // A file cut short would pass every line it still has, so the counts that are known are asked for.
    for subject in ["row", "modelled", "thought", "layers", "pose", "whole"] {
        assert!(asked.get(&subject).is_some(), "nothing asked of {subject}");
    }
    assert_eq!(asked.get(&"pose"), Some(&512));
}

/// A recorded old city and its lattice.
fn city(seed: i64) -> (CityMap, Rc<StreetLattice>) {
    let file = crate_file(&format!("../facts/tests/old_game/answers/city-{seed}.json"));
    let file = Json::parse(&file).expect("JSON");
    // Every third city, by its seed, has streets of other widths than its blocks.
    let asked: OrderedMap<String, String> = [
        ("block", "10x10"),
        ("streets-up", "80,128"),
        ("streets-across", "72,96"),
    ]
    .iter()
    .filter(|_| seed % 3 == 2)
    .map(|(name, said)| ((*name).to_owned(), (*said).to_owned()))
    .collect();
    let lattice = Rc::new(StreetLattice::new(&CitySizes::read(&asked), None));
    let value = file.get("value").expect("a file holds a value");
    let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule());
    (map.expect("a finished city"), lattice)
}

/// Holds every line of `places-{seed}.answers`, and says how many plans it held.
fn ask_the_places(seed: i64, sizes: &Rc<PictureSizes>) -> usize {
    let (map, lattice) = city(seed);
    let world = FakeCity::new(map);
    let rows = catalogue(&lattice);
    let pictures = PlacementPictures::new(Rc::clone(sizes));
    let mut plans = 0;
    for line in answers(&format!("places-{seed}.answers")).lines() {
        let mut words = Words::of(line);
        match words.word() {
            "doorway" => {
                let at = words.place();
                let doorway = hut_doorway(Some(&world), at);
                let asked = (words.whole(), words.whole());
                assert_eq!(
                    (i64::from(doorway.x), i64::from(doorway.y)),
                    asked,
                    "{line}"
                );
            }
            "plan" => {
                let id = words.word();
                let row = rows.by_id(id).unwrap_or_else(|| panic!("no row {id}"));
                let at = words.place();
                let facing = words.place();
                let route: Vec<Vec2> = (0..words.whole()).map(|_| words.place()).collect();
                let mut plan = EventPlan::new(&row, at, &route);
                plan.face(facing);
                assert_eq!(plan.faces(), facing, "{line}");
                let vehicle = (words.whole() != 0).then(|| words.drawn());
                assert_eq!(
                    pictures.vehicle_of(&world, &plan),
                    vehicle,
                    "vehicle: {line}"
                );
                let reach = words.rect();
                assert_eq!(pictures.people_reach(&world, &plan), reach, "reach: {line}");
                let people: Vec<DrawnBox> = (0..words.whole()).map(|_| words.drawn()).collect();
                assert_eq!(pictures.people_of(&world, &plan), people, "people: {line}");
                plans += 1;
            }
            _ => panic!("an answer of no subject: {line}"),
        }
    }
    plans
}

#[test]
fn a_placements_boxes_are_the_old_games() {
    let sizes = baked();
    assert!(ask_the_places(4242, &sizes) > 500);
    // The large set holds two more cities, one of them on streets of other widths.
    for seed in [4245, 4247] {
        let file = answers_folder().join(format!("places-{seed}.answers"));
        if file.exists() {
            assert!(ask_the_places(seed, &sizes) > 500);
        }
    }
}
