//! One rule of a car at a time, on a body that only writes down what it is told.

use super::super::super::on_the_street::coordinate;
use super::super::super::turn::CarTurn;
use super::lent::{Lent, Round, Says};
use super::*;
use crate::cars::tests::{bare_streets, drawn_streets};
use base::{HerGround, Rect, TileType, VehicleFootprint};
use facts::{CarOnTheRoad, DrivenWay};
use ports::{HerCrossing, HerOnTheStreet, PastHerAnswer, RoadBefore};

const STEP: f64 = 1.0 / 30.0;
/// The band of the junction a car of these tests comes to.
const BAND: i64 = 4;

/// The car, and its lane `short` px before the junction it comes to.
fn coming_to_it(runs_up: bool, direction: f64, short: f64) -> (Car, LaneNow) {
    let mut car = car();
    car.run_along(runs_up);
    let middle = car.sizes.crossing(runs_up).middle_px(BAND);
    let half = car.sizes.crossing(runs_up).road_px() * 0.5;
    let along = middle - direction * (half + short);
    (car, lane(runs_up, along, direction))
}

fn its_turn_of(lane: &LaneNow) -> LaneOfATurn {
    LaneOfATurn {
        runs_up: lane.runs_up,
        corridor: lane.corridor,
        lane: lane.lane,
        direction: lane.direction,
    }
}

/// A half turn in the street that begins 20 px on.
fn a_half_turn(car: &Car, lane: &LaneNow) -> CarTurn {
    let lays = car.sizes.streets.lays();
    let at = lane.along() + lane.direction * 20.0;
    lays.about_face(its_turn_of(lane), lane.across(), at, None)
}

fn committed_to(car: &mut Car, lane: &mut LaneNow, turn: &CarTurn) {
    lane.turn = Some(turn.now());
    lane.run_up = (turn.entry_along() - lane.along()) * lane.direction;
    car.turn = Some(turn.clone());
}

/// A curve has no lane, so the ground under the whole body is asked: nothing shut, and nothing that is no road.
#[test]
fn a_turn_is_swept_over_nothing_but_open_road() {
    let (car, lane) = coming_to_it(true, 1.0, 200.0);
    let turn = a_half_turn(&car, &lane);
    let middle = turn.point_at(turn.length() * 0.5);
    let is_clear =
        |round: &Round| car.the_ground_a_turn_sweeps_is_clear(&turn, &lane, round.city());
    let mut round = Round::new(bare_streets());
    assert!(is_clear(&round));
    let under_it = round.map.lattice().grid().tile_at(middle);
    round
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &[under_it], false);
    assert!(!is_clear(&round), "over what stands in the road");
    let mut draft = drawn_streets();
    draft.set_tile(under_it, TileType::Sidewalk);
    assert!(!is_clear(&Round::new(draft.finish())), "over a sidewalk");
}

/// A car that landed can still turn round: the road past a turn's end takes a half turn and the car's front half.
#[test]
fn the_road_past_a_turns_end_takes_a_half_turn_and_a_nose() {
    let mut the_nose_counted = false;
    for runs_up in [false, true] {
        let (car, lane) = coming_to_it(runs_up, 1.0, 100.0);
        let lays = car.sizes.streets.lays();
        let turn = lays.into_an_arm(its_turn_of(&lane), lane.across(), BAND, 1.0);
        let up = turn.exit().runs_up;
        let half_turn = car.sizes.half_turn.at(up);
        let takes = half_turn + car.sizes.streets.car.half_length(up);
        let tiles = (takes / 32.0).ceil() as i32;
        the_nose_counted |= tiles > (half_turn / 32.0).ceil() as i32;
        let way = turn.landing_heading();
        let step = Cell::new(way.x().round() as i32, way.y().round() as i32);
        for (on, is_room) in [(tiles, false), (tiles + 1, true)] {
            let mut round = Round::new(bare_streets());
            let at = round.city().world_to_tile(turn.lands_at()) + step * on;
            round
                .today
                .obstruct_tiles(BodyOwner::Garbage(0), &[at], false);
            let found = car.the_exit_has_room_to_leave(&turn, &lane, round.city());
            assert_eq!(found, is_room, "up {runs_up}, shut {on} tiles on");
        }
    }
    assert!(the_nose_counted, "no case told the nose apart");
}

/// The lane it lands in keeps the gap on both sides of the landing, and behind it what a half turn sweeps back over.
#[test]
fn a_turn_lands_only_in_room_behind_and_ahead() {
    let (car, lane) = coming_to_it(false, 1.0, 200.0);
    let turn = a_half_turn(&car, &lane);
    let exit = turn.exit();
    let clear = car.sizes.least_gap.at(exit.runs_up);
    let (lands, sweeps) = (turn.landing(), turn.room_behind_landing());
    assert!(sweeps > 2.0, "a half turn in the street sweeps back");
    for (at, is_room) in [
        (lands + clear - 1.0, false),
        (lands + clear + 1.0, true),
        (lands - sweeps - clear + 1.0, false),
        (lands - sweeps - clear - 1.0, true),
    ] {
        let mut round = Round::new(bare_streets());
        round.traffic.claimed.push((exit.key(), at));
        let found = round.with(|streets| car.has_room_to_land(&turn, streets));
        assert_eq!(found, is_room, "a car at {at}, it lands at {lands}");
    }
    // A long car that comes down the lane it lands in keeps that lane clear before it.
    let engine = VehicleFootprint::of("fire_truck");
    let (on, heading) = (turn.lands_at(), turn.landing_heading());
    for (behind, is_room) in [(120.0, false), (1500.0, true)] {
        let mut round = Round::new(bare_streets());
        let from = on - heading * behind;
        let mut way = DrivenWay::new(&engine);
        way.goes_straight(from, heading, 400.0);
        let it = CarOnTheRoad::new(from, heading, engine.half_extents(heading));
        round.moves.road.asks(&it, &way);
        let found = round.with(|streets| car.has_room_to_land(&turn, streets));
        assert_eq!(found, is_room, "{behind} px behind");
    }
}

/// A half turn in the box before the far curb ends short of that curb by a hair.
#[test]
fn a_half_turn_before_the_far_curb_ends_short_of_it() {
    for (runs_up, direction) in [(false, 1.0), (false, -1.0), (true, 1.0), (true, -1.0)] {
        let (car, lane) = coming_to_it(runs_up, direction, 100.0);
        let reach = car.sizes.half_turn_in_a_box.at(runs_up);
        let at = car.before_the_far_curb(runs_up, direction, BAND, reach);
        let lays = car.sizes.streets.lays();
        let junction = Some(Cell::new(3, 3));
        let turn = lays.about_face(its_turn_of(&lane), lane.across(), at, junction);
        let body = &car.sizes.streets.car;
        let furthest = (0..=192)
            .flat_map(|step| {
                let on = turn.length() * f64::from(step) / 192.0;
                let (place, heading) = (turn.point_at(on), turn.heading_at(on));
                [(1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)].map(|(one, two)| {
                    let corner = place + body.place_in_it(heading, Vec2::new(one, two));
                    coordinate(corner, runs_up) * direction
                })
            })
            .fold(f64::NEG_INFINITY, f64::max);
        let crossing = car.sizes.crossing(runs_up);
        let curb = crossing.middle_px(BAND) * direction + crossing.road_px() * 0.5;
        let short = curb - furthest;
        assert!(
            (0.0..0.5).contains(&short),
            "up {runs_up}, {direction}: {short}"
        );
    }
}

/// Where no road takes its body on the lane's own line, the turn ends as far toward the middle as its lane has room.
#[test]
fn a_turn_that_no_road_takes_ends_toward_the_middle_of_its_lane() {
    let mut further_over = 0;
    for runs_up in [false, true] {
        for turning in [-1.0, 1.0] {
            let (car, lane) = coming_to_it(runs_up, 1.0, 100.0);
            let lays = car.sizes.streets.lays();
            let on_its_line = lays.into_an_arm(its_turn_of(&lane), lane.across(), BAND, turning);
            let round = Round::new(bare_streets());
            let body = &car.sizes.streets.car;
            let mut swept: Vec<Cell> = Vec::new();
            for step in 0..=60 {
                let on = on_its_line.length() * f64::from(step) / 60.0;
                let (place, heading) = (on_its_line.point_at(on), on_its_line.heading_at(on));
                for (one, two) in [(1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)] {
                    let corner = place + body.place_in_it(heading, Vec2::new(one, two));
                    let tile = round.city().world_to_tile(corner);
                    if !swept.contains(&tile) {
                        swept.push(tile);
                    }
                }
            }
            for tile in swept {
                let mut car = car.clone();
                let mut body = Lent::new(lane.clone());
                let mut round = Round::new(bare_streets());
                round
                    .today
                    .obstruct_tiles(BodyOwner::Garbage(0), &[tile], false);
                let takes = round.with(|streets| {
                    let which = TurnCandidate::NearArm;
                    car.try_an_arm(&mut body, streets, which, BAND, turning)
                });
                let Some(turn) = car.turn.as_ref().filter(|_| takes) else {
                    continue;
                };
                let exit = turn.exit();
                let street = car.sizes.street(exit.runs_up);
                let line = CrowdLanes::lane_center(street, exit.corridor, exit.lane);
                let off = coordinate(turn.lands_at(), !exit.runs_up) - line;
                if off == 0.0 {
                    continue;
                }
                let curb = street.lane(exit.lane).expect("a road lane").curb_side();
                assert!(off * curb < 0.0, "it ends {off} off, toward the curb");
                further_over += 1;
            }
        }
    }
    assert!(further_over > 0, "no turn had to end further over");
}

/// A car told of somebody on the road comes to a stand short of his line; where it waits before the junction for him the
/// junction's own hold says so, and this asks nothing more.
#[test]
fn it_brakes_to_stand_short_of_somebody_on_the_road() {
    for (waits_before_the_junction, wanted) in [
        (false, (2.0 * CAR_ZEBRA_APPROACH_BRAKE * 40.0).sqrt()),
        (true, 150.0),
    ] {
        let (mut car, lane) = coming_to_it(true, 1.0, 200.0);
        car.run_along(true);
        car.be_told_of_the_people(RoadBefore {
            room: 40.0,
            waits_before_the_junction,
        });
        let mut body = Lent::new(lane);
        let mut round = Round::new(bare_streets());
        round.with(|streets| car.give_way(&mut body, streets, STEP));
        assert_eq!(body.wanted, Some(wanted));
    }
}

#[test]
fn a_clear_road_forgets_how_long_it_waited_to_turn() {
    let mut car = car();
    (car.waited_to_turn, car.nowhere_to_turn) = (3.0, true);
    car.on_a_clear_road();
    assert_eq!(car.waited_to_turn, 0.0);
    assert!(!car.has_nowhere_to_turn());
}

/// One that steered off the line it planned from takes its arc from where it is: nothing moves it sideways.
#[test]
fn the_arc_begins_where_the_car_has_steered_to() {
    let (mut car, mut lane) = coming_to_it(true, 1.0, 200.0);
    let turn = a_half_turn(&car, &lane);
    committed_to(&mut car, &mut lane, &turn);
    let across = lane.across() + 4.0;
    lane.place = Vec2::new(across, turn.entry_along() - 2.0);
    lane.run_up = 2.0;
    let mut body = Lent::new(lane);
    let mut round = Round::new(bare_streets());
    round.with(|streets| car.follow_the_turn(&mut body, streets, STEP));
    let stood = body.stood_at.last().expect("it stands on its arc");
    assert!(
        (stood.x() - across).abs() < 0.2,
        "{} from {across}",
        stood.x()
    );
}

/// The step that ends a turn goes on in the new lane by what was left of it.
#[test]
fn the_rest_of_a_step_after_a_turn_is_driven_on() {
    let (mut car, mut lane) = coming_to_it(true, 1.0, 200.0);
    let mut turn = a_half_turn(&car, &lane);
    turn.travel_on(turn.length() - 1.0);
    committed_to(&mut car, &mut lane, &turn);
    (lane.run_up, lane.speed) = (0.0, 90.0);
    let mut body = Lent::new(lane);
    let mut round = Round::new(bare_streets());
    round.with(|streets| car.follow_the_turn(&mut body, streets, STEP));
    assert_eq!(body.drove_on.len(), 1);
    assert!(
        (body.drove_on[0] - 2.0).abs() < 0.001,
        "{:?}",
        body.drove_on
    );
    assert!(car.turn.is_none() && body.lane.turn.is_none());
}

/// One that stands does not set off until it was asked whether it may, where its way could come to her soon; far up its
/// way it holds nothing, and beyond its way it asks nothing.
#[test]
fn it_is_asked_whether_it_may_set_off_only_where_it_could_come_to_her() {
    let (mut car, mut lane) = coming_to_it(true, 1.0, 400.0);
    lane.speed = 0.0;
    car.run_along(true);
    let mut round = Round::new(bare_streets());
    round.says = Says {
        of: PastHerAnswer::NOTHING,
        may_set_off: false,
        ..round.says
    };
    let ahead = car.sizes.straight_ahead.at(true);
    let reach = travel_speeding_up(2.0, 0.0, lane.cruise);
    // Behind it, with a crosswalk of hers before it: its way is asked for the crosswalk, and it is not held for her.
    let crosswalk = HerCrossing {
        ground: Rect::at(lane.place + Vec2::DOWN * 80.0, Vec2::new(32.0, 32.0)),
        road_runs_up: true,
        hers_in: 0.0,
        wants_to_cross: true,
        steps_out: false,
    };
    for (on, may, crossings) in [
        (60.0, false, Vec::new()),
        (-60.0, true, vec![crosswalk]),
        (reach + 100.0, true, Vec::new()),
        (ahead + 2000.0, true, Vec::new()),
    ] {
        let her = HerOnTheStreet {
            ground: HerGround::new(lane.place + Vec2::DOWN * on),
            going: Vec2::ZERO,
            crossings,
            horn_seconds: 2.0,
        };
        let answer = round.with(|streets| car.way_past(&lane, streets, &her));
        assert_eq!(answer.may_set_off, may, "{on} px on");
    }
}

/// Where the road is taken it comes in behind the last car of its lane, a gap behind it.
#[test]
fn it_goes_behind_the_last_car_of_its_lane() {
    for direction in [-1.0, 1.0] {
        let (mut car, lane) = coming_to_it(true, direction, 300.0);
        car.run_along(true);
        let own = queue_position(&lane);
        let least = car.sizes.least_gap.at(true);
        let mut round = Round::new(bare_streets());
        for at in [own + 200.0, own - 5.0] {
            round.traffic.claimed.push((lane_key(&lane), at));
        }
        let mut body = Lent::new(lane);
        round.with(|streets| car.go_behind_the_last(&mut body, streets));
        assert_eq!(body.stood_along, [(own - 5.0 - least) * direction]);
    }
}

/// A car too slow to strike counts its horn from its middle, not its nose: rolling to a stand beside her it is silent,
/// where from its nose it would sound at every stop. So does one that slow that speeds up with only its horn's band over
/// her, a queue car inching into a gap beside her.
#[test]
fn a_car_that_rolls_beside_her_is_silent() {
    let (mut car, mut lane) = coming_to_it(false, 1.0, 400.0);
    let half_long = car.sizes.streets.car.half_length(false);
    let half_wide = car.sizes.streets.car.half_width(false);
    let seconds = 2.0;
    lane.speed = tuning::CAR_STRIKE_MIN_SPEED * 0.5;
    let reaches = lane.speed * seconds;
    assert!(reaches < half_long - 2.0, "{reaches} {half_long}");
    let beside = |ahead: f64, across: f64| lane.place + Vec2::new(ahead, -across);
    assert!(!car.sounds_it(&lane, beside(half_long - 2.0, half_wide + 4.0), seconds));
    assert!(car.sounds_it(&lane, beside(reaches - 1.0, half_wide + 4.0), seconds));
    car.speeding_up = true;
    assert!(!car.sounds_it(&lane, beside(half_long - 2.0, half_wide + 4.0), seconds));
    // In its path it counts the way it covers speeding up, from its nose.
    assert!(car.sounds_it(&lane, beside(half_long - 2.0, 0.0), seconds));
}
