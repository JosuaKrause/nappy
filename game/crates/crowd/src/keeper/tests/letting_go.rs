//! The warning of a car that pulls off from a stand toward her, on roads of 64, 96 and 128 px
//! (`tests/test_tuning_fairness.gd`): let go just past the reach its horn has as it pulls off, it has sounded at least
//! as long before it strikes her as she needs to walk the road, counted from the moment it is let go too.

use super::*;
use base::StreetSizes;
use base::crowd_numbers::CAR_ACCELERATE;
use base::her_numbers::PRAM_BODY_RADIUS;
use base::tuning;
use facts::GateState;

const STEP: f64 = 1.0 / 60.0;

/// Streets 64 px wide, narrower than any of the game's.
fn narrow() -> CitySizes {
    let game = CitySizes::of_the_game();
    let street = StreetSizes::new(64, 64, 2, 2);
    let rows = game
        .house_rows()
        .min((8 - tuning::ALLEY_WIDTH_TILES) / 4 * 2);
    CitySizes::new(
        Cell::ONE * 8,
        Cell::ONE * 32,
        &street,
        &street,
        rows,
        game.archways(),
        game.roof_reach(),
    )
}

/// The px a car covers in `seconds` from a stand, speeding up to `speed` and going on at it.
fn covered_from_a_stand(seconds: f64, speed: f64) -> f64 {
    let speeding = speed / CAR_ACCELERATE;
    if seconds <= speeding {
        return CAR_ACCELERATE * seconds * seconds * 0.5;
    }
    speed * speeding * 0.5 + speed * (seconds - speeding)
}

/// Seconds from the moment the car moves off to its horn and to its strike. It stands at a lowered boom until the
/// boom is lifted for it, and she is where it will come as it pulls off.
fn let_go(sizes: &CitySizes, runs_up: bool, way: f64, speed: f64) -> (Option<f64>, Option<f64>) {
    let (lattice, map) = streets_of(sizes, false);
    let mut street = Street::on(lattice.clone(), map);
    let road = lattice.streets(runs_up);
    let line = CrowdLanes::lane_center(road, 3, CrowdLanes::road_lane(road, way));
    let along = lattice.cross_streets(runs_up).middle_px(4);
    let heading = if runs_up { Vec2::DOWN } else { Vec2::RIGHT } * way;
    let at = if runs_up {
        Vec2::new(line, along)
    } else {
        Vec2::new(along, line)
    };
    let setback = street.keeper.car.stop_line_setback(runs_up);
    let boom = at + heading * (setback + base::crowd_numbers::braking_distance(speed) - 1.0);
    street.gates.add(GateState::new(boom, true));
    let car = street.stands(true, at, heading, speed);
    street.focus = Some(at);
    let seconds = tuning::car_horn_time(road.road_px());
    let out_of_reach = tuning::PLAYER_BODY_RADIUS + PRAM_BODY_RADIUS + 4.0;
    let from_nose = street.keeper.car.half_length(runs_up)
        + covered_from_a_stand(seconds, speed)
        + out_of_reach;
    let mut her: Option<HerNow> = None;
    let (mut moved, mut horn, mut strike) = (None, None, None);
    for tick in 0..1800 {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        street.keeper.step(
            &mut around!(street),
            her.as_ref(),
            STEP,
            &mut orders,
            &mut told,
        );
        let now = street.now(car);
        if her.is_none() && now.speed == 0.0 {
            let place = now.place + heading * from_nose;
            street.focus = Some(place);
            her = Some(HerNow::standing(place, Vec2::UP));
            continue;
        }
        if her.is_some() && moved.is_none() && now.speed > 0.0 {
            moved = Some(tick);
        }
        let since = moved.map(|moved| f64::from(tick - moved) * STEP);
        for told in told {
            match told {
                Told::CarNearMiss(..) => horn = horn.or(since),
                Told::HardFail(_) => strike = strike.or(since),
                _ => {}
            }
        }
        if strike.is_some() {
            break;
        }
    }
    (horn, strike)
}

#[test]
fn a_car_that_pulls_off_toward_her_has_warned_her_the_time_to_walk_the_road() {
    let game = CitySizes::of_the_game();
    for (sizes, runs_up, road) in [
        (narrow(), true, 64.0),
        (game.clone(), false, 96.0),
        (game, true, 128.0),
    ] {
        let needs = tuning::required_horn_time(road);
        for way in [1.0, -1.0] {
            for speed in [tuning::CAR_SPEED.x(), tuning::CAR_SPEED.y()] {
                let (horn, strike) = let_go(&sizes, runs_up, way, speed);
                let said = format!("{road} {way} {speed}: horn {horn:?}, strike {strike:?}");
                let horn = horn.expect(&said);
                let strike = strike.expect(&said);
                assert!(strike - horn >= needs && strike >= needs, "{said}");
            }
        }
    }
}
