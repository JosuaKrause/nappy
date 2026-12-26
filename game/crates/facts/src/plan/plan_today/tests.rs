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

#[test]
fn a_mast_speaks_until_it_is_silenced_and_no_other_plan_is_a_mast() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut mast = EventPlan::new(&rows.mast().expect("a mast"), HERE, &[]);
    let today = PlanToday::of(&mast);
    assert!(!today.is_a_live_mast(&mast), "it stands at no mast's place");
    mast.stand_as_a_mast("mast_0");
    let mut today = PlanToday::of(&mast);
    assert!(today.is_a_live_mast(&mast));
    today.silence();
    assert!(!today.is_a_live_mast(&mast));
}

#[test]
fn a_beat_is_asked_for_its_noise_every_half_tile() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("busker").expect("a row");
    let beat = [Vec2::ZERO, Vec2::new(39.0, 0.0)];
    let plan = EventPlan::new(&row, Vec2::ZERO, &beat);
    // A leg of 39 px is asked at its ends and at 13 and 26 px, so a px of ground at the edge of the noise
    // beside the second point is loud, and one beside the middle of the leg's halves is not.
    let reach = plan.row().loud_within();
    let beside = |x: f64| Rect::new(x, reach, 0.0, 0.0);
    assert!(plan.is_loud_on(beside(13.0)));
    assert!(!plan.is_loud_on(beside(19.5)));
}

#[test]
fn streaming_does_not_look_for_an_event_that_comes_where_she_stands() {
    let mut comes = a_plan("busker", HERE);
    comes.come_where_she_stands();
    let today = PlanToday::of(&comes);
    assert_eq!(today.streaming_distance_from(&comes, HERE), f64::INFINITY);
}

#[test]
fn an_event_is_noted_to_have_moved_only_while_it_is_in_the_world() {
    let plan = a_plan("busker", HERE);
    let mut today = PlanToday::of(&plan);
    let there = Standing {
        at: Vec2::new(1.0, 2.0),
        facing: Vec2::UP,
    };
    let further = Standing {
        at: Vec2::new(3.0, 4.0),
        facing: Vec2::LEFT,
    };
    today.moved_to(further);
    assert!(!today.is_in_the_world());
    assert_eq!(today.where_it_stands_now(&plan), plan.body_at());
    today.enter_the_world(there);
    assert!(today.is_in_the_world());
    today.moved_to(further);
    assert_eq!(today.where_it_stands_now(&plan), further.at);
    assert_eq!(today.faces_now(&plan), further.facing);
    today.leave_the_world(EventSave::default());
    assert!(!today.is_in_the_world());
}

#[test]
fn a_plan_is_kept_in_the_world_once_something_asks_for_it() {
    let plan = a_plan("busker", HERE);
    let mut today = PlanToday::of(&plan);
    assert!(!today.is_kept_in_the_world());
    today.keep_in_the_world();
    today.leave_the_world(EventSave::default());
    assert!(today.is_kept_in_the_world(), "for the rest of the day");
}
