//! The queue of a day, on the run's own rows and a plan of a few of them: rows are plain data.

mod old_game;

use super::*;
use base::{CitySizes, StreetLattice, Vec2};
use ports::FakePlans;

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn owed(ids: &[&str], rows: &EventCatalogue) -> FakePlans {
    let mut plans = FakePlans::default();
    for id in ids {
        let row = rows.by_id(id).expect("a row of the catalogue");
        plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    }
    plans
}

fn begun(day: i64, plans: &FakePlans, rows: &EventCatalogue) -> Queue {
    let mut queue = Queue::default();
    let start = DayStart {
        day,
        heat: 0,
        sends: DirectorSends::TheDaysRows,
        wait_share: 1.0,
        has_a_way_with_lessons: day == 1,
        plans,
    };
    queue.start_day(start, Random::new(7), rows);
    queue
}

fn next_ones(queue: &mut Queue, count: usize, rows: &EventCatalogue) -> Vec<String> {
    let mut sent = Vec::new();
    for _ in 0..count {
        let Some(next) = queue.peek() else { break };
        sent.push(queue.hand_out(&next, rows).id().to_owned());
    }
    sent
}

#[test]
fn the_first_day_with_a_lesson_for_one_sends_two_dog_walkers_first() {
    let rows = catalogue();
    let mut queue = begun(1, &owed(&[DAY_ONE_DOG_WALKER; 4], &rows), &rows);
    assert!(queue.begins_with_a_marble());
    assert_eq!(next_ones(&mut queue, 2, &rows), [DAY_ONE_DOG_WALKER; 2]);
}

#[test]
fn asking_what_comes_next_spends_nothing() {
    let rows = catalogue();
    let mut queue = begun(1, &owed(&[DAY_ONE_DOG_WALKER; 3], &rows), &rows);
    let first = queue.peek().expect("one is owed").row;
    assert_eq!(queue.peek().expect("still owed").row.id(), first.id());
    assert_eq!(queue.owed(), 3);
}

#[test]
fn the_wait_runs_down_by_what_she_walks_and_a_turn_can_be_asked_again() {
    let rows = catalogue();
    let mut queue = begun(2, &owed(&["cyclist"], &rows), &rows);
    assert!(!queue.is_due(AHEAD_INTERVAL.0 - 0.1));
    assert!(queue.is_due(AHEAD_INTERVAL.1 - AHEAD_INTERVAL.0 + 0.2));
    queue.ask_again_after(1.0);
    assert!(!queue.is_due(0.9));
    assert!(queue.is_due(0.2));
}

#[test]
fn the_running_lesson_comes_first_on_its_day_and_soon() {
    let rows = catalogue();
    let day = tuning::RUN_TAUGHT_DAY;
    let mut queue = begun(
        day,
        &owed(&["cyclist", "cyclist", CHARGING_DOG], &rows),
        &rows,
    );
    assert!(!queue.is_due(LESSON_DELAY - 0.1));
    assert!(queue.is_due(0.2));
    let dog = rows.by_id(CHARGING_DOG).expect("a row");
    let taught = rows.lesson_of(&dog).id();
    assert_eq!(
        next_ones(&mut queue, 1, &rows),
        [taught],
        "in the lesson's own shape"
    );
}

#[test]
fn the_way_home_of_a_late_day_owes_its_patrols_once_each_soon_after_the_other() {
    let rows = catalogue();
    let day = (1..=14)
        .find(|day| tuning::act_for_day(*day) == 3)
        .expect("there is a third act");
    let mut queue = begun(day, &FakePlans::default(), &rows);
    let before = queue.owed();
    queue.owe_the_return(0, &rows);
    queue.owe_the_return(0, &rows);
    assert_eq!(queue.owed(), before + 2);
    let sent = next_ones(&mut queue, 2 * RETURN_PATROL_WITHIN_THE_NEXT, &rows);
    let patrols = sent.iter().filter(|id| *id == RETURN_PATROL).count();
    assert!(patrols >= 1, "{sent:?}");
}

#[test]
fn a_forced_row_comes_alone_and_again_and_again() {
    let rows = catalogue();
    let mut queue = Queue::default();
    queue.force(&rows.by_id("cyclist").expect("a row"), 3.0);
    let plans = owed(&["loose_dog"; 2], &rows);
    let start = DayStart {
        day: 5,
        heat: 0,
        sends: DirectorSends::TheDaysRows,
        wait_share: 1.0,
        has_a_way_with_lessons: false,
        plans: &plans,
    };
    queue.start_day(start, Random::new(7), &rows);
    assert_eq!(next_ones(&mut queue, 3, &rows), ["cyclist"; 3]);
    assert!(!queue.is_due(2.9));
    assert!(queue.is_due(0.2));
}
