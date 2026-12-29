//! A day of the whole game, as the page begins it and steps it: the city of a seed, a run of its own, and her on her walk
//! from the first step on.

use base::{Rect, Vec2};
use ports::HerKeys;
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;
use the_game::{City, Made, Opens, Play, Plays, STEPS_BEFORE_THE_FIRST_DAY, StandsStill, run_of};

/// A step of the page, in seconds.
pub const STEP: f64 = 1.0 / 30.0;

/// Whether every case of the old suites is asked for, by `OLD_SWEEPS=all`: each suite says what it asks without it.
pub fn is_the_large_set_asked_for() -> bool {
    std::env::var("OLD_SWEEPS").is_ok_and(|word| word == "all")
}

thread_local! {
    /// The pictures' table and every look: made once for a test, since the plays of one test share them.
    static MADE: Rc<Made> = Rc::new(Made::of(&the_game::table_of_the_checkout()).expect("the table is read"));
}

/// The city of `seed` before anything of a day stands in it.
pub fn city(seed: i64, query: &str) -> City {
    let made = MADE.with(Rc::clone);
    let config = the_game::run_config(query);
    let mut trace = base::RunTrace::new();
    City::of_a_seed(seed, &config, &made, &mut trace).expect("a city")
}

/// The day `query` asks of the run of `run_seed`, in the city of `city_seed`.
pub fn play(city_seed: i64, run_seed: i64, query: &str) -> Play {
    let made = MADE.with(Rc::clone);
    let config = the_game::run_config(query);
    let city = city(city_seed, query);
    let run = run_of(run_seed, &config);
    let plays = Plays {
        opens: Opens::OnHerWalk,
        clock: Rc::new(StandsStill),
        steps_before: STEPS_BEFORE_THE_FIRST_DAY,
        log: Default::default(),
    };
    Play::begin(plays, config, made, run, city, query)
}

/// One step of the page with her keys held `way`.
pub fn step(play: &mut Play, way: Vec2, runs: bool) {
    play.step(STEP, HerKeys { way, runs });
}

/// Where she is.
pub fn her(play: &Play) -> Vec2 {
    play.day().her().now().place
}

/// The ground her camera shows.
pub fn picture(play: &Play) -> Rect {
    play.day().her().camera().view(None).picture
}

/// The row `id` of the events, fitted to the streets of `play`'s city.
pub fn row(play: &Play, id: &str) -> Rc<EventDef> {
    let lattice = Rc::new(play.city().now().map.lattice().clone());
    let timing = EventCatalogue::shipped_charger_timing();
    EventCatalogue::new(&timing, &lattice)
        .by_id(id)
        .expect("a row of the catalogue")
}
