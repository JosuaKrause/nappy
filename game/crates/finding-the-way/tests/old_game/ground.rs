//! The city days the old game asked about, laid out again: the city from its file, the day painted on it by the same
//! writers a dawn uses, and every body the old game had standing. What the old map then answered about its ground is
//! held first, so that a question that differs is the part's and not the ground's.

use base::{
    Cell, CellRect, CitySizes, Json, OrderedMap, RunTrace, ShutLanes, StreetId, StreetLattice, Vec2,
};
use facts::{
    BodyOwner, CityMap, CityNow, CityState, ClosureKind, DawnWishes, HeldFor, Mover, RoadClosure,
    RoadDugUp, SitingRegion, Today, WorldMap,
};
use rows::street_filling::roadworks;
use std::path::PathBuf;

/// What a city asks of its sizes whose streets have tiles of another size than its blocks: `UNEVEN` of the script
/// `game/recordings/facts/city_file.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

/// One city day: its ground as the old game had it, and the lists a question draws places by.
#[derive(Clone)]
pub struct Day {
    pub label: String,
    pub map: CityMap,
    pub today: Today,
    pub region: SitingRegion,
    /// Her way: where she is and how she goes there.
    pub walk: Vec<(Vec2, Vec2)>,
    pub bodies: Vec<Cell>,
    pub closed: Vec<Cell>,
    pub soft: Vec<Cell>,
    pub walled: Vec<CellRect>,
}

impl Day {
    pub fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
}

pub fn bytes(name: &str) -> Vec<u8> {
    let path = std::env::var_os("OLD_GAME_ANSWERS")
        .map_or_else(
            || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
            PathBuf::from,
        )
        .join(name);
    std::fs::read(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

fn text(name: &str) -> String {
    String::from_utf8(bytes(name)).unwrap_or_else(|why| panic!("{name}: {why}"))
}

fn json(name: &str) -> Json {
    Json::parse(&text(name)).unwrap_or_else(|why| panic!("{name}: {why:?}"))
}

/// The days that `days.list` names: a line is a seed, a day and the word for the city's sizes.
pub fn days() -> Vec<Day> {
    text("days.list")
        .lines()
        .map(|line| {
            let words: Vec<&str> = line.split(' ').collect();
            let [seed, day, sizes] = words[..] else {
                panic!("a seed, a day and its sizes: {line:?}");
            };
            let seed = seed.parse().expect("a seed is a number");
            let day = day.parse().expect("a day is a number");
            laid(seed, day, sizes)
        })
        .collect()
}

fn list<'a>(value: &'a Json, name: &str) -> &'a [Json] {
    value
        .get(name)
        .and_then(Json::as_list)
        .unwrap_or_else(|| panic!("no list {name:?}"))
}

fn whole(value: &Json) -> i64 {
    value.as_f64().expect("a whole number") as i64
}

fn cell(value: &Json) -> Cell {
    let parts = value.as_list().expect("a tile");
    Cell::new(whole(&parts[0]) as i32, whole(&parts[1]) as i32)
}

fn cells(value: &Json) -> Vec<Cell> {
    value.as_list().expect("tiles").iter().map(cell).collect()
}

fn rect(value: &Json) -> CellRect {
    let parts = value.as_list().expect("a rect of tiles");
    let number = |at: usize| whole(&parts[at]) as i32;
    CellRect::new(number(0), number(1), number(2), number(3))
}

/// A number written by its bits.
fn bits(value: &Json) -> f64 {
    let digits = value.as_str().expect("bits");
    f64::from_bits(u64::from_str_radix(digits, 16).expect("sixteen hexadecimal digits"))
}

fn place(value: &Json) -> Vec2 {
    let parts = value.as_list().expect("a place");
    Vec2::new(bits(&parts[0]), bits(&parts[1]))
}

fn street(value: &Json) -> StreetId {
    let parts = value.as_list().expect("a street");
    StreetId {
        junction: Cell::new(whole(&parts[0]) as i32, whole(&parts[1]) as i32),
        runs_up: whole(&parts[2]) == 1,
    }
}

fn closure_kind(name: &str) -> ClosureKind {
    match name {
        "ROADWORKS" => ClosureKind::Roadworks,
        "FALLEN_TREE" => ClosureKind::FallenTree,
        "CRASH" => ClosureKind::Crash,
        "CORDON" => ClosureKind::Cordon,
        "RUBBLE" => ClosureKind::Rubble,
        "CRANE" => ClosureKind::Crane,
        _ => panic!("no closure {name:?}"),
    }
}

/// The same tiles, in any order.
fn same(mut one: Vec<Cell>, mut other: Vec<Cell>, what: &str, label: &str) {
    one.sort_unstable_by_key(|tile| (tile.x, tile.y));
    other.sort_unstable_by_key(|tile| (tile.x, tile.y));
    assert_eq!(one, other, "{label}: {what}");
}

fn laid(seed: i64, day: i64, sizes: &str) -> Day {
    let label = format!("{seed} {day}");
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| sizes == "uneven")
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let file = json(&format!("city-{seed}.json"));
    let value = file.get("value").expect("a file holds a value");
    let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
    let ground = json(&format!("ground-{seed}-{day}.json"));

    let mut state = CityState::new();
    state.restore(ground.get("state").expect("the blocks"));
    state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    let mut today = Today::new(&map);
    let fenced_act = whole(ground.get("fenced_act").expect("the fence's act"));
    let fenced = ground.get("fenced").expect("the fence");
    let wishes = DawnWishes {
        spent_calm: cells(ground.get("spent").expect("the calm used up")),
        fenced: (*fenced != Json::Null).then(|| (cell(fenced), fenced_act)),
        act: whole(ground.get("act").expect("the act")),
        day,
    };
    today.repaint(&map, &state, &wishes, &mut RunTrace::new());

    for held in list(&ground, "held") {
        let pair = held.as_list().expect("a street and its reasons");
        let mask = whole(&pair[1]);
        // The reasons in the order of their bits, as the old mask has them.
        let reasons = [
            HeldFor::Closure,
            HeldFor::Wall,
            HeldFor::Door,
            HeldFor::Home,
            HeldFor::Seal,
            HeldFor::Noise,
        ];
        for (bit, why) in reasons.into_iter().enumerate() {
            if mask & (1 << bit) != 0 {
                today.hold_segment(street(&pair[0]), why);
            }
        }
    }
    let soft = cells(ground.get("soft").expect("the soft seals"));
    for &tile in &soft {
        today.seal_soft_tile(tile);
    }
    let closures: Vec<RoadClosure> = list(&ground, "closures")
        .iter()
        .map(|closure| {
            let pair = closure.as_list().expect("a kind and a street");
            let key = street(&pair[1]);
            let segment = map
                .street_network()
                .by_key(key)
                .expect("a street of the city");
            let kind = closure_kind(pair[0].as_str().expect("a kind"));
            RoadClosure::of_a_street(kind, *segment)
        })
        .collect();
    let dug: Vec<RoadDugUp> = list(&ground, "dug")
        .iter()
        // Which picture and where it stands change nothing of the ground it takes.
        .map(|tiles| RoadDugUp::new(roadworks(true), Vec2::ZERO, &cells(tiles)))
        .collect();
    today.close_streets(&map, &closures, &dug);
    for (number, body) in list(&ground, "bodies").iter().enumerate() {
        let parts = body.as_list().expect("a body");
        let owner = BodyOwner::Garbage(number as u32);
        let tiles = cells(&parts[1]);
        if parts[0].as_bool().expect("whether it gives way") {
            today.obstruct_tiles(owner, &tiles, true);
        } else {
            // The lanes of a road are not asked about: no mover of these questions is stopped by them.
            let mut lanes = ShutLanes::new(&lattice);
            lanes.shut_to_walkers(&cells(&parts[2]));
            today.obstruct_body(owner, &tiles, &lanes);
        }
    }

    // The ground as the old map had it, or no question would be about the same ground.
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let mut types = map.laid_tiles().to_vec();
    for change in list(&ground, "changed") {
        let change = cell(change);
        types[change.x as usize] = change.y as u8;
    }
    assert!(now.tile_types() == types, "{label}: the ground types");
    let closed = cells(ground.get("closed").expect("the closed tiles"));
    same(
        today.closed_tile_set().iter().copied().collect(),
        closed.clone(),
        "the closed ground",
        &label,
    );
    let shut_to = |layer: i64| -> Vec<Cell> { now.tiles_shut_to(layer).iter().copied().collect() };
    let bodies = cells(ground.get("body_tiles").expect("the bodies"));
    same(shut_to(Mover::BODIES), bodies.clone(), "the bodies", &label);
    same(
        shut_to(Mover::BODIES_THAT_STAY),
        cells(ground.get("staying").expect("the bodies that stay")),
        "the bodies that stay",
        &label,
    );
    for tile in cells(ground.get("walker_ground").expect("the walkers' ground")) {
        assert!(
            !now.passable(tile, Mover::of(Mover::WALKER_GROUND)),
            "{label}: the walkers' ground at {tile:?}"
        );
    }

    let walled: Vec<CellRect> = list(&ground, "walled").iter().map(rect).collect();
    let discs = list(&ground, "discs")
        .iter()
        .map(|disc| {
            let pair = disc.as_list().expect("a disc");
            base::Disc::new(place(&pair[0]), bits(&pair[1]))
        })
        .collect();
    let walk = list(&ground, "walk")
        .iter()
        .map(|step| {
            let pair = step.as_list().expect("a step of her walk");
            (place(&pair[0]), place(&pair[1]))
        })
        .collect();
    Day {
        region: SitingRegion {
            walled_alleys: walled.clone(),
            discs,
        },
        label,
        map,
        today,
        walk,
        bodies,
        closed,
        soft,
        walled,
    }
}
