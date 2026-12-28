//! What the streaming brings into the world and takes out of it on a step is what asking every plan of the day would,
//! though it asks only the plans picked for the ground round her: a plan the pick has lost is an event she walks up
//! to and does not find. Carried from `tests/test_event_streaming.gd`, on the drawn street; most plans stand off its
//! ground, since what streams in here is told nothing of the ground.

use super::{Street, dressed};
use base::{Random, Vec2, tuning};
use facts::{EventPlan, PlanId};
use ports::{DaysPlans, EventsAtHand, LiveEvents};

/// The plans of the scattered day stand in a square this wide, in px.
const SPAN: f64 = 6000.0;
/// Rows that stand at a point, one of them a vehicle whose body is several tiles long, and last the one that walks a
/// route.
const ROWS: [&str; 5] = [
    "market_stall",
    "alley_robbery",
    "delivery_van",
    "cafe_tables",
    "cyclist",
];

fn somewhere(random: &mut Random) -> Vec2 {
    let x = random.randf_range(0.0, SPAN);
    Vec2::new(x, random.randf_range(0.0, SPAN))
}

fn toward(random: &mut Random) -> Vec2 {
    Vec2::from_angle(random.randf_range(0.0, std::f64::consts::TAU))
}

/// A plan of `row` at `at`; the one that walks goes east from there.
fn standing(street: &Street, row: &str, at: Vec2) -> EventPlan {
    let route = [at, at + Vec2::new(700.0, 0.0)];
    let path: &[Vec2] = if row == "cyclist" { &route } else { &[] };
    EventPlan::new(&street.row(row), at, path)
}

fn drawn(street: &Street, random: &mut Random, at: Vec2) -> EventPlan {
    let row = if random.randf() < 0.2 {
        ROWS[4]
    } else {
        ROWS[random.randi_range(0, 3) as usize]
    };
    standing(street, row, at)
}

/// Steps the manager with her at `at` and says how the world differs from what asking every plan gives. A plan not in
/// the world comes in once it is within the stream radius of her; one in it goes once it is past the radius and the
/// margin, unless it is kept there or she could be watching it; and those that come in one step come in the order of
/// the day's plans.
fn step_at(street: &mut Street, at: Vec2) -> Result<usize, String> {
    let ids: Vec<PlanId> = street.plans.ids().to_vec();
    let before: Vec<(bool, bool)> = ids
        .iter()
        .map(|&plan| {
            let watched = street
                .manager
                .living()
                .of_plan(plan)
                .and_then(|live| LiveEvents::now(street.manager.living(), live))
                .is_some_and(|now| now.place.distance_to(at) <= now.reach.out_of_sight);
            (street.plans.today(plan).is_in_the_world(), watched)
        })
        .collect();
    street.her_at(at);
    street.step(0.0);
    let mut last_new = None;
    let mut came_in = 0;
    for (&plan, &(was, watched)) in ids.iter().zip(&before) {
        let today = street.plans.today(plan);
        let distance = today.streaming_distance_from(street.plans.plan(plan), at);
        let mut expected = was;
        if distance.is_finite() {
            if !was {
                expected = distance <= tuning::EVENT_STREAM_RADIUS;
            } else if distance > tuning::EVENT_STREAM_RADIUS + tuning::EVENT_STREAM_HYSTERESIS
                && !today.is_kept_in_the_world()
                && !watched
            {
                expected = false;
            }
        }
        let live = street.manager.living().of_plan(plan);
        if today.is_in_the_world() != expected || live.is_some() != expected {
            return Err(format!(
                "plan {plan:?} ({}), {distance} px from her at {at:?}, is {}in the world",
                street.plans.plan(plan).row().id(),
                if expected { "not " } else { "" }
            ));
        }
        if expected && !was {
            let listed = LiveEvents::ids(street.manager.living());
            let place = listed.iter().position(|&one| Some(one) == live);
            if place <= last_new {
                return Err(format!("plan {plan:?} came in out of the day's order"));
            }
            last_new = place;
            came_in += 1;
        }
    }
    Ok(came_in)
}

#[test]
fn a_walk_among_plans_added_moved_and_spent_streams_what_asking_every_plan_would() {
    let mut street = Street::new(dressed::nothing);
    let mut random = Random::new(7);
    for _ in 0..150 {
        let at = somewhere(&mut random);
        let plan = drawn(&street, &mut random, at);
        street.plans.add(plan);
    }
    let mut at = Vec2::new(SPAN, SPAN) * 0.5;
    let mut heading = Vec2::new(1.0, 0.0);
    let mut streamed_in = 0;
    for tick in 0..3000 {
        if tick % 90 == 0 {
            heading = toward(&mut random);
        }
        // A walk, a run and now and then a jump: a door, a checkpoint's far side, a day begun again.
        at += heading * if tick % 600 < 400 { 2.0 } else { 3.8 };
        if tick % 400 == 399 {
            at = somewhere(&mut random);
        }
        if at.x() < 0.0 || at.y() < 0.0 || at.x() > SPAN || at.y() > SPAN {
            heading *= -1.0;
        }
        let out = toward(&mut random);
        let near = at + out * random.randf_range(0.0, tuning::EVENT_STREAM_RADIUS + 200.0);
        let count = street.plans.ids().len() as i64;
        let one = street.plans.ids()[random.randi_range(0, count - 1) as usize];
        if tick % 37 == 0 {
            let place = if tick % 74 == 0 {
                near
            } else {
                somewhere(&mut random)
            };
            let plan = drawn(&street, &mut random, place);
            street.plans.add(plan);
        }
        if tick % 23 == 0 && !street.plans.today(one).has_been_in_the_world() {
            // Stood somewhere else, as her walk's siting does, near her or far from her.
            let place = if tick % 46 == 0 {
                near
            } else {
                somewhere(&mut random)
            };
            let row = street.plans.plan(one).row().id().to_owned();
            let sited = standing(&street, &row, place);
            street.plans.stand_where(one, &sited);
            street.with(|manager, around| {
                manager.living_mut().move_the_body(&mut around.on(), one);
            });
        }
        if tick % 151 == 0 && !street.plans.today(one).is_in_the_world() {
            street.plans.today_mut(one).spend();
        }
        if tick % 211 == 0 && !street.plans.today(one).is_spent() {
            street.plans.today_mut(one).keep_in_the_world();
        }
        match step_at(&mut street, at) {
            Ok(came_in) => streamed_in += came_in,
            Err(wrong) => panic!("step {tick}: {wrong}"),
        }
    }
    assert!(streamed_in > 100, "the walk met plans: {streamed_in}");
}
