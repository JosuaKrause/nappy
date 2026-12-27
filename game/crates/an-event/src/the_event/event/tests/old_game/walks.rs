//! Held to how the old game's morning neighbor walked to the power station's door on drawn streets, as
//! `game/recordings/an-event/ask.sh walks` wrote it down.
//!
//! The walk, the hut's line he stands in and the departure are the crate's own, and the way he is given again is
//! `facts::StationWay`'s, as is the first way, which is compared too. Given from the recording: where a step was stopped,
//! the ways out, and what the hut sees from how far. A walk begins with the recorded first way.

use super::*;
use base::CellRect;
use base::hash::hash_text;
use facts::{BodyOwner, GateId, StationWay};
use ports::{DoorIn, HoldsGround, HutLines, InLine};

/// One of those that drive or leave, or an ability that does nothing.
struct Walks;

impl MakesTheOthers for Walks {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        crate::that_drive_or_leave::make_one_that_drives_or_leaves(kind, row).unwrap_or_else(|| {
            Box::new(crate::the_event::testing::Answers {
                kind: Some(kind),
                ..Default::default()
            })
        })
    }
}

/// Whoever stands in the hut's line before him.
const AHEAD: InLine = InLine::Event(EventId {
    seat: 9,
    filling: 1,
});

struct Walk<'a> {
    name: &'a str,
    first: Vec<Vec2>,
    /// Where the hut stands, how far off it is seen and how far off his line.
    hut: Option<(Vec2, f64, f64)>,
    someone_ahead: bool,
    lines: BTreeMap<&'a str, BTreeMap<i64, Vec<&'a str>>>,
}

impl<'a> Walk<'a> {
    fn at(&self, sort: &str, step: i64) -> Option<&Vec<&'a str>> {
        self.lines.get(sort).and_then(|lines| lines.get(&step))
    }
}

fn walks(text: &str) -> Vec<Walk<'_>> {
    let mut walks: Vec<Walk<'_>> = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "walk" {
            walks.push(Walk {
                name: words[1],
                first: drives::places(&words[2..]),
                hut: None,
                someone_ahead: false,
                lines: BTreeMap::new(),
            });
            continue;
        }
        let Some(walk) = walks.last_mut() else {
            continue;
        };
        match words[0] {
            "hut" => walk.hut = Some((place(words[1]), number(words[2]), number(words[3]))),
            "q" => walk.someone_ahead = true,
            sort => {
                let step = words[1].parse().expect("a step");
                (walk.lines.entry(sort).or_default()).insert(step, words[2..].to_vec());
            }
        }
    }
    walks
}

fn cells(words: &[&str]) -> Vec<base::Cell> {
    (words.iter())
        .map(|word| {
            let (x, y) = word.split_once(',').expect("a tile");
            base::Cell::new(x.parse().expect("across"), y.parse().expect("down"))
        })
        .collect()
}

fn differs(
    walk: &Walk<'_>,
    door: CellRect,
    sizes: &Rc<PictureSizes>,
    map: &[&str],
) -> Option<String> {
    let mut street = Street::drawn_and(map, |draft| {
        draft.lay_main_road(drives::MAIN);
        let faces = base::StreetId {
            junction: base::Cell::new(1, 0),
            runs_up: false,
        };
        draft.record_power_station(CellRect::new(1, 0, 2, 1), faces, door);
    });
    street.sizes = Rc::clone(sizes);
    let hut = GateId(1);
    if let Some((at, seen_from, within)) = walk.hut {
        street.huts.open_for_the_day(&[(hut, at)]);
        street.huts.huts_seen_from = seen_from;
        street.huts.huts_within = Some(within);
        if walk.someone_ahead {
            street.huts.join(hut, AHEAD);
        }
    }
    let row = street.row(|row| row.id() == "neighbor");
    let city = street.ground.city().expect("streets");
    let laid = StationWay::lay(city, ports::mover_for(&row)).first_way(city, walk.first[0]);
    if laid.places != walk.first || !laid.reaches_the_door {
        return Some(format!(
            "the first way is {:?}, was {:?}",
            laid.places, walk.first
        ));
    }
    let mut asked = asked(&row);
    asked.at = walk.first[0];
    asked.facing = Vec2::RIGHT;
    asked.route.clone_from(&walk.first);
    let mut event = street.make_with(&asked, &Walks);
    let way_in = DoorIn {
        door: walk.first[walk.first.len() - 1],
        inward: Vec2::UP,
        through: walk.hut.map(|_| hut),
    };
    street.tell(&mut event, &EventWord::GoInAt(way_in));
    let mut way = walk.first.clone();
    let mut sum = 0;
    let last = walk.lines["s"].keys().last().copied().unwrap_or(0);
    for step in 0..=last {
        if walk.at("r", step).is_some() {
            street.huts.leave(hut, AHEAD);
        }
        if let Some(tiles) = walk.at("z", step) {
            let owner = BodyOwner::Garbage(u32::try_from(step).expect("a step"));
            (street.ground.today).obstruct_tiles(owner, &cells(tiles), false);
        }
        if let Some(hers) = walk.at("h", step) {
            street.put_her(place(hers[0]));
            street.view = SeenGround::around(street.her.place);
        }
        street.ways.out = walk.at("x", step).map(|words| drives::places(words));
        (street.ways.stops_once).set(walk.at("m", step).map(|words| place(words[0])));
        event.mind_her(&street.her);
        let lands = AllThatLands {
            her: street.her.ground,
            her_velocity: Vec2::ZERO,
            decay_rate: 0.0,
            sensitivity: 1.0,
            total: 1.0,
            decay_taken: 0.0,
        };
        street.lands = Some(lands);
        street.around(|around| event.step(around, STEP));
        if let Some(given) = walk.at("g", step) {
            way = drives::places(given);
        }
        if event.core.path != way {
            return Some(format!(
                "step {step}: walks {:?}, was {way:?}",
                event.core.path.as_slice()
            ));
        }
        let mut state = said(&event, &street, &lands);
        state.push(u8::from(event.closes_on(&street.ground, &street.her)).to_string());
        sum = hash_text(&format!("{sum}{}", state.join(" ")));
        if let Some(old) = walk.at("s", step) {
            for (at, (new, old)) in state.iter().zip(&old[1..]).enumerate() {
                if !is_the_same(new, old) {
                    let name = if at < 20 { NAMES[at] } else { "closes on her" };
                    return Some(format!("step {step}: {name} is {new}, was {old}"));
                }
            }
            if cfg!(feature = "old-game-angles") && sum.to_string() != old[0] {
                return Some(format!("between the step before and step {step}"));
            }
        }
    }
    None
}

#[test]
fn the_neighbor_walks_to_the_stations_door_as_the_old_games_did() {
    let text = std::fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/tests/old_game/walks.txt"
    ))
    .expect("the old game's answers");
    let map = streets(&text);
    let station: Vec<i32> = (text.lines())
        .find_map(|line| line.strip_prefix("station "))
        .expect("the door")
        .split(' ')
        .map(|word| word.parse().expect("a whole number"))
        .collect();
    let door = CellRect::new(station[0], station[1], station[2], station[3]);
    let table = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let table = Json::parse(&std::fs::read_to_string(table).expect("the sizes")).expect("JSON");
    let sizes = Rc::new(PictureSizes::read(&table).expect("a whole table"));
    let walks = walks(&text);
    assert!(walks.len() >= 12, "there were {} walks", walks.len());
    let differ: Vec<String> = (walks.iter())
        .filter_map(|walk| {
            Some(format!(
                "{}: {}",
                walk.name,
                differs(walk, door, &sizes, &map)?
            ))
        })
        .collect();
    let (count, of) = (differ.len(), walks.len());
    assert!(
        differ.is_empty(),
        "{count} of {of} differ\n{}",
        differ.join("\n")
    );
}
