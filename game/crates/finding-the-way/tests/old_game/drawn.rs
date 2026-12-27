//! The questions that need no city: the way past her and the berth, over ways and grounds that are drawn, as
//! `game/recordings/finding-the-way/questions.gd` draws them.

use crate::asking::{Answers, Asking, Inputs};
use base::{
    CitySizes, HerGround, Rect, StreetLattice, Vec2, VehicleFootprint, tuning, vehicle_footprint,
};
use facts::DrivenWay;
use finding_the_way::WayPastHer;
use ports::{BerthAsk, Brakes, HerCrossing, HerOnTheStreet, PastHer};

/// Her stroller's circle: `Stroller.PRAM_BODY_RADIUS`.
pub const PRAM_RADIUS: f64 = 8.0;
/// How a car of the crowd comes down for her.
pub const CAR_BRAKES: Brakes = Brakes::Braking {
    hard: tuning::CAR_BRAKE,
    gently: 90.0,
    crawl: 30.0,
};

/// Where the drawn cases are, far from nought as in a city: a sum of places rounds there as it does in play.
fn middle() -> Vec2 {
    Vec2::new(3488.0, 3762.0)
}

const VEHICLES: [&str; 4] = [
    vehicle_footprint::CROWD_CAR,
    "fire_truck",
    "police_car",
    vehicle_footprint::EVENTS_VEHICLE_TURNING,
];

pub fn ask_of_no_ground(asking: &mut Asking) {
    asking.ask("past her", past_her);
    asking.ask("berth", berth);
}

/// Straight on, over to the side in steps and on, or a stretch, an arc and what it lands in, its places laid by a turned
/// sum of two ways, so that no angle is taken.
fn a_driven_way(i: &mut Inputs, vehicle: &VehicleFootprint) -> DrivenWay {
    let mut way = DrivenWay::new(vehicle);
    let up = i.yes();
    let mut heading = if up { Vec2::UP } else { Vec2::RIGHT };
    if i.yes() {
        heading = -heading;
    }
    let mut at = middle() + i.offset(-40.0, 40.0);
    let side = heading.orthogonal();
    let kind = i.whole(0, 3);
    if i.whole(0, 4) == 0 {
        way.turns_onto(up);
    }
    if kind == 1 {
        for step in 0..6 {
            let step = f64::from(step);
            way.goes_straight(at + heading * 16.0 * step + side * step, heading, 16.0);
        }
        at += heading * 96.0 + side * 6.0;
    }
    if kind < 2 {
        way.goes_straight(at, heading, i.between(100.0, 420.0));
        return way;
    }
    let run_up = i.between(0.0, 120.0);
    way.goes_straight(at, heading, run_up);
    at += heading * run_up;
    let radius = i.between(24.0, 90.0);
    let turns = if i.yes() { 1.0 } else { -1.0 };
    let middle = at + side * turns * radius;
    if kind == 2 {
        way.turns_onto(!up);
    }
    let from = -side * turns;
    let on = heading;
    let places = (std::f64::consts::PI * 0.5 * radius / DrivenWay::PLACES_EVERY).ceil() as i32;
    for step in 0..places {
        let share = f64::from(step) / f64::from(places);
        let turned = (from * (1.0 - share) + on * share).normalized();
        let along = (on * (1.0 - share) - from * share).normalized();
        way.passes(middle + turned * radius, along);
    }
    way.goes_straight(middle + on * radius, -from, 200.0);
    way
}

fn a_bearing(i: &mut Inputs) -> Vec2 {
    i.offset(-1.0, 1.0).normalized()
}

/// Her ground at `at`, facing `faces`, with her stroller four times in five.
fn a_ground(i: &mut Inputs, at: Vec2, faces: Vec2) -> HerGround {
    let mut stroller = Vec2::INF;
    if i.whole(0, 4) != 0 {
        stroller = at + faces * tuning::PLAYER_BODY_RADIUS;
    }
    HerGround::with_stroller(at, stroller, PRAM_RADIUS)
}

fn a_her(i: &mut Inputs) -> (HerGround, Vec2) {
    let at = middle() + i.offset(-320.0, 320.0);
    let faces = a_bearing(i);
    let going = match i.whole(0, 3) {
        1 => faces * tuning::WALK_SPEED,
        2 => faces * tuning::RUN_SPEED,
        3 => a_bearing(i) * 90.0,
        _ => Vec2::ZERO,
    };
    (a_ground(i, at, faces), going)
}

fn a_crosswalk(i: &mut Inputs, her: &HerGround) -> HerCrossing {
    let up = i.yes();
    let wide = i.between(90.0, 130.0);
    let size = Vec2::new(wide, i.between(32.0, 360.0));
    let from = her.middle() + i.offset(-140.0, 140.0) - size * 0.5;
    let steps_out = i.whole(0, 9) < 3;
    let hers_in = match i.whole(0, 3) {
        2 => i.between(0.0, 0.8),
        3 => f64::INFINITY,
        _ => 0.0,
    };
    let wants_to_cross = steps_out || i.whole(0, 4) == 0;
    let size = if up {
        size
    } else {
        Vec2::new(size.y(), size.x())
    };
    HerCrossing {
        ground: Rect::at(from, size),
        road_runs_up: up,
        hers_in,
        wants_to_cross,
        steps_out,
    }
}

fn past_her(i: &mut Inputs, o: &mut Answers) {
    let vehicle = VehicleFootprint::of(VEHICLES[i.index(VEHICLES.len())]);
    let way = a_driven_way(i, &vehicle);
    let (ground, going) = a_her(i);
    let crossings = (0..i.whole(0, 3))
        .map(|_| a_crosswalk(i, &ground))
        .collect();
    let her = HerOnTheStreet {
        ground,
        going,
        crossings,
        horn_seconds: 0.0,
    };
    let mut brakes = CAR_BRAKES;
    if i.whole(0, 9) < 4 {
        let drives_on = i.between(74.0, 300.0) * Brakes::NOTICES_WITHIN;
        let (gently, crawl) = if i.yes() { (0.0, 0.0) } else { (90.0, 30.0) };
        brakes = Brakes::StandsAtOnce {
            drives_on,
            gently,
            crawl,
        };
    }
    let answer = WayPastHer.of(&way, brakes, &her, &her.crossings);
    let road = i.between(20.0, 250.0);
    let may_set_off = WayPastHer.may_set_off(&way, &her, road);
    o.number(answer.pace);
    o.number(answer.room);
    o.yes(answer.holds_before_the_junction);
    o.yes(may_set_off);
}

fn berth(i: &mut Inputs, o: &mut Answers) {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let vehicle = VehicleFootprint::of(VEHICLES[i.index(VEHICLES.len())]);
    let runs_up = i.yes();
    let section = lattice.streets(runs_up);
    let lanes = section.road_lanes();
    let lane = section
        .lane(lanes[i.index(lanes.len())])
        .expect("a lane of the road");
    let line = if runs_up { middle().x() } else { middle().y() } + i.between(-4.0, 4.0);
    let toward = if runs_up { Vec2::DOWN } else { Vec2::RIGHT };
    let heading = toward * if i.yes() { 1.0 } else { -1.0 };
    let at = if runs_up {
        Vec2::new(line, middle().y())
    } else {
        Vec2::new(middle().x(), line)
    };
    let along = i.between(-120.0, 320.0);
    let off = i.between(-20.0, 90.0);
    let curb = lane.curb_side();
    let across = if runs_up {
        Vec2::new(off * curb, 0.0)
    } else {
        Vec2::new(0.0, off * curb)
    };
    let place = at + heading * along + across;
    let faces = a_bearing(i);
    let her = a_ground(i, place, faces);
    let mut going = Vec2::ZERO;
    if i.yes() {
        let bearing = a_bearing(i);
        going = bearing * i.between(0.0, tuning::RUN_SPEED);
    }
    let runs = i.between(-20.0, 250.0);
    o.number(WayPastHer.berth_beside(&BerthAsk {
        her,
        going,
        vehicle,
        lane,
        runs_up,
        line,
        at,
        heading,
        runs,
    }));
}
