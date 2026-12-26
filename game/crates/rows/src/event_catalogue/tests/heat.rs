//! What a run's heat and a charger's timing turn a row into, and the man a vehicle lets out: each copy keeps the
//! contracts, and only the lethal rung ever ends her day.

use super::{EventCatalogue, catalogue, days_of, every, game, keeps_its_contracts, row};
use crate::charger_timing::{LEAST_REACH, MOST_REACH};
use crate::event_def::{
    HEAT_HUNTS_LEVEL, HEAT_HUNTS_WITHIN, HEAT_INVESTIGATE_WITHIN, HEAT_INVESTIGATES_LEVEL,
};
use crate::{ChargerTiming, DaySpec, EventDef, PursuitSpec};
use base::floats::{is_equal_approx, minf};
use base::{EventKind, pursuit, tuning};
use std::rc::Rc;

fn day(number: i64) -> DaySpec {
    DaySpec::for_day(number, tuning::DAY_LENGTH_SECONDS)
}

/// Whether the copy of `row` at the heat that hunts chases her or lets out men whose catch ends the day. The patrol
/// car's man presses, so it is not.
fn is_on_the_lethal_rung(rows: &EventCatalogue, row: &Rc<EventDef>) -> bool {
    if !row.answers_to_heat() {
        return false;
    }
    let hot = rows.heated(row, HEAT_HUNTS_LEVEL);
    hot.pursues() || (hot.investigates() && !hot.presses_by_its_men())
}

fn hunting_van(rows: &EventCatalogue) -> Rc<EventDef> {
    rows.heated(&row(rows, "abduction"), HEAT_HUNTS_LEVEL)
}

fn investigating_patrol(rows: &EventCatalogue) -> Rc<EventDef> {
    rows.heated(&row(rows, "police_patrol"), HEAT_INVESTIGATES_LEVEL)
}

/// Every row is fair at every heat and stays what it is; a row heat does nothing to is handed back itself, and one it
/// changes is derived once.
#[test]
fn every_heat_of_every_row_is_fair_and_is_derived_once() {
    let rows = catalogue();
    let mut untouched = 0;
    for row in every(&rows) {
        let named = row.id();
        assert!(Rc::ptr_eq(&rows.heated(&row, 0), &row), "{named}");
        for level in 0..EventCatalogue::heat_levels() {
            let hot = rows.heated(&row, level);
            keeps_its_contracts(&hot);
            assert_eq!(hot.id(), named, "heat changes what a row is");
            if !row.answers_to_heat() {
                assert!(Rc::ptr_eq(&hot, &row), "{named} at heat {level}");
            }
        }
        if !row.answers_to_heat() {
            untouched += 1;
            continue;
        }
        assert!(
            Rc::ptr_eq(&rows.heated(&row, 1), &rows.heated(&row, 1)),
            "{named}"
        );
        assert!(!Rc::ptr_eq(&rows.heated(&row, 1), &row), "{named}");
        let goal = tuning::RESISTANCE_GOAL;
        assert_eq!(
            rows.heated(&row, goal + 1).peak(),
            rows.heated(&row, goal).peak(),
            "{named} is heated past the goal"
        );
    }
    assert!(untouched > 0);
}

#[test]
fn only_the_lethal_rung_ever_ends_the_day_by_heat() {
    let rows = catalogue();
    for row in every(&rows) {
        if !row.answers_to_heat() || is_on_the_lethal_rung(&rows, &row) {
            continue;
        }
        for level in 0..EventCatalogue::heat_levels() {
            assert!(
                !rows.heated(&row, level).ends_the_day(),
                "{} at heat {level}",
                row.id()
            );
        }
    }
}

/// A row that hunts does so at or past its own threshold and never before, with a stand-off shorter than its notice
/// and a notice inside its field.
#[test]
fn a_row_that_hunts_wakes_at_its_own_threshold() {
    let rows = catalogue();
    let mut checked = 0;
    for row in every(&rows) {
        if !is_on_the_lethal_rung(&rows, &row) {
            continue;
        }
        checked += 1;
        let named = row.id();
        for level in 0..EventCatalogue::heat_levels() {
            let hot = rows.heated(&row, level);
            let hunting = level >= HEAT_HUNTS_LEVEL;
            if rows.heated(&row, HEAT_HUNTS_LEVEL).investigates() {
                assert_eq!(hot.investigates(), hunting || row.investigates(), "{named}");
                assert!(!hot.pursues(), "{named}");
                assert_eq!(hot.ends_the_day(), row.ends_the_day(), "{named}");
                let man = rows.man_out_of(&rows.heated(&row, HEAT_HUNTS_LEVEL), &day(10));
                assert!(man.ends_the_day(), "{named}'s men");
                let reach = pursuit::standoff(man.chase_speed(), man.standoff_reach());
                assert!(
                    !hunting
                        || (reach < hot.notice_within()
                            && hot.notice_within() <= hot.heard_within()),
                    "{named} at heat {level}"
                );
                continue;
            }
            assert_eq!(hot.pursues(), hunting, "{named} at heat {level}");
            assert!(
                hot.most_in_a_day() == row.most_in_a_day() && hot.peak() == row.peak(),
                "{named} at heat {level}"
            );
            if !hunting {
                continue;
            }
            assert!(hot.ends_the_day(), "{named} at heat {level}");
            let standoff = pursuit::standoff(hot.chase_speed(), hot.core_within());
            let ahead = hot.heard_within()
                * base::field::scale(base::field::eccentricity(hot.chase_speed()));
            assert!(
                standoff < hot.notice_within() && hot.notice_within() <= ahead,
                "{named} at heat {level}"
            );
        }
    }
    assert!(checked > 0);
}

/// The raid's van lets two men out past its threshold and never chases or kills; below it, it is untouched; and heat
/// never moves when it appears or what it costs.
#[test]
fn the_raid_lets_its_men_out_past_its_own_threshold() {
    let rows = catalogue();
    let cold = row(&rows, "night_raid");
    assert!(is_on_the_lethal_rung(&rows, &cold), "night_raid");
    for level in 0..EventCatalogue::heat_levels() {
        let hot = rows.heated(&cold, level);
        for kind in [
            EventKind::Ambient,
            EventKind::Recurring,
            EventKind::OneShot,
            EventKind::Scripted,
        ] {
            assert_eq!(hot.is_of_kind(kind), cold.is_of_kind(kind), "night_raid");
        }
        assert_eq!(days_of(&hot), days_of(&cold), "night_raid at heat {level}");
        assert!(hot.most_in_a_day() == cold.most_in_a_day() && hot.peak() == cold.peak());
        assert!(!hot.pursues() && !hot.ends_the_day(), "night_raid {level}");
        if level < HEAT_HUNTS_LEVEL {
            assert!(!hot.investigates(), "night_raid {level}");
            assert_eq!(hot.lasts_for(), cold.lasts_for(), "night_raid {level}");
        } else {
            assert!(
                hot.investigates() && hot.lets_out() == 2,
                "night_raid {level}"
            );
        }
    }
}

/// The roadblock is a band until its threshold; past it the guards leave the post and catch her at a masked man's
/// reach, well inside where the band would stop her, and the barrier stays where it was built.
#[test]
fn the_roadblock_hunts_past_its_own_threshold() {
    let rows = catalogue();
    let cold = row(&rows, "roadblock");
    assert!(
        is_on_the_lethal_rung(&rows, &cold) && !cold.ends_the_day(),
        "roadblock"
    );
    let catch = row(&rows, "masked_pursuer").core_within();
    for level in 0..EventCatalogue::heat_levels() {
        let hot = rows.heated(&cold, level);
        assert_eq!(hot.own_first_day(), cold.own_first_day(), "roadblock");
        assert!(hot.most_in_a_day() == cold.most_in_a_day() && hot.peak() == cold.peak());
        if level < HEAT_HUNTS_LEVEL {
            assert!(!hot.pursues() && !hot.ends_the_day(), "roadblock {level}");
            continue;
        }
        assert!(hot.pursues() && hot.ends_the_day(), "roadblock {level}");
        assert_eq!(hot.lethal_reach(), catch, "roadblock {level}");
        assert!(hot.lethal_reach() < hot.obstructs_within() + tuning::PLAYER_BODY_RADIUS);
        assert!(
            hot.pursuit()
                .is_some_and(PursuitSpec::leaves_its_body_standing),
            "roadblock {level}"
        );
        assert!(hot.lethal_reach() <= hot.core_within(), "roadblock {level}");
    }
}

/// The patrol presses: more of them and louder with every level, never ending the day or widening its field.
#[test]
fn the_patrol_presses_more_and_louder() {
    let rows = catalogue();
    let cold = row(&rows, "police_patrol");
    assert!(cold.answers_to_heat() && !is_on_the_lethal_rung(&rows, &cold));
    let (mut population, mut intensity) = (cold.most_in_a_day(), cold.peak());
    for level in 1..EventCatalogue::heat_levels() {
        let hot = rows.heated(&cold, level);
        assert!(
            hot.most_in_a_day() >= population && hot.peak() >= intensity,
            "police_patrol at heat {level}"
        );
        (population, intensity) = (hot.most_in_a_day(), hot.peak());
    }
    let full = rows.heated(&cold, tuning::RESISTANCE_GOAL);
    assert!(full.most_in_a_day() > cold.most_in_a_day() && full.peak() > cold.peak());
    assert_eq!(full.core_within(), cold.core_within());
    assert_eq!(full.heard_within(), cold.heard_within());
}

/// Past its threshold the patrol stops and lets a man out whose stand-off is shorter than the car's notice.
#[test]
fn the_patrol_investigates_past_its_threshold() {
    let rows = catalogue();
    let cold = row(&rows, "police_patrol");
    for level in 0..EventCatalogue::heat_levels() {
        let hot = rows.heated(&cold, level);
        let investigates = level >= HEAT_INVESTIGATES_LEVEL;
        assert!(
            hot.investigates() == investigates && !hot.pursues(),
            "police_patrol at heat {level}"
        );
        if !investigates {
            continue;
        }
        for number in [8, 9] {
            let man = rows.man_out_of(&investigating_patrol(&rows), &day(number));
            let standoff = pursuit::standoff(man.chase_speed(), man.standoff_reach());
            assert!(
                standoff < hot.notice_within() && hot.notice_within() <= hot.heard_within(),
                "police_patrol at heat {level}, day {number}"
            );
        }
    }
}

#[test]
fn a_hunting_vans_hunt_is_on_foot_and_no_vehicle_pursues() {
    let rows = catalogue();
    for id in ["night_raid", "abduction"] {
        let cold = row(&rows, id);
        for level in 0..EventCatalogue::heat_levels() {
            let hot = rows.heated(&cold, level);
            assert!(!hot.pursues(), "{id} at heat {level}");
            assert_eq!(hot.ends_the_day(), cold.ends_the_day(), "{id}");
            assert_eq!(
                hot.investigates(),
                level >= HEAT_HUNTS_LEVEL || cold.investigates(),
                "{id} at heat {level}"
            );
        }
    }
    for number in [8, 10] {
        keeps_its_contracts(&rows.man_out_of(&hunting_van(&rows), &day(number)));
    }
    let mut vehicles = 0;
    for row in every(&rows) {
        if !row.drives() && !crate::event_pictures::rolls_on_its_wheels(row.picture()) {
            continue;
        }
        vehicles += 1;
        for level in 0..EventCatalogue::heat_levels() {
            assert!(
                !rows.heated(&row, level).pursues(),
                "{} at heat {level}",
                row.id()
            );
        }
    }
    assert!(vehicles >= 3);
}

/// What a charger is built with: whether it waits for her, the notice it is written with, its notice, its reach and
/// its warning.
#[derive(Debug, PartialEq)]
struct Charger {
    id: &'static str,
    waits: bool,
    written: f64,
    notice: f64,
    field: f64,
    warns: f64,
}

/// The three rows that wait for her, a hunting van that lets its men out once it notices her, and an investigating
/// patrol.
fn chargers(rows: &EventCatalogue) -> Vec<Charger> {
    let dog = row(rows, "charging_dog").for_day(tuning::RUN_TAUGHT_DAY + 1);
    let patrol = rows.heated(&row(rows, "police_patrol"), tuning::RESISTANCE_GOAL);
    [
        dog,
        row(rows, "alley_robbery"),
        rows.escape_roadblock(),
        hunting_van(rows),
        patrol,
    ]
    .into_iter()
    .map(|row| {
        // A charger's notice is never cut short, so its written radius is its notice at the factor played; a
        // vehicle's may stop at its field, and is written as its rung's trigger.
        let written = match row.id() {
            "abduction" => HEAT_HUNTS_WITHIN,
            "police_patrol" => HEAT_INVESTIGATE_WITHIN,
            _ => row.notice_within() / rows.charger_timing().notice(1.0),
        };
        Charger {
            id: row.id(),
            waits: row.pursues(),
            written,
            notice: row.notice_within(),
            field: row.heard_within(),
            warns: row.pursuit().map_or(0.0, PursuitSpec::warns_for),
        }
    })
    .collect()
}

/// A catalogue built at another timing warns and notices by it, keeping as much field past the notice as it had; at
/// the shipped timing it builds the shipped rows.
#[test]
fn every_charger_is_built_from_the_runs_charger_timing() {
    let lattice = game();
    let shipped = chargers(&catalogue());
    let timing = ChargerTiming::of(1.25, 1.2);
    let played = chargers(&EventCatalogue::new(&timing, &lattice));
    assert_eq!(shipped.len(), played.len());
    for (before, after) in shipped.iter().zip(&played) {
        let id = before.id;
        let expected = minf(timing.notice(before.written), after.field);
        assert!(
            is_equal_approx(after.notice, expected),
            "{id} notices her at {:.1}px, not {expected:.1}px",
            after.notice
        );
        if before.waits {
            assert!(is_equal_approx(after.warns, timing.warning()), "{id}");
            assert!(
                is_equal_approx(after.field - after.notice, before.field - before.notice),
                "{id}'s field past its notice"
            );
        }
    }
    let again = chargers(&EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &lattice,
    ));
    assert_eq!(again, shipped);
}

/// The flag refuses a warning under the off-screen minimum and a radius factor outside its range, which promises that
/// every row and copy is fair anywhere inside. The catalogue refuses an unfair row as it is built.
#[test]
fn every_timing_the_flag_accepts_keeps_every_row_fair() {
    let lattice = game();
    for warning in [tuning::OFFSCREEN_WARNING_MIN, 2.0] {
        for reach in [LEAST_REACH, MOST_REACH] {
            let rows = EventCatalogue::new(&ChargerTiming::of(warning, reach), &lattice);
            let mut copies = vec![
                row(&rows, "charging_dog").for_day(tuning::RUN_TAUGHT_DAY + 1),
                rows.escape_roadblock(),
            ];
            for row in every(&rows) {
                for level in 0..EventCatalogue::heat_levels() {
                    copies.push(rows.heated(&row, level));
                }
            }
            for copy in &copies {
                let faults = copy.validate();
                assert!(
                    faults.is_empty(),
                    "{} at a {warning}s warning and x{reach}: {faults:?}",
                    copy.id()
                );
            }
        }
    }
}

#[test]
fn a_second_ask_at_the_same_timing_keeps_the_runs_catalogue() {
    let lattice = game();
    let first = EventCatalogue::of_run(None, &ChargerTiming::of(1.5, 1.2), &lattice);
    let kept = row(&first, "cat_dash");
    let again = EventCatalogue::of_run(Some(first), &ChargerTiming::of(1.5, 1.2), &lattice);
    assert!(Rc::ptr_eq(&row(&again, "cat_dash"), &kept));
    let other = EventCatalogue::of_run(Some(again), &ChargerTiming::of(1.25, 1.2), &lattice);
    assert!(!Rc::ptr_eq(&row(&other, "cat_dash"), &kept));
    assert!(is_equal_approx(other.charger_timing().warning(), 1.25));
}

/// The man a vehicle lets out is chosen from the vehicle's live hunt: out of the patrol car his catch is a stop, out
/// of a hunting van it ends the day; he is the day's pursuer on foot, and the same vehicle is handed the same man.
#[test]
fn the_man_a_vehicle_lets_out_is_chosen_from_its_live_hunt() {
    let rows = catalogue();
    for number in 1..=tuning::RUN_LENGTH_DAYS {
        let spec = day(number);
        let own = rows.on_foot_on(&spec);
        for level in HEAT_INVESTIGATES_LEVEL..EventCatalogue::heat_levels() {
            let patrol = rows.heated(&row(&rows, "police_patrol"), level);
            let man = rows.man_out_of(&patrol, &spec);
            let stops = man
                .pursuit()
                .is_some_and(|chase| chase.stop_excitement() > 0.0);
            assert!(
                man.id() == own.id() && !man.ends_the_day() && stops,
                "day {number}, heat {level}: the patrol car's man"
            );
            assert!(Rc::ptr_eq(&rows.man_out_of(&patrol, &spec), &man));
        }
        for id in ["night_raid", "abduction"] {
            for level in HEAT_HUNTS_LEVEL..EventCatalogue::heat_levels() {
                let van = rows.heated(&row(&rows, id), level);
                let man = rows.man_out_of(&van, &spec);
                let ends = man
                    .pursuit()
                    .is_some_and(|chase| chase.stop_excitement() == 0.0);
                assert!(
                    man.id() == own.id() && man.ends_the_day() && ends,
                    "day {number}, heat {level}: {id}'s man"
                );
                assert!(Rc::ptr_eq(&rows.man_out_of(&van, &spec), &man), "{id}");
            }
        }
    }
}

/// Only the unmarked van's men get out no nearer her than their least gap, which leaves her room to answer a raised
/// hand; the raid's men and the patrol's keep none.
#[test]
fn only_the_unmarked_vans_men_keep_a_least_gap() {
    let rows = catalogue();
    for number in 1..=tuning::RUN_LENGTH_DAYS {
        let spec = day(number);
        let own = rows.on_foot_on(&spec);
        let van = rows.man_out_of(&hunting_van(&rows), &spec);
        let raid = rows.man_out_of(
            &rows.heated(&row(&rows, "night_raid"), HEAT_HUNTS_LEVEL),
            &spec,
        );
        let patrol = rows.man_out_of(&investigating_patrol(&rows), &spec);
        assert!(
            is_equal_approx(
                van.gets_out_no_nearer_than(),
                pursuit::least_gap_beside_her(own.standoff_reach())
            ),
            "day {number}: {}",
            own.id()
        );
        assert!(raid.gets_out_no_nearer_than() == 0.0 && patrol.gets_out_no_nearer_than() == 0.0);
        assert!(van.id() == raid.id() && van.ends_the_day() == raid.ends_the_day());
        assert!(is_equal_approx(van.telegraphs_for(), raid.telegraphs_for()));
        let paces = van.pursuit().zip(raid.pursuit());
        assert!(paces.is_some_and(|(van, raid)| is_equal_approx(van.speed(), raid.speed())));
    }
    for level in 0..EventCatalogue::heat_levels() {
        assert!(
            rows.heated(&row(&rows, "abduction"), level)
                .keeps_its_mens_least_gap(),
            "abduction at heat {level}"
        );
    }
}

/// The man put down beside her with his hand raised leaves her time and room to answer it, measured from his lunge
/// and not from his catch.
#[test]
fn a_man_put_down_beside_her_leaves_room_to_answer_his_hand() {
    let rows = catalogue();
    for number in [8, 10] {
        let man = rows.man_out_of(&hunting_van(&rows), &day(number));
        let (gap, lunge) = (man.gets_out_no_nearer_than(), man.standoff_reach());
        assert!(pursuit::leaves_her_room_to_answer(gap, lunge), "{number}");
        assert!(lunge > man.lethal_reach(), "{number}");
        let from_the_catch = pursuit::least_gap_beside_her(man.lethal_reach());
        assert!(!pursuit::leaves_her_room_to_answer(from_the_catch, lunge));
        assert!(!pursuit::leaves_her_room_to_answer(gap - 1.0, lunge));
        assert!(pursuit::lasts_until_she_can_run(man.telegraphs_for()));
        assert!(!pursuit::lasts_until_she_can_run(pursuit::PURSUIT_REACTION));
    }
}

/// A catch by the man who comes for her is named as the van's and counted apart from the man who takes a passer-by;
/// the raid's men and the patrol's keep their own name and count.
#[test]
fn a_catch_by_the_vans_man_is_the_vans() {
    let rows = catalogue();
    let spec = day(10);
    for van in [hunting_van(&rows), Rc::clone(rows.escape_van())] {
        let man = rows.man_out_of(&van, &spec);
        assert!(
            man.loss_named_as() == "abduction" && man.charges_counted_as() == "van_hunter",
            "{}",
            van.id()
        );
    }
    let cold = rows.man_out_of(&rows.heated(&row(&rows, "abduction"), 0), &spec);
    assert_eq!(cold.loss_named_as(), cold.id());
    assert_eq!(cold.charges_counted_as(), "van_taker");
    let raid = rows.man_out_of(
        &rows.heated(&row(&rows, "night_raid"), HEAT_HUNTS_LEVEL),
        &spec,
    );
    for other in [raid, rows.man_out_of(&investigating_patrol(&rows), &spec)] {
        assert_eq!(other.loss_named_as(), other.id());
        assert_eq!(other.charges_counted_as(), "", "{}", other.id());
    }
}

/// Below the hunting rung the unmarked van's man takes a passer-by and never ends her day; from it he comes for her,
/// and the escape's van's man always does, whatever the heat.
#[test]
fn the_unmarked_vans_man_takes_a_passer_by_until_its_rung() {
    let rows = catalogue();
    let spec = day(8);
    for level in 0..EventCatalogue::heat_levels() {
        let man = rows.man_out_of(&rows.heated(&row(&rows, "abduction"), level), &spec);
        let hunts = level >= HEAT_HUNTS_LEVEL;
        assert!(
            man.is_after_a_passer_by() != hunts && man.ends_the_day() == hunts,
            "abduction at heat {level}"
        );
        assert!(
            Rc::ptr_eq(&rows.heated(rows.escape_van(), level), rows.escape_van()),
            "the escape's van at heat {level}"
        );
    }
    let escape = rows.man_out_of(rows.escape_van(), &spec);
    assert!(escape.ends_the_day() && !escape.is_after_a_passer_by());
}
