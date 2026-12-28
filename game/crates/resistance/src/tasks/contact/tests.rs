use super::*;
use crate::testing::{Stage, lattice, town};
use facts::EventId;
use ports::{EventNow, LiveEvents};
use rows::resistance_steps;

fn step_of(kind: TargetKind) -> Step {
    resistance_steps::all()
        .into_iter()
        .find(|step| {
            !step.is_pickup && !step.completes_at_inner_radius && step.target_kind() == kind
        })
        .expect("a task of the kind")
}

const AT: Vec2 = Vec2::new(1000.0, 1000.0);

fn beside(x: f64, y: f64) -> Vec2 {
    AT + Vec2::new(x, y)
}

fn asked(
    stage: &mut Stage,
    step: &Step,
    touch: Touch,
    reach: f64,
    rider: Option<EventId>,
    her: Vec2,
) -> bool {
    stage.lend(|around, _| completes(around, step, touch, AT, reach, rider, her))
}

#[test]
fn each_kind_of_place_has_its_own_touch() {
    let stage = Stage::on(town());
    let mast = stage.rows.mast();
    let mast = mast.as_deref().expect("a mast's row");
    let of = |kind| of_a_place(&step_of(kind), Some(mast), &lattice());
    assert_eq!(of(TargetKind::Door).0, Touch::Crossing);
    assert_eq!(of(TargetKind::Event), (Touch::Near, REACH));
    let pole = mast.solid_reach() + tuning::PLAYER_BODY_RADIUS + REACH;
    assert_eq!(of(TargetKind::Mast), (Touch::Near, pole));
    let swing = Playground::swing_reach();
    let (touch, reach) = of(TargetKind::ParkSwing);
    assert_eq!(touch, Touch::Ellipse(swing));
    assert_eq!(reach, swing.x() + tuning::PLAYER_BODY_RADIUS);
    let door = base::frontage::door_reach(&lattice());
    assert_eq!(of(TargetKind::StationDoor), (Touch::Near, door));
}

#[test]
fn a_bare_place_is_touched_within_its_reach_and_a_crossing_by_no_distance() {
    let mut stage = Stage::on(town());
    let step = step_of(TargetKind::Event);
    let near = |stage: &mut Stage, her| asked(stage, &step, Touch::Near, 36.0, None, her);
    assert!(near(&mut stage, beside(36.0, 0.0)));
    assert!(!near(&mut stage, beside(36.5, 0.0)));
    assert!(!asked(&mut stage, &step, Touch::Crossing, 36.0, None, AT));
}

#[test]
fn the_swings_ground_is_touched_by_her_body_over_its_ellipse() {
    let mut stage = Stage::on(town());
    let step = step_of(TargetKind::ParkSwing);
    let touch = Touch::Ellipse(Vec2::new(60.0, 30.0));
    let body = tuning::PLAYER_BODY_RADIUS;
    let mut at = |her| asked(&mut stage, &step, touch, 74.0, None, her);
    assert!(at(beside(0.0, 30.0)));
    assert!(at(beside(0.0, 30.0 + body)));
    assert!(!at(beside(0.0, 30.5 + body)));
    assert!(at(beside(-(60.0 + body), 0.0)));
    // Inside the box round the ellipse and outside the ellipse by more than her body.
    assert!(!at(beside(56.0, 28.0 + body)));
}

#[test]
fn a_thing_with_a_body_is_touched_round_the_body_and_the_note_inside_the_mans_core() {
    let mut stage = Stage::on(town());
    let steps = resistance_steps::all();
    let task = step_of(TargetKind::Event);
    let note = steps
        .iter()
        .find(|step| step.completes_at_inner_radius)
        .expect("the note");
    let van = stage
        .rows
        .all()
        .iter()
        .find(|row| row.solid_reach() > 0.0 && !row.body().stands_on_its_ground());
    let van = std::rc::Rc::clone(van.expect("a row with a body about its middle"));
    let mut event = EventNow::standing(&van, beside(500.0, 0.0));
    event.body_place = AT;
    let id = stage.events.stand(event);
    let within = van.solid_reach() + tuning::PLAYER_BODY_RADIUS + REACH;
    let far = beside(within + 0.5, 0.0);
    let just = beside(within, 0.0);
    let rider = Some(id);
    assert!(asked(&mut stage, &task, Touch::Near, 36.0, rider, just));
    assert!(!asked(&mut stage, &task, Touch::Near, 36.0, rider, far));
    // The note is delivered inside his core, about where he stands and not about his body.
    let core = van.core_within();
    let inside = beside(500.0 + core, 0.0);
    let outside = beside(500.0 + core + 0.5, 0.0);
    assert!(asked(&mut stage, note, Touch::Near, 36.0, rider, inside));
    assert!(!asked(&mut stage, note, Touch::Near, 36.0, rider, outside));
    assert!(stage.events.now(id).is_some());
}

#[test]
fn a_thing_with_no_body_is_touched_at_the_place_itself() {
    let mut stage = Stage::on(town());
    let task = step_of(TargetKind::Event);
    let row = stage.rows.all().iter().find(|row| row.solid_reach() == 0.0);
    let row = std::rc::Rc::clone(row.expect("a row with no body"));
    let id = stage
        .events
        .stand(EventNow::standing(&row, beside(500.0, 0.0)));
    let rider = Some(id);
    assert!(asked(
        &mut stage,
        &task,
        Touch::Near,
        36.0,
        rider,
        beside(36.0, 0.0)
    ));
    assert!(!asked(
        &mut stage,
        &task,
        Touch::Near,
        36.0,
        rider,
        beside(500.0, 0.0)
    ));
}

/// A parked vehicle is several times as long as it is wide, so it is touched from the ground it stands on.
#[test]
fn a_parked_vehicle_is_touched_from_its_end_as_from_its_side() {
    let mut stage = Stage::on(town());
    let task = step_of(TargetKind::Event);
    let row = stage
        .rows
        .all()
        .iter()
        .find(|row| row.solid_reach() > 0.0 && row.body().stands_on_its_ground());
    let row = std::rc::Rc::clone(row.expect("a parked vehicle"));
    let mut event = EventNow::standing(&row, AT);
    event.solid_box = Some(base::Rect::at(
        AT - Vec2::new(20.0, 20.0),
        Vec2::new(300.0, 40.0),
    ));
    let id = stage.events.stand(event);
    let within = tuning::PLAYER_BODY_RADIUS + REACH;
    let end = beside(280.0 + within, 0.0);
    assert!(asked(&mut stage, &task, Touch::Near, 36.0, Some(id), end));
    let past = beside(280.5 + within, 0.0);
    assert!(!asked(&mut stage, &task, Touch::Near, 36.0, Some(id), past));
}
