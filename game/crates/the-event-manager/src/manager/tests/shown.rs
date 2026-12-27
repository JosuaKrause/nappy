//! The day as the camera of an opening shot passes it: she stands at the west end, the camera goes east.

use super::{CameraAt, EAST, Street, dressed};
use base::{Rect, Vec2, tuning};
use facts::{EventPlan, WorldMap};
use ports::{DaysPlans, FakeUnit, LiveEvents, LocationId, Told};

fn a_shot_from(x: f64) -> (Street, Vec<Vec2>) {
    a_shot(x, dressed::nothing)
}

fn a_shot(x: f64, dressed: fn(&mut ports::FakeLiveEvent)) -> (Street, Vec<Vec2>) {
    let mut street = Street::new(dressed);
    street.camera = Some(CameraAt {
        from: Vec2::new(x, 48.0),
        pace: 100.0,
        now: 0.0,
    });
    (street, vec![Vec2::new(x, 48.0), Vec2::new(2400.0, 48.0)])
}

fn begin(street: &mut Street, way: &[Vec2]) {
    let camera = street.camera.expect("given to this street");
    let sender = std::mem::take(&mut street.sender);
    street.with(|manager, around| manager.show_along(way, &camera, &sender, around));
    street.sender = sender;
}

/// How far a dog walker is seen from.
fn sight(street: &Street) -> f64 {
    street.row("dog_walker").out_of_sight_beyond().floor()
}

fn figures(street: &Street) -> Vec<f64> {
    let manager = &street.manager;
    let place = |id: &facts::EventId| manager.living().now(*id).expect("it stands").place.x();
    manager.figures_of_the_shot().iter().map(place).collect()
}

#[test]
fn what_the_first_picture_holds_stands_as_the_shot_begins_and_the_day_knows_nothing_of_it() {
    let (mut street, way) = a_shot_from(1200.0);
    let sight = sight(&street);
    let near = street.lay("dog_walker", Vec2::new(1200.0 + sight, 48.0));
    street.lay("dog_walker", Vec2::new(1200.0 + sight + 1.0, 48.0));
    begin(&mut street, &way);
    assert_eq!(figures(&street), [1200.0 + sight]);
    let figure = street.manager.figures_of_the_shot()[0];
    let telegraph = street.row("dog_walker").telegraphs_for();
    let living = street.manager.living();
    assert_eq!(living.now(figure).expect("it stands").age, telegraph);
    assert!(LiveEvents::ids(living).is_empty(), "nobody meets it");
    assert!(ports::EventsAtHand::of_plan(living, near).is_none());
    let today = street.plans.today(near);
    assert!(!today.has_been_in_the_world() && !today.is_in_the_world());
    assert!(street.told.is_empty());
}

#[test]
fn a_figure_is_stood_as_the_front_comes_in_sight_of_it_and_goes_when_both_have_left_it() {
    let (mut street, way) = a_shot_from(1200.0);
    let sight = sight(&street);
    // The front runs a second and a half ahead, 150 px here.
    street.lay("dog_walker", Vec2::new(1200.0 + sight + 160.0, 48.0));
    street.lay("dog_walker", Vec2::new(1200.0 + sight + 160.5, 48.0));
    begin(&mut street, &way);
    street.step(0.0);
    assert!(figures(&street).is_empty());
    street.camera.as_mut().expect("it runs").now = 0.11;
    // Both are met in one step and stood one a step.
    street.step(0.0);
    assert_eq!(figures(&street).len(), 1);
    street.step(0.0);
    assert_eq!(figures(&street), [1360.0 + sight, 1360.5 + sight]);
    let gone_at = tuning::EVENT_STREAM_RADIUS + tuning::EVENT_STREAM_HYSTERESIS;
    // The camera itself, since the front is further on.
    street.camera = Some(CameraAt {
        from: Vec2::new(1360.0 + sight + gone_at, 48.0),
        pace: 100.0,
        now: 0.0,
    });
    street.step(0.0);
    assert_eq!(figures(&street).len(), 2);
    street.camera.as_mut().expect("it runs").now = 0.002;
    street.step(0.0);
    assert_eq!(figures(&street), [1360.5 + sight]);
}

#[test]
fn an_event_the_day_has_in_the_world_is_left_to_the_day_and_a_spent_one_is_not_shown() {
    let (mut street, way) = a_shot_from(100.0);
    street.lay("dog_walker", Vec2::new(200.0, 48.0));
    let spent = street.lay("dog_walker", Vec2::new(260.0, 48.0));
    street.plans.today_mut(spent).spend();
    street.step(0.1);
    assert_eq!(LiveEvents::ids(street.manager.living()).len(), 1);
    begin(&mut street, &way);
    street.step(0.1);
    assert!(figures(&street).is_empty());
}

#[test]
fn what_is_still_to_be_sent_and_a_unit_not_drawn_yet_are_shown_and_the_unit_stays_undrawn() {
    let (mut street, way) = a_shot_from(1200.0);
    let walker = |street: &Street, x: f64| {
        EventPlan::as_it_stands(&street.row("dog_walker"), Vec2::new(x, 48.0), EAST)
    };
    street.sender.will_send = vec![walker(&street, 1210.0)];
    let unit = FakeUnit {
        ground: Rect::at(Vec2::new(1220.0, 32.0), Vec2::new(64.0, 32.0)),
        work: 3,
        done: 0,
        plans: vec![(LocationId(0), walker(&street, 1240.0))],
        is_drawn: false,
    };
    let far = FakeUnit {
        ground: Rect::at(Vec2::new(2300.0, 32.0), Vec2::new(64.0, 32.0)),
        plans: vec![(LocationId(1), walker(&street, 2310.0))],
        ..unit.clone()
    };
    street.draw.units = vec![unit, far];
    begin(&mut street, &way);
    assert_eq!(figures(&street), [1210.0, 1240.0]);
    assert!(street.draw.units.iter().all(|unit| !unit.is_drawn));
    assert_eq!(street.draw.units[1].done, 0);
    street.step(0.1);
    assert_eq!(
        street.draw.units[1].done, 3,
        "worked on ahead of the camera"
    );
    assert!(street.plans.ids().is_empty());
}

#[test]
fn a_figure_that_ends_the_day_harms_nobody_and_its_ground_is_given_back_with_the_shot() {
    let (mut street, way) = a_shot(100.0, dressed::ends_her_day_and_is_solid);
    let row = street.row("market_stall");
    let plan = EventPlan::as_it_stands(&row, Vec2::new(160.0, 48.0), EAST);
    street.sender.will_send = vec![plan];
    street.her_at(Vec2::new(160.0, 48.0));
    begin(&mut street, &way);
    assert!(is_taken(&street), "the crowd goes round it");
    street.step(0.1);
    assert!(street.orders.is_empty() && street.told.is_empty());
    assert!(street.manager.struck_by().is_none());
    street.with(|manager, around| manager.show_no_more(&mut around.on()));
    assert!(!is_taken(&street) && figures(&street).is_empty());
    street.step(0.1);
    assert!(
        !street
            .told
            .iter()
            .any(|one| matches!(one, Told::HardFail(_)))
    );
}

fn is_taken(street: &Street) -> bool {
    !street.ground.obstructed_tiles().is_empty()
}

/// The opening shot runs behind the title, where she is not in the city.
#[test]
fn the_shot_goes_on_with_nobody_in_the_city() {
    let (mut street, way) = a_shot_from(1200.0);
    let sight = sight(&street);
    street.lay("dog_walker", Vec2::new(1200.0 + sight + 160.0, 48.0));
    begin(&mut street, &way);
    street.she_is_here = false;
    street.camera.as_mut().expect("it runs").now = 0.11;
    street.step(0.1);
    assert_eq!(figures(&street).len(), 1);
}

/// A figure stands on its ground as any other, and no car is left standing in it.
#[test]
fn a_figure_of_the_shot_has_the_cars_on_its_ground_taken_off() {
    let (mut street, way) = a_shot(1200.0, dressed::a_body_that_stands);
    street.lay("market_stall", Vec2::new(1300.0, 48.0));
    begin(&mut street, &way);
    assert!(!street.ground.cars_leave.is_empty());
}
