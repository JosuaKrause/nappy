//! Carries over the case of `tests/test_vehicle_touch.gd` about the least time she needs to get somewhere, held against
//! her walking there herself, starting and turning as she does. The walk below is that rig: the ground of the shipped
//! rule is not shortened, so her walk is her speed eased toward what she heads for.

use super::*;
use crate::angles::TAU;
use crate::floats::{clampf, deg_to_rad};
use crate::her_numbers;

const TICK: f64 = 1.0 / 60.0;
const HER: Vec2 = Vec2::new(1000.0, 1000.0);

fn facing(way: Vec2) -> HerGround {
    HerGround::with_stroller(
        HER,
        HER + way * tuning::PLAYER_BODY_RADIUS,
        her_numbers::PRAM_BODY_RADIUS,
    )
}

/// How long she takes until her body or her stroller is `way` px to the east of where she started, running toward
/// `heading`; infinite if she is not there within 200 ticks.
fn gets_there_in(way: f64, faces: Vec2, going: Vec2, heading: Vec2) -> f64 {
    let (mut at, mut faces, mut going) = (HER, faces, going);
    for tick in 0..200 {
        let body = at.x() + tuning::PLAYER_BODY_RADIUS;
        let pram = at.x() + faces.x() * tuning::PLAYER_BODY_RADIUS + her_numbers::PRAM_BODY_RADIUS;
        if body.max(pram) >= HER.x() + way {
            return f64::from(tick) * TICK;
        }
        let wanted = heading * tuning::RUN_SPEED;
        going = going.move_toward(wanted, tuning::quickness(going, wanted) * TICK);
        at += going * TICK;
        let turn = TURNS_AT * TICK;
        faces = faces.rotated(clampf(faces.angle_to(heading), -turn, turn));
    }
    f64::INFINITY
}

/// She runs for a line `way` px off from every facing, from a stand and from a walk along it: she is not there before the
/// time that was said, less the tick the walk is counted in, and running straight at it no more than two later.
#[test]
fn no_way_of_hers_is_quicker_than_the_least_time() {
    let goings = [
        Vec2::ZERO,
        Vec2::new(0.0, tuning::WALK_SPEED),
        Vec2::new(tuning::WALK_SPEED, 0.0),
    ];
    for way in [24.0, 30.0, 45.0, 90.0] {
        for faces in 0..8 {
            for going in goings {
                let faces = Vec2::from_angle(TAU * f64::from(faces) / 8.0);
                let least = facing(faces).seconds_to_reach(way, Vec2::RIGHT, going);
                let soonest = [-60.0, -30.0, 0.0, 30.0, 60.0]
                    .into_iter()
                    .map(|turned| {
                        gets_there_in(way, faces, going, Vec2::from_angle(deg_to_rad(turned)))
                    })
                    .fold(f64::INFINITY, f64::min);
                let case = format!(
                    "{way} px, facing {faces:?}, going {going:?}: {least} said, {soonest} walked"
                );
                assert!(soonest >= least - TICK, "sooner than the least: {case}");
                assert!(
                    soonest <= least + 2.5 * TICK,
                    "the least is too short: {case}"
                );
            }
        }
    }
}

#[test]
fn her_stroller_reaches_as_far_as_it_stands_and_turns_with_her() {
    let alone = HerGround::new(Vec2::ZERO);
    assert_eq!(alone.reach(), tuning::PLAYER_BODY_RADIUS);
    assert_eq!(alone.circles().len(), 1);
    let pushing = HerGround::with_stroller(Vec2::ZERO, Vec2::new(14.0, 0.0), 8.0);
    assert_eq!(pushing.reach(), 22.0);
    assert_eq!(pushing.turned_every_way().stroller_radius(), 22.0);
    assert_eq!(
        pushing.moved_to(Vec2::new(5.0, 5.0)).stroller(),
        Vec2::new(19.0, 5.0)
    );
    assert!(!alone.moved_to(Vec2::new(5.0, 5.0)).has_stroller());
}

#[test]
fn facing_the_way_is_sooner_than_standing_along_it() {
    let east = Vec2::new(1.0, 0.0);
    let pushing = HerGround::with_stroller(Vec2::ZERO, Vec2::new(14.0, 0.0), 8.0);
    let north = Vec2::new(0.0, -1.0);
    assert_eq!(pushing.seconds_to_reach(20.0, east, Vec2::ZERO), 0.0);
    assert!(
        pushing.seconds_to_reach(24.0, east, Vec2::ZERO)
            < pushing.seconds_to_reach(24.0, north, Vec2::ZERO)
    );
}
