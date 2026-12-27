//! Walkers held to the old game's, to the bit, at every step. `game/recordings/crowd/walks.gd` says what a file holds.
//!
//! **It stands beside the body and not in `tests/`** since it reads the state of a body's draws, which nobody else may
//! ask for: one draw more or less shows there at the step it is made, and in his place only much later.
//!
//! `OLD_GAME_WALKS` names the folder of a larger set.

use super::super::Body;
use crate::walkers::{ClearGround, Curbs, Field, Huts, Kit, Walker};
use base::{Cell, CitySizes, Json, OrderedMap, Rect, StreetId, StreetLattice, Vec2, tuning};
use facts::{
    AuthoredScene, BodyOwner, CityDraft, CityMap, CityNow, CityState, ClosureKind, DawnWishes,
    GateId, HeldFor, MoveId, MoveProposal, Moves, RoadClosure, RoadDugUp, RoadShare, Stretch,
    Today, TrafficSignals,
};
use ports::{
    ClearRuns, CrowdBody, CrowdField, CrowdId, CrowdView, CurbLines, FakeField, FakePastHer,
    FakeWays, HutLines, LaneBodyNow, LaneKey, RoadBefore, Seat, SetDown, Streets, Traffic,
    WalkOver, WalkerId,
};
use std::cell::RefCell;
use std::collections::VecDeque;
use std::path::PathBuf;
use std::rc::Rc;

const STEP: f64 = 1.0 / 30.0;
/// The picture's size, and how far beyond it anything is drawn.
const SHOWN: Vec2 = Vec2 { x: 640.0, y: 360.0 };
const MARGIN: f64 = 64.0;
/// The body `walks.gd` stands on the street before some walkers and takes away.
const THE_BODY: BodyOwner = BodyOwner::Garbage(1 << 20);

/// The sizes of an uneven city, as `UNEVEN` of `game/recordings/facts/city_file.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_WALKS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("src/walkers/body/tests/walks"),
        PathBuf::from,
    )
}

fn walk(name: &str) -> Option<Read> {
    let bytes = std::fs::read(folder().join(format!("{name}.walk"))).ok()?;
    Some(Read { bytes, at: 0 })
}

/// The city a walk is in, from the files of `facts`, which has it for every proof that begins with a made city.
/// Cut to `stretch` where that holds any tile, as a task's scene is.
fn city(seed: i64, stretch: &[Cell]) -> CityMap {
    let folder = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../facts/tests/old_game/answers");
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| seed % 3 == 2)
        .map(|(name, size)| ((*name).to_owned(), (*size).to_owned()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let text = std::fs::read_to_string(folder.join(format!("city-{seed}.json"))).expect("a city");
    let file = Json::parse(&text).expect("a city's file");
    let value = file.get("value").expect("a city's file has a value");
    let mut draft = CityDraft::of_a_file(value, &lattice, &lattice.ground_rule()).expect("a city");
    if !stretch.is_empty() {
        let tiles = stretch
            .iter()
            .map(|tile| (*tile, draft.so_far().tile_at(*tile)))
            .collect();
        draft.lay_a_scene(AuthoredScene {
            stretch: Some(Stretch {
                tiles,
                ..Stretch::default()
            }),
            ..AuthoredScene::default()
        });
    }
    draft.finish()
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

/// What is written of a walker after a step, or of a question, its bytes as the old game writes them.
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
        let (words, _) = self.0.as_chunks::<8>();
        words
            .iter()
            .fold(1_469_598_103_934_665_603, |made: i64, word| {
                let made = (made ^ i64::from_le_bytes(*word)).wrapping_mul(1_099_511_628_211);
                made ^ ((made >> 29) & 0x7_ffff_ffff)
            })
    }
}

/// What somebody hands in who looks for a gap.
#[derive(Clone, Debug)]
pub(super) struct Question {
    junction: Cell,
    road: i64,
    line: f64,
    place: Vec2,
    pace: f64,
    pub(super) has_waited: f64,
    going: Vec2,
}

impl Question {
    fn of(over: &WalkOver) -> Self {
        Self {
            junction: over.junction,
            road: i64::from(over.road),
            line: over.line,
            place: over.place,
            pace: over.pace,
            has_waited: over.has_waited,
            going: over.going,
        }
    }
    fn read(read: &mut Read) -> Self {
        Self {
            junction: read.cell(),
            road: read.whole(),
            line: read.number(),
            place: read.place(),
            pace: read.number(),
            has_waited: read.number(),
            going: read.place(),
        }
    }
    fn write(&self, to: &mut Written) {
        to.cell(self.junction);
        to.whole(self.road);
        to.number(self.line);
        to.place(self.place);
        to.number(self.pace);
        to.number(self.has_waited);
        to.place(self.going);
    }
    fn bytes(&self) -> Vec<u8> {
        let mut to = Written::default();
        self.write(&mut to);
        to.0
    }
}

/// The cars as the old game had them: whether each who looked for a gap found one, and who stands before a car.
#[derive(Default)]
pub(super) struct TheirCars {
    answers: RefCell<VecDeque<(WalkerId, bool)>>,
    pub(super) asked: RefCell<Vec<(WalkerId, Question)>>,
    before_a_car: Vec<WalkerId>,
}

impl Traffic for TheirCars {
    fn rebuild(&mut self, _: &[LaneBodyNow]) {}
    fn sees(&mut self, _: &LaneBodyNow) {}
    fn a_step_goes_by(&mut self) {}
    fn empty(&mut self) {}
    fn room_ahead(&self, _: LaneKey, _: f64) -> Option<f64> {
        unreachable!("a walker asks for no lane of the cars")
    }
    fn has_room_at(&self, _: LaneKey, _: f64, _: f64) -> bool {
        unreachable!("a walker asks for no lane of the cars")
    }
    fn rearmost(&self, _: LaneKey) -> Option<f64> {
        unreachable!("a walker asks for no lane of the cars")
    }
    fn claim(&mut self, _: LaneKey, _: f64) {}
    fn give_back(&mut self, _: LaneKey, _: f64) {}
    fn rebuild_boxes(&mut self, _: &[(Cell, u8)]) {}
    fn hold_box(&mut self, _: Cell, _: u8) {}
    fn is_held_across(&self, _: Cell, _: u8) -> bool {
        unreachable!("a walker holds no box")
    }
    /// The next answer of the old game, whoever asks: who asked is compared after the step.
    fn has_a_gap(&mut self, over: &WalkOver, _: &TrafficSignals, _: &RoadShare) -> bool {
        self.asked.borrow_mut().push((over.who, Question::of(over)));
        let next = self.answers.borrow_mut().pop_front();
        next.is_some_and(|(_, found)| found)
    }
    fn sets_out(&mut self, _: &WalkOver) {}
    fn leaves(&mut self, _: WalkerId) {}
    fn walked_over(&self) -> Vec<(Cell, bool)> {
        Vec::new()
    }
    fn road_before(&mut self, _: ports::CarId) -> RoadBefore {
        unreachable!("there is no car")
    }
    fn stands_before_a_car(&self, who: WalkerId) -> bool {
        self.before_a_car.contains(&who)
    }
    fn told_to_stand(&mut self) -> Vec<WalkerId> {
        Vec::new()
    }
    fn hold_entries(&mut self, _: Option<ports::HeldGround>) {}
    fn let_entries_in(&mut self) {}
    fn holds_every_entry(&self) -> bool {
        false
    }
    fn holds_the_entry_at(&self, _: Vec2) -> bool {
        false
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
    let tiles: String = CityNow { map, today: &today }
        .tile_types()
        .iter()
        .map(|tile| format!("{tile:02x}"))
        .collect();
    assert_eq!(base::hash::hash_text(&tiles), read.whole(), "the tiles");
    let mut closures = Vec::new();
    for _ in 0..read.count() {
        let kind = KINDS[read.count()];
        if kind != ClosureKind::Park {
            let street = map.street_network().by_key(read.street());
            let street = *street.expect("a street");
            closures.push(RoadClosure::of_a_street(kind, street));
        }
    }
    let dug_up: Vec<RoadDugUp> = (0..read.count())
        .map(|_| {
            RoadDugUp::new(
                rows::street_filling::roadworks(true),
                Vec2::ZERO,
                &read.cells(),
            )
        })
        .collect();
    today.close_streets(map, &closures, &dug_up);
    let closed = read.cells();
    let same = closed.iter().all(|tile| today.is_closed(*tile));
    assert!(same && today.closed_tile_set().iter().count() == closed.len());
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
    for owner in 0..read.small() {
        let owner = BodyOwner::Garbage(owner);
        let gives_way = read.yes();
        let tiles = read.cells();
        // The lanes it shuts to the cars, up and across, which no walker asks for, and those to walkers.
        let (_, _, walkers) = (read.cells(), read.cells(), read.cells());
        let mut lanes = base::ShutLanes::new(map.lattice());
        lanes.shut_to_walkers(&walkers);
        if gives_way {
            today.obstruct_tiles(owner, &tiles, true);
        } else {
            today.obstruct_body(owner, &tiles, &lanes);
        }
    }
    today
}

/// The figures of this step, each where it is now.
fn move_the_figures(read: &mut Read, moves: &mut Moves, figures: &mut Vec<(i64, MoveId)>) {
    for _ in 0..read.count() {
        let which = read.whole();
        let place = read.place();
        let radius = read.number();
        let is_walked_round = read.yes();
        let half = read.place();
        let is_long = half != Vec2::ZERO;
        let heading = if is_long { read.place() } else { half };
        let known = figures.iter().find(|(number, _)| *number == which);
        let id = known.map(|(_, id)| *id).unwrap_or_else(|| {
            let id = moves.proposed.join(MoveProposal::new(false), place);
            figures.push((which, id));
            id
        });
        let figure = moves.proposed.the_move_mut(id).expect("it is listed");
        if is_long {
            figure.use_a_long_body(half, heading);
        } else {
            figure.use_body_radius(radius);
        }
        figure.be_walked_round(is_walked_round);
        figure.place(place);
    }
}

/// How often what the walks are for came up in them, in walkers and steps: a walk in which nobody ever waits says nothing
/// of waiting.
#[derive(Debug, Default)]
struct Met {
    seen: usize,
    on_a_plan: usize,
    found_a_gap: usize,
    found_none: usize,
    stood_before_a_car: usize,
    inside_a_hut: usize,
    off_his_line: usize,
    near_a_figure: usize,
    set_down_anew: usize,
    told: usize,
}

impl Met {
    fn look_at(&mut self, body: &Body, is_seen: bool, moves: &Moves) {
        let core = &body.core;
        self.seen += usize::from(is_seen);
        self.on_a_plan += usize::from(core.plan.is_laid());
        self.inside_a_hut += usize::from(core.now.is_held_at_a_hut);
        self.off_his_line += usize::from(core.lane.off_its_line != 0.0);
        let near = moves.keepers.walker_keepers_near(core.lane.place);
        self.near_a_figure += usize::from(!near.is_empty());
        let step = core.lane.place.distance_to(core.seen.place_before);
        self.set_down_anew += usize::from(step == 0.0 && core.seen.travelled == 0.0);
    }
}

/// One walk of the old game beside ours. What differs first is said, by the step and the walker.
#[expect(
    clippy::too_many_lines,
    reason = "one step of the crowd in the keeper's order"
)]
fn holds_to(name: &str, met: &mut Met) -> Result<(), String> {
    let mut read = walk(name).ok_or_else(|| format!("no file {name}"))?;
    let read = &mut read;
    let (seed, day) = (read.whole(), read.whole());
    let (walkers, steps) = (read.count(), read.count());
    let has_all = read.yes();
    let stretch = if name.starts_with("cut") {
        read.cells()
    } else {
        Vec::new()
    };
    let map = city(seed, &stretch);
    let mut today = ground(read, &map, day);
    let kit = Kit::new(&map, &rows::PictureSizes::default());
    let mut curbs = Curbs::new(&map, kit.curb_grounds());
    let mut huts = Huts::new(map.lattice());
    let doors: Vec<(GateId, Vec2)> = (0..read.small())
        .map(|number| (GateId(number), read.place()))
        .collect();
    huts.open_for_the_day(&doors);
    let mut field = Field::new(&map);
    let mut clear = ClearGround::default();
    let mut cars = TheirCars::default();
    let mut moves = Moves::default();
    let mut lights = TrafficSignals::new(&map);
    let (past_her, ways) = (FakePastHer::default(), FakeWays::default());
    let pockets = FakeField(Rect::default());
    let lattice = Rc::new(map.lattice().clone());
    let mut figures = Vec::new();
    let mut bodies: Vec<Body> = Vec::new();

    let mut at = read.place();
    let seeds: Vec<i64> = (0..walkers).map(|_| read.whole()).collect();
    for step in 0..=steps {
        let said = |why: String| Err(format!("{name}, step {step}: {why}"));
        let mut told = Vec::new();
        let mut their_questions = Vec::new();
        let mut all_questions = None;
        let mut who_asked = Vec::new();
        if step > 0 {
            at = read.place();
            let body = read.cells();
            if !body.is_empty() {
                today.obstruct_tiles(THE_BODY, &body, false);
            }
            if read.yes() {
                today.release_obstruction(THE_BODY);
            }
            move_the_figures(read, &mut moves, &mut figures);
            cars.before_a_car.clear();
            for _ in 0..read.count() {
                let who = WalkerId(read.small());
                cars.before_a_car.push(who);
                met.stood_before_a_car += 1;
                if read.whole() == 3 {
                    told.push(who);
                }
            }
            let mut answers = VecDeque::new();
            for _ in 0..read.count() {
                let who = WalkerId(u32::from(u16::from_le_bytes(read.take())));
                let found = read.yes();
                met.found_a_gap += usize::from(found);
                met.found_none += usize::from(!found);
                answers.push_back((who, found));
                who_asked.push(who);
                if has_all {
                    their_questions.push(Question::read(read));
                }
            }
            if !has_all {
                all_questions = Some(read.whole());
            }
            cars.answers = RefCell::new(answers);
            cars.asked.borrow_mut().clear();
        }
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let view = view_at(at);
        // The keeper's order: the figures gathered, the lights, the curbs, the ground, the huts' lines, and the crowd's
        // box last.
        if step > 0 {
            moves.keepers.gather(&moves.proposed);
            lights.advance(STEP);
            curbs.a_step_goes_by(city, &lights);
        } else {
            field.center_on(city, at);
        }
        clear.refresh(city);
        for is_the_walk in [false, true] {
            if is_the_walk {
                field.center_on(city, at);
            }
            let inside = field.well_inside();
            let mut streets = Streets {
                traffic: &mut cars,
                curbs: &mut curbs,
                huts: &mut huts,
                past_her: &past_her,
                turns: &past_her,
                ways: &ways,
                field: &field,
                pockets: &pockets,
                clear: &clear,
                view: &view,
                city,
                lights: &lights,
                moves: &mut moves,
            };
            if step == 0 && !is_the_walk {
                for (number, seed) in (0..).zip(&seeds) {
                    let who = WalkerId(number);
                    let kind = Box::new(Walker::new(who, kit.curb_grounds(), *seed));
                    let axis_roll = f64::from(number % 2);
                    let down = SetDown::SomewhereInTheField { axis_roll };
                    let id = CrowdId::Walker(who);
                    let body = Body::new(id, kind, &lattice, *seed, down, &mut streets);
                    bodies.push(body.expect("who is rolled a place is not refused"));
                }
            }
            if step == 0 {
                continue;
            }
            for body in &mut bodies {
                if is_the_walk {
                    if !body.goes_on_quietly(&mut streets, STEP, inside) {
                        body.step(&mut streets, STEP);
                    }
                } else if !doors.is_empty() {
                    see_the_huts(body, &mut streets);
                }
            }
            if is_the_walk {
                met.told += tell(read, &mut bodies, &mut streets)?;
            } else {
                for who in &told {
                    bodies[who.0 as usize].end_the_plan();
                }
            }
        }
        // A task's scene comes to its stretch once its crowd stands, and a plan knows of no end of a street.
        if step == 0 && !stretch.is_empty() {
            field.use_stretch(city);
            for body in &mut bodies {
                body.end_the_plan();
            }
        }
        // The questions first: they are asked in the step, and a place that differs may follow from one.
        let mut all = Written::default();
        for (number, (who, ours)) in cars.asked.borrow().iter().enumerate() {
            let theirs = their_questions.get(number);
            let is_theirs = who_asked.get(number) == Some(who)
                && (!has_all || theirs.is_some_and(|theirs| theirs.bytes() == ours.bytes()));
            if !is_theirs {
                let whose = who_asked.get(number);
                let asked = format!("{who:?} asked {ours:?},\n theirs {whose:?} {theirs:?}");
                return said(asked);
            }
            ours.write(&mut all);
        }
        if let Some(left) = cars.answers.borrow().front() {
            return said(format!("{left:?} was asked and answered in the old game"));
        }
        if all_questions.is_some_and(|theirs| all.in_one() != theirs) {
            return said("somebody hands in other numbers as he looks for a gap".to_owned());
        }
        let mut all = Written::default();
        for (number, body) in bodies.iter().enumerate() {
            let around = super::super::drawn_round(body.core.lane.place);
            let is_seen = step > 0 && view.drawn.intersects(around);
            met.look_at(body, is_seen, &moves);
            let ours = Walked::of(body, is_seen);
            if has_all {
                let theirs = Walked::read(read);
                if ours.bytes() != theirs.bytes() {
                    return said(format!(
                        "walker {number}\n ours   {ours:?}\n theirs {theirs:?}"
                    ));
                }
            }
            ours.write(&mut all);
        }
        if !has_all && all.in_one() != read.whole() {
            return said("the walkers are not the old game's".to_owned());
        }
    }
    assert_eq!(read.at, read.bytes.len(), "{name} is read to its end");
    Ok(())
}

/// What the walkers are told once they have stepped, as `_told()` of `walks.gd` says it.
fn tell(read: &mut Read, bodies: &mut [Body], streets: &mut Streets<'_>) -> Result<usize, String> {
    let count = read.count();
    for _ in 0..count {
        let who = read.count();
        let body = &mut bodies[who];
        match read.whole() {
            0 => {
                let her = read.place();
                body.make_way_for(streets, her, read.place());
            }
            1 => {
                let side = read.place();
                body.be_pushed(streets, side * 3.0);
                let (far, long) = (tuning::BUMP_STEP_ASIDE, tuning::BUMP_STEP_ASIDE_TIME);
                body.step_aside(streets, side, far, long);
            }
            2 => {
                let (runs_up, corridor, along) = (read.yes(), read.whole(), read.place());
                let on = Seat {
                    runs_up,
                    corridor,
                    along: (along.x(), along.y()),
                    is_under_a_cut: read.yes(),
                };
                let theirs = read.yes();
                if body.be_seated_on(streets, on) != theirs {
                    return Err(format!("walker {who} is seated, in the old game {theirs}"));
                }
            }
            3 => body.leave_if_unseen(streets),
            4 => body.be_placed_anew(streets, f64::from(u8::from(read.yes()))),
            5 => body.be_given_up(streets),
            other => return Err(format!("nobody is told {other}")),
        }
    }
    Ok(count)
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

/// As `Crowd._hold_walkers_at_doors()`: the nearest hut before him, the first of two as near.
fn see_the_huts(body: &mut Body, streets: &mut Streets<'_>) {
    let (at, way) = (body.now().place, body.now().heading);
    let mut ahead: Option<(GateId, f64)> = None;
    for hut in streets.huts.huts().to_vec() {
        let sees = streets.huts.seen_from(hut);
        if let Some(along) = streets.huts.in_front_of(hut, at, way, sees)
            && ahead.is_none_or(|(_, nearest)| along < nearest)
        {
            ahead = Some((hut, along));
        }
    }
    body.see_a_hut_ahead(ahead);
    body.keep_in_the_huts_line(streets, STEP);
}

/// A walker after a step.
#[derive(Debug)]
struct Walked {
    place: Vec2,
    lane: i64,
    speed: f64,
    velocity: Vec2,
    draws: i64,
    picture: Option<Picture>,
}

/// What the picture has of him.
#[derive(Debug)]
struct Picture {
    stride: f64,
    way: i64,
    walks: bool,
}

impl Walked {
    fn of(body: &Body, is_seen: bool) -> Self {
        let (now, seen) = (body.now(), body.seen());
        Self {
            place: now.place,
            lane: i64::from(now.lane.0),
            speed: now.speed,
            velocity: now.velocity,
            draws: body.core.draws.state(),
            picture: is_seen.then(|| Picture {
                stride: seen.travelled,
                way: i64::from(seen.way),
                walks: !seen.is_standing,
            }),
        }
    }
    fn read(read: &mut Read) -> Self {
        Self {
            place: read.place(),
            lane: read.whole(),
            speed: read.number(),
            velocity: read.place(),
            draws: read.whole(),
            picture: read.yes().then(|| Picture {
                stride: read.number(),
                way: read.whole(),
                walks: read.yes(),
            }),
        }
    }
    fn write(&self, to: &mut Written) {
        to.place(self.place);
        to.whole(self.lane);
        to.number(self.speed);
        to.place(self.velocity);
        to.whole(self.draws);
        to.yes(self.picture.is_some());
        if let Some(picture) = &self.picture {
            to.number(picture.stride);
            to.whole(picture.way);
            to.yes(picture.walks);
        }
    }
    fn bytes(&self) -> Vec<u8> {
        let mut to = Written::default();
        self.write(&mut to);
        to.0
    }
}

#[test]
fn walkers_walk_as_in_the_old_game() {
    let folder = folder();
    let mut names: Vec<String> = std::fs::read_dir(&folder)
        .expect("the folder of the walks")
        .filter_map(|file| {
            let name = file.expect("a file").file_name();
            let name = name.to_str()?.strip_suffix(".walk")?;
            Some(name.to_owned())
        })
        .collect();
    names.sort();
    assert!(!names.is_empty(), "no walk in {}", folder.display());
    let mut met = Met::default();
    let apart: Vec<String> = names
        .iter()
        .filter_map(|name| holds_to(name, &mut met).err())
        .collect();
    assert!(apart.is_empty(), "{}", apart.join("\n"));
    println!("{met:?}");
    let came_up = [
        met.seen,
        met.on_a_plan,
        met.found_a_gap,
        met.found_none,
        met.inside_a_hut,
        met.off_his_line,
        met.near_a_figure,
        met.set_down_anew,
        met.told,
    ];
    assert!(came_up.iter().all(|times| *times > 0), "{met:?}");
}
