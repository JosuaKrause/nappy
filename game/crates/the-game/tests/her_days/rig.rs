//! What the modules share: the game as the page begins it, and her standing on a spot.

use base::{Cell, Json, RunTrace, Vec2, tuning};
use facts::map::tiles::Tile;
use facts::{CityNow, CityState, RunState, TrafficSignals, WorldMap as _};
use ports::{HerKeys, HerPlaced};
use rows::PictureSizes;
use std::rc::Rc;
use street_things::StreetThings;
use the_game::{
    City, Made, Opens, Placed, Play, Plays, StandsStill, run_config, run_of, table_of_the_checkout,
};

/// Whether every old case is asked.
pub fn asks_all() -> bool {
    std::env::var("OLD_SWEEPS").is_ok_and(|word| word == "all")
}

pub fn made() -> Rc<Made> {
    Rc::new(Made::of(&table_of_the_checkout()).expect("the table is read"))
}

pub fn city(seed: i64, made: &Made) -> City {
    City::of_a_seed(seed, &run_config(""), made, &mut RunTrace::new()).expect("the city is made")
}

/// The run on day `day`, before anything of the day.
pub fn run(run_seed: i64, day: i64) -> RunState {
    run_of(run_seed, &run_config(&format!("day={day}")))
}

/// The day the run stands on, in the city of `city_seed`, with her where `query` puts her.
pub fn begin(city_seed: i64, run: RunState, query: &str, made: &Rc<Made>) -> Play {
    let plays = Plays {
        opens: Opens::OnHerWalk,
        clock: Rc::new(StandsStill),
        steps_before: 0,
        log: Default::default(),
    };
    let city = city(city_seed, made);
    Play::begin(plays, run_config(query), Rc::clone(made), run, city, query)
}

/// `?at=` puts her down at `place`.
pub fn at(place: Vec2) -> String {
    format!("at={},{}", place.x(), place.y())
}

/// One step of `delta` seconds with her at `place`, walking on the spot.
pub fn walk_on_the_spot(play: &mut Play, delta: f64, place: Vec2) {
    let her = HerPlaced {
        place,
        facing: Vec2::RIGHT,
        velocity: Vec2::new(tuning::WALK_SPEED, 0.0),
        run_excess: 0.0,
        stride: 0.0,
    };
    let placed = Placed {
        her,
        camera: place,
        camera_margin: 0.0,
    };
    let keys = HerKeys {
        way: Vec2::ZERO,
        runs: false,
    };
    play.step_to(delta, keys, Some(&placed));
}

/// Where she stands to settle in the calm area of `block`: the calm tile of its calm ground nearest that ground's
/// middle, `None` where none of it is calm today. Replaces `tests/fixtures/calm_spot.gd`.
pub fn calm_spot(city: CityNow<'_>, block: Cell) -> Option<Vec2> {
    let rect = city.map.calm_area_rect(block);
    let middle = city.tile_rect_to_world(rect).center();
    let mut best: Option<Vec2> = None;
    for x in rect.position.x..rect.position.x + rect.size.x {
        for y in rect.position.y..rect.position.y + rect.size.y {
            let at = city.tile_to_world(Cell::new(x, y));
            let is_nearer =
                best.is_none_or(|best| at.distance_to(middle) < best.distance_to(middle));
            if Tile::is_calm(city.tile_type_at_world(at)) && is_nearer {
                best = Some(at);
            }
        }
    }
    best
}

/// The bake's sizes of the pictures, from the file the game reads them from.
pub fn sizes() -> PictureSizes {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let text = std::fs::read_to_string(file).expect("the bake's file");
    let json = Json::parse(&text).expect("it is read");
    PictureSizes::read(&json).expect("its sizes")
}

/// What a day stands on the streets and in the parks of `city`.
pub fn street_things(city: &City, made: &Made) -> StreetThings {
    let (map, sizes) = (city.now().map, sizes());
    let signals = TrafficSignals::new(map);
    let mut things = StreetThings::new(map, &signals, &sizes, made.pictures());
    things.dress(city.now(), &CityState::new(), &sizes, made.pictures());
    things
}
