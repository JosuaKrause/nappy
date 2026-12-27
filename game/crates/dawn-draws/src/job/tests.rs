//! Rules of one unit's draw, over a street of three sections and six sidewalk places or a lot of open cells.

use super::*;
use crate::places::Book;
use crate::places::tests_support::{ON, book_of, book_of_a_lot};
use crate::tests::{ListeningJudge, ToldBags, city, lattice, row, rows_named};
use crate::units::Units;
use ports::{MakesBags as _, UnitId};
use std::cell::RefCell;

/// The sections of the street and the first of its sidewalks, which lie two to a section.
const SECTIONS: [u32; 3] = [0, 1, 2];
const FIRST_SIDEWALK: u32 = 3;

/// One unit to draw, what is drawn from and who judges.
struct Case {
    book: Book,
    judge: ListeningJudge,
    bags: ToldBags,
    spec: DaySpec,
    among: Vec<Rc<EventPlan>>,
    seed: i64,
}

fn street(marbles: &[Option<&'static str>]) -> Case {
    Case {
        book: book_of(1, false),
        judge: ListeningJudge::default(),
        bags: ToldBags {
            marbles: marbles.to_vec(),
            ..ToldBags::default()
        },
        spec: DaySpec::for_day(1, 100.0),
        among: Vec::new(),
        seed: 4242,
    }
}

fn some(ids: &[&'static str]) -> Vec<Option<&'static str>> {
    ids.iter().copied().map(Some).collect()
}

/// The walk out of the city, which draws `marbles` a street and hands some rows to the director.
fn escape(bag: &str, marbles: i64) -> DaySpec {
    let spec = DaySpec::for_section(2, 100.0, "", bag);
    assert_eq!(spec.marbles_a_street(), marbles, "the bag {bag}");
    spec
}

impl Case {
    fn tiles(&self, id: u32) -> base::CellRect {
        self.book.place(LocationId(id)).tiles()
    }

    fn begun(&self) -> (Job, Settings) {
        let locations: Vec<_> = self
            .book
            .all()
            .into_iter()
            .map(|id| (id, self.book.place(id)))
            .collect();
        let units = Units::of(&lattice(), &locations, self.seed);
        let ids: Vec<&str> = self.bags.marbles.iter().flatten().copied().collect();
        let settings = Settings {
            rows: rows_named(&ids),
            spec: self.spec.clone(),
        };
        let bag: Bag = Rc::new(RefCell::new(self.bags.bag(&[], 0)));
        let unit = units.unit(UnitId(0));
        (
            Job::new(unit, bag, self.among.clone(), &self.book),
            settings,
        )
    }

    fn step(&mut self, job: &mut Job, settings: &Settings) {
        let draft = city(4, &[]);
        job.advance(&mut Asked {
            city: draft.so_far(),
            book: &self.book,
            judge: &mut self.judge,
            settings,
        });
    }

    fn drawn(&mut self) -> Draw {
        let (mut job, settings) = self.begun();
        while job.finished().is_none() {
            self.step(&mut job, &settings);
        }
        job.finished().expect("finished above").clone()
    }

    fn said(&self) -> Vec<(&'static str, bool)> {
        self.bags.said.borrow().clone()
    }
}

fn ids(draw: &Draw) -> Vec<String> {
    draw.placed.iter().map(|plan| plan.row_id()).collect()
}

/// Which place the row holds.
fn place_of(draw: &Draw, id: &str) -> LocationId {
    let at = ids(draw).iter().position(|one| one == id);
    let at = at.unwrap_or_else(|| panic!("{id} is drawn"));
    let held = draw.held.iter().find(|(_, plan)| *plan == at);
    held.expect("a drawn row holds a place").0
}

#[test]
fn a_row_stands_at_the_one_place_that_takes_it_and_ties_have_no_favorite() {
    let mut stood = Vec::new();
    for seed in 0..60 {
        let mut one = street(&some(&["cafe_tables"]));
        one.seed = seed;
        let only = LocationId(FIRST_SIDEWALK + 4);
        one.judge.only_at = vec![("cafe_tables", one.tiles(only.0))];
        assert_eq!(place_of(&one.drawn(), "cafe_tables"), only);
        let mut any = street(&some(&["cafe_tables"]));
        any.seed = seed;
        stood.push(place_of(&any.drawn(), "cafe_tables").0);
    }
    for sidewalk in FIRST_SIDEWALK..FIRST_SIDEWALK + 6 {
        let times = stood.iter().filter(|at| **at == sidewalk).count();
        assert!(
            (1..=30).contains(&times),
            "{sidewalk} is taken {times} of 60 times"
        );
    }
    assert_eq!(stood.len(), 60);
}

/// What was drawn before is laid out again round a larger row, so no place has first pick, and the plans are named in the
/// order drawn.
#[test]
fn a_larger_row_drawn_later_is_laid_out_first() {
    let mut case = street(&some(&["cafe_tables", "busker", "roadblock"]));
    let heaviest = FIRST_SIDEWALK + 2;
    case.judge.scales = vec![("cafe_tables", case.tiles(heaviest), 5.0)];
    case.judge.only_at = vec![("roadblock", case.tiles(SECTIONS[1]))];
    let draw = case.drawn();
    assert_eq!(ids(&draw), ["cafe_tables", "busker", "roadblock"]);
    let first = &case.judge.asks_for("cafe_tables")[0];
    assert_eq!(
        first.place,
        case.tiles(heaviest),
        "the heaviest place first"
    );
    assert_eq!(place_of(&draw, "roadblock"), LocationId(SECTIONS[1]));
    let section = case.book.place(LocationId(SECTIONS[1]));
    for small in ["cafe_tables", "busker"] {
        let at = place_of(&draw, small);
        assert!(
            !case.book.place(at).shares_a_section_with(section),
            "{small}"
        );
    }
    assert_ne!(place_of(&draw, "cafe_tables"), place_of(&draw, "busker"));
    let last = case.judge.asks_for("busker").pop().expect("asked");
    assert_eq!(
        last.among,
        ["roadblock", "cafe_tables"],
        "the larger row is laid first"
    );
}

#[test]
fn a_marble_is_refused_where_the_unit_has_no_place_for_it() {
    // The rows' own rules refuse it beside what is drawn already.
    let mut beside = street(&some(&["cafe_tables", "busker"]));
    beside.judge.refused_among = vec![("busker", "cafe_tables")];
    let draw = beside.drawn();
    assert_eq!(beside.said(), [("cafe_tables", true), ("busker", false)]);
    assert_eq!(ids(&draw), ["cafe_tables"]);
    assert_eq!(
        beside.judge.asks_for("busker").len(),
        5,
        "at every place left"
    );
    // A second of one row, and a row larger than the room left, are refused with no question.
    let mut unasked = street(&some(&[
        "cafe_tables",
        "roadblock",
        "cafe_tables",
        "busker",
    ]));
    let draw = unasked.drawn();
    assert_eq!(
        unasked.said(),
        [
            ("cafe_tables", true),
            ("roadblock", false),
            ("cafe_tables", false),
            ("busker", true)
        ]
    );
    assert_eq!(ids(&draw), ["cafe_tables", "busker"]);
    assert!(unasked.judge.asks_for("roadblock").is_empty());
    assert_eq!(unasked.judge.asks_for("cafe_tables").len(), 1);
}

#[test]
fn a_row_weighs_in_a_unit_what_its_heaviest_open_place_weighs_it() {
    let mut case = street(&some(&["cafe_tables", "roadblock"]));
    let weights = [(3, 2.0), (4, 7.0), (7, 9.0)];
    case.judge.scales = weights
        .iter()
        .map(|(at, scale)| ("cafe_tables", case.tiles(*at), *scale))
        .chain([
            ("cafe_tables", case.tiles(0), 40.0),
            ("roadblock", case.tiles(0), 4.0),
            ("roadblock", case.tiles(2), 8.0),
        ])
        .collect();
    // The heaviest sidewalk is held, which closes the heaviest section too.
    case.book.assign(LocationId(7), facts::PlanId(0));
    case.drawn();
    assert_eq!(
        *case.bags.weighed.borrow(),
        [("cafe_tables", 7.0), ("roadblock", 4.0)]
    );
    // A row with no place open here never comes up.
    let mut full = street(&some(&["roadblock"]));
    for sidewalk in [3, 5, 7] {
        full.book.assign(LocationId(sidewalk), facts::PlanId(0));
    }
    full.drawn();
    assert_eq!(*full.bags.weighed.borrow(), [("roadblock", 0.0)]);
}

#[test]
fn a_row_handed_to_her_walk_holds_its_place_and_stands_nowhere() {
    let mut case = street(&some(&["poster_crew", "cafe_tables"]));
    let standing = Rc::new(EventPlan::new(
        &row("roadblock"),
        base::Vec2::new(-500.0, -500.0),
        &[],
    ));
    case.among = vec![standing];
    let draw = case.drawn();
    assert_eq!(ids(&draw), ["poster_crew", "cafe_tables"]);
    assert!(!draw.placed[0].is_placed() && draw.placed[1].is_placed());
    assert_ne!(
        place_of(&draw, "poster_crew"),
        place_of(&draw, "cafe_tables")
    );
    let asked = case.judge.asks_for("cafe_tables");
    assert_eq!(asked[0].among, ["roadblock", "(poster_crew)"]);
}

#[test]
fn a_row_for_the_director_is_owed_and_is_none_of_the_streets_marbles() {
    let mut marbles = vec!["military_convoy"; OWED_A_UNIT_AT_MOST + 2];
    marbles.push("cafe_tables");
    let mut case = street(&some(&marbles));
    case.spec = escape("A", 1);
    let draw = case.drawn();
    let (standing, owed) = draw.placed.split_first().expect("a row stands");
    assert_eq!(standing.row_id(), "cafe_tables");
    assert_eq!(owed.len(), OWED_A_UNIT_AT_MOST);
    assert!(
        owed.iter()
            .all(|plan| plan.row_id() == "military_convoy" && !plan.is_placed())
    );
    assert_eq!(draw.held.len(), 1, "a truck holds no place of its street");
    let refused = case.said().iter().filter(|(_, taken)| !taken).count();
    assert_eq!(refused, 2, "one more than the most is refused");
    assert!(case.judge.asks_for("cafe_tables")[0].among.is_empty());
    // A walk that hands the director nothing stands the same truck.
    let mut kept = street(&some(&["military_convoy"]));
    assert!(kept.drawn().placed[0].is_placed());
}

#[test]
fn a_walk_that_draws_so_many_marbles_a_street_stops_at_them() {
    let marbles = [Some("cafe_tables"), Some("busker"), Some("chatting_mother")];
    for (bag, rows) in [("A", 1), ("C", 2)] {
        let mut case = street(&marbles);
        case.spec = escape(bag, rows);
        assert_eq!(case.drawn().placed.len() as i64, rows);
        assert_eq!(case.said().len() as i64, rows);
    }
    // The empty marble is one of them, and a row that is refused is none.
    let mut empty = street(&[None, Some("cafe_tables")]);
    empty.spec = escape("A", 1);
    assert!(empty.drawn().placed.is_empty() && empty.said().is_empty());
    let mut refused = street(&marbles);
    refused.spec = escape("A", 1);
    refused.judge.only_at = vec![("cafe_tables", base::CellRect::default())];
    assert_eq!(ids(&refused.drawn()), ["busker"]);
}

#[test]
fn a_street_holds_a_small_row_at_each_sidewalk_place_and_a_lot_one_in_each_cell() {
    let six = [
        "chatting_mother",
        "cafe_tables",
        "busker",
        "market_stall",
        "leaf_blower",
        "homeless_yeller",
    ];
    let mut case = street(&some(&six));
    let draw = case.drawn();
    let mut held: Vec<u32> = draw.held.iter().map(|(at, _)| at.0).collect();
    held.sort_unstable();
    assert_eq!(held, [3, 4, 5, 6, 7, 8]);
    // Off the streets every row takes one place, and an empty marble one too.
    let mut lot = street(&[Some("roadblock"), None, Some("busker"), Some("cafe_tables")]);
    lot.book = book_of_a_lot(&[ON; 3]);
    assert_eq!(ids(&lot.drawn()), ["roadblock", "busker"]);
}

#[test]
fn a_step_is_one_step_of_one_question_and_steps_draw_what_a_whole_draw_does() {
    let mut case = street(&some(&["cafe_tables"]));
    case.judge.steps_an_offer = 3;
    let (mut job, settings) = case.begun();
    for step in 1..=3 {
        assert!(job.finished().is_none());
        case.step(&mut job, &settings);
        assert_eq!(*case.judge.steps.borrow(), step);
        assert_eq!(case.judge.asked.borrow().len(), 1);
    }
    let done = job
        .finished()
        .expect("the empty marbles after it ask nothing");
    assert_eq!(done.placed.len(), 1);
    // The work was written nowhere.
    assert!(case.book.open().len() == 11);
    case.step(&mut job, &settings);
    assert_eq!(
        *case.judge.steps.borrow(),
        3,
        "a draw that is over asks no more"
    );
}

/// A lot of two cells: a row takes either, so neither is always first.
#[test]
fn of_two_places_alike_either_is_taken() {
    let mut stood: Vec<u32> = (0..40)
        .map(|seed| {
            let mut lot = street(&some(&["cafe_tables"]));
            lot.book = book_of_a_lot(&[ON; 2]);
            lot.seed = seed;
            place_of(&lot.drawn(), "cafe_tables").0
        })
        .collect();
    stood.sort_unstable();
    stood.dedup();
    assert_eq!(stood, [0, 1]);
}

/// Her walk took one sidewalk of the first section: the section itself is open still, and a row across the street
/// does not stand there.
#[test]
fn a_row_across_the_street_takes_no_section_with_a_sidewalk_gone() {
    let mut case = street(&some(&["cafe_tables", "roadblock"]));
    case.book
        .take_for_her_walk(LocationId(FIRST_SIDEWALK), facts::PlanId(0));
    case.judge.only_at = vec![("roadblock", case.tiles(SECTIONS[0]))];
    let draw = case.drawn();
    assert_eq!(ids(&draw), ["cafe_tables"]);
    assert_eq!(case.said(), [("cafe_tables", true), ("roadblock", false)]);
    let asked = case.judge.asks_for("roadblock");
    assert_eq!(asked.len(), 2, "the two sections that are whole");
    assert!(asked.iter().all(|ask| ask.place != case.tiles(SECTIONS[0])));
}

#[test]
fn the_truck_owed_is_the_truck_and_not_a_row_that_already_stands() {
    // The row that stands takes a section, so it is laid before any truck would be.
    let mut case = street(&some(&["roadblock", "military_convoy", "busker"]));
    case.spec = escape("C", 2);
    let draw = case.drawn();
    assert_eq!(ids(&draw), ["roadblock", "busker", "military_convoy"]);
    assert!(!draw.placed[2].is_placed());
}

/// Six, as the old game has it: a street of trucks alone stops there.
#[test]
fn a_street_owes_the_director_six_trucks_at_most() {
    let mut case = street(&some(&["military_convoy"; 9]));
    case.spec = escape("A", 1);
    assert_eq!(case.drawn().placed.len(), 6);
    assert_eq!(case.said().iter().filter(|(_, taken)| !taken).count(), 3);
}

/// A row that stands only at its third place leaves the row laid after it to begin at its own best one. A section fits
/// once two small rows have filled one up between them, and is then laid before both.
#[test]
fn each_row_of_a_layout_is_asked_about_at_its_own_best_place_first() {
    let mut case = street(&some(&["cafe_tables", "busker", "roadblock"]));
    let (best, third) = (FIRST_SIDEWALK, SECTIONS[2]);
    case.judge.scales = vec![
        ("cafe_tables", case.tiles(best), 5.0),
        ("roadblock", case.tiles(SECTIONS[0]), 9.0),
        ("roadblock", case.tiles(SECTIONS[1]), 8.0),
    ];
    case.judge.only_at = vec![("roadblock", case.tiles(third))];
    let draw = case.drawn();
    assert_eq!(place_of(&draw, "roadblock"), LocationId(third));
    assert_eq!(case.judge.asks_for("roadblock").len(), 3);
    assert_eq!(place_of(&draw, "cafe_tables"), LocationId(best));
}
