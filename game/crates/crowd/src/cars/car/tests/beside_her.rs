//! What she means to the way a car drives: the way it lays, what it asks of it, how it keeps over, and its horn.

use super::super::super::turn::CarTurn;
use super::super::her::travel_speeding_up;
use super::lent::{Lent, Round, Says};
use super::*;
use crate::cars::tests::bare_streets;
use base::crowd_numbers::{CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT};
use base::vehicle_touch::SEES_HER_COME;
use base::{HerGround, Rect};
use facts::DrivenWay;
use ports::{Brakes, HerCrossing, HerOnTheStreet, PastHerAnswer};

fn lane_of(lane: &LaneNow) -> LaneOfATurn {
    LaneOfATurn {
        runs_up: lane.runs_up,
        corridor: lane.corridor,
        lane: lane.lane,
        direction: lane.direction,
    }
}

fn car_up() -> Car {
    let mut car = car();
    car.run_along(true);
    car
}

fn her_at(at: Vec2, crossings: Vec<HerCrossing>) -> HerOnTheStreet {
    HerOnTheStreet {
        ground: HerGround::new(at),
        going: Vec2::ZERO,
        crossings,
        horn_seconds: 2.0,
    }
}

/// A half turn in the street that begins 60 px on, the car committed to it.
fn turning_round(car: &mut Car, lane: &mut LaneNow) -> CarTurn {
    let at = lane.along() + 60.0;
    let lays = car.sizes.streets.lays();
    let turn = lays.about_face(lane_of(lane), lane.across(), at, None);
    committed(car, lane, &turn);
    turn
}

/// A turn into the right arm of the junction ahead.
fn turning_off(car: &mut Car, lane: &mut LaneNow) -> CarTurn {
    let lays = car.sizes.streets.lays();
    let turn = lays.into_an_arm(lane_of(lane), lane.across(), 4, 1.0);
    committed(car, lane, &turn);
    turn
}

fn committed(car: &mut Car, lane: &mut LaneNow, turn: &CarTurn) {
    lane.turn = Some(turn.now());
    lane.run_up = turn.entry_along() - lane.along();
    car.turn = Some(turn.clone());
}

/// px from where the way begins to each end of its pieces: the first place, the last place and the way's length.
fn ends(way: &DrivenWay) -> (Vec2, Vec2, f64) {
    let pieces = way.pieces();
    let (first, last) = (&pieces[0], &pieces[pieces.len() - 1]);
    (first.place(0.0), last.place(last.length()), way.length())
}

#[test]
fn a_car_that_speeds_up_covers_the_way_it_speeds_up_over_and_then_its_own_speed() {
    for (seconds, speed, own, covers) in [
        (0.5, 50.0, 150.0, 43.75),
        (1.0, 50.0, 150.0, 20_000.0 / 300.0 + 50.0),
        (2.0, 200.0, 150.0, 400.0),
    ] {
        let found = travel_speeding_up(seconds, speed, own);
        assert!((found - covers).abs() < 1e-9, "{found} of {covers}");
    }
}

#[test]
fn its_way_is_straight_on_as_far_as_it_asks_from_as_far_over_as_it_keeps() {
    let mut car = car_up();
    let lane = lane(true, 700.0, 1.0);
    let straight = car.sizes.straight_ahead.at(true);
    let way = car.its_way(&lane);
    let (from, to, length) = ends(&way);
    assert_eq!(from, lane.place);
    assert_eq!(to, lane.place + Vec2::DOWN * straight);
    assert!((length - straight).abs() < 0.01, "{length}");
    // From where it first looks for a junction it comes past her who waits beyond that.
    let past_the_box = tuning::CAR_JUNCTION_SIGHT + car.sizes.crossing(true).width_px();
    let its_nose_comes = straight - car.sizes.nose.at(true) - past_the_box;
    assert!((its_nose_comes - base::crowd_numbers::CAR_ZEBRA_WAIT_RADIUS).abs() < 0.01);
    assert!(!way.is_turning_onto(true) && !way.is_turning_onto(false));
    (car.berth.over, car.berth.keeps) = (4.0, 4.0);
    let turned_in = LaneNow {
        has_just_turned_in: true,
        ..lane.clone()
    };
    let way = car.its_way(&turned_in);
    // Where it is, is as far over as it keeps: the way is laid from there.
    assert_eq!(ends(&way).0, lane.place);
    assert_eq!(ends(&way).1, lane.place + Vec2::DOWN * straight);
    assert_eq!(way.pieces()[0].heading(), Vec2::DOWN);
    assert!(way.is_turning_onto(true));
}

#[test]
fn its_way_round_a_corner_is_its_straight_its_arc_and_the_lane_it_lands_in() {
    let mut car = car_up();
    let mut lane = lane(true, 500.0, 1.0);
    let turn = turning_off(&mut car, &mut lane);
    lane.run_up = 100.0;
    lane.place = Vec2::new(lane.center, turn.entry_along() - lane.run_up);
    (car.berth.over, car.berth.keeps) = (0.0, 4.0);
    let side = car.curb_side(&lane);
    let way = car.its_way(&lane);
    let turn = car.turn.clone().expect("it turns yet");
    // The arc begins as far over as the car will be by then.
    let begins = lane.center - side * car.berth.over_after(lane.run_up);
    assert!(car.berth.over_after(lane.run_up) > 1.0);
    assert!((turn.point_at(0.0).x() - begins).abs() < 0.01);
    assert!(car.turn_is_news);
    let (from, to, length) = ends(&way);
    assert_eq!(from, lane.place);
    let past = turn.landing_heading() * tuning::CAR_ZEBRA_SIGHT;
    assert!(to.distance_to(turn.lands_at() + past) < 0.01, "{to:?}");
    let whole = lane.run_up + turn.length() + tuning::CAR_ZEBRA_SIGHT;
    assert!((length - whole).abs() < 6.0, "{length} of {whole}");
    assert!(way.is_turning_onto(false) && !way.is_turning_onto(true));
    // Half round its arc, its way is the rest of it.
    lane.run_up = 0.0;
    let half = turn.length() * 0.5;
    car.turn.as_mut().expect("it turns").is_at(half);
    let way = car.its_way(&lane);
    let (from, _, length) = ends(&way);
    assert!(from.distance_to(turn.point_at(half)) < 0.01, "{from:?}");
    let rest = half + tuning::CAR_ZEBRA_SIGHT;
    assert!((length - rest).abs() < 6.0, "{length} of {rest}");
    assert!(way.pieces().len() > 3);
}

/// The ground it may drive over holds its whole body from here to the end of its way, and no more beside it.
#[test]
fn the_ground_before_it_holds_all_of_its_way() {
    let mut car = car_up();
    let mut lane = lane(true, 500.0, 1.0);
    let nose = car.nose();
    let straight = car.sizes.straight_ahead.at(true);
    let is_on = |ground: Rect, at: Vec2| ground.has_point(at);
    let ground = car.ground_ahead(&lane);
    for (along, across, holds) in [
        (-nose + 0.5, 0.0, true),
        (-nose - 0.5, 0.0, false),
        (straight + nose - 0.5, 0.0, true),
        (straight + nose + 0.5, 0.0, false),
        (100.0, nose - 0.5, true),
        (100.0, nose + 0.5, false),
    ] {
        let at = lane.place + Vec2::new(across, along);
        assert_eq!(is_on(ground, at), holds, "{along} {across}");
    }
    let turn = turning_off(&mut car, &mut lane);
    let ground = car.ground_ahead(&lane);
    let wide = nose + turn.length() * 0.5;
    let past = turn.lands_at() + turn.landing_heading() * tuning::CAR_ZEBRA_SIGHT;
    assert!(is_on(ground, past + turn.landing_heading() * (wide - 0.5)));
    assert!(!is_on(ground, past + turn.landing_heading() * (wide + 0.5)));
    assert!(is_on(ground, lane.place + Vec2::UP * (wide - 0.5)));
    assert!(!is_on(ground, lane.place + Vec2::UP * (wide + 0.5)));
    // Its straight is in it where that reaches further than the arc's end.
    lane.run_up = 2000.0;
    let ground = car.ground_ahead(&lane);
    assert!(is_on(ground, lane.place + Vec2::DOWN * 1999.0));
    // On the arc there is no straight left.
    lane.run_up = -500.0;
    let ground = car.ground_ahead(&lane);
    assert!(!is_on(ground, lane.place + Vec2::UP * (wide + 0.5)));
}

fn told(round: &mut Round, car: &mut Car, lane: &LaneNow, her: &HerOnTheStreet) -> PastHerAnswer {
    round.with(|streets| car.way_past(lane, streets, her))
}

fn says(of: PastHerAnswer, may_set_off: bool) -> Says {
    Says {
        may_set_off,
        of,
        ..Round::new(bare_streets()).says
    }
}

/// A crosswalk on the road `below` px on from the car, hers `after` seconds from now.
fn a_crosswalk_below(lane: &LaneNow, below: f64, hers_in: f64) -> HerCrossing {
    HerCrossing {
        ground: Rect::at(lane.place + Vec2::new(-16.0, below), Vec2::new(32.0, 32.0)),
        road_runs_up: true,
        hers_in,
        wants_to_cross: true,
        steps_out: false,
    }
}

#[test]
fn a_way_is_laid_and_asked_only_where_it_could_matter_to_her() {
    let mut car = car_up();
    let mut lane = lane(true, 500.0, 1.0);
    lane.speed = 0.0;
    let mut round = Round::new(bare_streets());
    let paced = PastHerAnswer {
        pace: 40.0,
        ..PastHerAnswer::NOTHING
    };
    // Nowhere near: nothing is asked, and it keeps over for her no more.
    round.says = says(paced, true);
    car.over_for_her = 3.0;
    let far = her_at(lane.place + Vec2::new(2000.0, 0.0), Vec::new());
    assert_eq!(
        told(&mut round, &mut car, &lane, &far),
        PastHerAnswer::NOTHING
    );
    assert_eq!(car.over_for_her, 0.0);
    assert!(round.says.ways.borrow().is_empty());
    // A crosswalk that is hers on its way: asked, with how it brakes. One that never is hers: not.
    let near = lane.place + Vec2::new(0.0, straight_of(&car) + 40.0);
    for (hers_in, asked) in [(0.0, 1), (f64::INFINITY, 0)] {
        round.says = says(paced, true);
        let crosswalk = a_crosswalk_below(&lane, 100.0, hers_in);
        let her = her_at(near, vec![crosswalk]);
        let answer = told(&mut round, &mut car, &lane, &her);
        let ways = round.says.ways.borrow();
        assert_eq!(ways.len(), asked, "{hers_in}");
        assert_eq!(answer.pace == 40.0, asked == 1);
        if asked == 1 {
            let brakes = Brakes::Braking {
                hard: tuning::CAR_BRAKE,
                gently: CAR_ZEBRA_APPROACH_BRAKE,
                crawl: CRAWLS_AT,
            };
            assert_eq!(ways[0], (format!("{brakes:?}"), 1));
        }
        assert!(round.says.reaches.borrow().is_empty(), "she is past it");
    }
    // One that stands behind a car that stands drives over nothing past it.
    round.says = says(paced, true);
    (lane.gap_ahead, lane.leader_speed) = (60.0, 0.0);
    let crosswalk = a_crosswalk_below(&lane, 150.0, 0.0);
    let her = her_at(lane.place + Vec2::DOWN * 130.0, vec![crosswalk]);
    assert_eq!(
        told(&mut round, &mut car, &lane, &her),
        PastHerAnswer::BEHIND_ONE_THAT_STANDS
    );
    // Behind one that drives, its way is its own.
    lane.leader_speed = 50.0;
    told(&mut round, &mut car, &lane, &her);
    assert_eq!(round.says.ways.borrow().len(), 1);
}

fn straight_of(car: &Car) -> f64 {
    car.sizes.straight_ahead.at(true)
}

/// Whether it may set off is asked for as far as it would come speeding up, in her street's horn; one that already speeds
/// up is asked again, for the time it sees her come, only until it has come to its speed.
#[test]
fn it_asks_whether_it_may_set_off_as_far_as_it_would_come() {
    let mut car = car_up();
    let mut lane = lane(true, 500.0, 1.0);
    (lane.speed, lane.cruise) = (30.0, 150.0);
    let at = lane.place + Vec2::DOWN * 60.0;
    let paced = PastHerAnswer {
        pace: 40.0,
        ..PastHerAnswer::NOTHING
    };
    for (speeding_up, begun, seconds) in [
        (false, false, Some(2.0)),
        (true, true, Some(SEES_HER_COME)),
        (true, false, None),
    ] {
        (car.speeding_up, car.has_only_begun) = (speeding_up, begun);
        let mut round = Round::new(bare_streets());
        round.says = says(paced, false);
        let answer = told(&mut round, &mut car, &lane, &her_at(at, Vec::new()));
        let reaches: Vec<f64> = seconds
            .map(|seconds| travel_speeding_up(seconds, 30.0, 150.0))
            .into_iter()
            .collect();
        assert_eq!(
            *round.says.reaches.borrow(),
            reaches,
            "{speeding_up} {begun}"
        );
        if seconds.is_some() {
            assert!(!answer.may_set_off);
        }
    }
    // One whose way gives it no pace at all stands whatever else is asked.
    (car.speeding_up, car.has_only_begun) = (false, false);
    let mut round = Round::new(bare_streets());
    round.says = says(
        PastHerAnswer {
            pace: 0.0,
            ..PastHerAnswer::NOTHING
        },
        false,
    );
    told(&mut round, &mut car, &lane, &her_at(at, Vec::new()));
    assert!(round.says.reaches.borrow().is_empty());
}

/// It asks what keeps it clear of somebody at the curb along the lane it drives in, and along the one it turns into until
/// its arc has begun; the turn then ends that far over, where the road takes it.
#[test]
fn it_keeps_over_along_its_lane_and_the_one_it_turns_into() {
    let mut car = car_up();
    let mut lane = lane(true, 500.0, 1.0);
    let mut round = Round::new(bare_streets());
    round.says.over = 5.0;
    let her = HerOnTheStreet {
        going: Vec2::RIGHT,
        ..her_at(lane.place + Vec2::DOWN * 60.0, Vec::new())
    };
    told(&mut round, &mut car, &lane, &her);
    let asked = round.says.curbs.borrow().clone();
    assert_eq!(asked.len(), 1);
    let own = car.sizes.street(true).lane(lane.lane).expect("its lane");
    assert_eq!(asked[0].lane, own);
    assert_eq!((asked[0].line, asked[0].at), (lane.center, lane.place));
    assert_eq!(
        (asked[0].heading, asked[0].going),
        (Vec2::DOWN, Vec2::RIGHT)
    );
    assert_eq!(asked[0].runs, straight_of(&car));
    assert_eq!((car.over_for_her, car.berth.keeps), (5.0, 5.0));
    assert!(!car.turn_is_news);

    let turn = turning_off(&mut car, &mut lane);
    round.says.curbs.borrow_mut().clear();
    told(&mut round, &mut car, &lane, &her);
    let asked = round.says.curbs.borrow().clone();
    assert_eq!(asked.len(), 2);
    assert_eq!(asked[0].runs, lane.run_up);
    let exit = turn.exit();
    let street = car.sizes.street(exit.runs_up);
    let center = CrowdLanes::lane_center(street, exit.corridor, exit.lane);
    assert_eq!((asked[1].line, asked[1].at), (center, turn.lands_at()));
    assert_eq!(asked[1].heading, turn.landing_heading());
    assert_eq!(asked[1].runs, tuning::CAR_ZEBRA_SIGHT);
    let side = street.lane(exit.lane).expect("a lane").curb_side();
    let landed = car.turn.as_ref().expect("it turns");
    assert!((landed.off_its_line() + side * 5.0).abs() < 1e-9);
    let further = (landed.entry_along() - turn.entry_along()) * lane.direction;
    assert!(further.abs() > 1.0);
    assert!((lane.run_up + car.run_up_grew - (lane.run_up + further)).abs() < 1e-9);
    assert!(car.turn_is_news);

    // On its arc it asks about that lane no more.
    round.says.curbs.borrow_mut().clear();
    (lane.run_up, car.run_up_grew) = (0.0, 0.0);
    told(&mut round, &mut car, &lane, &her);
    let asked = round.says.curbs.borrow().clone();
    assert_eq!((asked.len(), asked[0].runs), (1, 0.0));
}

/// The body is told where its turn ends now and how long the straight before it has become, so the car brakes for the arc
/// over that straight and not over the old one. It asks again from the new end, and an answer that is still the same
/// changes nothing.
#[test]
fn it_brakes_for_the_arc_over_the_straight_its_new_end_leaves_it() {
    let mut car = car_up();
    // 40 px before its arc, where its speed goes by how far that is.
    let far = turning_off(&mut car, &mut lane(true, 500.0, 1.0));
    let mut lane = lane(true, far.entry_along() - 40.0, 1.0);
    let turn = turning_off(&mut car, &mut lane);
    let was = lane.run_up;
    let her = her_at(lane.place + Vec2::DOWN * 60.0, Vec::new());
    let mut round = Round::new(bare_streets());
    round.says.over = 5.0;
    let mut body = Lent::new(lane);
    round.with(|streets| car.go_past_her(&mut body, streets, &her));
    let ends = car.turn.as_ref().expect("it turns").lands_at();
    assert_ne!(ends, turn.lands_at());
    assert_eq!(body.lane.turn.expect("it turns").exit, ends);
    let straight = body.lane.run_up;
    assert!((straight - was).abs() > 1.0, "{straight} of {was}");
    assert_eq!(car.run_up_grew, 0.0);

    round.with(|streets| car.give_way(&mut body, streets, 1.0 / 60.0));
    let arc = tuning::CAR_TURN_SPEED * tuning::CAR_TURN_SPEED;
    let wanted = (arc + 2.0 * CAR_ZEBRA_APPROACH_BRAKE * straight).sqrt();
    assert!(wanted < body.lane.cruise);
    assert_eq!(body.wanted, Some(wanted));

    round.says.curbs.borrow_mut().clear();
    round.with(|streets| car.go_past_her(&mut body, streets, &her));
    assert_eq!(round.says.curbs.borrow()[1].at, ends);
    assert_eq!(body.lane.run_up, straight);
    assert_eq!(body.lane.turn.expect("it turns").exit, ends);
}

#[test]
fn a_turn_stays_as_it_was_where_the_road_does_not_take_it_further_over() {
    let her = her_at(Vec2::new(0.0, 0.0), Vec::new());
    // Over the curb of the street it joins, and with no straight left to take the change up in.
    for (over, straight) in [(60.0, f64::INFINITY), (5.0, 0.5), (-5.0, 0.5)] {
        let mut car = car_up();
        let mut lane = lane(true, 500.0, 1.0);
        let turn = turning_off(&mut car, &mut lane);
        lane.run_up = lane.run_up.min(straight);
        let mut round = Round::new(bare_streets());
        round.says.over = over;
        let her = HerOnTheStreet {
            ground: HerGround::new(lane.place + Vec2::DOWN * 40.0),
            ..her.clone()
        };
        told(&mut round, &mut car, &lane, &her);
        let landed = car.turn.as_ref().expect("it turns");
        let further = (landed.entry_along() - turn.entry_along()) * lane.direction;
        assert!(car.turn_is_news);
        if over == 60.0 {
            assert_eq!((landed.off_its_line(), further), (0.0, 0.0));
        } else {
            assert!(further >= 0.0, "{over}: {further}");
            assert!((car.run_up_grew - further).abs() < 1e-9);
        }
    }
}

/// Before a half turn in the street it waits a px short of where the arc begins; on it, it goes no further than short of
/// where it would come over her, and one that stands against her stays.
#[test]
fn a_half_turn_goes_only_as_far_as_it_stays_off_her() {
    let mut car = car_up();
    let mut lane = lane(true, 500.0, 1.0);
    let turn = turning_round(&mut car, &mut lane);
    let she = |at: Vec2, going: Vec2| {
        Some(SheIs {
            ground: HerGround::new(at),
            going,
        })
    };
    let length = turn.length();
    let middle = turn.point_at(length * 0.5);
    let beyond = middle + Vec2::DOWN * 60.0;
    car.her = she(beyond, Vec2::ZERO);
    assert_eq!(car.room_to_turn_round_beside_her(&lane), f64::INFINITY);
    // Walking toward it from there, she will be where it turns.
    car.her = she(beyond, Vec2::UP * 90.0);
    assert!(car.would_turn_into_her(&turn));
    assert_eq!(car.room_to_turn_round_beside_her(&lane), lane.run_up - 1.0);
    // On its arc: how far it may go grows as she is further round.
    lane.run_up = 0.0;
    car.turn.as_mut().expect("it turns").is_at(1.0);
    let rooms = [0.4, 0.7].map(|share| {
        car.her = she(turn.point_at(length * share), Vec2::ZERO);
        car.room_to_turn_round_beside_her(&lane)
    });
    assert!(rooms[0] < rooms[1] && rooms[1] < length, "{rooms:?}");
    let every = DrivenWay::PLACES_EVERY;
    assert!(rooms.iter().all(|room| room % every == 0.0), "{rooms:?}");
    car.turn.as_mut().expect("it turns").is_at(length * 0.4);
    car.her = she(turn.point_at(length * 0.4), Vec2::ZERO);
    lane.speed = 0.0;
    assert_eq!(car.room_to_turn_round_beside_her(&lane), 0.0);
    lane.speed = 60.0;
    car.has_only_begun = true;
    assert_eq!(car.room_to_turn_round_beside_her(&lane), 0.0);
    // One that drives goes on where only that takes it away from her.
    car.has_only_begun = false;
    car.her = she(turn.point_at(0.0) + Vec2::UP * 20.0, Vec2::ZERO);
    assert_eq!(car.room_to_turn_round_beside_her(&lane), f64::INFINITY);
}

/// Its horn: by how far its way goes before a band twice its width covers her; and for one that stands for her, after a
/// horn's length, on and off.
#[test]
fn its_horn_covers_a_band_and_sounds_again_while_it_stands_for_her() {
    let mut car = car_up();
    let mut lane = lane(true, 500.0, 1.0);
    let half_wide = car.sizes.streets.car.half_width(true);
    let beside = lane.place + Vec2::new(half_wide * 1.8, 100.0);
    assert!(car.sounds_it(&lane, beside, 2.0));
    assert!(!car.sounds_it(&lane, beside + Vec2::RIGHT * half_wide * 0.4, 2.0));
    lane.speed = 0.0;
    lane.cruise = 0.0;
    let far = lane.place + Vec2::DOWN * 100.0;
    for (stood, sounds) in [
        (0.0, false),
        (1.5, false),
        (2.5, true),
        (4.5, false),
        (6.5, true),
    ] {
        car.stood_for_her = stood;
        assert_eq!(car.sounds_it(&lane, far, 2.0), sounds, "{stood}");
    }
}

/// A half turn in the street is not begun while she stands where it goes, and is once she is gone.
#[test]
fn no_half_turn_is_begun_over_her() {
    let mut car = car_up();
    let mut round = Round::new(bare_streets());
    let mut body = Lent::new(lane(true, 700.0, 1.0));
    let at = body.lane.along() + 60.0;
    let entry = lane_of(&body.lane);
    let across = body.lane.across();
    let lays = car.sizes.streets.lays();
    let turn = lays.about_face(entry, across, at, None);
    let which = TurnCandidate::StreetAboutFace;
    for (off, is_begun) in [(0.0, false), (400.0, true)] {
        car.her = Some(SheIs {
            ground: HerGround::new(turn.point_at(turn.length() * 0.5) + Vec2::DOWN * off),
            going: Vec2::ZERO,
        });
        let begins =
            round.with(|streets| car.try_to_face_about(&mut body, streets, which, at, None));
        assert_eq!(begins, is_begun, "she is {off} px on");
        assert_eq!(
            car.refusals[which as usize] == TurnRefusal::SheIsThere,
            !is_begun
        );
    }
}
