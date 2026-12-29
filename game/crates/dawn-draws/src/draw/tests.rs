//! Rules of the order the units draw in, what each is judged among and what is worked out ahead of its turn.
//!
//! The streets lie in a row, so each touches the next one and the box between them and no street beyond.

use super::*;
use crate::places::Book;
use crate::places::tests_support::{ON, book_of, book_of_a_lot};
use crate::tests::{Asked as Question, ListeningJudge, ToldBags, city, lattice, row, rows_named};
use facts::{Gates, Moves};
use ports::{FakeCity, FakePlans, FakeWays, HoldsGround as _, LocationId, MakesBags as _};
use rows::DaySpec;
use std::cell::{Cell, RefCell};

const AHEAD: f64 = 624.0;

/// A day whose units draw what `bags` tells each of them, one bag a unit.
struct Case {
    draw: UnitDraw,
    book: Book,
    plans: FakePlans,
    ground: FakeCity,
    judge: ListeningJudge,
    bags: ToldBags,
}

/// One roadblock of dawn's stands far off, and one plan of dawn's has no place.
fn case(book: Book, marbles: &[&'static str], judge: ListeningJudge, whole_walk: bool) -> Case {
    let bags = ToldBags {
        marbles: marbles.iter().copied().map(Some).collect(),
        ..ToldBags::default()
    };
    let locations: Vec<_> = book
        .all()
        .into_iter()
        .map(|id| (id, book.place(id)))
        .collect();
    let units = Units::of(&lattice(), &locations, 4242);
    let mut plans = FakePlans::default();
    let far = Vec2::new(-900.0, -900.0);
    let placed = vec![
        plans.add(EventPlan::new(&row("roadblock"), far, &[])),
        plans.add(EventPlan::new(&row("barricade"), Vec2::INF, &[])),
    ];
    let given = if whole_walk {
        Bags::Walk(Rc::new(RefCell::new(bags.bag(&[], 0))))
    } else {
        Bags::Fills(Box::new(crate::fills::Fills::new(
            &[],
            1,
            1.0,
            judge.ground(),
            bags.kept(),
        )))
    };
    let settings = Settings {
        rows: rows_named(marbles),
        spec: DaySpec::for_day(1, 100.0),
    };
    Case {
        draw: UnitDraw::new(
            units,
            Box::new(judge.clone()),
            given,
            settings,
            &placed,
            AHEAD,
        ),
        book,
        plans,
        ground: FakeCity::new(city(80, &[]).finish()),
        judge,
        bags,
    }
}

fn streets(count: i32) -> Case {
    case(
        book_of(count, false),
        &["cafe_tables"],
        ListeningJudge::default(),
        false,
    )
}

/// A lot of three open cells and nothing else.
fn a_lot() -> Case {
    case(
        book_of_a_lot(&[ON; 3]),
        &["cafe_tables"],
        ListeningJudge::default(),
        false,
    )
}

/// Reads the plans of the day and counts how often one was read.
struct CountedPlans<'a> {
    plans: &'a FakePlans,
    reads: Cell<u32>,
}

impl DaysPlans for CountedPlans<'_> {
    fn ids(&self) -> &[PlanId] {
        self.plans.ids()
    }
    fn plan(&self, id: PlanId) -> &EventPlan {
        self.reads.set(self.reads.get() + 1);
        self.plans.plan(id)
    }
    fn today(&self, id: PlanId) -> &facts::PlanToday {
        self.plans.today(id)
    }
    fn within(&self, at: Vec2, reach: f64) -> Vec<PlanId> {
        self.plans.within(at, reach)
    }
    fn add(&mut self, _plan: EventPlan) -> PlanId {
        unreachable!("only read")
    }
    fn stand_where(&mut self, _id: PlanId, _sited: &EventPlan) {
        unreachable!("only read")
    }
    fn plan_mut(&mut self, _id: PlanId) -> &mut EventPlan {
        unreachable!("only read")
    }
    fn today_mut(&mut self, _id: PlanId) -> &mut facts::PlanToday {
        unreachable!("only read")
    }
}

impl Case {
    fn draws(&mut self, unit: UnitId) -> Vec<PlanId> {
        let ways = FakeWays::default();
        let (mut moves, gates, mut told) = (Moves::default(), Gates::default(), Vec::new());
        let mut on = GroundAndPlans {
            ground: &mut self.ground,
            ways: &ways,
            plans: &mut self.plans,
            moves: &mut moves,
            gates: &gates,
            told: &mut told,
        };
        self.draw.draw(unit, &mut on, &mut self.book)
    }

    /// Works on toward `unit` for so many steps, and says whether it is worked out.
    fn works(&mut self, unit: UnitId, steps: u32) -> bool {
        let mut left = steps;
        let street = DrawnStreet {
            city: self.ground.city().expect("a city"),
            plans: &self.plans,
            book: &self.book,
        };
        self.draw.work_towards(unit, street, &mut || {
            left -= 1;
            left == 0
        })
    }

    fn reads_again(&mut self) -> (bool, u32) {
        let plans = CountedPlans {
            plans: &self.plans,
            reads: Cell::new(0),
        };
        let street = DrawnStreet {
            city: self.ground.city().expect("a city"),
            plans: &plans,
            book: &self.book,
        };
        let dropped = self.draw.read_one_again(street);
        (dropped, plans.reads.get())
    }

    fn state(&self, unit: UnitId) -> Readiness {
        let street = DrawnStreet {
            city: self.ground.city().expect("a city"),
            plans: &self.plans,
            book: &self.book,
        };
        self.draw.readiness(unit, street)
    }

    fn lays_a_beat(&mut self, unit: UnitId, id: &str) -> (LocationId, PlanId) {
        let locations = &self.draw.units.unit(unit).locations;
        let is_open = |at: &&LocationId| {
            let place = self.book.place(**at);
            place.is_open() && place.kind() != facts::LocationKind::Section
        };
        let at = *locations.iter().find(is_open).expect("an open place");
        let plan = EventPlan::new(&row(id), self.book.place(at).center(), &[]);
        let plan = self.plans.add(plan);
        self.book.take_for_her_walk(at, plan);
        (at, plan)
    }

    /// The streets in the order they draw.
    fn by_rank(&self, count: u32) -> Vec<UnitId> {
        let mut all: Vec<UnitId> = (0..count).map(UnitId).collect();
        all.sort_by_key(|unit| self.draw.units.unit(*unit).rank);
        all
    }

    /// The last question asked in the unit.
    fn asked_in(&self, unit: UnitId) -> Question {
        let tiles = self.draw.units.unit(unit).tiles;
        let asked = self.judge.asked.borrow();
        let in_it = |ask: &&Question| tiles.encloses(ask.place);
        asked.iter().rfind(in_it).expect("the unit asked").clone()
    }
}

/// A unit's draw is the same in whatever order she comes near the units and however much was worked out ahead, each judged
/// among dawn's plans that stand somewhere and what the units it touches drew before it.
#[test]
fn every_order_of_asking_and_working_ahead_draws_the_same() {
    let orders = [
        [0, 1, 2],
        [0, 2, 1],
        [1, 0, 2],
        [1, 2, 0],
        [2, 0, 1],
        [2, 1, 0],
    ];
    let ahead: [&[u32]; 5] = [&[], &[0, 1, 2], &[2, 1, 0], &[1], &[2, 0]];
    let mut readings = Vec::new();
    for order in orders {
        for worked in ahead {
            // The first street, the one across it and the box they meet at: all three touch.
            let mut case = case(
                book_of(1, true),
                &["cafe_tables"],
                ListeningJudge::default(),
                false,
            );
            for unit in worked {
                assert!(case.works(UnitId(*unit), 1000));
            }
            let laid: usize = order
                .map(|unit| case.draws(UnitId(unit)).len())
                .iter()
                .sum();
            assert_eq!(
                (laid, case.bags.made.borrow().len()),
                (3, 3),
                "each draws once"
            );
            let ranked = case.by_rank(3);
            let read: Vec<_> = ranked.iter().map(|unit| case.asked_in(*unit)).collect();
            let among: Vec<usize> = read.iter().map(|ask| ask.among.len()).collect();
            assert_eq!(among, [1, 2, 3], "{read:?}");
            assert_eq!(
                read[0].among,
                ["roadblock"],
                "the one with no place is left out"
            );
            readings.push(read);
        }
    }
    assert!(readings.iter().all(|read| *read == readings[0]));
}

#[test]
fn a_unit_waits_for_the_lower_units_it_touches_and_for_no_other() {
    let mut case = streets(6);
    let all: Vec<UnitId> = (0..6).map(UnitId).collect();
    let rank = |case: &Case, unit: UnitId| case.draw.units.unit(unit).rank;
    // A street whose neighbor draws before it, which has none that does.
    let last = *all
        .iter()
        .max_by_key(|unit| rank(&case, **unit))
        .expect("six");
    let laid = case.draws(last);
    let drawn: Vec<UnitId> = all
        .iter()
        .copied()
        .filter(|unit| case.draw.units.unit(*unit).is_drawn())
        .collect();
    assert!(drawn.contains(&last) && laid.len() >= drawn.len());
    for unit in &all {
        let neighbors = case.draw.units.touching(*unit);
        let is_waited_for = neighbors
            .filter(|other| other.0 < 6)
            .any(|other| drawn.contains(&other) && rank(&case, *unit) < rank(&case, other));
        assert_eq!(
            drawn.contains(unit),
            *unit == last || is_waited_for,
            "{unit:?}"
        );
    }
    let (first, before) = (laid.first(), laid.last());
    assert!(first.expect("laid").0 < before.expect("laid").0);
    assert_eq!(case.draws(last), [], "a unit draws once");
    assert_eq!(
        case.draw.next_towards(last),
        last,
        "a drawn unit waits for nobody"
    );
    // The street with no neighbor drawn is judged among dawn's alone.
    let alone = case.asked_in(drawn[0]);
    assert!(alone.among.len() <= 3, "{alone:?}");
}

#[test]
fn a_draw_records_every_place_and_what_her_walk_laid_stays() {
    let mut case = a_lot();
    let (held, beat) = case.lays_a_beat(UnitId(0), "busker");
    let laid = case.draws(UnitId(0));
    assert_eq!(laid.len(), 1);
    let units = &case.draw.units.unit(UnitId(0)).locations;
    let stands: Vec<LocationId> = units
        .iter()
        .copied()
        .filter(|at| case.book.held_by(*at) == Some(laid[0]))
        .collect();
    assert_eq!(stands.len(), 1);
    for at in units {
        assert!(case.book.place(*at).is_drawn(), "{at:?}");
    }
    assert_eq!(case.book.place(held).beat(), Some(beat));
    case.book.give_back(held, beat);
    let place = case.book.place(held);
    assert!(place.is_drawn() && !place.is_open() && !place.is_taken());
}

#[test]
fn a_draw_is_judged_among_what_her_walk_laid_in_its_unit_or_beside_it() {
    let hands_over = |unit: u32| {
        let mut case = case(
            book_of(4, false),
            &["poster_crew", "cafe_tables"],
            ListeningJudge::default(),
            false,
        );
        case.lays_a_beat(UnitId(unit), "homeless_yeller");
        // Dawn's plan with no place is given one: it is a beat of the unit it lands in, and no plan of dawn's.
        let sited = EventPlan::new(&row("barricade"), Vec2::new(40.0, 40.0), &[]);
        for unit in 0..4 {
            case.draws(UnitId(unit));
            case.plans.stand_where(PlanId(1), &sited);
        }
        (0..4)
            .map(|unit| case.asked_in(UnitId(unit)).among)
            .collect::<Vec<_>>()
    };
    for (laid_in, asked) in [(0, hands_over(0)), (1, hands_over(1)), (3, hands_over(3))] {
        for (unit, among) in (0u32..).zip(&asked) {
            let has_it = among.iter().any(|id| id == "homeless_yeller");
            assert_eq!(
                has_it,
                unit.abs_diff(laid_in) <= 1,
                "{unit} of {laid_in}: {among:?}"
            );
            assert_eq!(among[0], "roadblock");
            assert!(!among.iter().any(|id| id == "barricade"), "{among:?}");
            // Its own crew, which has no place, and none of a neighbor's.
            let crews = among.iter().filter(|id| id.contains("poster_crew")).count();
            assert_eq!(crews, 1, "{among:?}");
        }
    }
}

#[test]
fn a_unit_worked_out_ahead_is_undrawn_until_its_turn_and_then_begins_no_second_draw() {
    let mut case = a_lot();
    let unit = UnitId(0);
    assert_eq!(case.state(unit), Readiness::NotBegun);
    assert!(case.works(unit, 1000));
    assert_eq!(case.state(unit), Readiness::Ready);
    assert_eq!(case.plans.ids().len(), 2, "nothing is laid");
    assert!(
        case.draw
            .undrawn_within(Vec2::ZERO, f64::INFINITY)
            .contains(&unit)
    );
    let asked = case.judge.asked.borrow().len();
    assert_eq!(case.draws(unit).len(), 1);
    assert_eq!(
        case.judge.asked.borrow().len(),
        asked,
        "nothing is asked again"
    );
    assert!(
        case.works(unit, 1000),
        "a drawn unit is as good as worked out"
    );
    let begun: Vec<i64> = case.bags.made.borrow().clone();
    assert_eq!(begun.len(), 1);
    assert_eq!(case.draw.draw_ahead(), AHEAD);
}

#[test]
fn a_draw_under_way_is_gone_on_with_by_a_later_step_and_by_its_own_turn() {
    for by_its_turn in [false, true] {
        let judge = ListeningJudge {
            steps_an_offer: 3,
            ..ListeningJudge::default()
        };
        let mut case = case(book_of(1, false), &["cafe_tables"], judge, false);
        // The street, or the box beside it where that draws first.
        let first = case.draw.next_towards(UnitId(0));
        assert!(!case.works(UnitId(0), 1));
        assert_eq!(case.state(first), Readiness::UnderWay);
        assert_eq!(
            *case.judge.steps.borrow(),
            1,
            "one step at least, and no more"
        );
        if by_its_turn {
            case.draws(first);
            assert!(case.draw.units.unit(first).is_drawn());
        } else {
            assert!(case.works(first, 1000));
            assert_eq!(case.state(first), Readiness::Ready);
        }
        assert_eq!(case.bags.made.borrow().len(), 1);
        assert_eq!(*case.judge.steps.borrow(), 3);
        // What is needed now is not asked in steps.
        assert_eq!(*case.judge.wholes.borrow(), u32::from(by_its_turn));
    }
}

#[test]
fn what_her_walk_lays_makes_a_kept_draw_stale_and_it_is_begun_again_round_it() {
    for (is_dropped_ahead, is_under_way) in [(true, false), (false, false), (true, true)] {
        let judge = ListeningJudge {
            steps_an_offer: 3,
            ..ListeningJudge::default()
        };
        let mut case = case(book_of(1, false), &["cafe_tables"], judge, false);
        let unit = case.draw.next_towards(UnitId(0));
        case.works(unit, if is_under_way { 1 } else { 1000 });
        let beside = UnitId(if unit.0 == 0 { 1 } else { 0 });
        let (at, plan) = case.lays_a_beat(beside, "busker");
        if !is_under_way {
            assert_eq!(case.state(unit), Readiness::Stale);
        }
        if is_dropped_ahead {
            if !is_under_way {
                assert!(case.reads_again().0);
                assert_eq!(case.state(unit), Readiness::Stale, "stale and not unbegun");
            }
            assert!(case.works(unit, 1000));
            assert_eq!(case.state(unit), Readiness::Ready);
        }
        case.draws(unit);
        assert_eq!(case.bags.made.borrow().len(), 2, "a fresh bag");
        assert_eq!(case.asked_in(unit).among, ["roadblock", "busker"]);
        // Given back before the turn, the draw reads what it read once more.
        case.book.give_back(at, plan);
        assert!(case.book.place(at).is_open());
    }
}

/// The list is read in full only where a place was written to since, and a draw that read the rows of a dropped one is
/// dropped after it.
#[test]
fn a_kept_draw_is_read_again_only_where_something_was_written() {
    let mut case = streets(3);
    let all = [UnitId(0), UnitId(1), UnitId(2)];
    for unit in all {
        assert!(case.works(unit, 1000));
    }
    let kept = case.draw.kept.len();
    let round = |case: &mut Case| -> (u32, u32) {
        let looks: Vec<_> = (0..kept).map(|_| case.reads_again()).collect();
        (
            looks.iter().map(|(dropped, _)| u32::from(*dropped)).sum(),
            looks.iter().map(|(_, reads)| reads).sum(),
        )
    };
    assert_eq!(round(&mut case), (0, 0), "nothing was written");
    let (at, plan) = case.lays_a_beat(UnitId(0), "busker");
    case.book.give_back(at, plan);
    let (dropped, reads) = round(&mut case);
    assert!(
        dropped == 0 && reads > 0,
        "read once in full, and all as it was"
    );
    assert_eq!(round(&mut case), (0, 0), "and then no more");
    // Beside the first street alone: its neighbor in the middle reads it, and the far one what the middle one drew.
    case.lays_a_beat(UnitId(0), "busker");
    let worked: Vec<UnitId> = all
        .into_iter()
        .filter(|unit| case.state(*unit) == Readiness::Ready)
        .collect();
    let mut dropped = 0;
    for _ in 0..3 * kept {
        dropped += u32::from(case.reads_again().0);
    }
    assert!(dropped >= 2, "{dropped} dropped, {worked:?} were good");
    for unit in all {
        let holds = case.state(unit) == Readiness::Ready;
        let reads_a_dropped_one = case
            .draw
            .units
            .touching(unit)
            .filter(|other| {
                case.draw
                    .units
                    .unit(*other)
                    .draws_before(case.draw.units.unit(unit))
            })
            .any(|other| case.state(other) != Readiness::Ready);
        assert!(
            !(holds && reads_a_dropped_one),
            "{unit:?} reads what is gone"
        );
    }
}

/// A place given to a task while she walks is in none of the lists a draw is judged among, and the draw that found it
/// open is begun again.
#[test]
fn a_place_taken_from_a_kept_draw_makes_it_stale_though_it_reads_the_same_plans() {
    let mut case = a_lot();
    let unit = UnitId(0);
    assert!(case.works(unit, 1000));
    let at = case.draw.units.unit(unit).locations[1];
    case.book.assign(at, PlanId(0));
    assert_eq!(case.state(unit), Readiness::Stale);
    case.draws(unit);
    assert_eq!(case.bags.made.borrow().len(), 2);
    assert_eq!(case.book.held_by(at), Some(PlanId(0)));
}

/// The draws that read the rows of a dropped one are read again, though no place was written to since they last were.
#[test]
fn a_dropped_draw_takes_those_that_read_it_along() {
    // The street across, the one down from it and the box they meet at: all three touch.
    let mut case = case(
        book_of(1, true),
        &["cafe_tables"],
        ListeningJudge::default(),
        false,
    );
    let ranked = case.by_rank(3);
    assert!(case.works(ranked[2], 1000));
    assert_eq!(case.draw.kept.len(), 3);
    assert!(!case.reads_again().0, "the lowest is read first");
    let at = case.draw.units.unit(ranked[0]).locations[0];
    case.book.assign(at, PlanId(0));
    let dropped = (0..6).filter(|_| case.reads_again().0).count();
    assert_eq!(dropped, 3);
}

/// A draw found stale at its turn is drawn afresh, and those that read its rows are read again.
#[test]
fn a_draw_done_again_at_its_turn_takes_those_that_read_it_along() {
    let mut case = case(
        book_of(1, true),
        &["cafe_tables"],
        ListeningJudge::default(),
        false,
    );
    let ranked = case.by_rank(3);
    assert!(case.works(ranked[2], 1000));
    assert!(!case.reads_again().0);
    let at = case.draw.units.unit(ranked[0]).locations[0];
    case.book.assign(at, PlanId(0));
    // The two above read what it has drawn, which stands so far.
    assert!(!case.reads_again().0 && !case.reads_again().0);
    case.draws(ranked[0]);
    let dropped = (0..6).filter(|_| case.reads_again().0).count();
    assert_eq!(dropped, 2);
}

#[test]
fn the_kept_draws_are_read_again_in_turn() {
    let mut case = case(
        book_of(1, true),
        &["cafe_tables"],
        ListeningJudge::default(),
        false,
    );
    let ranked = case.by_rank(3);
    assert!(case.works(ranked[2], 1000));
    // Nobody reads the last one, so it alone is dropped, at its own turn.
    let at = case.draw.units.unit(ranked[2]).locations[0];
    case.book.assign(at, PlanId(0));
    let dropped: Vec<bool> = (0..3).map(|_| case.reads_again().0).collect();
    assert_eq!(dropped, [false, false, true]);
}

#[test]
fn a_draw_under_way_is_left_to_its_own_next_step() {
    let judge = ListeningJudge {
        steps_an_offer: 3,
        ..ListeningJudge::default()
    };
    let mut case = case(book_of(1, false), &["cafe_tables"], judge, false);
    let unit = case.draw.next_towards(UnitId(0));
    case.works(unit, 1);
    case.lays_a_beat(unit, "busker");
    assert!(!case.reads_again().0);
    assert_eq!(case.state(unit), Readiness::UnderWay);
}

#[test]
fn a_plan_that_moved_is_read_anew_and_one_that_stands_is_copied_once() {
    let mut case = a_lot();
    let first = case.draw.read_plan(PlanId(0), &case.plans);
    let again = case.draw.read_plan(PlanId(0), &case.plans);
    assert!(Rc::ptr_eq(&first, &again));
    let sited = EventPlan::new(&row("roadblock"), Vec2::new(40.0, 40.0), &[]);
    case.plans.stand_where(PlanId(0), &sited);
    let moved = case.draw.read_plan(PlanId(0), &case.plans);
    assert_eq!(moved.placed_at(), sited.placed_at());
}

#[test]
fn a_walk_drawn_whole_draws_in_the_citys_order_each_among_all_before_it() {
    let mut case = case(
        book_of(4, false),
        &["cafe_tables", "busker", "poster_crew", "market_stall"],
        ListeningJudge::default(),
        true,
    );
    // The third street drew already, so the one bag goes on after its rows.
    let first = PlanId(40);
    let dawn = EventPlan::new(&row("roadblock"), Vec2::new(-900.0, -900.0), &[]);
    let unplaced = EventPlan::new(&row("barricade"), Vec2::INF, &[]);
    let city = city(80, &[]);
    let laid = case
        .draw
        .draw_them_all(city.so_far(), &[&dawn, &unplaced], first, &mut case.book);
    // The bag is the walk's: the first street takes all it holds, and the others draw what is left, nothing.
    let ids: Vec<String> = laid.iter().map(|plan| plan.row_id()).collect();
    assert_eq!(
        ids,
        ["cafe_tables", "busker", "poster_crew", "market_stall"]
    );
    assert_eq!(case.bags.made.borrow().len(), 1);
    assert!((0..9).all(|unit| case.draw.units.unit(UnitId(unit)).is_drawn()));
    let held: Vec<PlanId> = (0..9)
        .filter_map(|at| case.book.held_by(LocationId(at)))
        .collect();
    let mut numbers: Vec<u32> = held.iter().map(|plan| plan.0).collect();
    numbers.sort_unstable();
    assert_eq!(
        numbers,
        [40, 41, 42, 43],
        "by the numbers the plans will have"
    );
    assert_eq!(
        case.judge.asks_for("market_stall")[0].among,
        ["roadblock", "cafe_tables", "busker", "(poster_crew)"]
    );
}

#[test]
fn a_walk_drawn_whole_judges_each_unit_among_the_rows_of_those_before_it() {
    let mut case = case(
        book_of(4, false),
        &["poster_crew", "cafe_tables"],
        ListeningJudge::default(),
        false,
    );
    let drawn_already = UnitId(2);
    case.draw.units.unit_mut(drawn_already).drawn = Some(Drawn {
        plans: Vec::new(),
        generation: 0,
    });
    let city = city(80, &[]);
    let laid = case
        .draw
        .draw_them_all(city.so_far(), &[], PlanId(0), &mut case.book);
    // Three streets of two rows and five boxes of one place each.
    assert_eq!(laid.len(), 3 * 2 + 5);
    let all = case.book.all();
    let held = all.into_iter().filter_map(|at| case.book.held_by(at));
    let mut numbers: Vec<u32> = held.map(|plan| plan.0).collect();
    numbers.sort_unstable();
    assert_eq!(
        numbers,
        (0..11).collect::<Vec<_>>(),
        "each plan of each unit its own"
    );
    let asked = |unit: u32| case.asked_in(UnitId(unit)).among;
    assert_eq!(asked(0), ["(poster_crew)"]);
    assert_eq!(asked(1), ["cafe_tables", "(poster_crew)"]);
    assert_eq!(
        asked(3),
        ["cafe_tables", "cafe_tables", "(poster_crew)"],
        "however far off"
    );
}

#[test]
fn a_units_ground_name_and_distance_are_its_own() {
    let case = streets(2);
    let second = facts::Segment::new(&lattice(), base::Cell::new(1, 0), true).tile_rect();
    assert_eq!(case.draw.ground_of(UnitId(1)), second);
    let named = format!(
        "street:({}, {}, {}, {})",
        second.position.x, second.position.y, second.size.x, second.size.y
    );
    assert_eq!(case.draw.name_of(UnitId(1)), named);
    let middle = lattice().grid().rect_of(second).center();
    assert_eq!(case.draw.distance_from(UnitId(1), middle), 0.0);
    assert!(case.draw.distance_from(UnitId(0), middle) > 0.0);
}

/// A draw that read the rows of a neighbor's draw is stale once that neighbor is drawn anew, though the new rows are
/// told by the same plans in the same order.
#[test]
fn a_draw_that_read_a_draw_since_made_anew_is_stale() {
    let mut case = streets(3);
    // One of the streets and a unit it touches that draws after it.
    let (low, high) = (0..3)
        .map(UnitId)
        .find_map(|low| {
            let own = case.draw.units.unit(low);
            let mut after = case.draw.units.touching(low);
            let high = after.find(|other| own.draws_before(case.draw.units.unit(*other)));
            high.map(|high| (low, high))
        })
        .expect("some street draws before a box at its end");
    assert!(case.works(high, 1000));
    assert_eq!(case.state(high), Readiness::Ready);
    // One place the lower unit's row does not stand on is taken, and it alone is drawn again.
    let finished = case.draw.kept.get(&low.0).expect("kept").job.finished();
    let held = finished.expect("finished").held[0].0;
    let locations = &case.draw.units.unit(low).locations;
    let other = locations.iter().copied().find(|at| *at != held);
    case.book
        .assign(other.expect("a place to spare"), PlanId(0));
    let kept = case.draw.kept.len();
    assert!((0..kept).any(|_| case.reads_again().0));
    assert!(!case.draw.kept.has(&low.0), "the lower one is read again");
    assert!(case.works(low, 1000));
    assert_eq!(case.state(high), Readiness::Stale);
}

/// What a shot shows of ground she is far from is what the unit's turn lays there, and nothing of a draw not finished.
#[test]
fn the_rows_of_a_unit_are_looked_at_once_they_are_worked_out_and_are_what_its_turn_lays() {
    let judge = ListeningJudge {
        steps_an_offer: 3,
        ..ListeningJudge::default()
    };
    let mut case = case(book_of(1, false), &["cafe_tables"], judge, false);
    let first = case.draw.next_towards(UnitId(0));
    assert!(case.draw.rows_worked_out(first).is_empty(), "not begun");
    assert!(!case.works(first, 1));
    assert!(case.draw.rows_worked_out(first).is_empty(), "under way");
    assert!(case.works(first, 1000));
    let seen: Vec<(String, Vec2)> = (case.draw.rows_worked_out(first).iter())
        .map(|plan| (plan.row().id().to_owned(), plan.placed_at()))
        .collect();
    let laid = case.draws(first);
    let laid = laid.iter().map(|id| case.plans.plan(*id));
    let laid: Vec<(String, Vec2)> = laid
        .map(|plan| (plan.row().id().to_owned(), plan.placed_at()))
        .collect();
    assert_eq!((seen.len(), &seen), (1, &laid));
}
