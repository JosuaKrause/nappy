//! The day's pitch on real days: a calm park settles her and the main road never does, on the city, the crowd and the
//! events of the day. Carries `test_balance.gd`: city 4242 and run seed 2, she walking on the spot with the world
//! running underneath her.

use crate::rig;
use base::{BabyState, DayResult, Vec2, tuning};
use facts::{CrowdLanes, RunState, WorldMap as _};
use ports::ExcitementSources as _;
use std::rc::Rc;
use the_game::{Made, Play};

const CITY: i64 = 4242;
const RUN_SEED: i64 = 2;
/// The old rig's tick: a physics tick at four times real time.
const STEP: f64 = 1.0 / 15.0;
/// How long the walk on the main road goes, in seconds.
const ARTERIAL_WINDOW: f64 = 60.0;
/// How many steps the events are given to stand where she is looked at from.
const STEPS_TO_STREAM: u32 = 3;

/// The calmest calm ground of the day `run` stands on, by what the events give a player standing there. The crowd is
/// left out on purpose: it lives on the streets, so what parts one park from another is the events on it.
fn quietest_park(run: &RunState, made: &Rc<Made>) -> Vec2 {
    let mut scout = rig::begin(CITY, run.clone(), "invincible=1", made);
    let blocks = scout.city().now().today.calm_blocks_now().to_vec();
    let spots: Vec<Vec2> = blocks
        .into_iter()
        .filter_map(|block| rig::calm_spot(scout.city().now(), block))
        .collect();
    let mut quietest = f64::INFINITY;
    let mut best = None;
    for spot in spots {
        for _ in 0..STEPS_TO_STREAM {
            rig::walk_on_the_spot(&mut scout, STEP, spot);
        }
        let here: f64 = scout
            .events()
            .living()
            .sources_at(&scout.city().now(), spot)
            .iter()
            .map(|(_, gives)| gives)
            .sum();
        if here < quietest {
            (quietest, best) = (here, Some(spot));
        }
    }
    best.expect("the day has calm ground")
}

/// Walks her on the spot at `place` for `seconds`, or until the day is over; how long it took her to settle, `None`
/// if she never did.
fn walk_until_asleep(play: &mut Play, place: Vec2, seconds: f64) -> Option<f64> {
    let steps = (seconds / STEP).ceil() as u32;
    for step in 1..=steps {
        rig::walk_on_the_spot(play, STEP, place);
        if play.day().baby().now().state == BabyState::Asleep {
            return Some(f64::from(step) * STEP);
        }
        if play.end().is_some() {
            break;
        }
    }
    None
}

/// The day `run` stands on, begun with her at `place`, and whether she settles there within `seconds`.
fn settles(run: &RunState, place: Vec2, seconds: f64, made: &Rc<Made>) -> (Play, Option<f64>) {
    let mut play = rig::begin(CITY, run.clone(), &rig::at(place), made);
    let settled = walk_until_asleep(&mut play, place, seconds);
    (play, settled)
}

/// The park has to be quiet enough that the meter never freezes in it, or the only place a day can be won is a place
/// a day cannot be won. It settles her within little more than half the shortest day, which leaves the walk there and
/// the walk home.
#[test]
fn a_calm_park_settles_her_with_room_to_walk() {
    let made = rig::made();
    let run = rig::run(RUN_SEED, 1);
    let park = quietest_park(&run, &made);
    let (_, settled) = settles(&run, park, tuning::day_length(1), &made);
    let settled = settled.expect("a calm park settles her at all");
    assert!(
        settled < tuning::day_length(tuning::RUN_LENGTH_DAYS) * 0.55,
        "she settles after {settled} s at {park:?}"
    );
}

/// Standing on an ordinary street cannot be a strategy, and on the main road it is not even close: between the crowd
/// and the day running out she never settles there, which is what makes the walk to the park the game's decision.
#[test]
fn the_main_road_never_settles_her() {
    let made = rig::made();
    let run = rig::run(RUN_SEED, 1);
    let street = {
        let city = rig::city(CITY, &made);
        CrowdLanes::arterial_sidewalk(city.now().map)
    };
    let (play, settled) = settles(&run, street, ARTERIAL_WINDOW, &made);
    assert_eq!(settled, None, "she settled on the main road");
    // Nothing but the crying ends the walk early, so what the meter reads is what the road left of it.
    let cut_short = play
        .end()
        .filter(|over| over.result != DayResult::LostCrying);
    assert!(
        cut_short.is_none(),
        "the walk ended otherwise: {cut_short:?}"
    );
    let meter = play.day().baby().now().sleepiness;
    // The noise stops the meter: with nothing to hear the street alone would have carried it on for the whole window. How
    // soon hangs on what the day has beside that sidewalk: over cities 1 to 24 it has come a third of the way in the middle,
    // and a little over half at the most.
    let early = tuning::SLEEPINESS_GAIN_WALKING * ARTERIAL_WINDOW * 0.6;
    assert!(meter < early, "the meter reads {meter}, {early} at most");
}

/// The day's one usable calm ground, checked against the crowd and the events together. The days are one run's, each
/// banked as won before the next begins, so where she settled is remembered and the act's later days find that park
/// spoiled. **Every day is asked for by `OLD_SWEEPS=all`**; without it days 8 and 9, the first two of act III, the
/// second of which finds the first's park spoiled.
#[test]
fn every_day_keeps_a_park_quiet_enough_to_settle_in() {
    let made = rig::made();
    let days: Vec<i64> = if rig::asks_all() {
        (1..=tuning::RUN_LENGTH_DAYS).collect()
    } else {
        vec![8, 9]
    };
    let mut run = rig::run(RUN_SEED, days[0]);
    let mut yesterdays = None;
    for day in days {
        assert_eq!(run.header().day(), day, "the run is on its day");
        let park = quietest_park(&run, &made);
        let (play, settled) = settles(&run, park, tuning::day_length(day), &made);
        assert!(
            settled.is_some(),
            "day {day} has a park she can settle in, at {park:?}: {:?}",
            play.end()
        );
        if day == 9 {
            assert_ne!(Some(park), yesterdays, "day 8's park is spoiled for day 9");
        }
        yesterdays = Some(park);
        run = play.into_run().0;
        run.finish_day(
            DayResult::Won,
            None,
            &mut Vec::new(),
            &mut base::RunTrace::new(),
        );
    }
}

/// The playground costs nothing, or a small park with one in it has no ground left to settle her on. Its middle, where
/// the day's noise of it stands, is the worst point of the park: if she settles there, she settles anywhere in it.
#[test]
fn the_playground_itself_settles_her() {
    let made = rig::made();
    let run = rig::run(RUN_SEED, 1);
    let scout = rig::begin(CITY, run.clone(), "", &made);
    let city = scout.city().now();
    let playground = city.today.playground_rects().first().copied();
    let playground = playground.expect("city 4242 has a playground on day 1");
    let at = city.tile_rect_to_world(playground).center();
    let (_, settled) = settles(&run, at, tuning::day_length(1), &made);
    assert!(settled.is_some(), "she settles on the playground at {at:?}");
}
