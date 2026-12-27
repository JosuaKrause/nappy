//! The places, the units and the ground shut to her of every recorded day.

use crate::files::{self, City, Day, area, field, list, maybe, place, said, same_word, whole};
use base::{BlockerRole, Cell};
use dawn_draws::DawnDraws;
use facts::{EventPlan, PlanId};
use ports::{
    BuildsPlans, DawnsDraw, DaysPlans, DrawAsk, FakeBag, FakeStreet, GroundForRows, JudgeAsk,
    LocationId, MakesBags, MakesTheDraw, PlaceBook, UnitId, ViewBag,
};
use rows::EventDef;
use std::rc::Rc;

/// Bags that hold the empty marble alone, so that a unit draws nothing and asks no judge.
struct EmptyBags;

impl MakesBags for EmptyBags {
    fn bag(&self, _fill: &[(Option<&'static str>, u32)], _seed: i64) -> Box<dyn ViewBag> {
        Box::new(FakeBag::default())
    }
    fn kept(&self) -> Rc<dyn MakesBags> {
        Rc::new(EmptyBags)
    }
}

/// The rows the units of the day draw, as they are on it.
pub fn rows_of(city: &City, day: &Day) -> Vec<Rc<EventDef>> {
    let ids = list(field(&day.locations, "rows"));
    ids.iter()
        .map(|id| {
            let row = city.rows.by_id(said(id)).expect("a row of the catalogue");
            city.rows.heated(&row, day.heat).for_day(day.day)
        })
        .collect()
}

fn holds_the_places(day: &Day, book: &dyn PlaceBook) {
    let recorded = list(field(&day.locations, "locations"));
    let ids = book.all();
    assert_eq!(ids.len(), recorded.len(), "{}: how many places", day.at);
    for (at, (id, told)) in ids.iter().zip(recorded).enumerate() {
        let here = book.get(*id).expect("a place of the book");
        let ours = (
            here.segment().map(|street| street.key()),
            here.tiles(),
            here.part_of(),
            here.center(),
            here.is_available(),
            book.held_by(*id),
        );
        let whole_of = area(field(told, "whole"));
        let theirs = (
            maybe(field(told, "street")).map(files::street),
            area(field(told, "tiles")),
            // A street's place is told no whole; it is a part of its street.
            here.segment().map_or(whole_of, |street| street.tile_rect()),
            place(field(told, "center")),
            files::yes(field(told, "available")),
            maybe(field(told, "plan")).map(|plan| PlanId(whole(plan) as u32)),
        );
        assert_eq!(ours, theirs, "{}: place {at}", day.at);
        let kind = said(field(told, "kind"));
        let view = said(field(told, "view"));
        assert!(
            same_word(&format!("{:?}", here.kind()), kind)
                && same_word(&format!("{:?}", here.view()), view),
            "{}: place {at} is {:?} {:?}, was {kind} {view}",
            day.at,
            here.kind(),
            here.view()
        );
    }
    // Which section of its street a place is in is asked of two places at once.
    for pair in ids.windows(2) {
        let [one, other] = [0, 1].map(|at| book.get(pair[at]).expect("a place"));
        let told = [0, 1].map(|at| &recorded[pair[at].0 as usize]);
        let same = |name: &str| field(told[0], name) == field(told[1], name);
        assert_eq!(
            one.shares_a_section_with(other),
            same("street") && same("section"),
            "{}: {pair:?}",
            day.at
        );
    }
}

fn holds_the_units(day: &Day, book: &mut dyn PlaceBook, draw: &mut dyn DawnsDraw) {
    let units = list(field(&day.draws, "units"));
    let start = day.ground.map.stepping_out_position();
    let mut all = draw.undrawn_within(start, f64::INFINITY);
    all.sort_unstable();
    assert_eq!(all.len(), units.len(), "{}: how many units", day.at);
    for (unit, told) in all.iter().zip(units) {
        assert_eq!(draw.name_of(*unit), said(field(told, "name")), "{}", day.at);
        assert_eq!(
            draw.ground_of(*unit),
            area(field(told, "tiles")),
            "{}",
            day.at
        );
    }
    // Drawn as the walk's start draws them, from where she steps out: the order needs no row.
    let mut city = day.ground.clone();
    let mut plans = day.plans.clone();
    let mut order = Vec::new();
    for unit in draw.undrawn_within(start, f64::INFINITY) {
        loop {
            let next = draw.next_towards(unit);
            let is_drawn = |draw: &dyn DawnsDraw, one: UnitId| {
                !draw.undrawn_within(start, f64::INFINITY).contains(&one)
            };
            if is_drawn(draw, next) {
                break;
            }
            crate::asked::with_the_street(&mut city, &mut plans, |on| {
                let laid = draw.draw(next, on, book);
                assert!(laid.is_empty(), "a bag of empty marbles");
            });
            order.push(i64::from(next.0));
        }
    }
    assert_eq!(
        order,
        files::wholes(field(&day.draws, "order")),
        "{}: the order the units draw in",
        day.at
    );
}

fn holds_the_ground_shut(city: &City, day: &Day) {
    let sorted = |of: &[Cell]| {
        let mut all = of.to_vec();
        all.sort_unstable();
        all
    };
    let placed: Vec<&EventPlan> = day
        .plans
        .ids()
        .iter()
        .map(|id| day.plans.plan(*id))
        .collect();
    let mut reach = DawnDraws.reach(day.now(), &placed);
    assert_eq!(
        sorted(reach.shut()),
        sorted(&files::tiles(field(&day.draws, "shut_by_dawn"))),
        "{}: shut by dawn",
        day.at
    );
    let before = reach.shut().len();
    let told = files::tiles(field(&day.draws, "shut"));
    let units = list(field(&day.draws, "units"));
    for at in files::wholes(field(&day.draws, "order")) {
        let drawn: Vec<EventPlan> = list(field(&units[at as usize], "rows"))
            .iter()
            .map(|row| files::plan(city, day.day, row))
            .collect();
        reach.shut_more(day.now(), &drawn.iter().collect::<Vec<_>>());
    }
    assert_eq!(
        reach.shut()[before..],
        told[before..],
        "{}: shut by the draws, in their order",
        day.at
    );
}

#[test]
fn every_recorded_day_has_the_old_games_places_and_units() {
    let days = files::days();
    assert!(!days.is_empty(), "no day to ask");
    let mut city: Option<City> = None;
    for (seed, number) in days {
        if city.as_ref().is_none_or(|made| made.seed != seed) {
            city = Some(files::city(seed));
        }
        let city = city.as_ref().expect("made above");
        let day = files::day(city, number);
        let mut book = DawnDraws.book(day.now(), &day.walk);
        day.assign_all(book.as_mut());
        holds_the_places(&day, book.as_ref());

        let street = Rc::new(FakeStreet::default());
        let judge = DawnDraws.judge(
            &JudgeAsk::default(),
            Rc::clone(&street) as Rc<dyn BuildsPlans>,
            street as Rc<dyn GroundForRows>,
            Box::new(FakeStreet::default()),
        );
        let asked = DrawAsk {
            spec: &day.spec,
            seed: day.seed(),
            rows: &rows_of(city, &day),
            placed: &day.placed(),
            corridor: Some(day.corridor()),
        };
        let mut draw = DawnDraws.draw(day.now(), &asked, book.as_ref(), judge, &EmptyBags);
        holds_the_units(&day, book.as_mut(), draw.as_mut());
        holds_the_ground_shut(city, &day);
    }
}

/// Which place of the book a number of the old list is.
pub fn place_at(at: i64) -> LocationId {
    LocationId(at as u32)
}

/// What a plan is, as the asking script sums it up.
pub fn words_of(plan: &EventPlan, role: BlockerRole) -> i64 {
    use std::fmt::Write as _;
    let mut words = format!("{} {} ", plan.row_id(), files::number_of(role));
    let ends = [plan.placed_at(), plan.faces()];
    for at in ends.iter().chain(plan.walks()) {
        for part in [at.x, at.y] {
            for byte in part.to_le_bytes() {
                write!(words, "{byte:02x}").expect("a text takes it");
            }
        }
    }
    base::hash::hash_text(&words)
}
