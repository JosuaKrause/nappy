//! A city day the old game had, laid out again for the comparisons with it: the city from its file and the day painted on
//! it by the same writers a dawn uses, held to what the old map then answered about its ground.

use base::{Cell, CitySizes, Json, OrderedMap, RunTrace, ShutLanes, StreetId, StreetLattice, Vec2};
use facts::{
    BodyOwner, CityMap, CityNow, CityState, ClosureKind, DawnWishes, HeldFor, Mover, RoadClosure,
    RoadDugUp, Today, WorldMap,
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

/// One city day: its ground as the old game had it.
#[derive(Clone)]
pub struct Day {
    pub map: CityMap,
    pub today: Today,
}

/// One set of the old game's answers: the small one beside the tests, or a large one a variable of the environment names.
#[derive(Clone, Copy)]
pub struct Answers {
    variable: &'static str,
    small: &'static str,
}

/// What `ask.sh` asks: what goes on beside the tasks.
pub const HAPPENINGS: Answers = Answers {
    variable: "OLD_GAME_ANSWERS",
    small: "tests/old_game/answers",
};

/// What `ask_dawns.sh` asks: what a dawn offers. Its small set keeps no city of its own.
pub const DAWNS: Answers = Answers {
    variable: "OLD_GAME_DAWNS",
    small: "tests/old_game/dawns",
};

/// What `ask_walks.sh` asks: a walk with each day's task. Its small set keeps no city of its own.
pub const WALKS: Answers = Answers {
    variable: "OLD_GAME_WALKS",
    small: "tests/old_game/walks",
};

impl Answers {
    fn folder(self) -> PathBuf {
        std::env::var_os(self.variable).map_or_else(
            || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join(self.small),
            PathBuf::from,
        )
    }

    pub fn text(self, name: &str) -> String {
        let path = self.folder().join(name);
        std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
    }

    pub fn json(self, name: &str) -> Json {
        Json::parse(&self.text(name)).unwrap_or_else(|why| panic!("{name}: {why:?}"))
    }

    /// The city of `seed`, whose file stands in this set or, for a small set without one, beside the happenings'.
    pub fn city(self, seed: i64, sizes: &str) -> CityMap {
        let name = format!("city-{seed}.json");
        let set = if self.folder().join(&name).exists() {
            self
        } else {
            HAPPENINGS
        };
        city_of(&set.json(&name), seed, sizes)
    }
}

pub fn list<'a>(value: &'a Json, name: &str) -> &'a [Json] {
    value
        .get(name)
        .and_then(Json::as_list)
        .unwrap_or_else(|| panic!("no list {name:?}"))
}

pub fn whole(value: &Json) -> i64 {
    value.as_f64().expect("a whole number") as i64
}

fn cell(value: &Json) -> Cell {
    let parts = value.as_list().expect("a tile");
    Cell::new(whole(&parts[0]) as i32, whole(&parts[1]) as i32)
}

pub fn cells(value: &Json) -> Vec<Cell> {
    value.as_list().expect("tiles").iter().map(cell).collect()
}

/// A number written by its bits.
pub fn bits(value: &Json) -> f64 {
    let digits = value.as_str().expect("bits");
    f64::from_bits(u64::from_str_radix(digits, 16).expect("sixteen hexadecimal digits"))
}

pub fn place(value: &Json) -> Vec2 {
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

fn city_of(file: &Json, seed: i64, sizes: &str) -> CityMap {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| sizes == "uneven")
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let value = file.get("value").expect("a file holds a value");
    CityMap::of_a_file(value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why))
}

/// The day of `ground` as the city is at its dawn: its blocks moved on and its calm and fence chosen, the ground types
/// held to the old map's.
pub fn repainted(map: &CityMap, ground: &Json, day: i64, label: &str) -> Today {
    let mut state = CityState::new();
    state.restore(ground.get("state").expect("the blocks"));
    state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    let mut today = Today::new(map);
    let fenced_act = whole(ground.get("fenced_act").expect("the fence's act"));
    let fenced = ground.get("fenced").expect("the fence");
    let wishes = DawnWishes {
        spent_calm: cells(ground.get("spent").expect("the calm used up")),
        fenced: (*fenced != Json::Null).then(|| (cell(fenced), fenced_act)),
        act: whole(ground.get("act").expect("the act")),
        day,
    };
    today.repaint(map, &state, &wishes, &mut RunTrace::new());

    let now = CityNow { map, today: &today };
    let mut types = map.laid_tiles().to_vec();
    for change in list(ground, "changed") {
        let change = cell(change);
        types[change.x as usize] = change.y as u8;
    }
    assert!(now.tile_types() == types, "{label}: the ground types");
    today
}

pub fn laid(seed: i64, day: i64, sizes: &str) -> Day {
    let label = format!("{seed} {day}");
    let map = HAPPENINGS.city(seed, sizes);
    let ground = HAPPENINGS.json(&format!("{seed}-{day}-ground.json"));
    let lattice = map.lattice().clone();
    let mut today = repainted(&map, &ground, day, &label);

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

    Day { map, today }
}
