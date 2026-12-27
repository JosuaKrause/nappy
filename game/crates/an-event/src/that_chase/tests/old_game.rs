//! Held to what the old game's chasers were, as `game/recordings/an-event/ask_chases.sh` wrote it down: every row that
//! chases, grabs, investigates, flocks or guards a barrier, on open ground and in the streets, with her walking and
//! running a path round it, and saved and restored in the middle.
//!
//! **The abilities of this module are the real ones; everything they ask is the old game's answer.** The way-finder, the
//! way round and the crowd answer each question with what the old game's answered to it in the same step, and a question
//! the old game never asked is a difference. What the walk, the car and the departure made of an event is given from the
//! recording, turn by turn. The large set is asked with `OLD_GAME_CHASES` naming its file.

use super::super::make_one_that_chases;
use crate::the_event::testing::STEP;
use crate::{Event, MakesTheOthers, compose};
use base::{Cell, CellRect, CitySizes, Color, Json, Rect, RunTrace, StreetLattice, Vec2};
use facts::{CityDraft, CityNow, EventId, Gates, Mover, Moves, WorldMap};
use ports::{
    Ability, AbilityAsk, AbilityKind, AllThatLands, AroundAnEvent, Begin, ChaseWays, CrowdAtHand,
    EventCore, EventNow, EventPhase, EventState, EventWord, FakeCity, FakeCrowd, FakeEvents,
    FakeFronts, FakeLegs, FakeMayGoOn, FakePastHer, FakePlans, FakeWays, Gives, GroundAndPlans,
    HerNow, HerOnTheStreet, HerOrder, HutLines, InView, LampsNow, LiveEvent, PassersBy, PathAsk,
    SeenGround, Spawn, Told, Walked, WalkerId, WayFinder,
};
use rows::{DaySpec, EventCatalogue, EventDef, PictureSizes};
use std::cell::{Cell as Held, RefCell};
use std::collections::BTreeMap;
use std::rc::Rc;

fn bits(number: f64) -> String {
    format!("{:016x}", number.to_bits())
}
fn at(place: Vec2) -> String {
    format!("{:08x}{:08x}", place.x.to_bits(), place.y.to_bits())
}
fn number(word: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(word, 16).expect("a float by its bits"))
}
fn place(word: &str) -> Vec2 {
    let part = |bits| f32::from_bits(u32::from_str_radix(bits, 16).expect("a part by its bits"));
    Vec2 {
        x: part(&word[..8]),
        y: part(&word[8..]),
    }
}
fn whole<T: std::str::FromStr>(word: &str) -> T
where
    T::Err: std::fmt::Debug,
{
    word.parse().expect("a whole number")
}
fn places(words: &[&str]) -> Vec<Vec2> {
    words.iter().skip(1).map(|word| place(word)).collect()
}

/// The answers of the step under way, each under the question in the recording's words.
#[derive(Default)]
struct Tape {
    answers: RefCell<BTreeMap<String, String>>,
    /// The questions the old game was not asked in this step.
    unasked: RefCell<Vec<String>>,
}

impl Tape {
    fn answer(&self, question: String) -> Option<String> {
        let answer = self.answers.borrow().get(&question).cloned();
        if answer.is_none() {
            self.unasked.borrow_mut().push(question);
        }
        answer
    }
    fn listed(&self, question: String) -> Vec<Vec2> {
        let answer = self.answer(question).unwrap_or_else(|| "0".to_owned());
        places(&answer.split(' ').collect::<Vec<_>>())
    }
}

/// The second is open ground with the drawn houses shut, which answers a clear line the old game was never asked: the
/// core asks one for a caret, which the old game worked out as it drew.
struct Ways(Rc<Tape>, FakeWays);

impl WayFinder for Ways {
    fn passable_at(&self, _world: &dyn WorldMap, _at: Vec2, _mover: Mover) -> bool {
        unreachable!("no chaser asks it")
    }
    fn step(&self, _world: &dyn WorldMap, from: Vec2, by: Vec2, _mover: Mover) -> Vec2 {
        let answer = self.0.answer(format!("step {} {}", at(from), at(by)));
        answer.map_or(from + by, |to| place(&to))
    }
    fn move_to(&self, _world: &dyn WorldMap, _from: Vec2, _to: Vec2, _mover: Mover) -> Vec2 {
        unreachable!("no chaser asks it")
    }
    fn walk(
        &self,
        _world: &dyn WorldMap,
        from: Vec2,
        points: &[Vec2],
        distance: f64,
        _mover: Mover,
    ) -> Walked {
        let mut question = format!("walk {} {} {}", at(from), bits(distance), points.len());
        for point in points {
            question += &format!(" {}", at(*point));
        }
        let stayed = format!(
            "{} {} {} 1 {} {} 0",
            at(from),
            at(Vec2::ZERO),
            bits(0.0),
            at(Vec2::ZERO),
            bits(distance)
        );
        let answer = self.0.answer(question).unwrap_or(stayed);
        let words: Vec<&str> = answer.split(' ').collect();
        Walked {
            at: place(words[0]),
            heading: place(words[1]),
            travelled: number(words[2]),
            stopped: words[3] == "1",
            toward: place(words[4]),
            unwalked: number(words[5]),
            left: places(&words[6..]),
        }
    }
    fn clear_line(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        mover: Mover,
        own: &[Cell],
    ) -> bool {
        let question = format!("clear {} {}", at(from), at(to));
        let answer = self.0.answers.borrow().get(&question).cloned();
        answer.map_or_else(
            || self.1.clear_line(world, from, to, mover, own),
            |clear| clear == "1",
        )
    }
    fn is_open_way(&self, _world: &dyn WorldMap, _from: Vec2, _to: Vec2, _mover: Mover) -> bool {
        unreachable!("no chaser asks it")
    }
    fn path(&self, _world: &dyn WorldMap, asked: &PathAsk) -> Vec<Vec2> {
        self.0
            .listed(format!("path {} {}", at(asked.from), at(asked.to)))
    }
    fn reaches(
        &self,
        _world: &dyn WorldMap,
        _from: Vec2,
        _to: Vec2,
        _mover: Mover,
        _limit: f64,
        _avoid: &[Cell],
    ) -> bool {
        unreachable!("no chaser asks it")
    }
    fn way_out(
        &self,
        _world: &dyn WorldMap,
        from: Vec2,
        her: Vec2,
        beyond: f64,
        _mover: Mover,
        avoid: CellRect,
    ) -> Vec<Vec2> {
        self.0.listed(format!(
            "out {} {} {} {} {} {} {}",
            at(from),
            at(her),
            bits(beyond),
            avoid.position.x,
            avoid.position.y,
            avoid.size.x,
            avoid.size.y
        ))
    }
    fn trim(&self, _world: &dyn WorldMap, route: &[Vec2], _mover: Mover) -> Vec<Vec2> {
        route.to_vec()
    }
}

struct Round(Rc<Tape>);

impl Round {
    fn tiles(&self, from: Vec2) -> i64 {
        let answer = self.0.answer(format!("tiles {}", at(from)));
        answer.map_or(-2, |tiles| whole(&tiles))
    }
}

impl ChaseWays for Round {
    fn keep_fresh(&mut self, _world: &dyn WorldMap, _mover: Mover, _her: Vec2, _from: Vec2) {}
    fn tiles_from(&self, _world: &dyn WorldMap, _mover: Mover, from: Vec2) -> Option<u32> {
        u32::try_from(self.tiles(from)).ok()
    }
    fn tiles_straight_from(&self, from: Vec2) -> u32 {
        let answer = self.0.answer(format!("straight {}", at(from)));
        answer.map_or(0, |tiles| whole(&tiles))
    }
    fn knows_the_way(&self, _world: &dyn WorldMap, from: Vec2) -> bool {
        self.tiles(from) != -2
    }
    fn way_from(&self, _world: &dyn WorldMap, _mover: Mover, from: Vec2) -> Vec<Vec2> {
        self.0.listed(format!("way {}", at(from)))
    }
    fn toward(
        &self,
        _world: &dyn WorldMap,
        _mover: Mover,
        from: Vec2,
        her: Vec2,
        straight: Vec2,
    ) -> Vec2 {
        let answer = self
            .0
            .answer(format!("toward {} {} {}", at(from), at(her), at(straight)));
        answer.map_or(straight, |along| place(&along))
    }
}

/// The coat of every walker of the recording.
const COAT: Color = Color {
    r: 0.2,
    g: 0.4,
    b: 0.6,
    a: 1.0,
};

struct Crowd {
    tape: Rc<Tape>,
    /// Where each walker it has answered with stood: its number is its place here.
    seen: RefCell<Vec<Vec2>>,
}

impl Crowd {
    fn walker(&self, question: String) -> Option<(WalkerId, Vec2)> {
        let found = place(&self.tape.answer(question)?);
        if !found.x.is_finite() {
            return None;
        }
        let mut seen = self.seen.borrow_mut();
        seen.push(found);
        Some((WalkerId(seen.len() as u32 - 1), found))
    }
}

impl PassersBy for Crowd {
    fn walker_near(
        &self,
        _city: CityNow<'_>,
        near: Vec2,
        reach: f64,
        inside: Rect,
    ) -> Option<(WalkerId, Vec2)> {
        self.walker(format!(
            "near {} {} {} {}",
            at(near),
            bits(reach),
            at(inside.position),
            at(inside.size)
        ))
    }
    fn walker_still_near(
        &self,
        _city: CityNow<'_>,
        near: Vec2,
        reach: f64,
    ) -> Option<(WalkerId, Vec2)> {
        self.walker(format!("still {} {}", at(near), bits(reach)))
    }
    fn give_up_the_walker(
        &mut self,
        _city: CityNow<'_>,
        walker: WalkerId,
        _huts: &mut dyn HutLines,
    ) -> Option<(Vec2, Color)> {
        let stood = self.seen.borrow()[walker.0 as usize];
        let taken = place(&self.tape.answer(format!("take {}", at(stood)))?);
        taken.x.is_finite().then_some((taken, COAT))
    }
}

/// What another module's ability made of an event by the end of a turn.
#[derive(Clone, Copy)]
struct Made {
    place: Vec2,
    heading: Vec2,
    travelled: f64,
    phase: EventPhase,
}

/// In the old game's order.
const ALL_PHASES: [EventPhase; 8] = [
    EventPhase::Waiting,
    EventPhase::Telegraphing,
    EventPhase::Running,
    EventPhase::Stopped,
    EventPhase::Leaving,
    EventPhase::Parked,
    EventPhase::BarrierAlone,
    EventPhase::Gone,
];

/// What the recording says the other modules did in one life, by step and event.
#[derive(Default)]
struct Others {
    step: Held<i64>,
    made: BTreeMap<(i64, usize, &'static str), Made>,
    walked_back: BTreeMap<(i64, usize), f64>,
    stands_alone: Vec<(i64, usize)>,
}

/// An ability of the walk, the car or the departure, read out of the recording.
struct Recorded {
    kind: AbilityKind,
    event: usize,
    leaves_at: f64,
    others: Rc<Others>,
}

impl Recorded {
    fn whose(&self) -> &'static str {
        match self.kind {
            AbilityKind::Departure => "EventDeparture",
            AbilityKind::CarDriving => "EventCarDriving",
            _ => "EventRouteWalk",
        }
    }
    fn take_its_turn(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) {
        let step = self.others.step.get();
        let made = self.others.made.get(&(step, self.event, self.whose()));
        if self.kind == AbilityKind::Departure {
            if let Some(px) = self.others.walked_back.get(&(step, self.event)) {
                core.walk_back(around, *px);
                if made.is_some_and(|made| made.phase == EventPhase::Gone) {
                    core.go_to(EventPhase::Gone);
                }
                return;
            }
            if self.others.stands_alone.contains(&(step, self.event)) {
                core.begin(Begin::StandingAsTheBarrier, &mut around.on);
                return;
            }
        }
        let Some(made) = made else { return };
        // The departure has no turn but on the way out: what it made of the step it began in is not its doing.
        if self.kind == AbilityKind::Departure && core.phase() != EventPhase::Leaving {
            return;
        }
        if made.phase != core.phase() {
            match made.phase {
                EventPhase::Leaving | EventPhase::Parked => core.be_done(true, &mut around.on),
                EventPhase::Gone => core.go_to(made.phase),
                EventPhase::Waiting
                | EventPhase::Telegraphing
                | EventPhase::Running
                | EventPhase::Stopped
                | EventPhase::BarrierAlone => {}
            }
        }
        core.arrive_at(made.place);
        core.turn_to(made.heading);
        if core.travelled() != made.travelled {
            core.walk_anew(core.walks().to_vec());
            core.cover(made.travelled);
        }
    }
}

impl Ability for Recorded {
    fn kind(&self) -> AbilityKind {
        self.kind
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        self.take_its_turn(core, around);
    }
    fn step_leaving(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
        self.take_its_turn(core, around);
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> bool {
        match what {
            // The old departure sends the far guard off as it begins, where the near one has walked out of the barrier.
            Begin::Leaving { .. } if self.kind == AbilityKind::Departure => {
                let step = self.others.step.get();
                if let Some(made) = self.others.made.get(&(step, self.event, self.whose())) {
                    core.turn_to(made.heading);
                }
                if core.says(AbilityAsk::HasLeftItsBody) {
                    core.begin(Begin::TheFarGuardGoes, on);
                }
                true
            }
            Begin::FacingHerFirst(_) => self.kind == AbilityKind::Departure,
            Begin::StandingForHer(_) => self.kind == AbilityKind::CarDriving,
            _ => false,
        }
    }
    fn leaves_at(&self, _core: &dyn EventState) -> Option<f64> {
        (self.kind == AbilityKind::Departure).then_some(self.leaves_at)
    }
}

/// Who is made for one event of a life.
struct Maker {
    event: usize,
    leaves_at: f64,
    others: Rc<Others>,
}

impl MakesTheOthers for Maker {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        make_one_that_chases(kind, row).unwrap_or_else(|| {
            Box::new(Recorded {
                kind,
                event: self.event,
                leaves_at: self.leaves_at,
                others: Rc::clone(&self.others),
            })
        })
    }
}

/// One life of the recording: its name, its map and its lines in the order they were written.
struct Life<'a> {
    name: &'a str,
    map: &'a str,
    lines: Vec<Vec<&'a str>>,
}

/// What the lives stand on.
struct Recording<'a> {
    maps: BTreeMap<&'a str, Vec<&'a str>>,
    lives: Vec<Life<'a>>,
}

fn read(text: &str) -> Recording<'_> {
    let mut recording = Recording {
        maps: BTreeMap::new(),
        lives: Vec::new(),
    };
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "map" => recording.maps.entry(words[1]).or_default().push(words[2]),
            "life" => recording.lives.push(Life {
                name: words[1],
                map: words[2],
                lines: Vec::new(),
            }),
            _ => recording
                .lives
                .last_mut()
                .expect("a life is under way")
                .lines
                .push(words),
        }
    }
    recording
}

fn row_of(rows: &EventCatalogue, spec: &str) -> Rc<EventDef> {
    let parts: Vec<&str> = spec.split(':').collect();
    match parts[0] {
        "lesson" => rows.lesson_of(&row_of(rows, parts[1])),
        "mark_guard" => rows.mark_guard(),
        "door_guard" => rows.door_guard(),
        "task_guard" => Rc::clone(rows.task_guard()),
        "task_guard_sent" => Rc::clone(rows.task_guard_sent()),
        "escape_van" => Rc::clone(rows.escape_van()),
        "hot" => rows.heated(&row_of(rows, parts[1]), whole(parts[2])),
        "man" => {
            let vehicle = row_of(rows, &parts[1..parts.len() - 1].join(":"));
            let day = DaySpec::for_day(whole(parts[parts.len() - 1]), 600.0);
            rows.man_out_of(&vehicle, &day)
        }
        _ => rows.by_id(spec).unwrap_or_else(|| panic!("no row {spec}")),
    }
}

/// The ground, the lists and everybody round the events of one life.
struct World {
    tape: Rc<Tape>,
    ground: FakeCity,
    ways: Ways,
    round: Round,
    crowd: Crowd,
    huts: FakeCrowd,
    rows: Rc<EventCatalogue>,
    sizes: Rc<PictureSizes>,
    lights: facts::TrafficSignals,
    plans: FakePlans,
    moves: Moves,
    gates: Gates,
    told: Vec<Told>,
    trace: RunTrace,
    others: FakeEvents,
    to_others: Vec<(EventId, EventWord)>,
    her: HerNow,
    on_the_street: HerOnTheStreet,
    baby: ports::BabyNow,
    view: SeenGround,
    lands: AllThatLands,
    may_go_on: FakeMayGoOn,
    legs: FakeLegs,
    past_her: FakePastHer,
    fronts: FakeFronts,
    lamps: LampsNow,
    orders: Vec<HerOrder>,
}

impl World {
    fn new(map: &[&str], rows: &Rc<EventCatalogue>, sizes: &Rc<PictureSizes>) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let mut houses = FakeWays::default();
        for (y, row) in map.iter().enumerate() {
            let walls = row.chars().enumerate().filter(|(_, letter)| *letter == '#');
            houses
                .shut
                .extend(walls.map(|(x, _)| Cell::new(x as i32, y as i32)));
        }
        let map = CityDraft::drawn(&lattice, map)
            .expect("letters it knows")
            .finish();
        let her = HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0));
        let tape = Rc::new(Tape::default());
        Self {
            ways: Ways(Rc::clone(&tape), houses),
            round: Round(Rc::clone(&tape)),
            crowd: Crowd {
                tape: Rc::clone(&tape),
                seen: RefCell::default(),
            },
            tape,
            lights: facts::TrafficSignals::new(&map),
            ground: FakeCity::new(map),
            huts: FakeCrowd::default(),
            rows: Rc::clone(rows),
            sizes: Rc::clone(sizes),
            plans: FakePlans::default(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            trace: RunTrace::new(),
            others: FakeEvents::default(),
            to_others: Vec::new(),
            on_the_street: HerOnTheStreet {
                ground: her.ground,
                going: Vec2::ZERO,
                crossings: Vec::new(),
                horn_seconds: 0.0,
            },
            lands: AllThatLands {
                her: her.ground,
                her_velocity: Vec2::ZERO,
                decay_rate: 0.0,
                sensitivity: 1.0,
                total: 1.0,
                decay_taken: 0.0,
            },
            her,
            baby: ports::BabyNow::awake(),
            view: SeenGround::around(Vec2::ZERO),
            may_go_on: FakeMayGoOn::default(),
            legs: FakeLegs::default(),
            past_her: FakePastHer::default(),
            fronts: FakeFronts::default(),
            lamps: LampsNow::default(),
            orders: Vec::new(),
        }
    }

    fn on(&mut self) -> GroundAndPlans<'_> {
        GroundAndPlans {
            ground: &mut self.ground,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut self.told,
        }
    }

    fn around<R>(&mut self, act: impl FnOnce(&mut AroundAnEvent<'_>) -> R) -> R {
        act(&mut AroundAnEvent {
            lands: Some(&self.lands),
            her: Some(&self.her),
            on_the_street: &self.on_the_street,
            baby: &self.baby,
            rows: &self.rows,
            on: GroundAndPlans {
                ground: &mut self.ground,
                ways: &self.ways,
                plans: &mut self.plans,
                moves: &mut self.moves,
                gates: &self.gates,
                told: &mut self.told,
            },
            others: &self.others,
            to_others: &mut self.to_others,
            view: &self.view,
            ways: &self.ways,
            chase: &mut self.round,
            may_go_on: &self.may_go_on,
            legs: &self.legs,
            turns: &self.past_her,
            past_her: &self.past_her,
            fronts: &self.fronts,
            lamps: &self.lamps,
            placards_point_at: None,
            lights: &self.lights,
            passers_by: &mut self.crowd,
            huts: &mut self.huts,
            orders: &mut self.orders,
            trace: &mut self.trace,
        })
    }
}

/// An event of a life and what it takes to make it anew.
struct Standing {
    event: Event,
    asked: Spawn,
    leaves_at: f64,
    /// The lines of the step it last was asked everything at.
    said: Option<Vec<String>>,
}

impl World {
    fn make(
        &mut self,
        i: usize,
        id: EventId,
        asked: &Spawn,
        leaves_at: f64,
        others: &Rc<Others>,
    ) -> Event {
        let maker = Maker {
            event: i,
            leaves_at,
            others: Rc::clone(others),
        };
        let her = self.her.clone();
        let sizes = Rc::clone(&self.sizes);
        let abilities = compose(&asked.row, &maker);
        let mut on = self.on();
        Event::new(id, asked, Some(&her), &mut on, &sizes, abilities)
    }

    fn tell(&mut self, to: &mut Standing, word: &EventWord) {
        let her = self.her.clone();
        let picture = self.view.picture();
        let crowd = Crowd {
            tape: Rc::clone(&self.tape),
            seen: RefCell::default(),
        };
        let street = CrowdAtHand {
            passers_by: &crowd,
            picture,
        };
        let mut on = GroundAndPlans {
            ground: &mut self.ground,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut self.told,
        };
        to.event
            .hear_in_the_crowd(word, Some(&her), &street, &mut on);
    }

    fn show(&mut self, standing: &Standing) {
        let id = standing.event.now().id;
        if let Some(seat) = self.others.live.get_mut(id) {
            seat.clone_from(standing.event.now());
        }
    }
}

/// What a word of a written number stands for, which says how near counts.
#[derive(Clone, Copy, PartialEq, Debug)]
enum Kind {
    Place,
    Number,
    Word,
}

/// Everything asked of an event, in the recording's order and words.
fn said(standing: &Standing, world: &World) -> Vec<(&'static str, Kind, String)> {
    let event = &standing.event;
    let (now, seen, her) = (event.now(), event.seen(), &world.her);
    let ground: &dyn WorldMap = &world.ground;
    let is = [
        now.is.waiting,
        now.is.telegraphing,
        now.is.past_its_warning,
        now.is.standing_for_its_notice,
        event.ends_her_day_at(ground, &world.ways, her),
        event.will_strike(ground, her),
        event.field_reaches(her.place),
        now.is.at_her,
        now.is.stopping_her,
        now.is.holding_somebody,
    ];
    let phase = ALL_PHASES.iter().position(|one| *one == now.phase);
    let mut list = vec![
        ("place", Kind::Place, at(now.place)),
        ("facing", Kind::Place, at(now.facing)),
        ("phase", Kind::Word, phase.expect("a phase").to_string()),
        (
            "yes or no",
            Kind::Word,
            is.iter().map(|yes| if *yes { '1' } else { '0' }).collect(),
        ),
        ("travelled", Kind::Number, bits(seen.travelled)),
        ("covered", Kind::Number, bits(seen.covered_last_step)),
        ("velocity", Kind::Place, at(now.velocity)),
        ("loudest", Kind::Number, bits(event.loudest_at(her.place))),
        (
            "gives",
            Kind::Number,
            bits(event.gives_at(ground, her.place, 0.0)),
        ),
        ("body", Kind::Place, at(now.body_place)),
    ];
    if let Some((stood, coat)) = seen.holds {
        let byte = |part: f32| format!("{:02x}", (part * 255.0).round() as u8);
        list.push(("held", Kind::Word, "held".to_owned()));
        list.push(("held at", Kind::Place, at(stood)));
        let coat = [coat.r, coat.g, coat.b, coat.a].map(byte).concat();
        list.push(("coat", Kind::Word, coat));
    }
    if let Some(posts) = &seen.posts {
        list.push(("post", Kind::Word, "post".to_owned()));
        list.push(("chaser's side", Kind::Word, posts.chaser_side.to_string()));
        list.push(("posted", Kind::Word, posts.posted.len().to_string()));
        for side in &posts.posted {
            list.push(("posted side", Kind::Word, side.to_string()));
        }
        if let Some(far) = posts.far_guard {
            list.push(("far", Kind::Word, "far".to_owned()));
            list.push(("far guard", Kind::Place, at(far.place)));
            list.push(("far guard's way", Kind::Place, at(far.heading)));
            list.push(("far guard walked", Kind::Number, bits(far.travelled)));
        }
    }
    if let Some(vehicle) = &now.vehicle
        && now.row.investigates()
    {
        list.push(("vehicle", Kind::Word, "vehicle".to_owned()));
        list.push(("owed", Kind::Word, vehicle.officers_owed.to_string()));
        list.push(("men out", Kind::Word, vehicle.officers.len().to_string()));
    }
    if !seen.flock.is_empty() {
        list.push(("birds", Kind::Word, "birds".to_owned()));
        list.push(("how many", Kind::Word, seen.flock.len().to_string()));
        for bird in &seen.flock {
            list.push(("bird at", Kind::Place, at(bird.place)));
            list.push(("bird lift", Kind::Number, bits(bird.lift)));
            list.push(("bird heading", Kind::Place, at(bird.heading)));
            list.push(("bird velocity", Kind::Place, at(bird.velocity)));
            list.push(("bird wingbeat", Kind::Number, bits(bird.wingbeat)));
        }
    }
    list
}

/// To the last bit with the old machine's angles; without them a number and each part of a place may be off by a little,
/// which is what the sine of another library changes.
fn is_the_same(kind: Kind, new: &str, old: &str) -> bool {
    if new == old {
        return true;
    }
    if cfg!(feature = "old-game-angles") || new.len() != old.len() {
        return false;
    }
    match kind {
        Kind::Word => false,
        Kind::Number => {
            let (new, old) = (number(new), number(old));
            (new - old).abs() <= 1e-9 * old.abs().max(1.0)
        }
        Kind::Place => {
            let (new, old) = (place(new), place(old));
            (new.x - old.x).abs() <= 1e-3 && (new.y - old.y).abs() <= 1e-3
        }
    }
}

/// The save of an event in the recording's words, but for its number.
fn saved_words(event: &Event) -> Vec<String> {
    let saved = event.save();
    let mut words = vec![
        bits(saved.age()),
        bits(saved.travelled()),
        bits(saved.noticed_at()),
    ];
    let number_of =
        |state: &Json, name: &str| state.get(name).and_then(Json::as_f64).unwrap_or(-1.0);
    let yes = |state: &Json, name: &str| {
        u8::from(state.get(name).and_then(Json::as_bool) == Some(true)).to_string()
    };
    if let Some(held) = saved.state_of("EventPursuit") {
        words.extend([
            "pursuit".to_owned(),
            yes(held, "lunge_held"),
            bits(number_of(held, "outrun_for")),
            bits(number_of(held, "held_for")),
        ]);
    }
    if let Some(held) = saved.state_of("EventOfficer") {
        let trail = held
            .get("trail")
            .and_then(Json::as_list)
            .unwrap_or_default();
        words.extend([
            "officer".to_owned(),
            bits(number_of(held, "stopped_ago")),
            trail.len().to_string(),
        ]);
        for point in trail {
            let parts: Vec<f64> = point
                .as_list()
                .unwrap_or_default()
                .iter()
                .filter_map(Json::as_f64)
                .collect();
            words.push(at(Vec2::new(parts[0], parts[1])));
        }
    }
    if let Some(held) = saved.state_of("EventGrab") {
        words.extend([
            "grab".to_owned(),
            number_of(held, "stage").to_string(),
            bits(number_of(held, "runs_for")),
            held.get("vehicle")
                .and_then(Json::as_str)
                .unwrap_or_default()
                .to_owned(),
        ]);
    }
    if let Some(held) = saved.state_of("EventInvestigation") {
        words.extend([
            "investigation".to_owned(),
            number_of(held, "officers_owed").to_string(),
            yes(held, "investigated"),
            yes(held, "left_her_once"),
        ]);
    }
    if let Some(held) = saved.state_of("EventBarrierPost") {
        words.extend(["barrier".to_owned(), number_of(held, "side").to_string()]);
    }
    words
}

/// Lives it again and says what first came out otherwise.
fn differs(
    life: &Life<'_>,
    map: &[&str],
    rows: &Rc<EventCatalogue>,
    sizes: &Rc<PictureSizes>,
    holds_flocks_at_every_step: bool,
) -> Option<String> {
    let mut others = Others::default();
    let mut answers: BTreeMap<i64, BTreeMap<String, String>> = BTreeMap::new();
    let mut steps: BTreeMap<i64, Vec<&Vec<&str>>> = BTreeMap::new();
    let mut said_at: BTreeMap<i64, BTreeMap<usize, &[&str]>> = BTreeMap::new();
    let mut logged: BTreeMap<i64, String> = BTreeMap::new();
    for words in &life.lines {
        match words[0] {
            "a" => {
                let step: i64 = whole(words[1]);
                let answer = words[2..].iter().position(|word| *word == "=").expect("=");
                answers.entry(step).or_default().insert(
                    words[2..2 + answer].join(" "),
                    words[3 + answer..].join(" "),
                );
            }
            "o" => {
                let key: &'static str = match words[3] {
                    "EventDeparture" => "EventDeparture",
                    "EventCarDriving" => "EventCarDriving",
                    "EventRouteWalk" => "EventRouteWalk",
                    _ => continue,
                };
                others.made.insert(
                    (whole(words[1]), whole(words[2]), key),
                    Made {
                        place: place(words[4]),
                        heading: place(words[5]),
                        travelled: number(words[6]),
                        phase: ALL_PHASES[whole::<usize>(words[7])],
                    },
                );
            }
            "b" => {
                others
                    .walked_back
                    .insert((whole(words[1]), whole(words[2])), number(words[3]));
            }
            "g" => {
                if words[3] == "barrier" {
                    others.stands_alone.push((whole(words[1]), whole(words[2])));
                }
            }
            "s" => {
                said_at
                    .entry(whole(words[1]))
                    .or_default()
                    .insert(whole(words[2]), &words[3..]);
            }
            "n" => {
                logged.insert(whole(words[1]), words[2..].join(" "));
            }
            _ => steps.entry(whole(words[1])).or_default().push(words),
        }
    }
    let last = life
        .lines
        .iter()
        .filter_map(|words| words[1].parse::<i64>().ok())
        .max()
        .unwrap_or(0);
    let others = Rc::new(others);
    let mut world = World::new(map, rows, sizes);
    let mut events: Vec<Standing> = Vec::new();
    let mut old: BTreeMap<usize, &[&str]> = BTreeMap::new();
    let (mut going, mut running, mut held) = (Vec2::ZERO, false, false);
    for step in -1..=last {
        others.step.set(step);
        *world.tape.answers.borrow_mut() = answers.remove(&step).unwrap_or_default();
        let lines = steps.remove(&step).unwrap_or_default();
        let mut wrong = None;
        for words in lines.iter().filter(|words| words[0] == "k") {
            let i: usize = whole(words[2]);
            let new = saved_words(&events[i].event);
            let before: Vec<&str> = words[3..].to_vec();
            let same = new.len() == before.len()
                && new.iter().zip(&before).all(|(new, old)| {
                    let kind = if old.len() == 16 {
                        Kind::Number
                    } else {
                        Kind::Word
                    };
                    is_the_same(kind, new, old)
                });
            if !same {
                wrong = Some(format!("saves {new:?}, was {before:?}"));
            }
            let saved = events[i].event.save();
            let mut asked = events[i].asked.clone();
            asked.at = events[i].event.now().place;
            asked.facing = events[i].event.now().facing;
            // One that comes back into the world is a new one there: the vehicle that let him out has let go of him.
            let gone = events[i].event.now().id;
            if let Some(seat) = world.others.live.get_mut(gone) {
                seat.phase = EventPhase::Gone;
            }
            let row = Rc::clone(&events[i].asked.row);
            let id = world.others.stand(EventNow::standing(&row, asked.at));
            let leaves_at = events[i].leaves_at;
            events[i].event = world.make(i, id, &asked, leaves_at, &others);
            let mut on = world.on();
            events[i].event.restore(&saved, &mut on);
            world.show(&events[i]);
        }
        for words in lines.iter().filter(|words| words[0] == "h") {
            let her = place(words[2]);
            (going, running, held) = (place(words[3]), words[4] == "1", words[5] == "1");
            world.her = HerNow::standing(her, Vec2::new(1.0, 0.0));
        }
        world.her.velocity = going;
        world.her.run_excess = if running { 1.0 } else { 0.0 };
        world.her.is_held_at_a_door = held;
        world.view = SeenGround::around(world.her.place);
        world.lands.her = world.her.ground;
        world.lands.her_velocity = going;
        // The words said before the events' own steps: a notice, a chase given up, a run forgotten.
        for words in lines.iter().filter(|words| words[0] == "t") {
            let i: usize = whole(words[2]);
            let word = match words[3] {
                "notice" => {
                    let notice = number(words[5]);
                    EventWord::NoticeHer {
                        her: place(words[4]),
                        notice: (notice >= 0.0).then_some(notice),
                        stand: words[6] == "1",
                    }
                }
                "give_up" => EventWord::GiveUpTheChase,
                "forget" => EventWord::ForgetHerRun,
                _ => continue,
            };
            let mut one = events.remove(i);
            world.tell(&mut one, &word);
            world.show(&one);
            events.insert(i, one);
        }
        if step >= 0 {
            for i in 0..events.len() {
                if events[i].event.now().phase == EventPhase::Gone {
                    continue;
                }
                events[i].event.mind_her(&world.her);
                world.around(|around| events[i].event.step(around, STEP));
                world.show(&events[i]);
                for (to, word) in std::mem::take(&mut world.to_others) {
                    if let Some(at) = events.iter().position(|one| one.event.now().id == to) {
                        let mut one = events.remove(at);
                        world.tell(&mut one, &word);
                        world.show(&one);
                        events.insert(at, one);
                    }
                }
            }
        }
        // What is put down: the first event before any step, and the men a vehicle lets out after it.
        for words in lines
            .iter()
            .filter(|words| words[0] == "e" || words[0] == "t")
        {
            if words[0] == "e" {
                let row = row_of(&world.rows, words[3]);
                let mut asked = Spawn::at(&row, place(words[4]), place(words[5]));
                if words[6] != "0" {
                    asked.route = vec![asked.at, asked.at + Vec2::new(900.0, 0.0)];
                }
                let leaves_at = number(words[7]);
                let id = world.others.stand(EventNow::standing(&row, asked.at));
                let event = world.make(events.len(), id, &asked, leaves_at, &others);
                events.push(Standing {
                    event,
                    asked,
                    leaves_at,
                    said: None,
                });
                world.show(events.last().expect("it was put down"));
                continue;
            }
            let vehicle: usize = whole(words[2]);
            match words[3] {
                "lets_out_as" => {
                    let row = row_of(&world.rows, words[4]);
                    let mut one = events.remove(vehicle);
                    world.tell(&mut one, &EventWord::LetsOutAs(row));
                    events.insert(vehicle, one);
                }
                "let_out" => {
                    let man: usize = whole(words[4]);
                    let (vehicle_id, stands) = {
                        let now = events[vehicle].event.now();
                        (now.id, now.place)
                    };
                    let man_id = events[man].event.now().id;
                    for (at, word) in [
                        (vehicle, EventWord::LetOut(man_id)),
                        (
                            man,
                            EventWord::GotOutOf {
                                vehicle: vehicle_id,
                                at: stands,
                            },
                        ),
                    ] {
                        let mut one = events.remove(at);
                        world.tell(&mut one, &word);
                        world.show(&one);
                        events.insert(at, one);
                    }
                }
                _ => {}
            }
        }
        if let Some(question) = world.tape.unasked.borrow().first() {
            return Some(format!(
                "step {step}: asks what the old game did not: {question}"
            ));
        }
        if let Some(what) = wrong {
            return Some(format!("step {step}: {what}"));
        }
        if let Some(line) = logged.get(&step) {
            let written = world
                .trace
                .take()
                .into_iter()
                .filter(|note| note.kind == "taken")
                .map(|note| note.text)
                .next();
            if written.as_deref() != Some(line.as_str()) {
                return Some(format!("step {step}: logs {written:?}, was {line:?}"));
            }
        }
        let lines = said_at.remove(&step).unwrap_or_default();
        for (i, one) in events.iter_mut().enumerate() {
            let line = lines.get(&i);
            if let Some(line) = line {
                old.insert(i, line);
            }
            let flock = one.event.now().row.is_a_flock();
            if flock && !holds_flocks_at_every_step && line.is_none() {
                continue;
            }
            // Before the first step nothing is settled in the old game: a life is compared from its first step on.
            if step < 0 {
                continue;
            }
            let Some(old) = old.get(&i) else { continue };
            let new = said(one, &world);
            // Its age is written where the line is new.
            if line.is_some() && !is_the_same(Kind::Number, &bits(one.event.now().age), old[0]) {
                return Some(format!(
                    "step {step}, event {i}: age is {}, was {}",
                    bits(one.event.now().age),
                    old[0]
                ));
            }
            let before = &old[1..];
            for (at, (name, kind, new)) in new.iter().enumerate() {
                let was = before.get(at).copied().unwrap_or("nothing");
                if !is_the_same(*kind, new, was) {
                    return Some(format!(
                        "step {step}, event {i}: {name} is {new}, was {was}"
                    ));
                }
            }
            if before.len() != new.len() {
                return Some(format!(
                    "step {step}, event {i}: says {} words, was {}: {:?}",
                    new.len(),
                    before.len(),
                    &before[new.len()..]
                ));
            }
            one.said = None;
        }
    }
    None
}

#[test]
fn every_chaser_lives_as_the_old_games_did() {
    let named = std::env::var("OLD_GAME_CHASES").ok();
    let file = named.clone().unwrap_or_else(|| {
        concat!(
            env!("CARGO_MANIFEST_DIR"),
            "/tests/old_game/chases-small.txt"
        )
        .to_owned()
    });
    let text = std::fs::read_to_string(&file).expect("the old game's answers");
    let recording = read(&text);
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = Rc::new(EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &lattice,
    ));
    let table = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let table = Json::parse(&std::fs::read_to_string(table).expect("the sizes")).expect("JSON");
    let sizes = Rc::new(PictureSizes::read(&table).expect("a whole table"));
    assert!(
        recording.lives.len() >= 8,
        "there were lives to compare: {}",
        recording.lives.len()
    );
    let differ: Vec<String> = recording
        .lives
        .iter()
        .filter_map(|life| {
            let map = &recording.maps[life.map];
            let why = differs(life, map, &rows, &sizes, named.is_some())?;
            Some(format!("{}: {why}", life.name))
        })
        .collect();
    assert!(
        differ.is_empty(),
        "{} of {} differ\n{}",
        differ.len(),
        recording.lives.len(),
        differ.join("\n")
    );
}
