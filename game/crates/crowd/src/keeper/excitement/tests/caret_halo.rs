//! **A car's caret and what its halo then shows agree** (PLAYTEST-115 7): the caret is the net gain she very likely
//! gets if she and it go on as they are, so the run is played out, step by step, and what landed is held against it.

use super::*;
use crate::keeper::Keeper;

const DT: f64 = 1.0 / 60.0;

/// What a car's caret promised for one straight course, and what then came of it over the seconds it looks ahead.
struct Met {
    promised: f64,
    /// What landed beyond what it gave at the start, which is what the promise is of.
    gained: f64,
    /// The most it gave her at any moment: above nothing where its halo came up.
    loudest: f64,
    is_red: bool,
    is_amber: bool,
}

/// A car going east at `speed`, she `off` from it and keeping the velocity `hers`.
fn meet(horn: bool, speed: f64, off: Vec2, hers: Vec2) -> Met {
    let map = built(CellRect::new(0, 0, 0, 0));
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let shape = GroundShape::point(1.0);
    let mut car = Excitement::new(true);
    if horn {
        car.startle(Keeper::HORN);
    }
    let mut now = going(speed);
    now.place = tiles(&map, 1.5, 3.5);
    let mut her = now.place + off;
    // Nothing goes out of the bar meanwhile, so that the promise is all the car's own.
    let lands_alone = |total| AllThatLands {
        her_velocity: hers,
        ..lands(her, total, 0.0)
    };
    let giving = Giving {
        excitement: &car,
        body: &now,
        shape: &shape,
    };
    let promised = ports::expected_impact(&giving, her, Some(&lands_alone(1.0)), &city);
    let caret = car.caret(&now, &shape, city, Some(&lands_alone(promised.max(1.0))));
    let at_first = car.gives_at(&now, &shape, &city, her, 0.0);
    let (mut landed, mut loudest) = (0.0, at_first);
    for _ in 0..(tuning::EXPECTED_IMPACT_HORIZON / DT).round() as u32 {
        car.advance(DT);
        now.place += now.velocity * DT;
        her += hers * DT;
        let given = car.gives_at(&now, &shape, &city, her, 0.0);
        loudest = loudest.max(given);
        landed += given * DT;
    }
    Met {
        promised,
        gained: (landed - at_first * tuning::EXPECTED_IMPACT_HORIZON).max(0.0),
        loudest,
        is_red: caret.is_some_and(|caret| caret.is_lethal),
        is_amber: caret.is_some_and(|caret| !caret.is_lethal),
    }
}

/// The courses asked: every speed, offset and way she goes.
fn courses() -> impl Iterator<Item = (f64, Vec2, Vec2)> {
    let walk = tuning::WALK_SPEED;
    let hers = [
        Vec2::ZERO,
        Vec2::RIGHT * walk,
        Vec2::LEFT * walk,
        Vec2::UP * walk,
    ];
    [40.0, 60.0, 90.0, 130.0, 180.0, 240.0]
        .into_iter()
        .flat_map(move |speed| {
            [0.0, 20.0, 40.0, 60.0, 90.0, 120.0]
                .into_iter()
                .flat_map(move |across| {
                    [-100.0, 0.0, 60.0, 150.0, 300.0, 500.0]
                        .into_iter()
                        .flat_map(move |ahead| {
                            hers.map(|hers| (speed, Vec2::new(ahead, across), hers))
                        })
                })
        })
}

#[test]
fn a_cars_caret_promises_what_then_lands_on_her() {
    let (mut most, mut red) = (0.0_f64, 0);
    for (speed, off, hers) in courses() {
        let met = meet(false, speed, off, hers);
        // Measured over these courses: they differ by under 0.7 of the meter's 100 points.
        assert!(
            (met.promised - met.gained).abs() <= 1.0,
            "v {speed}, {off:?} off, hers {hers:?}: {:.1} promised, {:.1} gained",
            met.promised,
            met.gained
        );
        most = most.max(met.promised);
        // Red is measured with her held still (**cues**), so only her standing holds it to the halo.
        if met.is_red && hers == Vec2::ZERO {
            red += 1;
            assert!(
                met.loudest > 0.0,
                "v {speed}, {off:?} off, hers {hers:?}: red and no halo"
            );
        }
    }
    assert!(
        most > 10.0 && red > 5,
        "there was something to ask: {most:.1}, {red}"
    );
}

/// **Both games break it over a horn**: the caret reads the horn as loud as it is now for all the seconds it looks
/// ahead, where a horn is over within one, so a car that hoots and costs her nothing more than it does can stand under
/// an amber caret that promises several times what lands. The old game's caret prices the horn the same way
/// (`ExcitementSource._sample_expected_landed()`), read off its code.
#[test]
#[ignore = "a fault both games have: the caret counts a horn as if it went on"]
fn an_amber_caret_over_a_horn_promises_about_what_lands() {
    let mut amber = 0;
    for (speed, off, hers) in courses() {
        let met = meet(true, speed, off, hers);
        if met.is_amber {
            amber += 1;
            assert!(
                met.gained > tuning::EXPECTED_IMPACT_POINTS * 0.5,
                "v {speed}, {off:?} off, hers {hers:?}: {:.1} promised, {:.1} gained",
                met.promised,
                met.gained
            );
        }
    }
    assert!(amber > 0, "a horn brings an amber caret");
}
