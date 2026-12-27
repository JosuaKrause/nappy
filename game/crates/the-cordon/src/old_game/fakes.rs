//! What the comparison with the old game stands on: the words its recording is written in, and fakes of `ports` that
//! answer from it.

use crate::cordon::ParkCordon;
use base::{Cell, CellRect, Color, Json, OrderedMap, OrderedSet, Rect, RunTrace, Vec2};
use facts::{
    CityMap, CityNow, Corridor, EventId, EventPlan, FireStreets, FoundCorridor, Gates, GrownRoutes,
    Mover, Moves, ReachabilityGrid, RouteBranch, RouteTree, RunState, TrafficSignals, WorldMap,
};
use ports::{
    AroundHer, BuildAsk, BuildsPlans, Cordon, DaysPlans, EventIs, EventNow, EventPhase, EventReach,
    EventWord, EventsAtHand, FakeClock, FakeCrowd, FakeDawn, FakeFronts, FakeLegs, FakePlaces,
    FakePlans, FakeReach, FakeStreet, GroundAndPlans, HerNow, LiveEvents, ParkFolk, ParkPersonSeen,
    PathAsk, SeenGround, Sight, Start, StartAsk, StartRule, Told, Walked, WarningBoard, WayFinder,
    WhereToStart,
};
use rows::{EventCatalogue, PictureSizes};
use std::cell::RefCell;
use std::collections::BTreeMap;
use std::rc::Rc;

pub fn f(x: f64) -> String {
    format!("{:016x}", x.to_bits())
}

pub fn v(p: Vec2) -> String {
    format!(
        "{:08x} {:08x}",
        (p.x() as f32).to_bits(),
        (p.y() as f32).to_bits()
    )
}

pub fn way(points: &[Vec2]) -> String {
    let mut out = points.len().to_string();
    for &p in points {
        out.push(' ');
        out.push_str(&v(p));
    }
    out
}

pub fn r(rect: CellRect) -> String {
    format!(
        "{} {} {} {}",
        rect.position.x, rect.position.y, rect.size.x, rect.size.y
    )
}

/// The words of a line, read one after another.
pub struct Words<'a>(std::str::SplitWhitespace<'a>);

impl<'a> Words<'a> {
    pub fn of(line: &'a str) -> Self {
        Self(line.split_whitespace())
    }
    pub fn next(&mut self) -> &'a str {
        self.0.next().expect("a word")
    }
    pub fn whole(&mut self) -> i64 {
        self.next().parse().expect("a whole number")
    }
    pub fn float(&mut self) -> f64 {
        f64::from_bits(u64::from_str_radix(self.next(), 16).expect("a float's bits"))
    }
    pub fn single(&mut self) -> f64 {
        f64::from(f32::from_bits(
            u32::from_str_radix(self.next(), 16).expect("a single's bits"),
        ))
    }
    pub fn place(&mut self) -> Vec2 {
        let x = self.single();
        let y = self.single();
        Vec2::new(x, y)
    }
    pub fn places(&mut self) -> Vec<Vec2> {
        let n = self.whole();
        (0..n).map(|_| self.place()).collect()
    }
    pub fn rest(&mut self) -> String {
        self.0.clone().collect::<Vec<_>>().join(" ")
    }
}

/// What the recording answers in one step: each question, spelled as the recorder spells it, and its answer.
#[derive(Default)]
struct Answers(BTreeMap<String, String>);

impl Answers {
    fn of(&self, question: &str) -> Words<'_> {
        let answer = self
            .0
            .get(question)
            .unwrap_or_else(|| panic!("the old game was not asked: {question}"));
        Words::of(answer)
    }

    /// Splits a recorded line into the question and its answer.
    fn take(&mut self, line: &str) {
        let words: Vec<&str> = line.split_whitespace().collect();
        let places = |at: usize| words[at].parse::<usize>().expect("a count") * 2 + 1;
        let question = match words[0] {
            "ns" => 5,
            // from, the points, the distance
            "nw" => 3 + places(3) + 1,
            "np" => 14,
            "nt" => 1 + places(1),
            "a" => 4,
            other => panic!("no question {other}"),
        };
        self.0
            .insert(words[..question].join(" "), words[question..].join(" "));
    }
}

#[derive(Default)]
pub struct RecordedWays(Answers);

impl RecordedWays {
    pub fn take(&mut self, line: &str) {
        self.0.take(line);
    }
}

impl WayFinder for RecordedWays {
    fn passable_at(&self, _: &dyn WorldMap, _: Vec2, _: Mover) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn step(&self, _: &dyn WorldMap, from: Vec2, by: Vec2, _: Mover) -> Vec2 {
        self.0.of(&format!("ns {} {}", v(from), v(by))).place()
    }
    fn move_to(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover) -> Vec2 {
        unimplemented!("not asked by the cordon")
    }
    fn walk(
        &self,
        _: &dyn WorldMap,
        from: Vec2,
        points: &[Vec2],
        distance: f64,
        _: Mover,
    ) -> Walked {
        let question = format!("nw {} {} {}", v(from), way(points), f(distance));
        let mut words = self.0.of(&question);
        let at = words.place();
        let left = words.places();
        let heading = words.place();
        let travelled = words.float();
        let stopped = words.whole() == 1;
        let toward = words.place();
        let unwalked = words.float();
        Walked {
            at,
            left,
            heading,
            travelled,
            stopped,
            toward,
            unwalked,
        }
    }
    fn clear_line(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover, _: &[Cell]) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn is_open_way(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn path(&self, _: &dyn WorldMap, asked: &PathAsk) -> Vec<Vec2> {
        let question = format!(
            "np {} {} {} {} {}",
            v(asked.from),
            v(asked.to),
            r(asked.avoid),
            r(asked.inner),
            f(asked.near)
        );
        self.0.of(&question).places()
    }
    fn reaches(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover, _: f64, _: &[Cell]) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn way_out(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: f64,
        _: Mover,
        _: CellRect,
    ) -> Vec<Vec2> {
        unimplemented!("not asked by the cordon")
    }
    fn trim(&self, _: &dyn WorldMap, route: &[Vec2], _: Mover) -> Vec<Vec2> {
        self.0.of(&format!("nt {}", way(route))).places()
    }
}

#[derive(Default)]
pub struct RecordedStarts(Answers);

impl RecordedStarts {
    pub fn take(&mut self, line: &str) {
        self.0.take(line);
    }
}

/// The number the old game gives each rule.
fn rule_number(rule: StartRule) -> u8 {
    match rule {
        StartRule::LegalGround => 0,
        StartRule::GroundEvenIfHeld => 1,
        StartRule::OpenToIt => 2,
        StartRule::OutOfSight => 3,
        StartRule::OffTheView => 4,
        StartRule::DrawingOffTheView => 5,
        StartRule::ClearOfTheBoundary => 6,
        StartRule::ClearRun => 7,
        StartRule::ReachesHer => 8,
    }
}

impl WhereToStart for RecordedStarts {
    fn allows(&self, _: Sight<'_>, rules: &[StartRule], _: &StartAsk, at: Vec2) -> bool {
        rules.iter().all(|&rule| {
            let question = format!("a {} {}", rule_number(rule), v(at));
            self.0.of(&question).whole() == 1
        })
    }
    fn is_open_where_legal(&self, _: Sight<'_>, _: &StartAsk, _: Cell) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn comes_to_her(&self, _: Sight<'_>, _: &StartAsk, _: Vec2, _: Vec2) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn start_out_of_sight(&self, _: Sight<'_>, _: &StartAsk, _: &[Vec2], _: bool) -> Option<Start> {
        unimplemented!("not asked by the cordon")
    }
    fn across_the_street(&self, _: Sight<'_>, _: &StartAsk) -> Vec2 {
        unimplemented!("not asked by the cordon")
    }
    fn just_out_of_sight(&self, _: Sight<'_>, _: Rect, _: Vec2, _: Vec2) -> Vec2 {
        unimplemented!("not asked by the cordon")
    }
}

/// The live events, as the recording's `pe` and `pa` lines stand them.
pub struct RecordedEvents {
    rows: Rc<EventCatalogue>,
    ids: Vec<EventId>,
    now: Vec<Option<EventNow>>,
    /// What the old game's sending off made of each, taken when it is told.
    after: BTreeMap<usize, String>,
    /// What was told in this step, as the recorder writes it.
    told: Vec<String>,
}

impl RecordedEvents {
    pub fn new(rows: Rc<EventCatalogue>) -> Self {
        Self {
            rows,
            ids: Vec::new(),
            now: Vec::new(),
            after: BTreeMap::new(),
            told: Vec::new(),
        }
    }

    pub fn begin_step(&mut self) {
        self.after.clear();
        self.told.clear();
    }

    pub fn told(&self) -> &[String] {
        &self.told
    }

    pub fn will_become(&mut self, number: usize, words: String) {
        self.after.insert(number, words);
    }

    /// The words of a line after its number: the row, the place, the phase and what is left of its way out.
    pub fn stands(&mut self, number: usize, words: &mut Words<'_>) {
        let row = words.next();
        let place = words.place();
        let phase = words.whole();
        let way_left = words.places();
        while self.now.len() <= number {
            self.now.push(None);
        }
        let id = EventId {
            seat: u32::try_from(number).expect("few"),
            filling: 1,
        };
        self.now[number] = (phase < 2).then(|| EventNow {
            id,
            row: self.rows.by_id(row).expect("a row of the city"),
            logged_name: row.to_string(),
            place,
            body_place: place,
            facing: Vec2::new(0.0, 1.0),
            velocity: Vec2::ZERO,
            phase: if phase == 1 {
                EventPhase::Leaving
            } else {
                EventPhase::Running
            },
            age: 0.0,
            reach: EventReach::default(),
            is: EventIs::default(),
            solid: None,
            solid_box: None,
            drawn: Rect::default(),
            ways: Vec::new(),
            way_left,
            loss_name: row.to_string(),
            guard: None,
            vehicle: None,
        });
        if phase < 2 && !self.ids.contains(&id) {
            self.ids.push(id);
        }
    }
}

impl LiveEvents for RecordedEvents {
    fn ids(&self) -> &[EventId] {
        &self.ids
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        self.now.get(id.seat as usize).and_then(Option::as_ref)
    }
    fn seen(&self, _: EventId) -> Option<&ports::EventSeen> {
        unimplemented!("not asked by the cordon")
    }
    fn bodies_on(&self, _: Rect) -> Vec<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn loudest_at(&self, _: EventId, _: Vec2) -> f64 {
        unimplemented!("not asked by the cordon")
    }
    fn mean_at(&self, _: EventId, _: Vec2) -> f64 {
        unimplemented!("not asked by the cordon")
    }
    fn landed(&self, _: EventId) -> ports::Landed {
        unimplemented!("not asked by the cordon")
    }
    fn stance(&self, _: EventId) -> Option<&facts::BodyStance> {
        unimplemented!("not asked by the cordon")
    }
    fn ends_her_day_at(&self, _: EventId, _: &dyn WorldMap, _: &dyn WayFinder, _: &HerNow) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn closes_on(&self, _: EventId, _: &dyn WorldMap, _: &HerNow) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn field_reaches(&self, _: EventId, _: Vec2) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn would_hold_her(&self, _: Vec2) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
}

impl EventsAtHand for RecordedEvents {
    fn spawn(&mut self, _: &mut GroundAndPlans<'_>, _: &ports::Spawn) -> EventId {
        unimplemented!("not asked by the cordon")
    }
    fn rolls_a_pelican(&mut self, _: &mut GroundAndPlans<'_>, _: &Rc<rows::EventDef>) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn tell(
        &mut self,
        _: &mut GroundAndPlans<'_>,
        _: Option<&HerNow>,
        id: EventId,
        word: EventWord,
    ) {
        let number = id.seat as usize;
        match word {
            EventWord::LeaveAlong {
                way: to,
                speed,
                keep_off,
            } => {
                self.told.push(format!(
                    "lv {number} {} {} {}",
                    f(speed.unwrap_or(0.0)),
                    way(&to),
                    r(keep_off)
                ));
                if let Some(after) = self.after.remove(&number) {
                    self.stands(number, &mut Words::of(&after));
                }
            }
            EventWord::TakeAway => {
                self.told.push(format!("rt {number}"));
                self.now[number] = None;
            }
            _ => panic!("the cordon tells an event nothing else"),
        }
    }
    fn tell_in_the_crowd(
        &mut self,
        _: &mut GroundAndPlans<'_>,
        _: Option<&HerNow>,
        _: &ports::CrowdAtHand<'_>,
        _: EventId,
        _: EventWord,
    ) {
        unimplemented!("not asked by the cordon")
    }
    fn stream(&mut self, _: &mut GroundAndPlans<'_>, _: facts::PlanId, _: bool) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn move_the_body(&mut self, _: &mut GroundAndPlans<'_>, _: facts::PlanId) {
        unimplemented!("not asked by the cordon")
    }
    fn swap_section(
        &mut self,
        _: &mut GroundAndPlans<'_>,
        _: &[facts::PlanId],
        _: facts::PlanId,
    ) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn of_plan(&self, _: facts::PlanId) -> Option<EventId> {
        None
    }
    fn may_set_off(&self, _: &dyn DaysPlans, _: facts::PlanId) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn set_off(&mut self, _: &mut GroundAndPlans<'_>, _: facts::PlanId) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn let_go_of_the_last(&mut self, _: &mut GroundAndPlans<'_>, _: facts::PlanId, _: Vec2) {
        unimplemented!("not asked by the cordon")
    }
}

struct ParkOne {
    at: Vec2,
    who: &'static str,
    is_a_child: bool,
    coat: Color,
    pose: &'static str,
    taken: bool,
}

#[derive(Default)]
pub struct RecordedPark {
    people: Vec<ParkOne>,
    /// Who gets up later than they are asked to: by the person and the bits of the asking.
    gets_up: BTreeMap<(u32, u64), f64>,
}

impl RecordedPark {
    pub fn stand(
        &mut self,
        at: Vec2,
        who: &'static str,
        is_a_child: bool,
        coat: Color,
        pose: &'static str,
    ) {
        self.people.push(ParkOne {
            at,
            who,
            is_a_child,
            coat,
            pose,
            taken: false,
        });
    }

    pub fn sits_on(&mut self, person: u32, after: f64, gets_up_in: f64) {
        self.gets_up.insert((person, after.to_bits()), gets_up_in);
    }
}

impl ParkFolk for RecordedPark {
    fn people_on(&self, _: CellRect) -> Vec<(u32, Vec2)> {
        (0..)
            .zip(&self.people)
            .filter(|(_, p)| !p.taken)
            .map(|(n, p)| (n, p.at))
            .collect()
    }
    fn seats_taken(&self) -> Vec<Vec2> {
        unimplemented!("not asked by the cordon")
    }
    fn gets_up_in(&self, person: u32, after: f64) -> f64 {
        *self
            .gets_up
            .get(&(person, after.to_bits()))
            .unwrap_or(&after)
    }
    fn take(&mut self, person: u32) -> Option<ParkPersonSeen> {
        let p = self.people.get_mut(person as usize)?;
        p.taken = true;
        Some(ParkPersonSeen {
            place_before: p.at,
            place: p.at,
            facing: Vec2::new(0.0, 1.0),
            figure: p.who,
            is_a_child: p.is_a_child,
            coat: p.coat,
            doing: p.pose,
            clock: 0.0,
        })
    }
}

/// A builder that builds nothing: the cordon asks for no plan.
struct NoBuilds;

impl BuildsPlans for NoBuilds {
    fn build(&self, _: CityNow<'_>, _: &BuildAsk, _: &mut base::Random) -> Option<EventPlan> {
        None
    }
    fn room_along(&self, _: CityNow<'_>, _: Cell, _: Cell) -> u32 {
        0
    }
}

/// A route tree with no route: the cordon reads none.
fn no_routes(map: &CityMap, today: &facts::Today) -> RouteTree {
    let city = CityNow { map, today };
    let grid = Rc::new(ReachabilityGrid::build(city, None));
    let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), map);
    let grown = GrownRoutes {
        branches: vec![RouteBranch {
            area: Cell::default(),
            routes: vec![Vec::new()],
        }],
        parents: OrderedMap::new(),
        branches_of_node: std::iter::empty().collect(),
        home_nodes: Vec::new(),
        home_street: None,
        streets: Vec::new(),
        adopted: Vec::new(),
        end_tiles: OrderedSet::new(),
    };
    RouteTree::grown(grown, grid, corridor, map)
}

fn baked_sizes() -> PictureSizes {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    let json = Json::parse(&text).expect("JSON");
    PictureSizes::read(&json).expect("the pictures' sizes")
}

/// What one step is lent that changes or is asked from the recording.
pub struct Step<'a> {
    pub her: &'a HerNow,
    pub city: &'a mut ports::FakeCity,
    pub ways: &'a RecordedWays,
    pub starts: &'a RecordedStarts,
    pub plans: &'a mut FakePlans,
    pub events: &'a mut RecordedEvents,
    pub folk: &'a mut RecordedPark,
    pub fires: &'a FireStreets,
    pub run: &'a mut RunState,
    pub lights: &'a TrafficSignals,
    pub gates: &'a Gates,
    pub moves: &'a mut Moves,
}

/// All a step is lent that the cordon neither asks nor changes, kept from step to step.
pub struct Lent {
    rows: Rc<EventCatalogue>,
    sizes: PictureSizes,
    routes: RouteTree,
    view: SeenGround,
    street: FakeStreet,
    legs: FakeLegs,
    fronts: FakeFronts,
    clock: FakeClock,
    judge: FakePlaces,
    book: FakePlaces,
    draw: FakeDawn,
    reach: FakeReach,
    warnings: WarningBoard,
    fronts_do: Vec<ports::FrontOrder>,
    crowd: RefCell<FakeCrowd>,
}

impl Lent {
    pub fn new(city: &ports::FakeCity, rows: Rc<EventCatalogue>) -> Self {
        Self {
            rows,
            sizes: baked_sizes(),
            routes: no_routes(&city.map, &city.today),
            view: SeenGround {
                picture: Rect::default(),
                margin: 0.0,
                covered: None,
            },
            street: FakeStreet::default(),
            legs: FakeLegs::default(),
            fronts: FakeFronts::default(),
            clock: FakeClock::default(),
            judge: FakePlaces::default(),
            book: FakePlaces::default(),
            draw: FakeDawn::default(),
            reach: FakeReach::default(),
            warnings: WarningBoard::default(),
            fronts_do: Vec::new(),
            crowd: RefCell::new(FakeCrowd::default()),
        }
    }

    /// Lends the whole of it for one step of `cordon`; what was told, and the lines the log was given.
    pub fn step(
        &mut self,
        cordon: &mut ParkCordon,
        delta: f64,
        step: Step<'_>,
    ) -> (Vec<Told>, Vec<String>) {
        let mut told = Vec::new();
        let mut trace = RunTrace::new();
        let crowd = self.crowd.borrow();
        let mut around = AroundHer {
            her: step.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: &self.routes,
            first_days_route: None,
            fires: step.fires,
            run: step.run,
            view: &self.view,
            passers_by: &*crowd,
            ways: step.ways,
            starts: step.starts,
            ground: &self.street,
            builds: &NoBuilds,
            legs: &self.legs,
            fronts: &self.fronts,
            lands: None,
            lights: step.lights,
            clock: &self.clock,
            on: GroundAndPlans {
                ground: step.city,
                ways: step.ways,
                plans: step.plans,
                moves: step.moves,
                gates: step.gates,
                told: &mut told,
            },
            judge: &mut self.judge,
            book: &mut self.book,
            draw: &mut self.draw,
            reach: &mut self.reach,
            events: step.events,
            warnings: &mut self.warnings,
            fronts_do: &mut self.fronts_do,
            trace: &mut trace,
        };
        cordon.step(delta, &mut around, step.folk);
        let notes = trace.take().into_iter().map(|note| note.text).collect();
        (told, notes)
    }
}
