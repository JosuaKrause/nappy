//! What the crate's rules stand a walk on: a small city drawn by hand, and fakes for all that is lent.
//!
//! The city is a street up the screen at the left (a sidewalk at columns 0 and 1, the road at 2 and 3, a sidewalk at 4
//! and 5), a crossing at row 3, her door at (8,2) and (9,2), a sidewalk at rows 4 and 5 and a park at columns 10 to 13.

use crate::{BadgeSeen, Book, Observer, Strands, Walk, session};
use base::{
    BabyState, Cell, CellRect, CitySizes, DayPhase, DayResult, OrderedMap, StreetLattice, Vec2,
};
use facts::{
    CityDraft, CityMap, CityNow, CityState, DayStreets, DayWalk, EscapeWalk, FireStreets,
    RegionPlan, RoadClosure, Today,
};
use ports::{
    BabyNow, DayNow, DaysPlans, FakeEvents, FakePage, FakePlans, FakeSources, HerNow, SourceId,
    Told,
};
use rows::EventCatalogue;
use std::rc::Rc;

pub(crate) const ROWS: [&str; 10] = [
    "..==..########",
    "..==..####,,,,",
    "..==..##HH,,,,",
    "..xx........,,",
    "..==..........",
    "..==..........",
    "..==..########",
    "..==..########",
    "..==..########",
    "..==..########",
];

/// The sizes the game is made with.
pub(crate) fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None)
}

pub(crate) fn rows() -> EventCatalogue {
    let chargers = EventCatalogue::shipped_charger_timing();
    EventCatalogue::new(&chargers, &Rc::new(lattice()))
}

/// The middle of a tile, in px.
pub(crate) fn at(x: i32, y: i32) -> Vec2 {
    lattice().grid().rect_of(CellRect::new(x, y, 1, 1)).center()
}

/// Routes that run over these cells, with these tiles their own and these branches on every tile.
#[derive(Clone, Debug, Default)]
pub(crate) struct Routes {
    pub corridor: Vec<Cell>,
    pub branches: Vec<i64>,
    pub cells: Vec<Cell>,
}

impl Strands for Routes {
    fn is_on_the_corridor(&self, tile: Cell) -> bool {
        self.corridor.contains(&tile)
    }
    fn branches_on(&self, _tile: Cell) -> Vec<i64> {
        self.branches.clone()
    }
    fn cells(&self) -> Vec<Cell> {
        self.cells.clone()
    }
}

/// All that a walk is lent, each part of it open to the test.
#[derive(Clone, Debug)]
pub(crate) struct Rig {
    pub map: CityMap,
    pub today: Today,
    pub closures: Vec<RoadClosure>,
    pub day: DayNow,
    pub her: HerNow,
    pub baby: BabyNow,
    pub events: FakeEvents,
    pub from_events: FakeSources,
    pub from_crowd: FakeSources,
    pub plans: FakePlans,
    pub arcs: CityState,
    pub routes: Option<Routes>,
    pub contact: Option<Vec2>,
    pub badges: Vec<BadgeSeen>,
    pub section: &'static str,
    pub rows: EventCatalogue,
}

impl Rig {
    pub(crate) fn new() -> Self {
        let lattice = lattice();
        let draft = CityDraft::drawn(&lattice, &ROWS).expect("a drawn city");
        let map = draft.finish();
        let today = Today::new(&map);
        Self {
            map,
            today,
            closures: Vec::new(),
            day: DayNow {
                day: 1,
                phase: DayPhase::Walking,
                is_running: true,
                seconds_left: 180.0,
                seconds_total: 180.0,
                exit_taken: None,
            },
            her: HerNow::standing(at(8, 3), Vec2::new(0.0, 1.0)),
            baby: BabyNow {
                excitement: 0.0,
                sleepiness: 0.0,
                state: BabyState::Awake,
                is_asleep: false,
                incoming: 0.0,
                decay: 0.0,
                decay_rate: 0.0,
                sensitivity: 1.0,
                from_herself: 0.0,
                incoming_from_herself: 0.0,
                decay_lately: 0.0,
                stall: "",
            },
            events: FakeEvents::default(),
            from_events: FakeSources::default(),
            from_crowd: FakeSources::default(),
            plans: FakePlans::default(),
            arcs: CityState::default(),
            routes: None,
            contact: None,
            badges: Vec::new(),
            section: "",
            rows: rows(),
        }
    }

    /// What the crowd and the events give her wherever she stands.
    pub(crate) fn gives(&mut self, crowd: f64, events: f64) {
        self.from_crowd = FakeSources(vec![(SourceId::Bump(0), crowd, 0.0, false)]);
        self.from_events = FakeSources(vec![(SourceId::Bump(0), events, 0.0, false)]);
    }

    /// The day's streets with the closures that stand, made anew for each ask.
    pub(crate) fn streets(&self) -> DayStreets {
        let way = EscapeWalk {
            streets: Vec::new(),
            tiles: Default::default(),
            street_tiles: Default::default(),
            end_tiles: Default::default(),
            starts_in: None,
            start: Vec2::new(0.0, 0.0),
            ends: Vec::new(),
            corridor: None,
        };
        DayStreets::new(
            self.now(),
            DayWalk::Escape(Box::new(way)),
            None,
            RegionPlan::new(),
            self.closures.clone(),
            FireStreets::default(),
        )
    }

    pub(crate) fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    pub(crate) fn walk<'a>(&'a self, now: &'a CityNow<'a>, streets: &'a DayStreets) -> Walk<'a> {
        Walk {
            day: self.day,
            her: &self.her,
            baby: &self.baby,
            world: now,
            city: Some(*now),
            streets: Some(streets),
            routes: self.routes.as_ref().map(|routes| routes as &dyn Strands),
            events: Some((&self.events, &self.from_events)),
            crowd: Some(&self.from_crowd),
            plans: Some(&self.plans as &dyn DaysPlans),
            arcs: &self.arcs,
            contact: self.contact,
            badges: &self.badges,
            section: self.section,
        }
    }
}

/// A walk under way on the rig: the book, the observer and the page it writes into.
#[derive(Clone)]
pub(crate) struct Walking {
    pub rig: Rig,
    pub book: Book,
    pub observer: Observer,
    pub page: FakePage,
}

impl Walking {
    /// A day begun and started, its first lines taken.
    pub(crate) fn on(rig: Rig) -> Self {
        let mut book = Book::default();
        book.open(true, "STAMP", "VERSION", &[]);
        book.begin_day((1, 1), (7, 8), 180.0, false);
        let mut walking = Self {
            rig,
            book,
            observer: Observer::new(),
            page: FakePage::default(),
        };
        let now = walking.rig.now();
        let streets = walking.rig.streets();
        let walk = walking.rig.walk(&now, &streets);
        walking.observer.start(&mut walking.book, &walk, false);
        walking.book.take_lines();
        walking
    }

    pub(crate) fn new() -> Self {
        Self::on(Rig::new())
    }

    /// One step of `delta` seconds after what the rig now says, with what was told in it.
    pub(crate) fn step_told(&mut self, delta: f64, told: &[Told]) {
        self.rig.day.seconds_left -= delta;
        let now = self.rig.now();
        let streets = self.rig.streets();
        let walk = self.rig.walk(&now, &streets);
        self.observer
            .step(&mut self.book, &walk, told, delta, &mut self.page);
    }

    pub(crate) fn step(&mut self, delta: f64) {
        self.step_told(delta, &[]);
    }

    /// As many steps of a tenth of a second.
    pub(crate) fn steps(&mut self, count: u32) {
        for _ in 0..count {
            self.step(0.1);
        }
    }

    pub(crate) fn end(&mut self, result: DayResult, cause: &str, reason: &str) {
        let now = self.rig.now();
        let streets = self.rig.streets();
        let walk = self.rig.walk(&now, &streets);
        let how = (result, cause, reason);
        session::day_ended(
            &mut self.book,
            &mut self.observer,
            &walk,
            how,
            &mut self.page,
        );
    }

    /// What has been written since the last ask: each line's kind and words.
    pub(crate) fn said(&mut self) -> Vec<(String, String)> {
        self.book
            .take_lines()
            .iter()
            .map(|line| split(line))
            .collect()
    }

    /// The words of the lines of this kind written since the last ask; the others are dropped.
    pub(crate) fn words(&mut self, kind: &str) -> Vec<String> {
        let said = self.said().into_iter();
        said.filter(|(is, _)| is == kind)
            .map(|(_, text)| text)
            .collect()
    }
}

/// A line's kind and words; a line with no time has no kind.
pub(crate) fn split(line: &str) -> (String, String) {
    match (line.get(8..16), line.get(17..)) {
        (Some(kind), Some(text)) if line.get(6..8) == Some("  ") => {
            (kind.trim_end().to_owned(), text.to_owned())
        }
        _ => (String::new(), line.to_owned()),
    }
}
