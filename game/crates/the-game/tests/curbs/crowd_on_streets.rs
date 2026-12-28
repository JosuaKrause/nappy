//! **A car waits for her or goes past her**, one car and her at a time: the cases of `tests/test_crowd_on_streets.gd`
//! that ask the way past her. What a car does with a junction, a horn and a light is `crowd`'s own suites'.

use crate::rig::{MAIN_ROAD, Mother, Street, TICK, car_footprint, on_a_street, street_map};
use crate::step_out::{GOES_SECONDS, HOLDS_SECONDS, JUNCTION};
use base::{Cell, Vec2, tuning};
use facts::CrowdLanes;

/// How fast the old rig's car drives where a case names no speed.
const CAR_PACE: f64 = 130.0;

/// **A car that waits for her at a junction's crosswalk gives the junction up**, whichever side of it she stands on. For
/// the crosswalk past it, it waits before the junction: stopped at that paint it would stand in the box. For the one
/// before it, it stands at that paint, the nearest car to a box it does not drive into. She stands at the curb while a
/// car drives up to the box and another comes from its left, a little later: the right of way was the first one's.
fn a_car_that_waits_for_her_leaves_the_junction_free(past: bool) {
    let mut on = Street::new(street_map(MAIN_ROAD));
    let lattice = on.map().lattice().clone();
    let (up, across) = (lattice.up(), lattice.across());
    let (left, top) = (up.start_px(2), across.start_px(2));
    let (right, bottom) = (left + up.width_px(), top + across.width_px());
    let into = across.sidewalk_px() * 0.25;
    let at = Vec2::new(
        left + up.sidewalk_px() - 10.0,
        if past { bottom - into } else { top + into },
    );
    let mut her = Mother::at(at, Vec2::DOWN);
    her.put(on.city(), at, Vec2::DOWN, Vec2::ZERO);
    let line = CrowdLanes::lane_center(up, 2, CrowdLanes::road_lane(up, 1.0));
    let waits = on.add_car(
        Vec2::new(line, top - if past { 190.0 } else { 130.0 }),
        Vec2::DOWN,
        CAR_PACE,
        1,
    );
    let other = CrowdLanes::lane_center(across, 2, CrowdLanes::road_lane(across, -1.0));
    let crosses = on.add_car(
        Vec2::new(right + if past { 210.0 } else { 330.0 }, other),
        Vec2::LEFT,
        CAR_PACE,
        1,
    );
    let mut in_the_box = 0;
    for _ in 0..(HOLDS_SECONDS / TICK).round() as u32 - 15 {
        on.step(Some(her.now()), TICK);
        let now = on.car(waits);
        let (nose, tail) = (now.place.y() + now.nose, now.place.y() - now.nose);
        in_the_box += u32::from(nose >= top && tail < bottom);
    }
    let speed = on.car(waits).speed;
    assert!(
        in_the_box == 0 && speed < tuning::CAR_STOPPED_SPEED,
        "for her at the crosswalk past {past}, a car stands before the box and never in it ({in_the_box} ticks in it, \
         {speed} px/s)"
    );
    let now = on.car(crosses);
    assert!(
        now.place.x() < (left + right) * 0.5 && now.speed > tuning::CAR_STRIKE_MIN_SPEED,
        "and the other street's car drives through ({} px into the box)",
        right - now.place.x()
    );
    assert!(!on.was_struck());
}

#[test]
fn a_car_that_waits_for_her_before_a_junction_leaves_it_free() {
    a_car_that_waits_for_her_leaves_the_junction_free(false);
}

#[test]
fn a_car_that_waits_for_her_past_a_junction_leaves_it_free() {
    a_car_that_waits_for_her_leaves_the_junction_free(true);
}

/// **Somebody who stays at the curb of a crosswalk does not hold a car for good**: it stops for her, and drives on past
/// her once the seconds she is waited for are over.
#[test]
fn the_traffic_goes_on_past_somebody_who_stays_at_the_curb() {
    let mut on = Street::new(street_map(MAIN_ROAD));
    let lattice = on.map().lattice().clone();
    let (up, across) = (lattice.up(), lattice.across());
    let top = across.start_px(i64::from(JUNCTION.y));
    let at = Vec2::new(
        up.start_px(2) + up.sidewalk_px() - 10.0,
        top + across.sidewalk_px() * 0.5,
    );
    let mut her = Mother::at(at, Vec2::DOWN);
    her.put(on.city(), at, Vec2::DOWN, Vec2::ZERO);
    let line = CrowdLanes::lane_center(up, 2, CrowdLanes::road_lane(up, 1.0));
    let car = on.add_car(Vec2::new(line, top - 190.0), Vec2::DOWN, CAR_PACE, 1);
    let mut stood = false;
    for _ in 0..((HOLDS_SECONDS + GOES_SECONDS * 0.5) / TICK).round() as u32 {
        on.step(Some(her.now()), TICK);
        let now = on.car(car);
        stood |= now.speed < tuning::CAR_STOPPED_SPEED && now.place.y() < top;
    }
    assert!(stood, "it stops for her");
    assert!(
        on.car(car).place.y() > top + across.sidewalk_px(),
        "and is past the crosswalk before she is waited for again"
    );
    assert!(!on.was_struck());
}

/// **A car that rolls to a stand beside her does not sound its horn at her**: one comes up to the main road's red light
/// on a side street, and from the moment it is down to half the speed it could run anybody over at she is beside its
/// nose, on the road. That near she touches it where it would set off, so it stands there at once and sounds nothing.
#[test]
fn a_car_that_rolls_to_a_stand_beside_her_is_silent() {
    let mut on = Street::new(street_map(MAIN_ROAD));
    let lattice = on.map().lattice().clone();
    let (up, across) = (lattice.up(), lattice.across());
    let junction = Cell::new(MAIN_ROAD as i32, 3);
    // The main road's green has just begun, so the side street's red lasts past the car's stop.
    let lights = on.lights_mut();
    while lights.green_for(junction, true) {
        lights.advance(0.1);
    }
    while !lights.green_for(junction, true) {
        lights.advance(0.1);
    }
    let box_left = up.start_px(MAIN_ROAD);
    let middle = Vec2::new(
        box_left + up.width_px() * 0.5,
        across.start_px(3) + across.width_px() * 0.5,
    );
    let line = CrowdLanes::lane_center(across, 3, CrowdLanes::road_lane(across, 1.0));
    let car = on.add_car(
        Vec2::new(box_left - 190.0, line),
        on_a_street(false, 0.0, 1.0),
        tuning::CAR_SPEED.x(),
        1,
    );
    let mut her = Mother::at(middle + Vec2::new(0.0, 2000.0), Vec2::DOWN);
    let half_long = car_footprint().half_length(false);
    let half_wide = car_footprint().half_width(false);
    let mut rolled = 0;
    let mut beside = None;
    for _ in 0..(8.0 / TICK) as u32 {
        let now = on.car(car);
        if now.speed <= tuning::CAR_STRIKE_MIN_SPEED * 0.5 {
            let at = now.place + Vec2::new(half_long - 2.0, -half_wide - 4.0);
            her.put(on.city(), at, Vec2::DOWN, Vec2::ZERO);
            beside = Some(at);
            rolled += u32::from(now.speed > 0.0);
            if now.speed <= 0.0 {
                break;
            }
        }
        // The field stays round the box, however far off she is.
        on.step_looking_at(Some(her.now()), Some(middle), TICK);
    }
    let speed = on.car(car).speed;
    let at = beside.expect("it came down to a roll");
    assert!(
        rolled > 0 && speed <= 0.0 && on.map().is_carriageway(on.map().grid().tile_at(at)),
        "the car rolled to a stand beside her on the road ({rolled} ticks, now {speed} px/s)"
    );
    assert_eq!(on.horns(), 0, "and sounded nothing at her");
    assert!(!on.was_struck());
}
