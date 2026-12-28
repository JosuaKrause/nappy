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
    queue.start_day(of_the_day(day, plans), Random::new(7), rows);
    queue
}

fn of_the_day(day: i64, plans: &FakePlans) -> DayStart<'_> {
    DayStart {
        day,
        heat: 0,
        sends: DirectorSends::TheDaysRows,
        wait_share: 1.0,
        has_a_way_with_lessons: day == 1,
        plans,
    }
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
    let plans = owed(&["dog_walker"; 4], &rows);
    // Whatever the day's own bag would have put there: over many seeds no luck does it.
    for seed in 0..12 {
        let mut queue = Queue::default();
        queue.start_day(of_the_day(1, &plans), Random::new(seed), &rows);
        assert!(queue.begins_with_a_marble());
        assert_eq!(next_ones(&mut queue, 2, &rows), ["dog_walker"; 2]);
    }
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

/// How long the next wait is, in seconds of walking.
fn next_wait(queue: &mut Queue) -> f64 {
    queue.begin_a_wait();
    let mut waited = 0.0;
    while !queue.is_due(0.05) {
        waited += 0.05;
    }
    waited
}

fn longest_of_forty(queue: &mut Queue) -> f64 {
    (0..40).map(|_| next_wait(queue)).fold(0.0, f64::max)
}

#[test]
fn things_come_closer_together_on_the_way_home() {
    let rows = catalogue();
    let mut queue = begun(9, &owed(&[], &rows), &rows);
    let out = longest_of_forty(&mut queue);
    queue.owe_the_return(0, &rows);
    let home = longest_of_forty(&mut queue);
    assert!(home < out * 0.7, "{home} s at most, after {out} s");
}

#[test]
fn a_day_that_names_a_share_of_the_wait_keeps_to_it() {
    let rows = catalogue();
    let plans = owed(&[], &rows);
    let [whole, half] = [1.0, 0.5].map(|wait_share| {
        let mut queue = Queue::default();
        let start = DayStart {
            wait_share,
            ..of_the_day(9, &plans)
        };
        queue.start_day(start, Random::new(7), &rows);
        longest_of_forty(&mut queue)
    });
    assert!((half / whole - 0.5).abs() < 0.02, "{half} s of {whole} s");
}

/// A walk of its own is owed the trucks of its plan that are sent ahead, each once, and nothing else.
#[test]
fn a_walk_of_trucks_alone_sends_each_of_its_trucks() {
    let rows = catalogue();
    let truck = rows
        .by_id("military_convoy")
        .expect("the convoy")
        .as_sent_ahead();
    let mut plans = owed(&["poster_crew"], &rows);
    for _ in 0..3 {
        plans.add(EventPlan::new(&truck, Vec2::INF, &[]));
    }
    let mut queue = Queue::default();
    let start = DayStart {
        sends: DirectorSends::SentAheadRowsOfItsPlan,
        ..of_the_day(14, &plans)
    };
    queue.start_day(start, Random::new(7), &rows);
    assert_eq!(queue.owed(), 3);
    assert_eq!(next_ones(&mut queue, 9, &rows), ["military_convoy"; 3]);
}

#[test]
fn nothing_is_rigged_to_her_route_under_a_forced_row() {
    let rows = catalogue();
    let rig = |queue: &mut Queue| queue.rig(&["poster_crew".to_owned()], 1, 0, &rows);
    assert!(!rig(&mut begun(9, &owed(&[], &rows), &rows)).is_empty());
    let mut forced = Queue::default();
    forced.force(&rows.by_id("cyclist").expect("the rider"), 5.0);
    let plans = owed(&[], &rows);
    forced.start_day(of_the_day(9, &plans), Random::new(7), &rows);
    assert!(rig(&mut forced).is_empty());
}

/// Hands out the next `count` marbles of the day's bag, whatever is owed.
fn marbles(queue: &mut Queue, count: usize, rows: &EventCatalogue) -> Vec<Rc<EventDef>> {
    let mut sent = Vec::new();
    for _ in 0..count {
        let Some(row) = queue.next_marble() else {
            break;
        };
        let next = Next {
            row,
            is_a_marble: true,
        };
        sent.push(queue.hand_out(&next, rows));
    }
    sent
}

#[test]
fn no_row_is_sent_more_often_than_it_may_be_in_a_day() {
    let rows = catalogue();
    let mut reached_its_most = 0;
    for day in [2, 5, 9, 13] {
        let mut queue = begun(day, &owed(&[], &rows), &rows);
        let sent = marbles(&mut queue, 60, &rows);
        for row in &sent {
            let count = sent.iter().filter(|other| other.id() == row.id()).count();
            // What the day rigs to its bag comes beside its own: the chase and the dog.
            if [STREET_CHASE, CHARGING_DOG, DAY_ONE_DOG_WALKER].contains(&row.id()) {
                continue;
            }
            let most = usize::try_from(row.most_in_a_day()).expect("a count");
            assert!(count <= most, "{} x{count} on day {day}", row.id());
            reached_its_most += usize::from(count == most);
        }
    }
    assert!(reached_its_most > 0, "the limit was never met");
}

/// The van that comes for her is one in so many, the others come for somebody else.
#[test]
fn one_van_in_so_many_comes_for_her() {
    let rows = catalogue();
    let mut met = 0;
    for heat in 0..8 {
        let plans = owed(&[], &rows);
        let start = DayStart {
            heat,
            ..of_the_day(13, &plans)
        };
        let mut queue = Queue::default();
        queue.start_day(start, Random::new(7), &rows);
        queue.rig(&["abduction".to_owned()], 1, heat, &rows);
        let hot = queue.route_row("abduction").expect("rigged").clone();
        let share = usize::try_from(hot.comes_for_her_one_in()).expect("a count");
        if share <= 1 {
            continue;
        }
        met += 1;
        let handed: Vec<_> = (0..share * 6)
            .map(|_| {
                let next = Next {
                    row: hot.clone(),
                    is_a_marble: true,
                };
                queue.hand_out(&next, &rows)
            })
            .collect();
        let for_her = handed.iter().filter(|row| Rc::ptr_eq(row, &hot)).count();
        assert_eq!(for_her, 6, "of {} at heat {heat}", handed.len());
    }
    assert!(met > 0, "no heat has a van that comes for her");
}

/// The chase down the street is met early on a day that has it: one of the first marbles is it.
#[test]
fn a_day_with_the_street_chase_sends_it_among_the_first() {
    let rows = catalogue();
    let mut days = 0;
    for day in 1..=14 {
        let mut queue = begun(day, &owed(&[], &rows), &rows);
        if queue.route_row(STREET_CHASE).is_none() || !queue.sends_the_days_rows {
            continue;
        }
        let of_the_route = queue.route_rows.keys().find(|id| {
            let row = rows.by_id(id).expect("a row");
            is_owed_as_a_moment(&EventPlan::new(&row, Vec2::INF, &[]), day)
        });
        let Some(owed_row) = of_the_route.cloned() else {
            continue;
        };
        days += 1;
        for seed in 0..8 {
            let plans = owed(&[owed_row.as_str(); 6], &rows);
            queue.start_day(of_the_day(day, &plans), Random::new(seed), &rows);
            let first = next_ones(&mut queue, 5, &rows);
            assert!(
                first.iter().any(|id| id == STREET_CHASE),
                "{day}: {first:?}"
            );
        }
    }
    assert!(days > 0, "no day has it");
}

/// The wait that runs as she turns home is cut to one of the way home, where it is longer.
#[test]
fn the_first_patrol_of_the_way_home_is_not_held_up_by_the_wait_that_ran() {
    let rows = catalogue();
    let plans = owed(&[], &rows);
    for seed in 0..12 {
        let mut queue = Queue::default();
        queue.start_day(of_the_day(9, &plans), Random::new(seed), &rows);
        queue.owe_the_return(0, &rows);
        let mut waited = 0.0;
        while !queue.is_due(0.05) {
            waited += 0.05;
        }
        assert!(waited <= RETURN_PATROL_INTERVAL.1 + 0.1, "{waited} s");
    }
}

/// The bag of a scene, by the names of its rows.
fn a_bag(marbles: &[&str], before: &[&str], owed: u32, first_after: Option<f64>) -> RouteBag {
    let rows = catalogue();
    let named = |ids: &[&str]| -> Vec<Rc<EventDef>> {
        let ids = ids.iter();
        ids.map(|id| rows.by_id(id).expect("a row of the catalogue"))
            .collect()
    };
    RouteBag {
        marbles: named(marbles),
        before: named(before),
        owed,
        first_after,
    }
}

/// Day 6 with a thing of its own owed, which a scene's bag has then taken over.
fn of_a_scene(bag: &RouteBag, rows: &EventCatalogue) -> Queue {
    let mut queue = begun(6, &owed(&["charging_dog"], rows), rows);
    queue.start_a_scenes_route(bag, 0, rows);
    queue
}

#[test]
fn a_scenes_route_is_its_bags_alone_and_what_comes_before_the_bag_comes_first() {
    let rows = catalogue();
    let bag = a_bag(
        &["loose_dog", "loose_dog", "cyclist"],
        &["cat_dash"],
        4,
        None,
    );
    let mut queue = of_a_scene(&bag, &rows);
    assert_eq!(queue.owed(), 4, "nothing the day had owed is left");
    let mut sent = next_ones(&mut queue, 9, &rows);
    assert_eq!(sent.remove(0), "cat_dash");
    sent.sort();
    assert_eq!(
        sent,
        ["cyclist", "loose_dog", "loose_dog"],
        "and no more than is owed"
    );
}

#[test]
fn a_scenes_bag_is_filled_anew_and_what_came_before_it_does_not_come_again() {
    let rows = catalogue();
    let bag = a_bag(&["loose_dog"], &["cat_dash"], 3, None);
    let sent = next_ones(&mut of_a_scene(&bag, &rows), 3, &rows);
    assert_eq!(sent, ["cat_dash", "loose_dog", "loose_dog"]);
}

#[test]
fn the_first_thing_of_a_scene_is_due_when_its_file_says_or_after_a_days_wait() {
    let rows = catalogue();
    let due_after = |first_after| {
        let mut queue = of_a_scene(&a_bag(&["loose_dog"], &[], 1, first_after), &rows);
        let steps = (1..).take_while(|_| !queue.is_due(0.25)).count();
        (steps + 1) as f64 * 0.25
    };
    assert_eq!(due_after(Some(3.0)), 3.0);
    assert_eq!(due_after(Some(0.5)), 0.5);
    let (least, most) = AHEAD_INTERVAL;
    let waited = due_after(None);
    assert!((least..=most + 0.25).contains(&waited), "{waited}");
}

#[test]
fn a_row_of_a_scenes_own_bag_comes_no_oftener_than_a_day_has_it() {
    let rows = catalogue();
    let often = rows.by_id("street_chase").expect("a row").most_in_a_day();
    let bag = a_bag(
        &["street_chase"],
        &[],
        u32::try_from(often + 3).expect("few"),
        None,
    );
    let mut queue = of_a_scene(&bag, &rows);
    let sent = next_ones(&mut queue, 20, &rows);
    assert_eq!(sent.len() as i64, often);
}

#[test]
fn what_comes_before_a_scenes_bag_is_not_held_to_the_number_a_day_has_of_it() {
    let rows = catalogue();
    let often = rows.by_id("street_chase").expect("a row").most_in_a_day();
    let asked = u32::try_from(often + 3).expect("few");
    let before = vec!["street_chase"; asked as usize];
    let bag = a_bag(&["loose_dog"], &before, asked, None);
    let sent = next_ones(&mut of_a_scene(&bag, &rows), before.len(), &rows);
    assert_eq!(sent, before);
}

#[test]
fn a_scenes_way_home_is_owed_its_patrols_and_a_task_rigs_its_bag() {
    let rows = catalogue();
    let mut queue = begun(9, &owed(&[], &rows), &rows);
    queue.start_a_scenes_route(&a_bag(&["loose_dog"], &[], 2, Some(3.0)), 0, &rows);
    queue.owe_the_return(0, &rows);
    assert!(queue.owed() > 2);
    let mut rigged = begun(6, &owed(&[], &rows), &rows);
    rigged.start_a_scenes_route(&a_bag(&["loose_dog"], &[], 2, None), 0, &rows);
    let bag = rigged.rig(&["cyclist".to_owned()], 1, 0, &rows);
    assert_eq!(bag, ["cyclist"]);
    assert_eq!(next_ones(&mut rigged, 1, &rows), ["cyclist"]);
}
