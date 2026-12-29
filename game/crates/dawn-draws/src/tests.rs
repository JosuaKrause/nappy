//! What the tests of this crate's modules share: a city drawn by hand, the catalogue's rows, a judge that takes every
//! place and says what it was asked, and bags whose marbles come up as told.

use super::*;
use base::{CitySizes, StreetLattice};
use facts::map::city_draft::CityDraft;
use facts::{Location, WorldMap as _};
use ports::{FakeStreet, ViewBag};
use rows::EventCatalogue;

pub(crate) fn lattice() -> Rc<StreetLattice> {
    Rc::new(StreetLattice::new(
        &CitySizes::read(&OrderedMap::new()),
        None,
    ))
}

/// A square of sidewalk `side` tiles wide, with `walls` drawn into it.
pub(crate) fn city(side: i32, walls: &[(i32, i32)]) -> CityDraft {
    let rows: Vec<String> = (0..side)
        .map(|y| {
            (0..side)
                .map(|x| if walls.contains(&(x, y)) { '#' } else { '.' })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    CityDraft::drawn(&lattice(), &rows).expect("a map of sidewalk")
}

pub(crate) fn rows() -> EventCatalogue {
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice())
}

pub(crate) fn row(id: &str) -> Rc<EventDef> {
    rows().by_id(id).expect("a row of the catalogue")
}

pub(crate) fn rows_named(ids: &[&str]) -> OrderedMap<&'static str, Rc<EventDef>> {
    let rows = rows();
    ids.iter()
        .map(|id| rows.by_id(id).expect("a row of the catalogue"))
        .map(|row| (row.id(), row))
        .collect()
}

/// One question to the judge: the row, the place, and the rows it was judged among, one with no place in brackets.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) struct Asked {
    pub row: &'static str,
    pub place: base::CellRect,
    pub among: Vec<String>,
}

/// A judge that stands every row in the middle of every place, but where a test says otherwise.
#[derive(Clone, Default)]
pub(crate) struct ListeningJudge {
    pub asked: Rc<RefCell<Vec<Asked>>>,
    /// The steps taken of all questions.
    pub steps: Rc<RefCell<u32>>,
    /// How many questions were asked to their end at once.
    pub wholes: Rc<RefCell<u32>>,
    /// A row stands at none of the places but these, where it has any.
    pub only_at: Vec<(&'static str, base::CellRect)>,
    /// A row stands nowhere among plans that hold the other.
    pub refused_among: Vec<(&'static str, &'static str)>,
    /// How much a place weighs a row, 1 where nothing is said.
    pub scales: Vec<(&'static str, base::CellRect, f64)>,
    /// How many steps a question takes, one where nothing is said.
    pub steps_an_offer: u32,
    /// The question under way, and how many steps of it were taken.
    pub under_way: Option<(Asked, u32)>,
}

fn asked_of(row: &EventDef, location: &Location, among: &[&EventPlan]) -> Asked {
    let name = |plan: &&EventPlan| {
        let id = plan.row_id();
        if plan.is_placed() {
            id
        } else {
            format!("({id})")
        }
    };
    Asked {
        row: row.id(),
        place: location.tiles(),
        among: among.iter().map(name).collect(),
    }
}

impl ListeningJudge {
    pub(crate) fn asks_for(&self, row: &str) -> Vec<Asked> {
        let asked = self.asked.borrow();
        asked.iter().filter(|ask| ask.row == row).cloned().collect()
    }
}

impl PlaceJudge for ListeningJudge {
    fn prepare(&mut self) {}
    fn read_ahead(&mut self, _among: &[&EventPlan]) {}
    fn offer_on(
        &mut self,
        _city: CityNow<'_>,
        _row: &Rc<EventDef>,
        _location: &Location,
        _tiles: &[base::Cell],
        _among: &[&EventPlan],
    ) -> Option<EventPlan> {
        unreachable!("a unit's draw asks over the whole place")
    }
    fn offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        *self.wholes.borrow_mut() += 1;
        loop {
            if let Some(answer) = self.go_on_with_offer(city, row, location, among) {
                return answer;
            }
        }
    }
    fn go_on_with_offer(
        &mut self,
        _city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        *self.steps.borrow_mut() += 1;
        let question = asked_of(row, location, among);
        let taken = match self.under_way.take() {
            Some((asked, taken)) if asked == question => taken + 1,
            _ => {
                self.asked.borrow_mut().push(question.clone());
                1
            }
        };
        if taken < self.steps_an_offer {
            self.under_way = Some((question, taken));
            return None;
        }
        let mut only = self
            .only_at
            .iter()
            .filter(|(id, _)| *id == row.id())
            .peekable();
        let is_elsewhere = only.peek().is_some() && !only.any(|(_, at)| *at == location.tiles());
        let is_beside = self
            .refused_among
            .iter()
            .any(|(id, other)| *id == row.id() && among.iter().any(|plan| plan.row_id() == *other));
        if is_elsewhere || is_beside {
            return Some(None);
        }
        Some(Some(EventPlan::new(row, location.center(), &[])))
    }
    fn scale(&mut self, _city: CityNow<'_>, row: &Rc<EventDef>, location: &Location) -> f64 {
        let said = self
            .scales
            .iter()
            .find(|(id, at, _)| *id == row.id() && *at == location.tiles());
        said.map_or(1.0, |(_, _, scale)| *scale)
    }
    fn ground(&self) -> Rc<dyn GroundForRows> {
        Rc::new(FakeStreet::default())
    }
}

/// Makes bags whose marbles come up in the order told, and after them the empty one, and writes down what each was asked.
#[derive(Clone, Default)]
pub(crate) struct ToldBags {
    pub marbles: Vec<Option<&'static str>>,
    /// The seed of each bag made, and what each was filled with.
    pub made: Rc<RefCell<Vec<i64>>>,
    pub fills: Rc<RefCell<Vec<crate::fills::Fill>>>,
    /// Each marble that came up of the rows told, with whether it was taken.
    pub said: Rc<RefCell<Vec<(&'static str, bool)>>>,
    /// What each row told weighs in the unit, as the bag asks at the first marble.
    pub weighed: Rc<RefCell<Vec<(&'static str, f64)>>>,
}

pub(crate) struct ToldBag {
    of: ToldBags,
    at: usize,
}

impl ViewBag for ToldBag {
    fn come_up(&mut self, scale: &dyn Fn(&str) -> f64) -> Option<&'static str> {
        if self.at == 0 {
            let rows = self.of.marbles.iter().flatten();
            *self.of.weighed.borrow_mut() = rows.map(|id| (*id, scale(id))).collect();
        }
        self.at += 1;
        self.of.marbles.get(self.at - 1).copied().flatten()
    }
    fn take(&mut self) {
        self.hears(true);
    }
    fn refuse(&mut self) {
        self.hears(false);
    }
}

impl ToldBag {
    fn hears(&mut self, taken: bool) {
        let up = self.of.marbles[self.at - 1].expect("a row's marble is up");
        self.of.said.borrow_mut().push((up, taken));
    }
}

impl MakesBags for ToldBags {
    fn bag(&self, fill: &[(Option<&'static str>, u32)], seed: i64) -> Box<dyn ViewBag> {
        self.fills.borrow_mut().push(fill.to_vec());
        self.made.borrow_mut().push(seed);
        Box::new(ToldBag {
            of: self.clone(),
            at: 0,
        })
    }
    fn kept(&self) -> Rc<dyn MakesBags> {
        Rc::new(self.clone())
    }
}

/// A walk along one street of a square of sidewalk.
fn along_one_street() -> DayWalk {
    DayWalk::Escape(Box::new(facts::EscapeWalk {
        streets: vec![base::StreetId {
            junction: base::Cell::new(1, 1),
            runs_up: false,
        }],
        tiles: base::OrderedSet::new(),
        street_tiles: base::OrderedSet::new(),
        end_tiles: base::OrderedSet::new(),
        starts_in: None,
        start: base::Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }))
}

#[test]
fn the_book_is_the_walks_and_the_reach_is_shut_by_what_is_placed() {
    let draft = city(80, &[]);
    let city = draft.so_far();
    let book = DawnDraws.book(city, &along_one_street());
    assert_eq!(book.all().len(), 9, "one street of nine places");
    let tile = city.map.home_tile() + base::Cell::new(3, 3);
    let body = EventPlan::new(&row("market_stall"), city.tile_to_world(tile), &[]);
    assert!(!DawnDraws.reach(city, &[]).is_shut(tile));
    assert!(DawnDraws.reach(city, &[&body]).is_shut(tile));
    assert!(!DawnDraws.paths(city, &[]).is_shut(tile));
    assert!(DawnDraws.paths(city, &[&body]).is_shut(tile));
}

/// The draw of the street's unit on the day of `seed`, with one roadblock of dawn's standing: the seeds of the bags
/// made, and what the rows were judged among.
fn drawn_on(seed: i64) -> (Vec<i64>, Vec<Vec<String>>) {
    let draft = city(80, &[]);
    let mut ground = ports::FakeCity::new(draft.laid().clone());
    let book = &mut DawnDraws.book(draft.so_far(), &along_one_street());
    let mut plans = ports::FakePlans::default();
    let far = base::Vec2::new(-900.0, -900.0);
    let dawn = ports::DaysPlans::add(&mut plans, EventPlan::new(&row("roadblock"), far, &[]));
    let spec = rows::DaySpec::for_day(1, 100.0);
    let rows = [row("cafe_tables")];
    let asked = DrawAsk {
        spec: &spec,
        seed,
        rows: &rows,
        placed: &[dawn],
        corridor: None,
    };
    let judge = ListeningJudge::default();
    let bags = ToldBags {
        marbles: vec![Some("cafe_tables")],
        ..ToldBags::default()
    };
    let city = draft.so_far();
    let mut draw = DawnDraws.draw(city, &asked, book.as_ref(), Box::new(judge.clone()), &bags);
    let (ways, gates) = (ports::FakeWays::default(), facts::Gates::default());
    let (mut moves, mut told) = (facts::Moves::default(), Vec::new());
    let mut on = ports::GroundAndPlans {
        ground: &mut ground,
        ways: &ways,
        plans: &mut plans,
        moves: &mut moves,
        gates: &gates,
        told: &mut told,
    };
    let first = draw.undrawn_within(base::Vec2::ZERO, f64::INFINITY)[0];
    draw.draw(first, &mut on, book.as_mut());
    let among = judge
        .asked
        .borrow()
        .iter()
        .map(|ask| ask.among.clone())
        .collect();
    let made = bags.made.borrow().clone();
    (made, among)
}

#[test]
fn a_draw_is_the_days_own_and_stands_among_what_dawn_placed() {
    let (seeds, among) = drawn_on(1);
    assert_eq!(drawn_on(1).0, seeds);
    assert_ne!(drawn_on(2).0, seeds, "another day, other bags");
    assert_eq!(among[0], ["roadblock"]);
}

/// A unit is drawn while it is still a block and a street further off than what streams in.
#[test]
fn a_unit_is_drawn_a_block_and_a_street_ahead() {
    let draft = city(80, &[]);
    let city = draft.so_far();
    let walk = facts::DayWalk::Escape(Box::new(facts::EscapeWalk {
        streets: Vec::new(),
        tiles: base::OrderedSet::new(),
        street_tiles: base::OrderedSet::new(),
        end_tiles: base::OrderedSet::new(),
        starts_in: None,
        start: base::Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }));
    let book = DawnDraws.book(city, &walk);
    let spec = rows::DaySpec::for_day(1, 100.0);
    let asked = DrawAsk {
        spec: &spec,
        seed: 1,
        rows: &[],
        placed: &[],
        corridor: None,
    };
    let judge = Box::new(ListeningJudge::default());
    let draw = DawnDraws.draw(city, &asked, book.as_ref(), judge, &ToldBags::default());
    assert_eq!(draw.draw_ahead(), city.map.lattice().longest_period_px());
}

/// Every place of the book is in some unit, so a day drawn whole leaves none undrawn.
#[test]
fn every_place_of_the_day_is_drawn_by_a_unit() {
    let draft = city(80, &[]);
    let city = draft.so_far();
    let book = &mut DawnDraws.book(city, &along_one_street());
    let spec = rows::DaySpec::for_day(1, 100.0);
    let asked = DrawAsk {
        spec: &spec,
        seed: 1,
        rows: &[],
        placed: &[],
        corridor: None,
    };
    let judge = Box::new(ListeningJudge::default());
    let mut draw = DawnDraws.draw(city, &asked, book.as_ref(), judge, &ToldBags::default());
    draw.draw_them_all(city, &[], facts::PlanId(0), book.as_mut());
    for id in book.all() {
        assert!(book.get(id).expect("a place").is_drawn(), "{id:?}");
    }
}
