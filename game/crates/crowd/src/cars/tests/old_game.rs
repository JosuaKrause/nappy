//! Cars held to the old game's, to the bit, at every step. `game/recordings/crowd/cars.gd` says what a file holds.
//!
//! **It goes through the keeper's whole step**, and not through a car alone: what a car waits for is decided between the
//! cars (who is ahead in the lane, whose the junction is), and the walkers it stops for step beside it.
//!
//! `OLD_GAME_DRIVES` names the folder of a larger set, and `ONLY` the runs whose name begins so.

use crate::cars::Arcs;
use crate::keeper::{DayOfTheCrowd, Keeper};
use crate::walkers::{Curbs, Huts, Kit};
use base::{
    Cell, CitySizes, Json, OrderedMap, Random, Rect, StreetId, StreetLattice, Vec2, tuning,
};
use facts::{
    CityMap, CityNow, CityState, ClosureKind, DawnWishes, GateId, GateState, Gates, HeldFor, Moves,
    RoadClosure, RoadDugUp, Today, TrafficSignals,
};
use ports::{
    AroundTheCrowd, Crowd, CrowdId, CrowdView, FakePastHer, FakeWays, HutLines, LaneBodyNow,
};
use rows::{EventCatalogue, PictureSizes};
use std::path::PathBuf;
use std::rc::Rc;

const STEP: f64 = 1.0 / 30.0;
/// The picture's size, and how far beyond it anything is drawn.
const SHOWN: Vec2 = Vec2 { x: 640.0, y: 360.0 };
const MARGIN: f64 = 64.0;

/// The sizes of an uneven city, as `UNEVEN` of `game/recordings/facts/city_file.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

fn beside_the_crate(path: &str) -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join(path)
}

fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_DRIVES")
        .map_or_else(|| beside_the_crate("src/cars/tests/drives"), PathBuf::from)
}

fn json(path: &str) -> Json {
    let text = std::fs::read_to_string(beside_the_crate(path)).expect("a file of the old game");
    Json::parse(&text).expect("it is JSON")
}

/// The city of a run, from the files of `facts`, which has it for every proof that begins with a made city, or from beside
/// the runs.
fn city(seed: i64) -> CityMap {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| seed % 3 == 2)
        .map(|(name, size)| ((*name).to_owned(), (*size).to_owned()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let name = format!("city-{seed}.json");
    let of_facts = beside_the_crate("../facts/tests/old_game/answers").join(&name);
    let text = std::fs::read_to_string(of_facts)
        .or_else(|_| std::fs::read_to_string(folder().join(&name)))
        .expect("a city of the old game");
    let file = Json::parse(&text).expect("it is JSON");
    let value = file.get("value").expect("a city's file has a value");
    CityMap::of_a_file(value, &lattice, &lattice.ground_rule()).expect("a city")
}

struct Read {
    bytes: Vec<u8>,
    at: usize,
}

impl Read {
    fn take<const N: usize>(&mut self) -> [u8; N] {
        let found = &self.bytes[self.at..self.at + N];
        self.at += N;
        found.try_into().expect("so many bytes")
    }
    fn whole(&mut self) -> i64 {
        i64::from_le_bytes(self.take())
    }
    fn count(&mut self) -> usize {
        usize::try_from(self.whole()).expect("a count")
    }
    fn small(&mut self) -> u32 {
        u32::try_from(self.whole()).expect("a small number")
    }
    fn yes(&mut self) -> bool {
        self.take::<1>()[0] != 0
    }
    fn number(&mut self) -> f64 {
        f64::from_le_bytes(self.take())
    }
    fn place(&mut self) -> Vec2 {
        let x = f32::from_le_bytes(self.take());
        let y = f32::from_le_bytes(self.take());
        Vec2 { x, y }
    }
    fn cell(&mut self) -> Cell {
        let x = i32::from_le_bytes(self.take());
        Cell::new(x, i32::from_le_bytes(self.take()))
    }
    fn cells(&mut self) -> Vec<Cell> {
        (0..self.count()).map(|_| self.cell()).collect()
    }
    fn street(&mut self) -> StreetId {
        let x = i32::try_from(self.whole()).expect("a junction");
        let y = i32::try_from(self.whole()).expect("a junction");
        StreetId {
            junction: Cell::new(x, y),
            runs_up: self.whole() == 1,
        }
    }
}

/// What is written of a body after a step, its bytes as the old game writes them.
#[derive(Default)]
struct Written(Vec<u8>);

impl Written {
    fn whole(&mut self, value: i64) {
        self.0.extend(value.to_le_bytes());
    }
    fn yes(&mut self, value: bool) {
        self.0.push(u8::from(value));
    }
    fn number(&mut self, value: f64) {
        self.0.extend(value.to_le_bytes());
    }
    fn place(&mut self, value: Vec2) {
        self.0.extend(value.x.to_le_bytes());
        self.0.extend(value.y.to_le_bytes());
    }
    fn cell(&mut self, value: Cell) {
        self.0.extend(value.x.to_le_bytes());
        self.0.extend(value.y.to_le_bytes());
    }
    /// All of it made one number, as `_in_one()` of `walks.gd` makes it.
    fn in_one(mut self) -> i64 {
        while self.0.len() % 8 != 0 {
            self.0.push(0);
        }
        let (words, _) = self.0.as_chunks();
        words
            .iter()
            .fold(1_469_598_103_934_665_603, |made: i64, word| {
                let made = (made ^ i64::from_le_bytes(*word)).wrapping_mul(1_099_511_628_211);
                made ^ ((made >> 29) & 0x7_ffff_ffff)
            })
    }
}

/// The ground of the day as the old game's dawn left it.
fn ground(read: &mut Read, map: &CityMap, day: i64) -> Today {
    const KINDS: [ClosureKind; 7] = [
        ClosureKind::Roadworks,
        ClosureKind::FallenTree,
        ClosureKind::Crash,
        ClosureKind::Cordon,
        ClosureKind::Rubble,
        ClosureKind::Park,
        ClosureKind::Crane,
    ];
    const REASONS: [HeldFor; 6] = [
        HeldFor::Closure,
        HeldFor::Wall,
        HeldFor::Door,
        HeldFor::Home,
        HeldFor::Seal,
        HeldFor::Noise,
    ];
    let mut today = Today::new(map);
    let mut state = CityState::new();
    let mut trace = base::RunTrace::default();
    state.begin_day(map.plans_by_block(), day, &mut trace);
    let wishes = DawnWishes {
        act: tuning::act_for_day(day),
        day,
        ..DawnWishes::default()
    };
    today.repaint(map, &state, &wishes, &mut trace);
    let _tiles = read.whole();
    let mut closures = Vec::new();
    for _ in 0..read.count() {
        let kind = KINDS[read.count()];
        if kind != ClosureKind::Park {
            let street = map.street_network().by_key(read.street());
            closures.push(RoadClosure::of_a_street(kind, *street.expect("a street")));
        }
    }
    let dug_up: Vec<RoadDugUp> = (0..read.count())
        .map(|_| {
            let row = rows::street_filling::roadworks(true);
            RoadDugUp::new(row, Vec2::ZERO, &read.cells())
        })
        .collect();
    today.close_streets(map, &closures, &dug_up);
    let closed = read.cells();
    assert!(closed.iter().all(|tile| today.is_closed(*tile)));
    for _ in 0..read.count() {
        let (street, reasons) = (read.street(), read.whole());
        for (bit, why) in REASONS.into_iter().enumerate() {
            if reasons & (1 << bit) != 0 {
                today.hold_segment(street, why);
            }
        }
    }
    for tile in read.cells() {
        today.seal_soft_tile(tile);
    }
    let bodies = read.count();
    assert_eq!(bodies, 0, "a day with no events has no bodies");
    today
}

fn view_at(at: Vec2) -> CrowdView {
    let shown = Rect::at(at - SHOWN * 0.5, SHOWN);
    let across = Vec2::new(SHOWN.x(), SHOWN.x());
    CrowdView {
        drawn: shown.grow(MARGIN),
        shown,
        square: Rect::at(at - across * 0.5, across),
    }
}

/// A car after a step.
#[derive(Debug)]
struct Driven {
    place: Vec2,
    lane: i64,
    speed: f64,
    velocity: Vec2,
    gap_ahead: f64,
    leader_speed: f64,
    junction_hold: f64,
    gate_hold: f64,
    waits_for_people: bool,
    has_its_turn: bool,
    has_stood: f64,
    box_held: (Cell, i64),
    turn: Option<Turning>,
}

#[derive(Debug)]
struct Turning {
    junction: Cell,
    onto: i64,
    length: f64,
    covered: f64,
    run_up: f64,
}

impl Driven {
    fn of(now: &LaneBodyNow) -> Self {
        let nowhere = Cell::new(-1, -1);
        Self {
            place: now.place,
            lane: i64::from(now.lane.0),
            speed: now.speed,
            velocity: now.velocity,
            gap_ahead: now.gap_ahead,
            leader_speed: now.leader_speed,
            junction_hold: now.junction_hold,
            gate_hold: now.gate_hold,
            waits_for_people: now.waits_for_people,
            has_its_turn: now.has_its_turn,
            has_stood: now.has_stood,
            box_held: now
                .box_held
                .map_or((nowhere, 0), |(at, arms)| (at, i64::from(arms))),
            turn: now.turn.map(|turn| Turning {
                junction: turn.junction,
                onto: i64::from(turn.exit_lane.0),
                length: turn.length,
                covered: turn.covered,
                run_up: now.run_up,
            }),
        }
    }
    fn read(read: &mut Read) -> Self {
        Self {
            place: read.place(),
            lane: read.whole(),
            speed: read.number(),
            velocity: read.place(),
            gap_ahead: read.number(),
            leader_speed: read.number(),
            junction_hold: read.number(),
            gate_hold: read.number(),
            waits_for_people: read.yes(),
            has_its_turn: read.yes(),
            has_stood: read.number(),
            box_held: (read.cell(), read.whole()),
            turn: read.yes().then(|| Turning {
                junction: read.cell(),
                onto: read.whole(),
                length: read.number(),
                covered: read.number(),
                run_up: read.number(),
            }),
        }
    }
    fn write(&self, to: &mut Written) {
        to.place(self.place);
        to.whole(self.lane);
        to.number(self.speed);
        to.place(self.velocity);
        to.number(self.gap_ahead);
        to.number(self.leader_speed);
        to.number(self.junction_hold);
        to.number(self.gate_hold);
        to.yes(self.waits_for_people);
        to.yes(self.has_its_turn);
        to.number(self.has_stood);
        to.cell(self.box_held.0);
        to.whole(self.box_held.1);
        to.yes(self.turn.is_some());
        if let Some(turn) = &self.turn {
            to.cell(turn.junction);
            to.whole(turn.onto);
            to.number(turn.length);
            to.number(turn.covered);
            to.number(turn.run_up);
        }
    }
    fn bytes(&self) -> Vec<u8> {
        let mut to = Written::default();
        self.write(&mut to);
        to.0
    }
}

/// What differs of the crowd after a step, the walkers named only where no car differs.
fn compare(read: &mut Read, bodies: &[&LaneBodyNow], has_all: bool) -> Result<(), String> {
    let (mut on_foot, mut all) = (Written::default(), Written::default());
    let their_walkers = read.whole();
    let mut wrong = None;
    for now in bodies {
        match now.id {
            CrowdId::Walker(_) => {
                on_foot.place(now.place);
                on_foot.whole(i64::from(now.lane.0));
                on_foot.number(now.speed);
            }
            CrowdId::Car(car) => {
                let ours = Driven::of(now);
                if has_all {
                    let theirs = Driven::read(read);
                    if wrong.is_none() && ours.bytes() != theirs.bytes() {
                        wrong = Some(format!("{car:?}\n ours   {ours:?}\n theirs {theirs:?}"));
                    }
                }
                ours.write(&mut all);
            }
        }
    }
    let walkers_differ = on_foot.in_one() != their_walkers;
    if let Some(wrong) = wrong {
        let too = if walkers_differ {
            " (walkers differ too)"
        } else {
            ""
        };
        return Err(format!("{wrong}{too}"));
    }
    if !has_all && all.in_one() != read.whole() {
        let too = if walkers_differ {
            " nor the walkers"
        } else {
            ""
        };
        return Err(format!("the cars are not the old game's{too}"));
    }
    if walkers_differ {
        return Err("the walkers are not the old game's, the cars are".to_owned());
    }
    Ok(())
}

/// One run of the old game beside ours. What differs first is said, by the step and the car.
fn holds_to(name: &str) -> Result<(), String> {
    let bytes = std::fs::read(folder().join(format!("{name}.drive"))).expect("a run");
    let read = &mut Read { bytes, at: 0 };
    let (seed, day, steps) = (read.whole(), read.whole(), read.count());
    let has_all = read.yes();
    let map = city(seed);
    let today = ground(read, &map, day);
    let doors: Vec<(GateId, Vec2)> = (0..read.small())
        .map(|number| (GateId(number), read.place()))
        .collect();
    let mut gates = Gates::default();
    for _ in 0..read.count() {
        let at = read.place();
        gates.add(GateState::new(at, read.yes()));
    }
    let sizes = PictureSizes::read(&json("../rows/data/picture_sizes.json")).expect("the sizes");
    let kit = Kit::new(&map, &sizes);
    let lattice = Rc::new(map.lattice().clone());
    let catalogue = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let boom = catalogue.by_id("checkpoint_gate").expect("a boom");
    let mut keeper = Keeper::new(
        &map,
        boom,
        Curbs::new(&map, kit.curb_grounds()),
        Box::new(kit.places_of_cars()),
    );
    let mut huts = Huts::new(map.lattice());
    let (mut moves, mut lights) = (Moves::default(), TrafficSignals::new(&map));
    let (past_her, ways, turns) = (
        FakePastHer::default(),
        FakeWays::default(),
        Arcs::new(&lattice),
    );

    let mut at = read.place();
    let mut draws = Random::new(read.whole());
    let of_the_day = DayOfTheCrowd {
        day,
        focus: Some(at),
        is_empty: false,
        is_city_view: false,
        walkers_uniformly: false,
        walkers_by: read.number(),
        cars_by: read.number(),
    };
    let (walkers, cars) = (read.count(), read.count());
    for step in 0..=steps {
        if step > 0 {
            at = read.place();
        }
        let view = view_at(at);
        let mut around = AroundTheCrowd {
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
            focus: Some(&at),
            shot: None,
            lands: None,
            makes: &kit,
        };
        if step == 0 {
            keeper.start_day(&mut around, None, &of_the_day, &mut draws);
            // The day's doors are asked of its plan, which a run holds by its huts alone.
            huts.open_for_the_day(&doors);
            assert_eq!(keeper.bodies().len(), walkers + cars);
        } else {
            keeper.step(&mut around, None, STEP, &mut Vec::new(), &mut Vec::new());
        }
        compare(read, &keeper.bodies(), has_all)
            .map_err(|why| format!("{name}, step {step}: {why}"))?;
    }
    assert_eq!(read.at, read.bytes.len(), "{name} is read to its end");
    Ok(())
}

#[test]
fn cars_drive_as_in_the_old_game() {
    let only = std::env::var("ONLY").unwrap_or_default();
    let mut names: Vec<String> = std::fs::read_dir(folder())
        .expect("the folder of the runs")
        .filter_map(|file| {
            let name = file.ok()?.file_name().into_string().ok()?;
            Some(name.strip_suffix(".drive")?.to_owned())
        })
        .filter(|name| name.starts_with(&only))
        .collect();
    names.sort();
    assert!(!names.is_empty(), "no run to hold to");
    let wrong: Vec<String> = names
        .iter()
        .filter_map(|name| holds_to(name).err())
        .collect();
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
