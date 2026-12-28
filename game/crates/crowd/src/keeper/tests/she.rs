//! What passes between her and the crowd: who makes way for her, whom she walks into, which car she hears and which are
//! told of her. The walkers and cars are the crowd's own, since what the keeper says to one is seen in what he then does.

use super::*;
use facts::DrivenWay;
use ports::{BerthAsk, Brakes, HerCrossing, HerOnTheStreet, PastHerAnswer, SourceId};
use std::cell::RefCell;

const STEP: f64 = 1.0 / 60.0;
const WALK: f64 = 124.0;

/// How far somebody who walks right at 60 px a second comes in half a second, who met her in the first step: she so far
/// from him, going so.
fn gets_on(her: Option<(Vec2, Vec2)>) -> Vec2 {
    let mut street = Street::new();
    let from = street.in_a_lane(false);
    let him = street.stands(false, from, Vec2::RIGHT, 60.0);
    if let Some((off, going)) = her {
        let mut her = HerNow::standing(from + off, going.normalized());
        her.velocity = going;
        street.step_her(&her);
    }
    street.goes_on(30);
    street.now(him).place - from
}

impl Street {
    pub(super) fn goes_on(&mut self, steps: u32) {
        self.focus.get_or_insert(self.keeper.bodies[0].now().place);
        for _ in 0..steps {
            let (mut orders, mut told) = (Vec::new(), Vec::new());
            let keeper = &mut self.keeper;
            keeper.step(&mut around!(self), None, STEP, &mut orders, &mut told);
        }
    }
    pub(super) fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
    pub(super) fn gives(&self, line: usize, at: Vec2) -> f64 {
        let source = SourceId::Crowd(self.now(line).id);
        let all = ports::ExcitementSources::sources_at(&self.keeper, &self.city(), at);
        all.iter()
            .find(|one| one.0 == source)
            .map_or(0.0, |one| one.1)
    }
}

#[test]
fn who_is_in_her_way_makes_way_and_nobody_else() {
    let alone = gets_on(None);
    let coming = |x: f64, y: f64| gets_on(Some((Vec2::new(x, y), Vec2::LEFT * WALK)));
    let aside = coming(100.0, -25.0);
    assert!(aside.y() > alone.y() + 8.0, "away from her line: {aside:?}");
    let hurries = coming(100.0, -5.0);
    assert!(
        hurries.x() > alone.x() + 2.0,
        "on her line he goes on: {hurries:?}"
    );
    assert_eq!(coming(-20.0, -20.0), alone, "she is by");
    assert_eq!(coming(100.0, -40.0), alone, "her line is wide of him");
    let far = tuning::CROWD_YIELD_DISTANCE + 5.0;
    assert_eq!(coming(far, -5.0), alone, "she is too far off to be seen");
    let stands = |pace: f64| gets_on(Some((Vec2::new(40.0, -25.0), Vec2::LEFT * pace)));
    assert_eq!(
        stands(tuning::IDLE_SPEED_THRESHOLD),
        alone,
        "she does not come"
    );
    assert_ne!(stands(tuning::IDLE_SPEED_THRESHOLD + 1.0), alone);
}

/// Where they will be counts, and not where they are: she comes down across his way.
#[test]
fn who_would_meet_her_further_on_waits() {
    let crosses = gets_on(Some((Vec2::new(24.0, -50.0), Vec2::DOWN * WALK)));
    assert!(crosses.x() < gets_on(None).x() - 2.0, "{crosses:?}");
}

#[test]
fn who_is_walked_into_takes_the_larger_share_and_goes_on_aside() {
    let mut street = Street::new();
    let from = street.in_a_lane(false);
    let him = street.stands(false, from, Vec2::RIGHT, 60.0);
    let here = from + Vec2::new(0.0, -9.0);
    let before = street.gives(him, here);
    street.step_her(&HerNow::standing(here, Vec2::UP));
    let pushed = street.now(him).place.y() - from.y();
    let overlap = tuning::BUMP_CLEAR_RADIUS - 9.0;
    assert!(
        pushed > overlap * 0.5 && pushed < overlap,
        "he took {pushed}"
    );
    assert!(street.gives(him, here) > before, "her baby hears it");
    street.goes_on(30);
    let aside = street.now(him).place.y() - from.y();
    assert!(aside > pushed + 5.0, "he steps on aside: {aside}");
}

/// One touch is told once, and the next one is another once they have been apart: a little way, or out of all reach.
#[test]
fn a_touch_ends_once_they_are_apart() {
    for apart in [40.0, 400.0] {
        let mut street = Street::new();
        let from = street.in_a_lane(false);
        let him = street.stands(false, from, Vec2::RIGHT, 60.0);
        let bumps = |street: &mut Street, off: f64| {
            let here = street.now(him).place - Vec2::new(0.0, off);
            street.step_her(&HerNow::standing(here, Vec2::UP)).1.len()
        };
        let told = [5.0, 5.0, apart, 5.0].map(|off| bumps(&mut street, off));
        assert_eq!(told, [1, 0, 0, 1], "{apart} px apart");
    }
}

#[test]
fn she_is_shoved_as_hard_by_one_as_by_two() {
    let mut street = Street::new();
    let from = street.in_a_lane(false);
    for _ in 0..2 {
        street.stands(false, from, Vec2::RIGHT, 60.0);
    }
    let here = from + Vec2::new(0.0, -9.0);
    let (orders, _) = street.step_her(&HerNow::standing(here, Vec2::UP));
    let shove = Vec2::UP * Keeper::BUMP_SHOVE_SPEED;
    assert!(orders.contains(&HerOrder::Shove(shove)));
}

#[test]
fn the_car_that_strikes_her_ends_the_step_and_strikes_once() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let car = street.stands(true, at, Vec2::RIGHT, 150.0);
    let her = HerNow::standing(at + Vec2::new(20.0, 0.0), Vec2::UP);
    // Somebody walked into her in the same step, who shoves her in any other.
    let there = her.place + Vec2::new(3.0, 0.0);
    let him = street.spy(CrowdId::Walker(WalkerId(9)), there, Vec2::LEFT);
    street.add(him);
    let before = street.all_given(her.place);
    let (orders, told) = street.step_her(&her);
    let ends = [
        Told::CarStruck(before),
        Told::HardFail(Keeper::CAR_STRIKE.to_owned()),
    ];
    assert!(told.ends_with(&ends), "{told:?}");
    assert_eq!(
        orders,
        [],
        "nothing is left to warn of, and nobody shoves her"
    );
    let (orders, told) = street.step_her(&her);
    assert!(
        orders
            .iter()
            .any(|order| matches!(order, HerOrder::Shove(_)))
    );
    assert!(!told.iter().any(|told| matches!(told, Told::HardFail(_))));
    assert_eq!(
        street.keeper.car_that_struck_her().map(CrowdId::Car),
        Some(street.now(car).id)
    );
}

#[test]
fn a_car_that_comes_sounds_its_horn_and_she_is_warned_until_she_is_off_the_road() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let car = street.stands(true, at, Vec2::RIGHT, 150.0);
    let here = at + Vec2::new(90.0, 0.0);
    let her = HerNow::standing(here, Vec2::UP);
    let nobody = street.step_her(&HerNow::standing(at + Vec2::new(-400.0, 0.0), Vec2::UP));
    assert_eq!(nobody, (vec![], vec![]), "it drives away from her");
    let before = street.gives(car, here);
    street
        .keeper
        .tell_the_cars_of_her(&mut around!(street), &her, STEP);
    let warned = HerOrder::Warn(Alert::Soon, Keeper::CAR_WARNING_HOLD, AlertSource::Crowd);
    let (orders, told) = street.step_her(&her);
    assert_eq!(
        (orders, told),
        (vec![warned.clone()], vec![Told::CarNearMiss(here, before)])
    );
    assert!(street.gives(car, here) > before, "her baby hears the horn");
    let again = street.step_her(&her);
    assert_eq!(again, (vec![warned], vec![]), "one horn is told once");
    let sidewalk = street.in_a_lane(false);
    let (orders, _) = street.step_her(&HerNow::standing(sidewalk, Vec2::UP));
    assert_eq!(orders, [HerOrder::StandDown(AlertSource::Crowd)]);
}

/// Answers that every car stands for her, and writes down where each stood that was asked for.
#[derive(Default)]
struct Asked(Rc<RefCell<Vec<Vec2>>>);

impl PastHer for Asked {
    fn of(
        &self,
        way: &DrivenWay,
        _: Brakes,
        _: &HerOnTheStreet,
        _: &[HerCrossing],
    ) -> PastHerAnswer {
        self.0.borrow_mut().push(way.pieces()[0].place(0.0));
        PastHerAnswer {
            is_worked_out: true,
            ..PastHerAnswer::NOTHING
        }
    }
    fn may_set_off(&self, _: &DrivenWay, _: &HerOnTheStreet, _: f64) -> bool {
        true
    }
    fn berth_beside(&self, _: &BerthAsk) -> f64 {
        0.0
    }
}

/// Which of the cars were asked for in each of so many steps, `drive` of them driving and the others standing.
fn asked_for(drive: usize, stand: usize, steps: usize) -> Vec<Vec<usize>> {
    let mut street = Street::new();
    let asked = Asked::default();
    let places = Rc::clone(&asked.0);
    street.past_her = Box::new(asked);
    let at = street.in_a_lane(true);
    let lanes = street.map.lattice().across();
    let back = CrowdLanes::lane_center(lanes, 4, CrowdLanes::road_lane(lanes, -1.0));
    // They come from both sides, every second one from the right in the other lane.
    let of = |number: usize| {
        let off = 60.0 + 120.0 * (number / 2) as f64;
        if number.is_multiple_of(2) {
            at - Vec2::new(off, 0.0)
        } else {
            Vec2::new(at.x() + off, back)
        }
    };
    for number in 0..drive + stand {
        let way = if number.is_multiple_of(2) {
            Vec2::RIGHT
        } else {
            Vec2::LEFT
        };
        let line = street.stands(true, of(number), way, 130.0);
        if number >= drive {
            // The one thing that brings a car to a stand at once.
            street.keeper.bodies[line].be_crashed_into();
        }
    }
    let mut her = HerNow::standing(Vec2::new(at.x(), (at.y() + back) * 0.5), Vec2::UP);
    her.velocity = Vec2::UP * WALK;
    let step = |_| {
        places.borrow_mut().clear();
        street
            .keeper
            .tell_the_cars_of_her(&mut around!(street), &her, STEP);
        let places = places.borrow();
        let all = 0..drive + stand;
        all.filter(|&number| {
            places
                .iter()
                .any(|place| place.distance_to(of(number)) < 1.0)
        })
        .collect()
    };
    (0..steps).map(step).collect()
}

#[test]
fn every_driving_car_is_told_of_her_and_the_standing_ones_in_turns() {
    let most = Keeper::MOST_ASKED as usize;
    let turns = asked_for(0, most + 2, 3);
    assert!(turns.iter().all(|asked| asked.len() == most), "{turns:?}");
    for car in 0..most + 2 {
        assert!(
            turns[..2].iter().any(|asked| asked.contains(&car)),
            "{turns:?}"
        );
    }
    let turns = asked_for(most + 1, 2, 2);
    let standing: Vec<usize> = turns
        .iter()
        .map(|asked| asked.iter().filter(|car| **car > most).count())
        .collect();
    assert_eq!(standing, [1, 1], "one of them each step: {turns:?}");
    assert!(
        turns
            .iter()
            .all(|asked| (0..=most).all(|car| asked.contains(&car)))
    );
}

#[test]
fn a_car_she_has_left_behind_knows_nothing_of_her() {
    let mut street = Street::new();
    street.past_her = Box::new(Asked::default());
    let at = street.in_a_lane(true);
    let car = street.stands(true, at, Vec2::RIGHT, 130.0);
    let mut her = HerNow::standing(at + Vec2::new(60.0, 0.0), Vec2::UP);
    street
        .keeper
        .tell_the_cars_of_her(&mut around!(street), &her, STEP);
    assert!(street.keeper.bodies[car].past_her().is_worked_out);
    her.place = at + Vec2::new(3000.0, 0.0);
    street
        .keeper
        .tell_the_cars_of_her(&mut around!(street), &her, STEP);
    assert!(!street.keeper.bodies[car].past_her().is_worked_out);
}

/// Seconds from the horn to the strike of one car that drives at `speed` the `way` of its lane at her, who stands
/// `along` its street in that lane; `None` where it never sounds or never strikes. It starts further off than the
/// longest horn reaches, so the first of it is heard.
/// The street is a new one for each: a day is struck once.
fn warning_of_a_car(
    mut street: Street,
    vertical: bool,
    way: f64,
    along: f64,
    speed: f64,
) -> Option<f64> {
    let lattice = street.map.lattice();
    let road = if vertical {
        lattice.up()
    } else {
        lattice.across()
    };
    let line = CrowdLanes::lane_center(road, 3, CrowdLanes::road_lane(road, way));
    let her = if vertical {
        Vec2::new(line, along)
    } else {
        Vec2::new(along, line)
    };
    let heading = (if vertical { Vec2::DOWN } else { Vec2::RIGHT }) * way;
    let from = her - heading * (tuning::car_horn_watch(lattice.widest_road_px()) + 60.0);
    street.stands(true, from, heading, speed);
    street.focus = Some(her);
    let her = HerNow::standing(her, Vec2::UP);
    let mut horn = None;
    for tick in 0..480 {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        let keeper = &mut street.keeper;
        keeper.step(
            &mut around!(street),
            Some(&her),
            STEP,
            &mut orders,
            &mut told,
        );
        for told in told {
            match told {
                Told::CarNearMiss(..) => horn = horn.or(Some(tick)),
                Told::HardFail(_) => {
                    return horn.map(|horn| f64::from(tick - horn) * STEP);
                }
                _ => {}
            }
        }
    }
    None
}

/// The fairness the road owes: a driven car warns her at least as long before it strikes as she needs to walk the
/// road, at the slowest and the fastest a car goes, both ways of both kinds of street.
#[test]
fn a_driven_car_warns_her_long_enough_to_leave_the_road() {
    let lattice = bare_streets().0;
    for vertical in [false, true] {
        let (road, cross) = if vertical {
            (lattice.up().road_px(), lattice.across())
        } else {
            (lattice.across().road_px(), lattice.up())
        };
        let mid_block = (cross.middle_px(3) + cross.middle_px(4)) * 0.5;
        for way in [1.0, -1.0] {
            for speed in [tuning::CAR_SPEED.x(), tuning::CAR_SPEED.y()] {
                let warned = warning_of_a_car(Street::new(), vertical, way, mid_block, speed)
                    .expect("it sounds its horn and strikes");
                let needs = tuning::required_horn_time(road);
                assert!(
                    warned >= needs,
                    "{vertical} {way} {speed}: {warned} < {needs}"
                );
            }
        }
    }
}

/// In a junction box she has the wider road's warning, whichever street the car is on: driven across at her in the
/// middle of the box of the main road, its lights out, where a car owes her its horn alone.
#[test]
fn a_car_driven_into_a_box_warns_for_the_wider_road() {
    let mut street = Street::on_a_main_road(3);
    street.lights.use_power(false);
    let lattice = street.map.lattice();
    let widest = lattice.up().road_px();
    assert!(widest > lattice.across().road_px());
    let in_the_box = lattice.up().middle_px(3);
    let warned = warning_of_a_car(street, false, 1.0, in_the_box, tuning::CAR_SPEED.y())
        .expect("it sounds its horn and strikes");
    assert!(warned >= tuning::required_horn_time(widest), "{warned}");
}
