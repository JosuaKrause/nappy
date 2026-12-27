//! **The old suites' chase and answer rigs, walked over the catalogue's own rows.** It combines the pursuit with the core
//! and the other chasers, since the contract is stated over distance: whether her walk or run gets clear is a fact of
//! the whole event and its row, and no number of the pursuit's alone says it. Open ground but for the tiles a case shuts.

use super::super::testing::*;
use crate::Event;
use base::floats::move_toward;
use base::{Cell, Rect, Vec2, offscreen, pursuit, tuning};
use ports::{EventNow, EventPhase, EventWord, Gives, LiveEvent, SeenGround, Spawn, Told};
use rows::day_spec::DaySpec;
use rows::event_catalogue::{EventCatalogue, OFFICER_STOP_EXCITEMENT};
use rows::event_def::{HEAT_HUNTS_LEVEL, HEAT_INVESTIGATES_LEVEL};
use rows::pursuit_spec::Start;
use rows::{EventDef, LethalSpec};
use std::rc::Rc;

fn named(id: &str) -> Rc<EventDef> {
    Street::new().rows.by_id(id).expect("a row of the game")
}

fn at_heat(id: &str, heat: i64) -> Rc<EventDef> {
    let street = Street::new();
    let row = street.rows.by_id(id).expect("a row of the game");
    street.rows.heated(&row, heat)
}

/// The man the vehicle at this heat lets out on `day`.
fn man_of(vehicle: &EventDef, day: i64) -> Rc<EventDef> {
    let spec = DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS);
    Street::new().rows.man_out_of(vehicle, &spec)
}

/// `row` standing at `here()`, with her `at` px from there and nothing stepped.
fn met_at(row: &Rc<EventDef>, at: Vec2) -> (Street, Event) {
    let mut street = Street::new();
    street.put_her(here() + at);
    let spawn = Spawn::at(row, here(), Vec2::new(1.0, 0.0));
    let event = street.make_with(&spawn, &Chasers);
    (street, event)
}

/// One step with her moved on by `speed` along `way`, running where that is faster than a walk.
fn walk_on(street: &mut Street, event: &mut Event, way: Vec2, speed: f64) {
    street.put_her(street.her.place + way * (speed * STEP));
    street.her.run_excess = if speed > tuning::WALK_SPEED + 0.01 {
        1.0
    } else {
        0.0
    };
    street.step(event, STEP);
}

/// Her speed a step on, as she turns from `speed` toward `wanted`, both along one line.
fn turned(speed: f64, wanted: f64) -> f64 {
    let quickness = tuning::quickness(Vec2::new(speed, 0.0), Vec2::new(wanted, 0.0));
    move_toward(speed, wanted, quickness * STEP)
}

fn catches(street: &Street, event: &Event) -> bool {
    event.ends_her_day_at(&street.ground, &street.ways, &street.her)
}

fn gap(street: &Street, event: &Event) -> f64 {
    street.her.place.distance_to(event.now().place)
}

fn charges_told(street: &Street) -> usize {
    told(street, |line| matches!(line, Told::PursuitBegan(_)))
}

/// What she does in one walk: how she goes from the first, and what she turns to.
#[derive(Clone, Copy)]
struct Answer {
    /// Away from it is above zero.
    first: f64,
    /// Seconds after it charges at which she turns, and the speed she turns toward; she brakes as she does in play.
    then: Option<(f64, f64)>,
    seconds: f64,
}

#[derive(Debug, Default)]
struct Met {
    caught: bool,
    lethal_in_its_warning: bool,
    gave_up: bool,
    ended_at: f64,
    /// How far off it was as it charged, `None` for one that never did.
    charged_at: Option<f64>,
    noticed: bool,
    warned_for: f64,
    moved_in_its_warning: f64,
    ran_for: f64,
    closest: f64,
    /// Whether it went back to waiting, and how far it moved after.
    waits_again: bool,
    moved_after_waiting: f64,
    caught_after_the_charge: f64,
}

/// Her walk past `row`, which stands at `here()`: she starts `from` px off along `way`, which is away from it.
fn walk(row: &Rc<EventDef>, way: Vec2, from: f64, answer: Answer) -> Met {
    let (mut street, mut event) = met_at(row, way * from);
    let mut met = Met {
        closest: f64::INFINITY,
        ..Met::default()
    };
    let (mut speed, mut elapsed, mut since_charge) = (answer.first, 0.0, None::<f64>);
    let (mut held_at, mut waited_at) = (None::<Vec2>, None::<Vec2>);
    while elapsed < answer.seconds && event.now().phase < EventPhase::Leaving && !met.caught {
        if let (Some(since), Some((after, wanted))) = (since_charge, answer.then)
            && since >= after
        {
            speed = turned(speed, wanted);
        }
        walk_on(&mut street, &mut event, way, speed);
        elapsed += STEP;
        if speed > tuning::WALK_SPEED + 0.01 {
            met.ran_for += STEP;
        }
        since_charge = since_charge.map(|since| since + STEP);
        let now = event.now();
        if now.is.telegraphing {
            met.noticed = true;
            met.warned_for += STEP;
            let held = *held_at.get_or_insert(now.place);
            met.moved_in_its_warning = met.moved_in_its_warning.max(now.place.distance_to(held));
        } else if met.noticed && now.is.waiting && since_charge.is_none() {
            let at = *waited_at.get_or_insert(now.place);
            met.waits_again = true;
            met.moved_after_waiting = met.moved_after_waiting.max(now.place.distance_to(at));
        } else if !now.is.waiting && since_charge.is_none() && now.phase < EventPhase::Leaving {
            since_charge = Some(0.0);
            met.charged_at = Some(gap(&street, &event));
        }
        met.closest = met.closest.min(gap(&street, &event));
        if catches(&street, &event) {
            met.caught = true;
            met.lethal_in_its_warning = event.now().is.telegraphing;
            met.caught_after_the_charge = since_charge.unwrap_or(f64::INFINITY);
        }
    }
    met.gave_up = event.now().is.given_up;
    met.ended_at = elapsed;
    met
}

fn holding(speed: f64) -> Answer {
    Answer {
        first: speed,
        then: None,
        seconds: 14.0,
    }
}

/// Where something sent at her starts: just inside the radius of one that waits, else no nearer than it can be made.
fn sited_at(row: &EventDef) -> f64 {
    if row.notice_within() > 0.0 {
        row.notice_within() - 10.0
    } else {
        offscreen::min_boundary()
    }
}

/// The rows the director sends at her, which close to a stand-off and lunge from it.
fn sent_rows() -> Vec<Rc<EventDef>> {
    let street = Street::new();
    let rows: Vec<_> = street
        .rows
        .all()
        .iter()
        .filter(|row| {
            row.pursues()
                && row.notice_within() <= 0.0
                && !row.starts_by(Start::SetsOffBesideHer)
                && !row.starts_by(Start::ArrivesChasing)
                && !row.starts_by(Start::ChargesAtOnce)
        })
        .cloned()
        .collect();
    assert!(!rows.is_empty());
    rows
}

#[test]
fn walking_into_one_leaves_the_stand_off_walking_away_loses_and_running_wins() {
    for row in sent_rows() {
        let (id, from) = (row.id(), sited_at(&row));
        let standoff = pursuit::standoff(row.chase_speed(), row.standoff_reach());
        let into = walk(&row, Vec2::RIGHT, from, holding(-tuning::WALK_SPEED));
        let at = into.charged_at.expect("it charges");
        assert!((at - standoff).abs() < 8.0, "{id} charges {at:.0}px off");
        assert!(!into.lethal_in_its_warning, "{id}");
        let off = walk(&row, Vec2::RIGHT, from, holding(tuning::WALK_SPEED));
        assert!(off.caught && !off.gave_up, "{id} {off:?}");
        let ran = walk(&row, Vec2::RIGHT, from, holding(tuning::RUN_SPEED));
        assert!(!ran.caught && ran.gave_up, "{id} {ran:?}");
        assert!(
            ran.ended_at < row.telegraphs_for() + row.lasts_for(),
            "{id}"
        );
    }
}

/// Reversing a walk into a run takes a third of a second, and the thing keeps coming through all of it.
#[test]
fn an_answer_at_the_charge_works_and_costs_less_the_sooner_it_is_given() {
    let turn = tuning::WALK_SPEED / tuning::FRICTION + tuning::RUN_SPEED / tuning::ACCELERATION;
    for row in sent_rows() {
        let (id, from) = (row.id(), sited_at(&row));
        let after = |reaction: f64| Answer {
            first: -tuning::WALK_SPEED,
            then: Some((reaction, tuning::RUN_SPEED)),
            seconds: 14.0,
        };
        let at_once = walk(&row, Vec2::RIGHT, from, after(0.0));
        assert!(
            !at_once.caught && at_once.closest > row.core_within(),
            "{id} {at_once:?}"
        );
        assert!(
            at_once.ran_for < tuning::PURSUIT_SHAKEN_OFF + turn + 0.5,
            "{id} {at_once:?}"
        );
        let later = walk(&row, Vec2::RIGHT, from, after(0.05));
        assert!(!later.caught && later.closest <= at_once.closest, "{id}");
        assert!(walk(&row, Vec2::RIGHT, from, after(1.0)).caught, "{id}");
    }
}

/// **The day-3 dog's timing, which the player calls the right one** (PLAYTEST-145 12): from its lunge to the catch,
/// 0.35 s walking into it, 0.60 s standing and 2.05 s walking away, and running as it is warned of gets away.
#[test]
fn the_lessons_dog_keeps_its_gold_timing() {
    let row = named("charging_dog");
    let from = offscreen::min_boundary() + 40.0;
    let walk_speed = tuning::WALK_SPEED;
    for way in [Vec2::UP, Vec2::RIGHT] {
        for (speed, chase) in [(-walk_speed, 0.35), (0.0, 0.60), (walk_speed, 2.05)] {
            let met = walk(&row, way, from, holding(speed));
            assert!(met.caught, "{way:?} {speed}: {met:?}");
            let took = met.caught_after_the_charge;
            assert!((took - chase).abs() < 0.05, "{way:?} {speed}: {took:.2}s");
        }
        let ran = walk(&row, way, from, holding(tuning::RUN_SPEED));
        assert!(!ran.caught && ran.gave_up, "{way:?} {ran:?}");
    }
}

/// A place is two rounded numbers, so the gap it stops at may be a hair over its stand-off.
#[test]
fn one_that_comes_to_her_standing_still_lunges_as_it_gets_to_its_stand_off() {
    let row = named("charging_dog");
    let from = offscreen::min_boundary();
    let standoff = pursuit::standoff(row.chase_speed(), row.standoff_reach());
    let closes_in = (from - standoff) / row.chase_speed();
    for her in [
        Vec2::new(0.0, 0.0),
        Vec2::new(1942.8, 2720.0),
        Vec2::new(3168.3, 2858.3),
        Vec2::new(5120.7, 611.9),
    ] {
        for way in 0..16 {
            let mut street = Street::new();
            street.put_her(her);
            let turn = std::f64::consts::TAU * f64::from(way) / 16.0;
            let at = her + Vec2::from_angle(turn) * from;
            let spawn = Spawn::at(&row, at, Vec2::new(1.0, 0.0));
            let mut event = street.make_with(&spawn, &Chasers);
            let mut clock = 0.0;
            while event.now().is.telegraphing && clock < row.telegraphs_for() {
                street.step(&mut event, STEP);
                clock += STEP;
            }
            assert!(
                clock <= closes_in + 3.0 * STEP,
                "{her:?} way {way}: {clock:.2}s"
            );
        }
    }
}

/// The robbers and the men in uniform that are sent after her chase from the first step.
#[test]
fn one_sent_chasing_catches_whoever_walks_or_stands_and_running_ends_it() {
    let from = offscreen::min_boundary() + 40.0;
    for id in [
        "robber_giving_chase",
        "van_guard_giving_chase",
        "policeman_giving_chase",
        "guardsman_giving_chase",
    ] {
        let row = named(id);
        for speed in [-tuning::WALK_SPEED, 0.0, tuning::WALK_SPEED] {
            let answer = Answer {
                first: speed,
                then: None,
                seconds: row.lasts_for(),
            };
            let met = walk(&row, Vec2::DOWN, from, answer);
            assert!(met.caught && !met.gave_up, "{id} {speed}: {met:?}");
        }
        let ran = walk(&row, Vec2::DOWN, from, holding(tuning::RUN_SPEED));
        assert!(
            !ran.caught && ran.gave_up && ran.ended_at < 1.0,
            "{id} {ran:?}"
        );
    }
}

/// Every row that waits for her, on every day and at every heat, once for each set of numbers a walk reads.
fn waiting_rows() -> Vec<Rc<EventDef>> {
    let street = Street::new();
    let mut seen = Vec::new();
    let mut waiting = Vec::new();
    for row in street.rows.all() {
        for level in 0..EventCatalogue::heat_levels() {
            for day in 1..=tuning::RUN_LENGTH_DAYS {
                let row = street.rows.heated(row, level).for_day(day);
                if !row.pursues()
                    || row.notice_within() <= 0.0
                    || row.starts_by(Start::SetsOffBesideHer)
                    || row.starts_by(Start::ArrivesChasing)
                {
                    continue;
                }
                let chase = row.pursuit().expect("it pursues");
                let numbers = format!(
                    "{} {} {} {} {} {} {} {}",
                    row.id(),
                    row.notice_within(),
                    row.telegraphs_for(),
                    row.chase_speed(),
                    row.lasts_for(),
                    row.lethal_reach(),
                    chase.walk_speed(),
                    chase.stands_for_its_notice()
                );
                if !seen.contains(&numbers) {
                    seen.push(numbers);
                    waiting.push(row);
                }
            }
        }
    }
    let ids: Vec<&str> = waiting.iter().map(|row| row.id()).collect();
    for id in ["charging_dog", "roadblock", "alley_robbery"] {
        assert!(ids.contains(&id), "{ids:?}");
    }
    waiting
}

/// She walks or stands 10 px inside its radius, down the picture from it.
fn inside(row: &Rc<EventDef>, answer: Answer) -> Met {
    walk(row, Vec2::DOWN, row.notice_within() - 10.0, answer)
}

/// The player's one radius, with a warning inside it (inbox #788 in minty-lemur).
#[test]
fn every_one_that_waits_for_her_warns_by_its_one_radius_and_then_charges() {
    for row in waiting_rows() {
        let (id, chase) = (row.id(), row.pursuit().expect("it pursues"));
        let warns = chase.warns_for();
        let in_time = |met: &Met| (met.warned_for - warns).abs() <= 2.0 * STEP;
        assert!(warns >= tuning::OFFSCREEN_WARNING_MIN, "{id}");
        let into = inside(&row, holding(-tuning::WALK_SPEED));
        assert!(
            into.caught && !into.lethal_in_its_warning && in_time(&into),
            "{id} {into:?}"
        );
        let moved = into.moved_in_its_warning;
        if chase.walk_speed() > 0.0 {
            let most = chase.walk_speed() * into.warned_for + 0.5;
            assert!(moved > 0.5 && moved <= most, "{id} {moved}");
        } else {
            assert!(moved < 0.5, "{id} {moved}");
        }
        let stood = inside(&row, holding(0.0));
        assert!(
            stood.caught && !stood.lethal_in_its_warning && in_time(&stood),
            "{id} {stood:?}"
        );
        let turns = |after: f64, speed: f64| Answer {
            first: 0.0,
            then: Some((after, speed)),
            seconds: 20.0,
        };
        for after in [0.0, 0.3] {
            let baited = inside(&row, turns(after, tuning::RUN_SPEED));
            assert!(!baited.caught && baited.gave_up, "{id} {after} {baited:?}");
        }
        let walked = inside(&row, turns(0.0, tuning::WALK_SPEED));
        assert!(walked.caught && !walked.gave_up, "{id} {walked:?}");
        for speed in [tuning::WALK_SPEED, tuning::RUN_SPEED] {
            let answer = Answer {
                first: speed,
                then: None,
                seconds: 12.0,
            };
            let left = inside(&row, answer);
            assert!(
                left.noticed && !left.caught && left.charged_at.is_none(),
                "{id} {speed}: {left:?}"
            );
            assert!(left.waits_again, "{id} {speed}");
            assert!(left.moved_after_waiting < 0.5, "{id} {speed}: {left:?}");
        }
    }
}

#[test]
fn back_inside_its_radius_its_warning_is_whole_again() {
    for row in waiting_rows() {
        let warns = row.pursuit().expect("it pursues").warns_for();
        let radius = row.notice_within();
        let (mut street, mut event) = met_at(&row, Vec2::new(0.0, radius - 10.0));
        let stand = |street: &mut Street, event: &Event, off: f64| {
            street.put_her(event.now().body_place + Vec2::new(0.0, radius + off));
        };
        street.step(&mut event, warns * 0.75);
        stand(&mut street, &event, 20.0);
        street.step(&mut event, 0.5);
        assert!(event.now().is.waiting, "{}", row.id());
        stand(&mut street, &event, -10.0);
        let mut back = 0.0;
        while back < warns * 3.0 && (event.now().is.waiting || event.now().is.telegraphing) {
            street.step(&mut event, STEP);
            back += STEP;
        }
        assert!((back - warns).abs() <= 2.0 * STEP, "{} {back}", row.id());
    }
}

/// Her running counts toward shaking it off only once it has charged.
#[test]
fn running_about_inside_its_radius_does_not_call_its_warning_off() {
    for row in waiting_rows() {
        let radius = row.notice_within();
        let warns = row.pursuit().expect("it pursues").warns_for();
        let (mut street, mut event) = met_at(&row, Vec2::new(-radius * 0.3, radius * 0.5));
        let (mut speed, mut noticed_for, mut caught) = (0.0, None::<f64>, false);
        let (mut elapsed, mut ran) = (0.0, 0.0);
        while elapsed < 10.0 && !caught {
            let runs = noticed_for.is_some_and(|since| since < 0.5_f64.min(warns * 0.5));
            speed = turned(speed, if runs { tuning::RUN_SPEED } else { 0.0 });
            walk_on(&mut street, &mut event, Vec2::RIGHT, speed);
            elapsed += STEP;
            if speed > tuning::WALK_SPEED {
                ran += STEP;
            }
            let now = event.now();
            if now.is.telegraphing || noticed_for.is_some() {
                noticed_for = Some(noticed_for.unwrap_or(0.0) + STEP);
            }
            if now.is.telegraphing {
                assert!(!now.is.given_up, "{}", row.id());
                let off = now.body_place.distance_to(street.her.place);
                assert!(off <= radius, "{} she left it: {off}", row.id());
            }
            caught = catches(&street, &event);
        }
        assert!(ran > tuning::PURSUIT_SHAKEN_OFF * 0.5, "{} {ran}", row.id());
        assert!(caught && charges_told(&street) == 1, "{}", row.id());
    }
}

/// The man shouting in the alley is a place before he is a moment: nothing of his runs until she comes near.
#[test]
fn a_robber_who_waits_is_loud_harms_nobody_and_stays_where_he_is() {
    let row = named("alley_robbery");
    let (mut street, mut event) = met_at(&row, Vec2::new(row.notice_within() + 40.0, 0.0));
    street.step(&mut event, 30.0);
    let now = event.now();
    assert!(now.is.waiting && now.phase < EventPhase::Leaving && now.place == here());
    assert!((event.gives_at(&street.ground, here(), 0.0) - row.peak()).abs() < 0.05);
    let far = here() + Vec2::new(row.heard_within() - 10.0, 0.0);
    assert!(event.gives_at(&street.ground, far, 0.0) > 0.0);
    street.put_her(here() + Vec2::new(row.notice_within() - 10.0, 0.0));
    street.step(&mut event, STEP);
    assert!(event.now().is.telegraphing && !catches(&street, &event));
}

/// A corner the joystick's controls cover is no sight (inbox #581 in feathery-lynx), so he raises no hand under it.
#[test]
fn one_whose_warning_would_stand_under_a_covered_corner_goes_on_waiting() {
    let row = named("alley_robbery");
    for (covers, warns) in [(true, false), (false, true)] {
        let (mut street, mut event) = met_at(&row, Vec2::new(row.notice_within() - 10.0, 0.0));
        street.view = SeenGround::around(here());
        let beside = here() + Vec2::new(if covers { -5.0 } else { 150.0 }, -5.0);
        let corner = Rect::at(beside, Vec2::new(10.0, 10.0));
        let nowhere = Rect::at(here() - Vec2::new(900.0, 900.0), Vec2::new(1.0, 1.0));
        street.view.covered = Some([corner, nowhere]);
        street.step(&mut event, 0.5);
        assert_eq!(event.now().is.telegraphing, warns, "{covers}");
    }
}

/// A man put down with his hand up is in the world already: no badge is owed for his charge, seen or not.
#[test]
fn a_man_put_down_is_not_warned_of_when_he_charges_out_of_her_sight() {
    let man = man_of(&at_heat("police_patrol", HEAT_INVESTIGATES_LEVEL), 1);
    for off in [150.0, 420.0] {
        let (mut street, mut event) = met_at(&man, Vec2::new(150.0, 0.0));
        street.view = SeenGround::around(street.her.place);
        street.step(&mut event, 0.5);
        assert!(event.now().is.telegraphing);
        street.put_her(here() + Vec2::new(off, 0.0));
        street.view = SeenGround::around(street.her.place);
        street.step(&mut event, man.telegraphs_for());
        assert!(event.now().is.chasing && !event.now().is.warned_of, "{off}");
    }
}

/// Whether a man put down `from` her catches her, and how near he comes, as she walks at him and turns to run a
/// reaction after his hand goes up.
fn answer_a_man_put_down(man: &Rc<EventDef>, from: f64) -> (bool, f64) {
    let (mut street, mut event) = met_at(man, Vec2::new(from, 0.0));
    let (mut speed, mut elapsed, mut closest) = (-tuning::WALK_SPEED, 0.0, f64::INFINITY);
    let mut caught = false;
    while elapsed < 8.0 && !caught && event.now().phase < EventPhase::Leaving {
        if elapsed >= pursuit::PURSUIT_REACTION {
            speed = turned(speed, tuning::RUN_SPEED);
        }
        walk_on(&mut street, &mut event, Vec2::RIGHT, speed);
        elapsed += STEP;
        closest = closest.min(gap(&street, &event));
        caught = catches(&street, &event);
    }
    (caught, closest)
}

#[test]
fn a_man_put_down_at_his_least_gap_leaves_her_room_to_answer_his_hand() {
    for day in [8, 10] {
        let man = man_of(&at_heat("abduction", HEAT_HUNTS_LEVEL), day);
        let gap = man.gets_out_no_nearer_than();
        let lunge = man.standoff_reach();
        assert!(pursuit::leaves_her_room_to_answer(gap, lunge), "{day}");
        assert!(
            !pursuit::leaves_her_room_to_answer(gap - 1.0, lunge),
            "{day}"
        );
        let priced_from_his_catch = pursuit::least_gap_beside_her(man.lethal_reach());
        assert!(!pursuit::leaves_her_room_to_answer(
            priced_from_his_catch,
            lunge
        ));
        assert!(
            pursuit::lasts_until_she_can_run(man.telegraphs_for()),
            "{day}"
        );
        assert!(!pursuit::lasts_until_she_can_run(pursuit::PURSUIT_REACTION));
        let (caught, closest) = answer_a_man_put_down(&man, gap);
        assert!(!caught, "{day}");
        let margin = lunge + tuning::PURSUIT_MIN_MARGIN - 1.0;
        assert!(closest >= margin, "{day}: {closest}");
        assert!(answer_a_man_put_down(&man, gap / 3.0).0, "{day}");
    }
}

/// What his stop lands on her, walking away as he reaches her where `leaves`; when he stopped her, and what he gives
/// once he has turned to walk back.
fn stopped(man: &Rc<EventDef>, leaves: bool) -> (f64, f64, f64) {
    let (mut street, mut event) = met_at(man, Vec2::new(-60.0, 0.0));
    let (mut landed, mut after, mut stopped_at, mut elapsed) = (0.0, 0.0, f64::INFINITY, 0.0);
    while elapsed < man.telegraphs_for() + 8.0 {
        street.step(&mut event, STEP);
        elapsed += STEP;
        assert!(!catches(&street, &event), "his catch is no end of the day");
        let gives = event.gives_at(&street.ground, street.her.place, 0.0) * STEP;
        if event.now().phase >= EventPhase::Leaving {
            after += gives;
        } else if event.now().is.stopping_her {
            stopped_at = stopped_at.min(elapsed);
            landed += gives;
            if leaves {
                street.put_her(street.her.place + Vec2::new(-tuning::WALK_SPEED * STEP, 0.0));
            }
        }
    }
    (landed, stopped_at, after)
}

/// **A stop costs her much and never ends a calm day by itself** (inbox #669 in coral-lark).
#[test]
fn a_vehicles_man_stops_her_after_his_notice_and_his_stop_lands_whole() {
    for day in [8, 9] {
        let man = man_of(&at_heat("police_patrol", HEAT_INVESTIGATES_LEVEL), day);
        let chase = man.pursuit().expect("he pursues");
        assert!(
            !man.ends_the_day() && !man.warns_before_it_exists(),
            "{day}"
        );
        assert!(man.starts_by(Start::SetsOffBesideHer) && chase.stands_for_its_notice());
        assert!(man.telegraphs_for() >= tuning::OFFSCREEN_WARNING_MIN);
        let stop = OFFICER_STOP_EXCITEMENT;
        let bump = base::crowd_numbers::BUMP_INTENSITY * base::crowd_numbers::BUMP_DURATION;
        assert!(stop > tuning::CHAT_EXCITEMENT && stop > 3.0 * bump * 0.5);
        assert!(stop < tuning::METER_MAX);
        let (landed, at, after) = stopped(&man, false);
        assert!(at >= man.telegraphs_for(), "{day}: {at}");
        assert!((landed - stop).abs() <= 1.5, "{day}: {landed}");
        assert_eq!(after, 0.0, "walking back he charges nothing");
        let (landed, ..) = stopped(&man, true);
        assert!(landed >= stop * 0.9, "{day}: {landed}");
    }
}

/// A van counts its time from its notice, but does not go while a man it let out is still out.
#[test]
fn a_hunting_van_waits_for_its_men_past_its_own_time() {
    let van = at_heat("abduction", tuning::RESISTANCE_GOAL);
    let man = man_of(&van, 10);
    // On the road, clear of every junction of the drawn ground.
    let road = here() + Vec2::new(0.0, 200.0);
    let mut street = Street::new();
    street.put_her(road + Vec2::new(van.notice_within() - 10.0, 0.0));
    let spawn = Spawn::at(&van, road, Vec2::new(1.0, 0.0));
    let mut event = street.make_with(&spawn, &Chasers);
    street.tell(&mut event, &EventWord::LetsOutAs(Rc::clone(&man)));
    street.step(&mut event, STEP);
    let owed = event.now().vehicle.as_ref().map(|van| van.officers_owed);
    let owed = owed.expect("it is a vehicle");
    assert!(owed > 0);
    let men: Vec<_> = (0..owed)
        .map(|_| street.others.stand(EventNow::standing(&man, road)))
        .collect();
    for man in &men {
        street.tell(&mut event, &EventWord::LetOut(*man));
    }
    street.put_her(road + Vec2::new(2000.0, 0.0));
    street.step(&mut event, van.telegraphs_for() + van.lasts_for() + 2.0);
    for man in men {
        assert!(
            event.now().phase < EventPhase::Leaving,
            "a man is still out"
        );
        street.others.live.get_mut(man).expect("he").phase = EventPhase::Gone;
        street.step(&mut event, STEP);
    }
    street.step(&mut event, STEP);
    assert!(
        event.now().phase < EventPhase::Gone,
        "not taken off at once"
    );
}

/// The barrier with the guard who comes for her, and him charging her, who stands `her` from its middle.
fn a_charging_guard(her: Vec2) -> (Street, Event, Rc<EventDef>) {
    let row = at_heat("roadblock", tuning::RESISTANCE_GOAL);
    let (mut street, mut event) = met_at(&row, her);
    let warns = row.pursuit().expect("he pursues").warns_for();
    street.step(&mut event, warns + 0.1);
    assert!(event.now().is.chasing);
    (street, event, row)
}

/// The barrier stays solid where it was built, whatever becomes of its guard.
#[test]
fn a_guard_shaken_off_or_out_of_time_leaves_the_barrier_standing_where_it_was_built() {
    for is_shaken_off in [true, false] {
        let (mut street, mut event, row) = a_charging_guard(Vec2::new(0.0, 100.0));
        let solid = event.now().solid_box;
        let posted = event.seen().posts.clone().expect("its posts").posted;
        let mut elapsed = 0.0;
        while event.now().phase < EventPhase::Leaving && elapsed < row.lasts_for() + 5.0 {
            if is_shaken_off {
                walk_on(&mut street, &mut event, Vec2::DOWN, tuning::RUN_SPEED);
            } else {
                street.put_her(event.now().place + Vec2::new(0.0, 100.0));
                street.step(&mut event, STEP);
            }
            elapsed += STEP;
            let now = event.now();
            assert_eq!((now.body_place, now.solid_box), (here(), solid));
            if now.phase < EventPhase::Leaving {
                let posts = event.seen().posts.clone().expect("its posts");
                assert_eq!(
                    posts.posted, posted,
                    "his partner stays while he is after her"
                );
                assert!(posts.far_guard.is_none());
            }
        }
        assert_eq!(event.now().phase, EventPhase::Leaving);
        assert_eq!(event.now().is.given_up, is_shaken_off);
    }
}

/// Brought back, a spent barrier is only the barrier: walking up to it wakes nobody.
#[test]
fn a_spent_barrier_wakes_nobody_and_stays() {
    let (mut street, mut event, row) = a_charging_guard(Vec2::new(0.0, 100.0));
    street.tell(&mut event, &EventWord::GiveUpTheChase);
    let mut back = brought_back(&mut street, &event, &asked(&row));
    street.told.clear();
    for off in [500.0, 100.0, 30.0] {
        street.put_her(here() + Vec2::new(0.0, off));
        street.step(&mut back, 40.0);
        assert_eq!(back.now().phase, EventPhase::BarrierAlone, "{off}");
        assert!(
            !back.now().is.telegraphing && !catches(&street, &back),
            "{off}"
        );
    }
    assert_eq!(charges_told(&street), 0);
}

/// Shuts the tiles `event`'s barrier stands on, in the fake ways, and answers the side of one of those tiles. The fake's
/// tiles are all of one size and the city's are not, so the size is the one that puts the barrier's row on its middle.
fn shut_under(street: &mut Street, event: &Event) -> f64 {
    let (shape, at) = event.now().solid.expect("it is solid");
    let cells = shape.tiles_under(facts::WorldMap::grid(&street.ground), at, Vec2::RIGHT);
    let row = cells.first().expect("it stands on tiles").y;
    assert!(cells.iter().all(|cell| cell.y == row), "{cells:?}");
    street.ways.tile = at.y() / (f64::from(row) + 0.5);
    street.ways.shut = cells;
    street.ways.tile
}

/// A guard sees out of the barrier he stands in and no other, and his catch reaches through nothing, his own barrier
/// included. The arms are longer than a guard's, so that a catch across the barrier can be asked at all.
#[test]
fn a_posted_guard_sees_across_his_own_barrier_and_catches_through_nothing() {
    let row = {
        let mut long_armed = at_heat("roadblock", tuning::RESISTANCE_GOAL).redraft();
        long_armed.lethal = LethalSpec::within(200.0);
        long_armed.build()
    };
    let warns = row.pursuit().expect("he pursues").warns_for();
    for is_second in [false, true] {
        let (mut street, mut event) = met_at(&row, Vec2::new(0.0, 100.0));
        let side = shut_under(&mut street, &event);
        street.step(&mut event, STEP);
        assert!(event.now().is.telegraphing);
        let her = here() + Vec2::new(0.0, -100.0);
        street.put_her(her);
        let ways: &dyn ports::WayFinder = &street.ways;
        let walks = facts::Mover::of(facts::Mover::STREETS);
        assert!(
            !ways.clear_line(&street.ground, event.now().place, her, walks, &[]),
            "his own barrier is between them"
        );
        if is_second {
            let tile = base::floats::floori((here().y() - 70.0) / side) as i32;
            street
                .ways
                .shut
                .extend((15..30).map(|x| Cell::new(x, tile)));
        }
        street.step(&mut event, warns + 0.2);
        assert_eq!(event.now().is.telegraphing, is_second);
    }
    for (is_shut, caught) in [(true, false), (false, true)] {
        let (mut street, mut event) = met_at(&row, Vec2::new(0.0, 100.0));
        street.step(&mut event, warns + 0.1);
        assert!(event.now().is.chasing);
        street.put_her(here() + Vec2::new(0.0, -40.0));
        if is_shut {
            shut_under(&mut street, &event);
        }
        assert_eq!(catches(&street, &event), caught, "{is_shut}");
    }
}

/// Run from during its long warning, the lesson's dog gives up and leaves, and goes on answering as one that warns
/// until its clock has run.
#[test]
fn a_dog_shaken_off_while_it_warns_is_warning_until_its_clock_runs() {
    let row = named("charging_dog");
    let (mut street, mut event) = met_at(&row, Vec2::new(400.0, 0.0));
    street.step(&mut event, 1.2);
    let mut clock = 1.2;
    while event.now().phase < EventPhase::Leaving && clock < row.telegraphs_for() {
        walk_on(&mut street, &mut event, Vec2::RIGHT, tuning::RUN_SPEED);
        clock += STEP;
    }
    assert!(event.now().is.given_up && clock < row.telegraphs_for());
    while clock < row.telegraphs_for() - 3.0 * STEP {
        street.put_her(event.now().place + Vec2::new(100.0, 0.0));
        street.step(&mut event, STEP);
        clock += STEP;
        assert!(event.now().is.telegraphing, "{clock}");
    }
    street.step(&mut event, 5.0 * STEP);
    assert!(!event.now().is.telegraphing);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

/// Net points of a straight walk past the flock, `aside` px to one side of its middle.
fn walked_past_the_flock(row: &Rc<EventDef>, aside: f64) -> f64 {
    let from = row.heard_within() + 120.0;
    let (mut street, mut event) = met_at(row, Vec2::new(-from, aside));
    let mut net = 0.0;
    for _ in 0..(from * 2.0 / tuning::WALK_SPEED / STEP).ceil() as u32 {
        walk_on(&mut street, &mut event, Vec2::RIGHT, tuning::WALK_SPEED);
        let her = street.her.place;
        if her.distance_to(here()) <= row.heard_within() {
            let gives = event.gives_at(&street.ground, her, 0.0);
            net += (gives - tuning::EXCITEMENT_DECAY_WALKING) * STEP;
        }
    }
    net
}

/// A flock is a hot spot with a wide quiet margin: skirting it costs far less than walking through it.
#[test]
fn walking_through_the_birds_costs_more_than_twice_as_much_as_skirting_them() {
    let row = named("pigeon_flock");
    let spread = row.flock().spread();
    let through = walked_past_the_flock(&row, 0.0);
    assert!(through > 0.0, "{through}");
    let skirted = walked_past_the_flock(&row, spread + tuning::PLAYER_BODY_RADIUS + 30.0);
    assert!(skirted < through * 0.5, "{skirted} against {through}");
    let (mut street, mut event) = met_at(&row, Vec2::ZERO);
    street.step(&mut event, row.telegraphs_for() + 0.2);
    let at =
        |event: &Event, off: f64| event.gives_at(&street.ground, here() + Vec2::new(off, 0.0), 0.0);
    assert!(at(&event, 0.0) > at(&event, row.heard_within() - 6.0) * 4.0);
    assert_eq!(at(&event, row.heard_within() + 80.0), 0.0);
}

/// Squirrels are free: they sit up and are gone before she is among them (minty-hedgehog 13).
#[test]
fn squirrels_run_off_before_she_is_among_them_and_cost_her_nothing() {
    let row = named("squirrels");
    let among = row.flock().spread() + tuning::PLAYER_BODY_RADIUS;
    let (mut street, mut event) = met_at(&row, Vec2::new(-300.0, 0.0));
    let mut warned = 0.0;
    while event.now().phase < EventPhase::Leaving {
        walk_on(&mut street, &mut event, Vec2::RIGHT, tuning::WALK_SPEED);
        let off = street.her.place.distance_to(here());
        assert!(off > among, "they are still there at {off}");
        assert!(event.now().is.waiting == (warned == 0.0 && !event.now().is.telegraphing));
        assert!(!event.now().is.waiting || off > row.notice_within() - 2.0);
        if event.now().is.telegraphing {
            warned += STEP;
        }
        let mut places = vec![street.her.place, here()];
        places.extend(event.seen().flock.iter().map(|one| here() + one.place));
        for at in places {
            assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0, "{at:?}");
        }
    }
    assert!(
        (warned - row.telegraphs_for()).abs() <= 2.0 * STEP,
        "{warned}"
    );
}

/// The player's word: police cars chasing like running people is silly (inbox #664), so a hunting vehicle stops and
/// lets men out; and the man on foot is a guardsman from day 9 (inbox #591 in olive-hedgehog).
#[test]
fn no_vehicle_chases_her_and_from_day_9_the_man_on_foot_is_a_guardsman() {
    let street = Street::new();
    let mut vehicles = 0;
    for row in street.rows.all().iter().filter(|row| row.drives()) {
        vehicles += 1;
        for level in 0..EventCatalogue::heat_levels() {
            let sent = street.rows.heated(row, level);
            assert!(!sent.pursues(), "{} {level}", row.id());
        }
    }
    assert!(vehicles >= 3, "{vehicles}");
    for day in 1..=tuning::RUN_LENGTH_DAYS {
        let spec = DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS);
        let man = street.rows.on_foot_on(&spec);
        let who = if day < 9 {
            "policeman_giving_chase"
        } else {
            "guardsman_giving_chase"
        };
        assert_eq!(man.id(), who, "day {day}");
    }
}

/// The doubled red caret says his course brings his own reach over her, and a guard's arms are far shorter than the
/// loud middle of the barrier he belongs to.
#[test]
fn a_chasing_guards_course_is_red_within_his_reach_and_not_within_his_field() {
    let (mut street, event, row) = a_charging_guard(Vec2::new(0.0, 120.0));
    assert!(row.lethal_reach() < 45.0 && row.core_within() > 55.0);
    let ahead = event.now().place + event.now().facing * (row.chase_speed() * 0.5);
    for (aside, red) in [(20.0, true), (50.0, false)] {
        let across = event.now().facing.orthogonal() * aside;
        street.put_her(ahead + across);
        assert_eq!(
            event.will_strike(&street.ground, &street.her),
            red,
            "{aside}"
        );
    }
}
