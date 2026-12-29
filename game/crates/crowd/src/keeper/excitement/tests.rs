//! What a body gives at a place, what a burst does to it and what of it has landed. Its caret is not held here: it asks
//! `ports::expected_impact`.

use super::{Excitement, Giving};
use base::{
    Cell, CellRect, CitySizes, GroundShape, HerGround, StreetLattice, TileType, Vec2, field, tuning,
};
use facts::{CityDraft, CityMap, CityNow, OpenGround, Today, WorldMap};
use ports::{
    AllThatLands, Burst, CarId, Caret, CrowdId, Gives, LANDED_WINDOW, LaneBodyNow, WalkerId,
};

const BUMP: Burst = Burst {
    intensity: 18.0,
    seconds: 1.2,
    inner: 30.0,
    outer: 62.0,
};
const NUDGE: Burst = Burst {
    intensity: 2.0,
    seconds: 0.5,
    inner: 10.0,
    outer: 20.0,
};

#[test]
fn a_burst_runs_out_with_the_steps() {
    let mut walker = Excitement::new(false);
    assert!(!walker.is_startled());
    walker.startle(BUMP);
    walker.advance(1.0);
    assert!(walker.is_startled());
    assert_eq!(walker.burst_left().lasts, 1.2);
    assert_eq!(walker.burst(), Some(BUMP));
    walker.advance(1.0);
    assert!(!walker.is_startled());
    assert_eq!(walker.burst(), None);
    assert_eq!(walker.burst_left().left, 0.0);
}

#[test]
fn a_smaller_burst_does_not_cut_a_larger_one_short_until_that_has_less_left() {
    let mut walker = Excitement::new(false);
    walker.startle(BUMP);
    walker.startle(NUDGE);
    assert_eq!(walker.burst_left().left, 1.2);
    walker.advance(1.15);
    walker.startle(NUDGE);
    assert_eq!(walker.burst_left().left, 0.5);
}

#[test]
fn what_landed_lately_is_forgotten_after_the_window_and_all_of_it_never() {
    let mut car = Excitement::new(true);
    car.take_what_landed(2.0);
    car.take_what_landed(0.0);
    car.advance(LANDED_WINDOW);
    car.take_what_landed(3.0);
    assert_eq!((car.landed().lately, car.landed().ever), (5.0, 5.0));
    car.advance(0.5);
    assert_eq!((car.landed().lately, car.landed().ever), (3.0, 5.0));
}

#[test]
fn only_a_car_that_drives_at_her_strikes() {
    let ahead = HerGround::new(Vec2::new(300.0, 0.0));
    let behind = HerGround::new(Vec2::new(-300.0, 0.0));
    let mut now = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
    let car = Excitement::new(true);
    assert!(!car.strikes(&now, &ahead));
    now.speed = tuning::CAR_STRIKE_MIN_SPEED;
    now.velocity = Vec2::RIGHT * 100.0;
    assert!(car.strikes(&now, &ahead));
    assert!(!car.strikes(&now, &behind));
    now.id = CrowdId::Walker(WalkerId(0));
    assert!(!Excitement::new(false).strikes(&now, &ahead));
}

const HORN: Burst = Burst {
    intensity: 18.0,
    seconds: 0.9,
    inner: 45.0,
    outer: 400.0,
};

fn open_ground() -> OpenGround {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    OpenGround::new(lattice.ground_rule())
}

fn going(speed: f64) -> LaneBodyNow {
    let mut now = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
    now.velocity = Vec2::RIGHT * speed;
    now.speed = speed;
    now
}

/// Nothing that is skipped on the way to what is given changes it: it is the falloff over the distance as the body's
/// pace bends it, out to the farthest place any pace reaches and beyond, a horn's far reach too.
#[test]
fn what_a_body_gives_is_its_falloff_wherever_it_is_asked() {
    let world = open_ground();
    let shape = GroundShape::point(1.0);
    let car = (5.4, tuning::CAR_INNER_RADIUS, tuning::CAR_OUTER_RADIUS);
    let walker = (
        4.2,
        tuning::PEDESTRIAN_INNER_RADIUS,
        tuning::PEDESTRIAN_OUTER_RADIUS,
    );
    let (mut heard, mut silent) = (0, 0);
    for (is_a_car, (intensity, inner, outer)) in [(true, car), (false, walker)] {
        for speed in [0.0, 60.0, 400.0] {
            for is_startled in [false, true] {
                let mut excitement = Excitement::new(is_a_car);
                if is_startled {
                    excitement.startle(HORN);
                }
                let farthest = if is_startled { HORN.outer } else { outer };
                for share in [0.0, 0.5, 1.0, 1.4, 1.9, 1.999, 2.0, 2.001, 3.0] {
                    for way in [Vec2::RIGHT, Vec2::LEFT, Vec2::DOWN] {
                        let at = way * (farthest * share);
                        let now = going(speed);
                        let distance = GroundShape::eccentric_distance(now.place, now.velocity, at);
                        let mut falls = field::falloff(distance, intensity, inner, outer);
                        if is_startled {
                            let height =
                                HORN.intensity * ports::startle_left(HORN.seconds, HORN.seconds);
                            falls += field::falloff(distance, height, HORN.inner, HORN.outer);
                        }
                        let gives = excitement.gives_at(&now, &shape, &world, at, 0.0);
                        assert_eq!(
                            gives, falls,
                            "{is_a_car} {speed} {is_startled} {share} {way:?}"
                        );
                        if gives > 0.0 {
                            heard += 1;
                        } else {
                            silent += 1;
                        }
                    }
                }
            }
        }
    }
    assert!(heard > 0 && silent > 0, "{heard} {silent}");
}

/// What the sums leave out can give nothing: at every moment ahead, however she and it go. And it is no wider than
/// that needs: a px inside the distance it is asked.
#[test]
fn a_body_out_of_reach_gives_nothing_at_any_moment_ahead() {
    let world = open_ground();
    let shape = GroundShape::point(1.0);
    let mut car = Excitement::new(true);
    car.startle(HORN);
    let horizon = tuning::EXPECTED_IMPACT_HORIZON;
    for (speed, hers) in [(0.0, 0.0), (90.0, 0.0), (0.0, 160.0), (90.0, 160.0)] {
        let now = going(speed);
        let silent = HORN.outer / (1.0 - tuning::FIELD_ECCENTRICITY_MAX);
        let far = silent + (speed + hers) * horizon + 1.0;
        let toward_it = Vec2::LEFT * hers;
        let inside = Vec2::RIGHT * (far - 0.5);
        assert!(
            !car.is_out_of_reach(&now, inside, toward_it),
            "{speed} {hers}"
        );
        let outside = Vec2::RIGHT * (far + 0.5);
        assert!(
            car.is_out_of_reach(&now, outside, toward_it),
            "{speed} {hers}"
        );
        for moment in 0..=20 {
            let after = f64::from(moment) * horizon / 20.0;
            let at = outside + toward_it * after;
            assert_eq!(car.gives_at(&now, &shape, &world, at, after), 0.0);
        }
    }
}

/// A car at its speed is foreseen to strike her as far as it comes within the seconds looked ahead, and no farther.
#[test]
fn a_car_strikes_as_far_as_it_comes_within_the_horizon() {
    let speed = 120.0;
    let car = Excitement::new(true);
    let comes = speed * tuning::EXPECTED_IMPACT_HORIZON;
    let strikes = |ahead: f64| car.strikes(&going(speed), &HerGround::new(Vec2::new(ahead, 0.0)));
    assert!(strikes(comes * 0.9));
    assert!(!strikes(comes * 1.2));
}

/// A burst lasts by the steps' own lengths, one that gives as much as is left of the last begins anew, and what has no
/// burst answers that one lasts a second.
#[test]
fn a_burst_is_measured_by_what_is_left_of_it() {
    let mut car = Excitement::new(true);
    assert_eq!((car.burst_left().left, car.burst_left().lasts), (0.0, 1.0));
    let long = Burst {
        intensity: 16.0,
        seconds: 1.0,
        inner: 30.0,
        outer: 62.0,
    };
    car.startle(long);
    car.advance(0.25);
    car.advance(0.25);
    assert_eq!(car.burst_left().left, 0.5);
    car.startle(Burst {
        intensity: 8.0,
        ..long
    });
    assert_eq!(car.burst_left().left, 1.0, "as much as was left");
}

/// What landed counts as lately for the window by the steps' own lengths, and no longer.
#[test]
fn the_window_of_what_landed_goes_by_the_steps() {
    let mut car = Excitement::new(true);
    car.take_what_landed(2.0);
    car.advance(LANDED_WINDOW * 0.75);
    assert_eq!(car.landed().lately, 2.0);
    car.advance(LANDED_WINDOW * 0.5);
    assert_eq!((car.landed().lately, car.landed().ever), (0.0, 2.0));
}

#[test]
fn a_body_gives_for_as_long_as_it_is_there() {
    assert_eq!(Excitement::new(false).horizon(), f64::INFINITY);
}

/// Open ground but for the buildings named, on tiles of the game's streets.
fn built(buildings: CellRect) -> CityMap {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::new(0, 0, 16, 16).cells() {
        let kind = if buildings.has_cell(tile) {
            TileType::Building
        } else {
            TileType::Sidewalk
        };
        draft.set_tile(tile, kind);
    }
    draft.finish()
}

/// The px of a place so many tiles in, across and down.
fn tiles(map: &CityMap, x: f64, y: f64) -> Vec2 {
    let today = Today::new(map);
    let city = CityNow { map, today: &today };
    let tile = city.tile_rect_to_world(CellRect::at(Cell::new(x as i32, y as i32), Cell::ONE));
    Vec2::new(
        f64::from(tile.position.x) + (x - x.floor()) * f64::from(tile.size.x),
        f64::from(tile.position.y) + (y - y.floor()) * f64::from(tile.size.y),
    )
}

/// A building between them silences it, however thin, where the way to her goes deep enough through it; a way that only
/// clips a corner is heard.
#[test]
fn a_wall_between_shields_her() {
    let shape = GroundShape::point(1.0);
    let mut car = Excitement::new(true);
    car.startle(HORN);
    let gives = |map: &CityMap, from: Vec2, to: Vec2| {
        let mut now = going(0.0);
        now.place = from;
        let today = Today::new(map);
        let city = CityNow { map, today: &today };
        car.gives_at(&now, &shape, &city, to, 0.0)
    };
    for thick in [1, 2] {
        let map = built(CellRect::new(0, 4, 8, thick));
        let below = 4.0 + f64::from(thick) + 0.5;
        assert!(gives(&map, tiles(&map, 3.5, 3.5), tiles(&map, 4.5, 3.5)) > 0.0);
        assert_eq!(
            gives(&map, tiles(&map, 3.5, 3.5), tiles(&map, 3.5, below)),
            0.0
        );
        // Past the wall's end, over its corner by a few px.
        let clips = gives(&map, tiles(&map, 8.3, 3.5), tiles(&map, 7.7, below));
        let open = built(CellRect::new(0, 0, 0, 0));
        let free = gives(&open, tiles(&open, 8.3, 3.5), tiles(&open, 7.7, below));
        assert!(free > 0.0, "{thick}");
        assert_eq!(
            clips, free,
            "a corner clipped shields nothing, {thick} thick"
        );
    }
}

/// The wall is asked where it will be and not where it is: one about to come out past a wall's end is foreseen.
#[test]
fn the_wall_is_asked_where_it_will_be() {
    let map = built(CellRect::new(0, 4, 4, 2));
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let shape = GroundShape::point(1.0);
    let mut car = Excitement::new(true);
    car.startle(HORN);
    let mut now = going(240.0);
    now.place = tiles(&map, 1.0, 3.5);
    let her = tiles(&map, 4.5, 6.5);
    assert_eq!(car.gives_at(&now, &shape, &city, her, 0.0), 0.0);
    assert!(car.gives_at(&now, &shape, &city, her, 1.0) > 0.0);
    // And she is taken as far from it as she will be then.
    let open = built(CellRect::new(0, 0, 0, 0));
    let today = Today::new(&open);
    let city = CityNow {
        map: &open,
        today: &today,
    };
    let mut then = now.clone();
    then.place = now.place + now.velocity * 1.0;
    let at_that_moment = car.gives_at(&then, &shape, &city, her, 0.0);
    assert!(at_that_moment > 0.0);
    assert_eq!(car.gives_at(&now, &shape, &city, her, 1.0), at_that_moment);
}

/// The body's own answers, as the sums of a caret ask them.
struct AsItIs<'a>(&'a Excitement, &'a LaneBodyNow, &'a GroundShape);

impl Gives for AsItIs<'_> {
    fn gives_at(&self, world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        self.0.gives_at(self.1, self.2, world, at, after)
    }
    fn horizon(&self) -> f64 {
        f64::INFINITY
    }
    fn strikes(&self, _: &dyn WorldMap, _: &HerGround) -> bool {
        false
    }
    fn goes_at(&self) -> Vec2 {
        self.1.velocity
    }
}

/// What the last picture found of her, standing at `at`: `total` points from everybody and `decay` going out meanwhile.
fn lands(at: Vec2, total: f64, decay: f64) -> AllThatLands {
    AllThatLands {
        her: HerGround::new(at),
        her_velocity: Vec2::ZERO,
        decay_rate: 0.0,
        sensitivity: 1.0,
        total,
        decay_taken: decay,
    }
}

/// A car that will land on her what a caret is for has one, filled and at full strength, from exactly those points on;
/// a walker never has one, and a car no picture has met has none.
#[test]
fn a_car_has_a_caret_from_the_points_that_are_worth_one() {
    let map = built(CellRect::new(0, 0, 0, 0));
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let shape = GroundShape::point(1.0);
    let mut car = Excitement::new(true);
    // Loud enough that what it lands on somebody it drives past is over what a caret is for.
    car.startle(Burst {
        intensity: 60.0,
        seconds: 10.0,
        inner: 60.0,
        outer: 400.0,
    });
    let mut now = going(100.0);
    now.place = tiles(&map, 1.5, 3.5);
    let at = tiles(&map, 9.5, 5.5);
    let reference = AsItIs(&car, &now, &shape);
    let cost = ports::expected_impact(&reference, at, Some(&lands(at, 1.0, 0.0)), &city);
    let worth = tuning::EXPECTED_IMPACT_POINTS;
    assert!(cost > worth && cost < 2.0 * worth, "{cost}");
    // She alone lands it all, so what goes out meanwhile is taken off it: exactly the worth, and a hair less.
    let exact = lands(at, cost, cost - worth);
    let caret = Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    };
    assert_eq!(car.caret(&now, &shape, city, Some(&exact)), Some(caret));
    let short = lands(at, cost, cost - worth + 0.001);
    assert_eq!(car.caret(&now, &shape, city, Some(&short)), None);
    assert_eq!(car.caret(&now, &shape, city, None), None);
    let walker = Excitement::new(false);
    assert_eq!(walker.caret(&now, &shape, city, Some(&exact)), None);
}

/// One that comes over her has a caret that says so, whatever it costs.
#[test]
fn a_car_that_comes_over_her_has_the_lethal_caret() {
    let map = built(CellRect::new(0, 0, 0, 0));
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let shape = GroundShape::point(1.0);
    let car = Excitement::new(true);
    let now = going(100.0);
    let ahead = Vec2::new(200.0, 0.0);
    let caret = car.caret(&now, &shape, city, Some(&lands(ahead, 1000.0, 0.0)));
    assert_eq!(caret.map(|caret| caret.is_lethal), Some(true));
    // It goes by the middle of her ground, which is what is handed on.
    let beside = Vec2::new(200.0, 80.0);
    assert!(!car.strikes(&now, &HerGround::new(beside)));
    assert_eq!(
        car.caret(&now, &shape, city, Some(&lands(beside, 1000.0, 0.0))),
        None
    );
}

/// The caret's sums ask the body itself: what it gives at each moment, and how it goes.
#[test]
fn the_sums_of_a_caret_ask_the_body_as_it_is() {
    let map = built(CellRect::new(0, 0, 0, 0));
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let shape = GroundShape::point(1.0);
    let car = Excitement::new(true);
    let mut now = going(100.0);
    now.place = tiles(&map, 1.5, 3.5);
    let at = tiles(&map, 6.5, 4.5);
    let giving = Giving {
        excitement: &car,
        body: &now,
        shape: &shape,
    };
    for after in [0.0, 1.0, 2.5] {
        let given = car.gives_at(&now, &shape, &city, at, after);
        assert_eq!(giving.gives_at(&city, at, after), given);
    }
    assert_eq!(giving.goes_at(), now.velocity);
}

/// Carried from `tests/test_wall_shield.gd`: the caret over a car asks the wall where the car will be. One that drives
/// down the far side of a building has none, and one about to come out past its end has one already, though nothing of
/// it is heard yet.
#[test]
fn a_cars_caret_asks_the_wall_where_the_car_will_be() {
    let shape = GroundShape::point(1.0);
    let mut car = Excitement::new(true);
    car.startle(Burst {
        intensity: 60.0,
        seconds: 10.0,
        inner: 60.0,
        outer: 400.0,
    });
    // A wall of one tile between its lane and her, this many tiles long.
    for (long, is_marked, is_heard_now) in [(16, false, false), (8, true, false), (0, true, true)] {
        let map = built(CellRect::new(0, 4, long, 1));
        let today = Today::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let mut now = going(100.0);
        now.place = tiles(&map, 1.5, 3.5);
        let at = tiles(&map, 9.5, 5.5);
        let heard = car.gives_at(&now, &shape, &city, at, 0.0) > 0.0;
        assert_eq!(heard, is_heard_now, "{long}");
        let caret = car.caret(&now, &shape, city, Some(&lands(at, 1.0, 0.0)));
        assert_eq!(caret.is_some(), is_marked, "{long}");
    }
}

mod caret_halo;
