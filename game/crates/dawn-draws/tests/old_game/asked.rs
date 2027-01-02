//! The units of whole dawns drawn beside the old game's: each unit's bag, every plan it has built and judged, and what it
//! drew.
//!
//! **An answer is looked up by the question and never by its order**: a plan built by its row, its tile and where its
//! stream stood, a verdict by the plan and the plans it is judged among, a bag by its seed. What the old game was not asked
//! has no answer and is a fault.

mod walked;

use crate::book::{place_at, rows_of, words_of};
use crate::files::{
    self, City, Day, area, field, list, place, role_of, said, same_word, tile, whole, wholes, yes,
};
use base::{BlockerRole, Cell, Json, Random, Rect, StreetSide, Vec2};
use dawn_draws::DawnDraws;
use facts::record::from_bits;
use facts::{CityNow, EventPlan, Gates, Moves, PlanId, WorldMap};
use ports::{
    BuildAsk, BuildsPlans, DawnsDraw, DaysPlans, DrawAsk, FakeCity, FakePlans, FakeWays, FrontStop,
    GroundAndPlans, GroundForRows, GroundWeights, JudgeAsk, MakesBags, MakesTheDraw, PlaceBook,
    RoomLeft, RoomOnTheStreet, UnitId, ViewBag,
};
use rows::EventDef;
use rows::event_rules::role_for;
use std::cell::RefCell;
use std::collections::{BTreeMap, VecDeque};
use std::rc::Rc;

/// How many differences of a day are told before it is given up.
const TOLD: usize = 12;

/// Lends the ground and the plans for one call.
pub fn with_the_street(
    city: &mut FakeCity,
    plans: &mut FakePlans,
    each: impl FnOnce(&mut GroundAndPlans<'_>),
) {
    let ways = FakeWays::default();
    let mut moves = Moves::default();
    let gates = Gates::default();
    let mut told = Vec::new();
    each(&mut GroundAndPlans {
        ground: city,
        ways: &ways,
        plans,
        moves: &mut moves,
        gates: &gates,
        told: &mut told,
    });
}

type Fill = Vec<(Option<String>, u32)>;

struct BagTold {
    fill: String,
    /// What the unit weighs each marble of the fill, in the fill's order.
    weights: Vec<u64>,
    came: VecDeque<Json>,
}

struct Built {
    within: base::CellRect,
    passes: bool,
    plan: Option<(Vec2, Vec<Vec2>, Vec2)>,
    state: i64,
}

#[derive(Default)]
struct Told {
    day: i64,
    wide: i32,
    weights: Vec<i64>,
    own: BTreeMap<String, (bool, Vec<bool>)>,
    fills: BTreeMap<String, Fill>,
    bags: RefCell<BTreeMap<i64, VecDeque<BagTold>>>,
    built: BTreeMap<(String, Cell, i64), Built>,
    rooms: BTreeMap<(i64, Cell, i64, i64), RoomLeft>,
    roles: BTreeMap<i64, BlockerRole>,
    faults: RefCell<Vec<String>>,
    /// How many questions were answered.
    answered: RefCell<[usize; 3]>,
}

/// What the old game answered, in the place of the judge, the builder, the ground and the bags.
#[derive(Clone)]
struct Answers(Rc<Told>);

impl Answers {
    fn read(lines: &[Json], day: i64, wide: i32) -> Self {
        let mut told = Told {
            day,
            wide,
            ..Told::default()
        };
        for line in lines {
            let line = list(line);
            let number = |at: usize| said(&line[at]).parse::<i64>().expect("a number");
            match said(&line[0]) {
                "day" => told.weights = wholes(field(&line[1], "weights")),
                "row" => {
                    let mut own = Vec::new();
                    for (turn, times) in wholes(&line[3]).into_iter().enumerate() {
                        own.extend(std::iter::repeat_n(turn % 2 == 1, times as usize));
                    }
                    told.own
                        .insert(said(&line[1]).to_owned(), (yes(&line[2]), own));
                }
                "fill" => {
                    let marble = |of: &Json| {
                        let id = said(&list(of)[0]);
                        (
                            (!id.is_empty()).then(|| id.to_owned()),
                            whole(&list(of)[1]) as u32,
                        )
                    };
                    let fill = list(&line[3]).iter().map(marble).collect();
                    told.fills
                        .insert(format!("{} {}", said(&line[1]), said(&line[2])), fill);
                }
                "unit" => {
                    let weights = list(&line[5]).iter().flat_map(|run| {
                        let weight = from_bits(&list(run)[0]).expect("a weight");
                        std::iter::repeat_n(weight.to_bits(), whole(&list(run)[1]) as usize)
                    });
                    let bag = BagTold {
                        fill: format!("{} {}", said(&line[2]), said(&line[3])),
                        weights: weights.collect(),
                        came: list(&line[6]).iter().cloned().collect(),
                    };
                    let bags = told.bags.get_mut();
                    bags.entry(number(4)).or_default().push_back(bag);
                }
                "build" => {
                    let plan = line[7].as_list().map(|all| {
                        let way = list(&all[1]).iter().map(place).collect();
                        (place(&all[0]), way, place(&all[2]))
                    });
                    let built = Built {
                        within: area(&line[3]),
                        passes: yes(&line[4]),
                        plan,
                        state: number(6),
                    };
                    told.built.insert(
                        (said(&line[1]).to_owned(), tile(&line[2]), number(5)),
                        built,
                    );
                }
                "room" => {
                    let candidate = whole(&line[1]);
                    let key = (candidate, tile(&line[3]), whole(&line[4]), whole(&line[5]));
                    let left = RoomLeft {
                        room: from_bits(&line[6]).expect("a room"),
                        is_the_grounds: yes(&line[7]),
                    };
                    let other = told.rooms.insert(key, left);
                    assert!(
                        other.is_none_or(|other| other.room == left.room),
                        "one question has two answers: {line:?}"
                    );
                    told.roles.insert(candidate, role_of(whole(&line[8])));
                }
                _ => {}
            }
        }
        Self(Rc::new(told))
    }

    fn fault(&self, what: String) {
        self.0.faults.borrow_mut().push(what);
    }

    fn own(&self, row: &EventDef) -> &(bool, Vec<bool>) {
        self.0.own.get(row.id()).expect("a row the units draw")
    }
}

impl GroundForRows for Answers {
    fn offers_for(&self, _row: &Rc<EventDef>, _side: Option<StreetSide>) -> &[(Cell, f64)] {
        unreachable!("a draw asks tile by tile")
    }
    fn offers_for_role(&self, _row: &Rc<EventDef>, _role: BlockerRole) -> &[(Cell, f64)] {
        unreachable!("a draw asks tile by tile")
    }
    fn is_offered(&self, row: &Rc<EventDef>, role: BlockerRole, at: Cell) -> bool {
        assert_eq!(role, role_for(row, self.0.day), "{}", row.id());
        self.own(row).1[(at.y * self.0.wide + at.x) as usize]
    }
    fn weight_on_the_routes(&self) -> i64 {
        self.0.weights[1]
    }
    fn fronts_short_of_road(&self, _row: &Rc<EventDef>) -> &[Cell] {
        unreachable!("a draw sends no engine")
    }
    fn stops_for(&self, _: CityNow<'_>, _: Vec2, _: f64, _: Vec2) -> Vec<FrontStop> {
        unreachable!("a draw sends no engine")
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        unreachable!("a draw stands no mast")
    }
    fn may_hold_a_mast(&self, _city: CityNow<'_>, _at: Vec2) -> bool {
        unreachable!("a draw stands no mast")
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        unreachable!("a draw pastes no poster")
    }
    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool {
        self.own(row).0
    }
    fn weights(&self) -> GroundWeights {
        let [precinct, _, rim, gap, deep] = self.0.weights[..] else {
            unreachable!("five weights")
        };
        GroundWeights {
            precinct,
            rim,
            gap,
            deep,
        }
    }
}

impl BuildsPlans for Answers {
    fn build(&self, _city: CityNow<'_>, asked: &BuildAsk, draws: &mut Random) -> Option<EventPlan> {
        self.0.answered.borrow_mut()[0] += 1;
        let key = (asked.row.id().to_owned(), asked.tile, draws.state());
        let Some(built) = self.0.built.get(&key) else {
            self.fault(format!("no plan was asked for as {key:?}"));
            return None;
        };
        if (built.within, built.passes) != (asked.within, asked.passes_todays_bodies) {
            self.fault(format!("{key:?} was built otherwise: {asked:?}"));
        }
        // One draw of a part of 1 takes up to two numbers of the stream.
        for _ in 0..2 {
            if draws.state() != built.state {
                draws.randi();
            }
        }
        if draws.state() != built.state {
            self.fault(format!("{key:?} draws more than once"));
        }
        let (at, way, faces) = built.plan.as_ref()?;
        let mut plan = EventPlan::new(&asked.row, *at, way);
        plan.face(*faces);
        Some(plan)
    }
    fn room_along(&self, _city: CityNow<'_>, _tile: Cell, _way: Cell) -> u32 {
        unreachable!("a draw asks for whole plans")
    }
}

impl RoomOnTheStreet for Answers {
    fn room(
        &mut self,
        _city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        at: Cell,
        among: &[&EventPlan],
    ) -> RoomLeft {
        self.0.answered.borrow_mut()[1] += 1;
        let sums: Vec<String> = among
            .iter()
            .map(|plan| words_of(plan, plan.role()).to_string())
            .collect();
        let key = (
            words_of(candidate, role),
            at,
            among.len() as i64,
            base::hash::hash_text(&sums.join(",")),
        );
        if let Some(left) = self.0.rooms.get(&key) {
            return *left;
        }
        let near: Vec<i64> = self
            .0
            .rooms
            .keys()
            .filter(|known| known.0 == key.0 && known.1 == at)
            .map(|known| known.2)
            .collect();
        self.fault(format!(
            "{} in the role {role:?} at {at:?} was not judged among these {}; it was among {near:?}",
            candidate.row_id(),
            among.len()
        ));
        RoomLeft {
            room: f64::NEG_INFINITY,
            is_the_grounds: false,
        }
    }
    fn go_on_with_room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        at: Cell,
        among: &[&EventPlan],
    ) -> Option<RoomLeft> {
        Some(self.room(city, candidate, role, at, among))
    }
    fn role_it_takes(
        &self,
        _city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
    ) -> BlockerRole {
        let known = self.0.roles.get(&words_of(candidate, role));
        known.copied().unwrap_or(role)
    }
    fn keeps_her_lines(&mut self, _: CityNow<'_>, _: &EventPlan, _: &[&EventPlan]) -> bool {
        unreachable!("a draw asks for the room")
    }
    fn keep_quiet(&mut self, _ground: &[Rect]) {
        unreachable!("dawn says what is kept quiet")
    }
    fn round(&self, _candidate: &EventPlan, _among: &[&EventPlan]) -> Vec<usize> {
        unreachable!("a draw asks for the room")
    }
}

/// A bag of the old game: what came up in it, and whether it was taken.
struct AnsweredBag {
    of: Answers,
    fill: Vec<Option<&'static str>>,
    told: BagTold,
    seed: i64,
}

impl AnsweredBag {
    fn hears(&mut self, taken: bool) {
        if self.told.came.pop_front() != Some(Json::Bool(taken)) {
            self.of
                .fault(format!("bag {}: a marble taken is {taken}", self.seed));
        }
    }
}

impl ViewBag for AnsweredBag {
    fn come_up(&mut self, scale: &dyn Fn(&str) -> f64) -> Option<&'static str> {
        self.of.0.answered.borrow_mut()[2] += 1;
        let weights: Vec<u64> = self
            .fill
            .iter()
            .map(|marble| marble.map_or(1.0, scale).to_bits())
            .collect();
        if weights != self.told.weights {
            self.of
                .fault(format!("bag {}: the unit weighs otherwise", self.seed));
        }
        match self.told.came.pop_front() {
            Some(Json::Text(id)) if id.is_empty() => None,
            Some(Json::Text(id)) => {
                let marble = self.fill.iter().flatten().find(|marble| **marble == id);
                Some(marble.expect("a marble of the fill"))
            }
            other => {
                self.of
                    .fault(format!("bag {}: a marble more, {other:?}", self.seed));
                None
            }
        }
    }
    fn take(&mut self) {
        self.hears(true);
    }
    fn refuse(&mut self) {
        self.hears(false);
    }
}

impl Drop for AnsweredBag {
    fn drop(&mut self) {
        if !self.told.came.is_empty() {
            let left = self.told.came.len();
            self.of
                .fault(format!("bag {}: {left} words of it unheard", self.seed));
        }
    }
}

impl MakesBags for Answers {
    fn bag(&self, fill: &[(Option<&'static str>, u32)], seed: i64) -> Box<dyn ViewBag> {
        let next = |bags: &mut BTreeMap<i64, VecDeque<BagTold>>| bags.get_mut(&seed)?.pop_front();
        let told = next(&mut self.0.bags.borrow_mut()).unwrap_or_else(|| {
            panic!(
                "no unit draws from a bag of the seed {seed} now; {:?}",
                self.0.faults.borrow()
            )
        });
        let known = &self.0.fills[&told.fill];
        let ours: Fill = fill
            .iter()
            .map(|(id, count)| (id.map(str::to_owned), *count))
            .collect();
        if *known != ours {
            self.fault(format!(
                "the bag of {} holds {ours:?}, was {known:?}",
                told.fill
            ));
        }
        Box::new(AnsweredBag {
            of: self.clone(),
            fill: fill.iter().map(|(id, _)| *id).collect(),
            told,
            seed,
        })
    }
    fn kept(&self) -> Rc<dyn MakesBags> {
        Rc::new(self.clone())
    }
}

/// A day with its book and its draw, answered by the old game.
struct Drawing {
    day: Day,
    rows: Vec<Rc<EventDef>>,
    book: Box<dyn PlaceBook>,
    draw: Box<dyn DawnsDraw>,
    answers: Answers,
    plans: FakePlans,
    ground: FakeCity,
}

impl Drawing {
    fn new(city: &City, day: Day, lines: &[Json]) -> Self {
        let wide = day.ground.size_in_tiles().x;
        let answers = Answers::read(lines, day.day, wide);
        let said_of_it = &list(&lines[0])[1];
        let mut book = DawnDraws.book(day.now(), &day.walk);
        day.assign_all(book.as_mut());
        // The first days' lessons close places to a draw and put nothing there, which no file of the recorder says.
        let open = wholes(field(said_of_it, "open"));
        for id in book.open() {
            if !open.contains(&i64::from(id.0)) {
                assert!(day.day <= 2, "{}: {id:?} is open, and was not", day.at);
                book.record(id, None);
            }
        }
        let ours: Vec<i64> = book.open().iter().map(|id| i64::from(id.0)).collect();
        assert_eq!(ours, open, "{}: the open places, in their order", day.at);
        let standing: Vec<EventPlan> = wholes(field(said_of_it, "standing"))
            .into_iter()
            .map(|at| day.plans.plan(PlanId(at as u32)).clone())
            .collect();
        let piles = files::tiles(field(said_of_it, "piles"));
        let judge = DawnDraws.judge(
            &JudgeAsk {
                day: day.day,
                corridor: Some(day.corridor()),
                sack_piles: &piles,
                seed: day.seed(),
                standing: &standing,
                she_starts_at: Some(place(field(said_of_it, "she_starts_at"))),
                takes_the_roomiest: false,
                keeps_routes_on_the_run: true,
                passes_todays_bodies: true,
            },
            Rc::new(answers.clone()),
            Rc::new(answers.clone()),
            Box::new(answers.clone()),
        );
        let rows = rows_of(city, &day);
        let asked = DrawAsk {
            spec: &day.spec,
            seed: day.seed(),
            rows: &rows,
            placed: &day.placed(),
            corridor: Some(day.corridor()),
        };
        let draw = DawnDraws.draw(day.now(), &asked, book.as_ref(), judge, &answers);
        Self {
            plans: day.plans.clone(),
            ground: day.ground.clone(),
            day,
            rows,
            book,
            draw,
            answers,
        }
    }

    fn draw(&mut self, unit: UnitId) -> Vec<PlanId> {
        let mut laid = Vec::new();
        let (draw, book) = (&mut self.draw, &mut self.book);
        with_the_street(&mut self.ground, &mut self.plans, |on| {
            laid = draw.draw(unit, on, book.as_mut());
        });
        laid
    }

    fn differs(&self, what: String) {
        self.answers.fault(what);
    }

    fn has_faults(&self) -> bool {
        self.answers.0.faults.borrow().len() >= TOLD
    }

    /// The day's faults; the bags still held are let go first, which says what of them was not heard.
    fn over(self) -> Vec<String> {
        let (at, answers) = (self.day.at.clone(), self.answers.clone());
        let [built, judged, marbles] = *answers.0.answered.borrow();
        println!("{at}: {marbles} marbles came up, {built} plans were built, {judged} judged");
        drop(self);
        let faults = answers.0.faults.borrow();
        let mut told: Vec<String> = faults.iter().map(|what| format!("{at}: {what}")).collect();
        told.truncate(TOLD);
        told
    }
}

/// Holds what `unit` drew to the recorded unit.
fn holds_the_unit(city: &City, on: &Drawing, unit: &Json, laid: &[PlanId]) {
    let name = said(field(unit, "name"));
    let told: Vec<EventPlan> = list(field(unit, "rows"))
        .iter()
        .map(|row| files::plan(city, on.day.day, row))
        .collect();
    let of = |plan: &EventPlan| {
        let words = words_of(plan, plan.role());
        (
            plan.row_id(),
            words,
            plan.is_placed(),
            plan.body_at() == plan.placed_at(),
        )
    };
    let ours: Vec<_> = laid.iter().map(|id| of(on.plans.plan(*id))).collect();
    let theirs: Vec<_> = told.iter().map(of).collect();
    if ours != theirs {
        on.differs(format!("{name} drew {ours:?}, was {theirs:?}"));
    }
    let locations = wholes(field(unit, "locations"));
    for (at, held) in locations.into_iter().zip(list(field(unit, "holds"))) {
        let id = place_at(at);
        let ours = on
            .book
            .held_by(id)
            .and_then(|plan| laid.iter().position(|one| *one == plan));
        let theirs = files::maybe(held).map(|at| whole(at) as usize);
        if ours != theirs {
            on.differs(format!("{name}: place {at} holds {ours:?}, was {theirs:?}"));
        }
        if on.book.get(id).expect("a place").is_open() {
            on.differs(format!("{name}: place {at} is left open"));
        }
    }
    let view = said(field(unit, "view"));
    let place = |at: i64| on.book.get(place_at(at)).expect("a place").view();
    let nearest = wholes(field(unit, "locations"))
        .into_iter()
        .map(place)
        .min();
    if !same_word(&format!("{:?}", nearest.expect("a unit has a place")), view) {
        on.differs(format!("{name} is seen as {nearest:?}, was {view}"));
    }
}

fn a_dawn(city: &City, day: Day, lines: &[Json]) -> Vec<String> {
    let mut on = Drawing::new(city, day, lines);
    let units: Vec<Json> = list(field(&on.day.draws, "units")).to_vec();
    let mut is_whole = 0;
    for line in lines.iter().filter(|line| said(&list(line)[0]) == "unit") {
        let at = whole(&list(line)[1]);
        let laid = on.draw(UnitId(at as u32));
        holds_the_unit(city, &on, &units[at as usize], &laid);
        is_whole += 1;
        if on.has_faults() {
            return on.over();
        }
    }
    if is_whole == units.len() {
        holds_her_reach(&on, lines);
    }
    on.over()
}

/// Where she can get to once every unit has drawn, asked of a flood made at once and of one kept up draw by draw.
fn holds_her_reach(on: &Drawing, lines: &[Json]) {
    let dawns = on.day.plans.ids().len();
    let all: Vec<&EventPlan> = on.plans.ids().iter().map(|id| on.plans.plan(*id)).collect();
    let now = on.day.now();
    let at_once = DawnDraws.reach(now, &all);
    let mut kept_up = DawnDraws.reach(now, &all[..dawns]);
    for plan in &all[dawns..] {
        kept_up.shut_more(now, &[plan]);
    }
    let sum = |tiles: &mut dyn Iterator<Item = Cell>| {
        tiles.fold(0, |sum: i64, tile| {
            (sum * 31 + i64::from(tile.x) * 7 + i64::from(tile.y) * 1009) % 1_000_000_007
        })
    };
    for line in lines {
        let line = list(line);
        match said(&line[0]) {
            "reach" => {
                let to = tile(&line[1]);
                for reach in [&at_once, &kept_up] {
                    let way = reach.way_from_home(to, ports::WayOnFoot::AlongARoad);
                    let ours = (
                        reach.reaches(to, ports::WayOnFoot::AlongARoad),
                        way.len() as i64,
                        sum(&mut way.iter().copied()),
                    );
                    let theirs = (yes(&line[2]), whole(&line[3]), whole(&line[4]));
                    if ours != theirs {
                        on.differs(format!("the way to {to:?} is {ours:?}, was {theirs:?}"));
                    }
                }
            }
            "circle" => {
                let from = tile(&line[1]);
                let center = now.tile_to_world(from);
                let found = kept_up.paths_within(now, &[from], center, 420.0);
                let ours = (
                    found.len() as i64,
                    sum(&mut found.iter().map(|(tile, _)| *tile)),
                );
                if ours != (whole(&line[2]), whole(&line[3])) {
                    on.differs(format!("the circle round {from:?} is {ours:?}"));
                }
                if found
                    .iter()
                    .any(|(to, far)| *far != now.tile_to_world(*to).distance_to(center))
                {
                    on.differs(format!("a distance in the circle round {from:?}"));
                }
            }
            _ => {}
        }
    }
}

fn parsed(lines: &str) -> Vec<Json> {
    lines
        .lines()
        .map(|line| Json::parse(line).expect("a line of JSON"))
        .collect()
}

#[test]
fn the_units_of_a_dawn_draw_what_they_drew_in_the_old_game() {
    let asked = files::answers("asked");
    assert!(!asked.is_empty(), "no dawn was asked about");
    let mut faults = Vec::new();
    for (seed, day, lines) in asked {
        let city = files::city(seed);
        faults.extend(a_dawn(&city, files::day(&city, day), &parsed(&lines)));
    }
    assert!(faults.is_empty(), "\n{}", faults.join("\n"));
}
