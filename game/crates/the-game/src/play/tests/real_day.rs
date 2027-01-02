//! **A day of a real city as the page begins it and steps it**, for the suites that have to hand the director a row to
//! send or lay a plan on the day (`sent_rows`, `loose_dog`): the other suites of real days stand in `tests/real_days/`,
//! which these two cannot, since neither is a seam of `Play`.

use super::{STEP, plays};
use crate::tried::table;
use crate::{City, Made, Opens, Play, Plays, STEPS_BEFORE_THE_FIRST_DAY, run_of};
use base::{Rect, Vec2};
use facts::{EventPlan, RunState};
use ports::HerKeys;
use rows::EventDef;
use std::rc::Rc;

/// Whether every case of the old suites is asked for, by `OLD_SWEEPS=all`: each suite says what it asks without it.
pub(super) fn is_the_large_set_asked_for() -> bool {
    std::env::var("OLD_SWEEPS").is_ok_and(|word| word == "all")
}

thread_local! {
    /// The pictures' table and every look: made once for a test, since the plays of one test share them.
    static MADE: Rc<Made> = Rc::new(Made::of(&table()).expect("the table is read"));
}

/// The day `query` asks of the run of `run_seed`, in the city of `city_seed`.
pub(super) fn play(city_seed: i64, run_seed: i64, query: &str) -> Play {
    let run = run_of(run_seed, &crate::words::run_config(query));
    play_the_run(city_seed, run, query)
}

/// The day `query` asks of `run`, as it stands, in the city of `city_seed`.
pub(super) fn play_the_run(city_seed: i64, run: RunState, query: &str) -> Play {
    let made = MADE.with(Rc::clone);
    let config = crate::words::run_config(query);
    let mut trace = base::RunTrace::new();
    let city = City::of_a_seed(city_seed, &config, &made, &mut trace).expect("a city");
    let plays = Plays {
        opens: Opens::OnHerWalk,
        steps_before: STEPS_BEFORE_THE_FIRST_DAY,
        ..plays()
    };
    Play::begin(plays, config, made, run, city, query)
}

/// One step of the page with her keys held `way`.
pub(super) fn step(play: &mut Play, way: Vec2, runs: bool) {
    play.step(STEP, HerKeys { way, runs });
}

/// Where she is.
pub(super) fn her(play: &Play) -> Vec2 {
    play.day().her().now().place
}

/// The ground her camera shows.
pub(super) fn picture(play: &Play) -> Rect {
    play.day().her().camera().view(None).picture
}

/// The row `id` of the events, as the day's city has it.
pub(super) fn row(play: &Play, id: &str) -> Rc<EventDef> {
    play.city().rows.by_id(id).expect("a row of the catalogue")
}

/// The director sends `row` once, after `after` seconds of her walk ([`crate::Events::send_once`]).
pub(super) fn send_once(play: &mut Play, row: &Rc<EventDef>, after: f64) {
    play.with_the_events(|events, among| events.send_once(row, after, among));
}

/// A plan stands on the day from here on, as whoever lays one while she walks lays it.
pub(super) fn lay(play: &mut Play, plan: EventPlan) {
    play.with_the_events(|events, among| events.lay(plan, among));
}
