//! **She steps off the curb of a crosswalk while the traffic has its turn, in front of one car**: she stands at the
//! curb until the seconds she is waited for are over, then steps out a given number of ticks later, straight across or
//! at an angle, starting and turning as she does in the game. The car either stood at its line for her and sets off, or
//! comes at the fastest a car drives; and it comes to her crosswalk straight on, before a junction or past one, or out
//! of a turn into her street ([`Goes`]). Replaces `tests/step_out_rig.gd`.

use crate::rig::{
    Mother, Street, TICK, car_footprint, car_touch, eased, lattice, on_a_street, street_map,
    turned_toward,
};
use base::angles::{cos, sin};
use base::floats::deg_to_rad;
use base::{Cell, Touched, Vec2, tuning};
use facts::CrowdLanes;

/// How long a car waits for somebody who stands at a curb (`ports::CrosswalkWish`), and how long the traffic then goes
/// on before it waits for her again.
pub const HOLDS_SECONDS: f64 = 5.0;
pub const GOES_SECONDS: f64 = 6.0;

/// The degrees her way is turned from straight across, toward the car above nothing and along with it below.
pub const ANGLES: [f64; 7] = [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0];

/// The junction every case is at.
pub const JUNCTION: Cell = Cell { x: 2, y: 2 };

/// Which crosswalk of a junction she is at, by how the car comes to it: the one before the junction, straight on; the
/// one past it, straight on; or the one it turns onto, toward the low end of the street it joins or toward the high one.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Goes {
    Before,
    Past,
    TurnsLow,
    TurnsHigh,
}

impl Goes {
    /// Which way along the crossing street a car that turns goes, 0 for one that goes straight on.
    pub fn turning(self) -> f64 {
        match self {
            Self::TurnsLow => -1.0,
            Self::TurnsHigh => 1.0,
            Self::Before | Self::Past => 0.0,
        }
    }
}

/// How a case is set: whether the car's street runs up the screen, its lane, which curb she stands at (-1 the low one),
/// whether the car comes at full speed (past a junction: whether the traffic has its turn by then), and how it goes.
#[derive(Clone, Copy, Debug)]
pub struct Way {
    pub vertical: bool,
    pub lane: i64,
    pub curb: f64,
    pub comes_fast: bool,
    pub goes: Goes,
}

/// How she stands and steps out.
#[derive(Clone, Copy, Debug)]
pub struct Step {
    /// Her speed over the ground.
    pub pace: f64,
    pub turned: f64,
    /// How far behind the curb's edge her middle is, in px, and how far along the crosswalk, as a share of its depth
    /// from the side the car comes from.
    pub back_by: f64,
    pub along: f64,
    /// Whether she stands turned to the road, her stroller over the curb, or along it, the way the car goes.
    pub faces_the_road: bool,
    /// She steps out as soon as the car's middle is no more than this many px short of her, below nothing past her,
    /// and at her tick at the latest.
    pub once_ahead: f64,
}

impl Step {
    pub fn new(pace: f64, turned: f64) -> Self {
        Self {
            pace,
            turned,
            back_by: 1.0,
            along: 0.5,
            faces_the_road: false,
            once_ahead: f64::NEG_INFINITY,
        }
    }
}

/// What came of it.
#[derive(Clone, Copy, Debug, Default)]
pub struct Met {
    pub struck: bool,
    /// How far the car's middle was short of her as she stepped, in px, and its speed then.
    pub ahead: f64,
    pub speed: f64,
    /// The speed the car had when the ground of the two first met anywhere but at its rear end, or nothing where it
    /// stood by then or never met her.
    pub touched: f64,
    /// A car that turns took its turn toward her street, not back the way it came.
    pub turned_to_her: bool,
}

/// Where the case's lights begin.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Lights {
    AsTheyAre,
    /// At the first moment of the green of the streets across the main road, which is the green she crosses it on.
    TheSideStreetsGreen,
}

/// She steps out as `step` says, `after` ticks into the traffic's turn.
pub fn stepped_out(main_road: i64, way: Way, after: u32, step: Step, lights: Lights) -> Met {
    let lattice = lattice();
    let drives = lattice.streets(way.vertical);
    let drives_along = CrowdLanes::road_direction(drives, way.lane);
    let turning = way.goes.turning();
    let box_across = lattice.cross_streets(way.vertical);
    // The place on its own street the car comes to first of the junction's.
    let box_near = if drives_along > 0.0 {
        box_across.start_px(2)
    } else {
        box_across.end_px(2)
    };
    let vertical = if turning == 0.0 {
        way.vertical
    } else {
        !way.vertical
    };
    let street = lattice.streets(vertical);
    let crossing = lattice.cross_streets(vertical);
    let direction = if turning == 0.0 {
        drives_along
    } else {
        turning
    };
    // Where the car comes onto her crosswalk: before the junction the side of it the car comes to first, else out of it.
    let mut near = if direction > 0.0 {
        crossing.start_px(2)
    } else {
        crossing.end_px(2)
    };
    if way.goes != Goes::Before {
        near += direction * (crossing.width_px() - crossing.sidewalk_px());
    }
    let along = near + direction * crossing.sidewalk_px() * step.along;
    let road_low = street.start_px(2) + street.sidewalk_px();
    let road_high = road_low + street.road_px();
    let across = if way.curb < 0.0 {
        road_low - step.back_by
    } else {
        road_high + step.back_by
    };
    let forward = on_a_street(vertical, 0.0, direction);
    let over = on_a_street(vertical, -way.curb, 0.0);
    let turned = deg_to_rad(step.turned);
    let heading = (over * cos(turned) - forward * sin(turned)).normalized();

    let mut on = Street::new(street_map(main_road));
    if lights == Lights::TheSideStreetsGreen {
        let lights = on.lights_mut();
        lights.restart_cycle();
        while !lights.green_for(JUNCTION, false) {
            lights.advance(TICK);
        }
    }
    let from = on_a_street(vertical, across, along);
    let mut faces = if step.faces_the_road { over } else { forward };
    let mut her = Mother::at(from, faces);
    her.put(on.city(), from, faces, Vec2::ZERO);
    // The car that sets off is given a second and a half to come to its line while she is waited for. One that comes
    // over the junction comes as fast as a car drives either way.
    let stands_for: u32 = if way.comes_fast || way.goes != Goes::Before {
        0
    } else {
        45
    };
    if stands_for > 0 {
        on.she_is_waited_for(her.now(), HOLDS_SECONDS - f64::from(stands_for) * TICK);
    } else if way.comes_fast {
        on.she_is_waited_for(her.now(), HOLDS_SECONDS);
    }
    // How far short of the junction the car's middle is as it comes: its nose as far as it sees a crosswalk and more
    // for one that comes fast, else with the road to stand at its line and little besides, or a little more for the
    // junction beyond.
    let short = match (way.goes, way.comes_fast) {
        (Goes::Before, true) => 204.0,
        (Goes::Before, false) => 64.0,
        (Goes::Past | Goes::TurnsLow | Goes::TurnsHigh, _) => 84.0,
    };
    let comes_from = car_footprint().half_length(way.vertical) + short;
    let line = CrowdLanes::lane_center(drives, 2, way.lane);
    let car_heads = on_a_street(way.vertical, 0.0, drives_along);
    if turning != 0.0 {
        on.shut_the_arms_of(JUNCTION, &[-car_heads, forward]);
    }
    let car = on.add_car(
        on_a_street(way.vertical, line, box_near - drives_along * comes_from),
        car_heads,
        tuning::CAR_SPEED.y(),
        1,
    );
    let touch = car_touch();
    let travel = *on.map().ground_rule().travel();
    let crosses_in =
        ((street.road_px() + step.back_by) / (step.pace * cos(turned)) / TICK).ceil() as u32 + 6;
    let mut out_at = stands_for + after;
    let mut going = Vec2::ZERO;
    let mut have_met = false;
    let mut met = Met::default();
    for ran in 0..out_at + crosses_in {
        let now = on.car(car);
        if ran < out_at && ran > stands_for && (from - now.place).dot(forward) <= step.once_ahead {
            out_at = ran;
        }
        if ran >= out_at + crosses_in {
            break;
        }
        if ran == out_at {
            met.ahead = (from - now.place).dot(forward);
            met.speed = now.speed;
        }
        if ran >= out_at {
            going = eased(&travel, going, heading, step.pace, TICK);
            faces = turned_toward(faces, heading, TICK);
            let to = her.now().place + going * TICK;
            her.put(on.city(), to, faces, going);
            // Off the end of the crosswalk she is no more on it.
            let into = ((to - from).dot(forward) + crossing.sidewalk_px() * step.along)
                / crossing.sidewalk_px();
            if !(0.0..=1.0).contains(&into) {
                break;
            }
        }
        on.step(Some(her.now()), TICK);
        let now = on.car(car);
        met.turned_to_her |= now
            .turn
            .is_some_and(|turn| turning != 0.0 && (turn.exit - now.place).dot(forward) > 0.0);
        let there = touch.there(now.place, now.heading);
        let ground = &her.now().ground;
        if !have_met
            && there.side_touched(ground, ground.middle(), ground.stroller())
                == Touched::FrontOrSide
        {
            have_met = true;
            if now.speed >= 1.0 {
                met.touched = now.speed;
            }
        }
        if on.was_struck() {
            met.struck = true;
            break;
        }
    }
    met
}
