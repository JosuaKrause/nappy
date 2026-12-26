//! What the walk notes of a plan, over plain rows of the catalogue.

use super::*;

fn a_plan(id: &str, at: Vec2) -> EventPlan {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    EventPlan::new(&rows.by_id(id).expect("a row"), at, &[])
}

const HERE: Vec2 = Vec2::new(500.0, 700.0);

#[test]
fn a_plan_begins_its_day_as_dawn_left_it() {
    let mut plan = a_plan("busker", HERE);
    let fresh = PlanToday::of(&plan);
    assert!(!fresh.is_silenced() && !fresh.is_spent() && !fresh.has_been_in_the_world());
    assert_eq!(fresh.saved().age(), 0.0);
    plan.silence_from_dawn();
    plan.arrive_aged(3.5);
    let today = PlanToday::of(&plan);
    assert!(today.is_silenced());
    assert_eq!(today.saved().age(), 3.5);
}

#[test]
fn a_plan_stands_where_its_event_is_while_there_is_one() {
    let plan = a_plan("busker", HERE);
    let mut today = PlanToday::of(&plan);
    assert_eq!(today.where_it_stands_now(&plan), plan.body_at());
    let there = Standing {
        at: Vec2::new(1.0, 2.0),
        facing: Vec2::UP,
    };
    today.enter_the_world(there);
    assert_eq!(today.where_it_stands_now(&plan), there.at);
    assert_eq!(today.faces_now(&plan), there.facing);
    today.leave_the_world(EventSave::aged(2.0));
    assert_eq!(today.where_it_stands_now(&plan), plan.body_at());
    assert_eq!(today.faces_now(&plan), plan.faces());
    assert_eq!(today.saved().age(), 2.0);
    assert!(today.has_been_in_the_world());
}

#[test]
fn an_event_that_is_over_is_forgotten_when_it_leaves() {
    let plan = a_plan("busker", HERE);
    let mut today = PlanToday::of(&plan);
    let there = Standing {
        at: HERE,
        facing: Vec2::RIGHT,
    };
    today.enter_the_world(there);
    today.its_event_ended();
    assert!(today.its_event_is_gone());
    today.leave_the_world(EventSave::default());
    assert!(!today.its_event_is_gone());
    today.enter_the_world(there);
    assert!(!today.its_event_is_gone());
}

#[test]
fn streaming_looks_at_no_plan_that_is_spent_or_waits_for_a_place() {
    let plan = a_plan("busker", HERE);
    let mut today = PlanToday::of(&plan);
    assert_eq!(
        today.streaming_distance_from(&plan, HERE + Vec2::new(3.0, 4.0)),
        5.0
    );
    today.spend();
    assert_eq!(today.streaming_distance_from(&plan, HERE), f64::INFINITY);
    let waits = a_plan("busker", Vec2::INF);
    let today = PlanToday::of(&waits);
    assert_eq!(today.streaming_distance_from(&waits, HERE), f64::INFINITY);
}
