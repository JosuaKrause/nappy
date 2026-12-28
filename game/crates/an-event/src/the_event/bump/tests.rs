//! She walks into somebody: how far he goes, how long he stays aside, and how he comes back.

use super::Bump;
use crate::the_event::testing::*;
use base::{Vec2, tuning};
use ports::{Ability, Aside, FakeCore, HerNow, Told};
use std::rc::Rc;

fn walker(moves: bool) -> Rc<rows::EventDef> {
    row_of(|d| {
        d.body = rows::BodySpec::solid(base::GroundShape::point(8.0)).walked_into();
        if moves {
            d.route = rows::RouteSpec::at(40.0, rows::route_spec::Kind::AlongStreet);
        }
    })
}

/// She stands at `her` and meets him; the push on her.
fn meet(bump: &mut Bump, core: &mut FakeCore, street: &mut Street, her: Vec2) -> Vec2 {
    street.her = HerNow::standing(her, Vec2::RIGHT);
    street.around(|around| bump.meet_her(core, around).expect("an answer"))
}

fn pass(bump: &mut Bump, core: &mut FakeCore, street: &mut Street, seconds: f64) {
    for _ in 0..(seconds * 60.0).round() as u32 {
        street.around(|around| bump.step(core, around, STEP));
    }
}

#[test]
fn each_is_pushed_by_their_share_and_a_new_contact_startles_anew() {
    let row = walker(false);
    let (mut bump, mut street) = (Bump::of(&row), Street::new());
    let mut core = FakeCore::of(&row, here());
    // He looks down the screen, she comes from the side.
    let push = meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-10.0, 0.0),
    );
    let overlap = tuning::BUMP_CLEAR_RADIUS - 10.0;
    assert!(
        (push.x() + overlap).abs() < 1e-3 && push.y() == 0.0,
        "{push:?}"
    );
    assert!((core.place.x() - here().x() - overlap * 0.7).abs() < 1e-3);
    meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-10.0, 0.0),
    );
    assert_eq!(
        meet(
            &mut bump,
            &mut core,
            &mut street,
            here() + Vec2::new(-200.0, 0.0)
        ),
        Vec2::ZERO
    );
    let there = core.place;
    meet(&mut bump, &mut core, &mut street, there);
    let bumps = street
        .told
        .iter()
        .filter(|line| matches!(line, Told::CrowdBumped(..)));
    assert_eq!(bumps.count(), 2);
}

#[test]
fn he_stays_aside_for_a_while_and_then_walks_back_where_he_was() {
    let row = walker(false);
    let (mut bump, mut street) = (Bump::of(&row), Street::new());
    let mut core = FakeCore::of(&row, here());
    meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-10.0, 0.0),
    );
    let aside = core.place;
    meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-200.0, 0.0),
    );
    let on_its_way = |bump: &mut Bump, core: &mut FakeCore, street: &mut Street| {
        let way = Aside::Beside {
            on_its_way: here(),
            delta: STEP,
        };
        street.around(|around| bump.step_aside(way, core, around))
    };
    // Touched again from where she is, clear in between: he gives way once more.
    meet(
        &mut bump,
        &mut core,
        &mut street,
        aside + Vec2::new(-12.0, 0.0),
    );
    assert!(core.place.x() > aside.x());
    let offset = core.place - here();
    meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-200.0, 0.0),
    );
    pass(
        &mut bump,
        &mut core,
        &mut street,
        tuning::BUMP_STEP_ASIDE_TIME - 0.1,
    );
    assert_eq!(
        on_its_way(&mut bump, &mut core, &mut street),
        Some(here() + offset)
    );
    pass(&mut bump, &mut core, &mut street, 2.0);
    assert_eq!(on_its_way(&mut bump, &mut core, &mut street), Some(here()));
}

#[test]
fn whoever_walks_a_way_is_stood_beside_it_and_steps_back_at_a_walkers_steering_pace() {
    let row = walker(true);
    let (mut bump, mut street) = (Bump::of(&row), Street::new());
    let mut core = FakeCore::of(&row, here());
    let step_back = |bump: &mut Bump, core: &mut FakeCore, street: &mut Street| {
        let back = Aside::StepsBack { delta: 0.1 };
        street.around(|around| bump.step_aside(back, core, around))
    };
    let nothing =
        street.around(|around| bump.step_aside(Aside::GoesBackTo(here()), &mut core, around));
    assert_eq!(
        (nothing, step_back(&mut bump, &mut core, &mut street)),
        (None, None)
    );
    meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-4.0, 0.0),
    );
    let from = core.place;
    let goes =
        street.around(|around| bump.step_aside(Aside::GoesBackTo(here()), &mut core, around));
    assert_eq!(goes, Some(here()));
    let reached = step_back(&mut bump, &mut core, &mut street).expect("on his way back");
    assert!((from.distance_to(reached) - 9.0).abs() < 1e-2);
    for _ in 0..10 {
        step_back(&mut bump, &mut core, &mut street);
    }
    assert_eq!(core.place, here());
    assert_eq!(step_back(&mut bump, &mut core, &mut street), None);
}

#[test]
fn whoever_is_not_the_first_pushes_her_off_and_stands() {
    let mut street = Street::new();
    let follows = |row: &rows::EventDef| {
        let slots = rows::look_boxes::followers(row.look().picture(), row.look().trails_behind());
        row.is_bumped_into() && slots.iter().any(|slot| slot.x() != 0.0)
    };
    let row = street.row(follows);
    let slots = rows::look_boxes::followers(row.look().picture(), row.look().trails_behind());
    let behind = *slots
        .iter()
        .find(|slot| slot.x() != 0.0)
        .expect("one follows");
    let mut bump = Bump::of(&row);
    let mut core = FakeCore::of(&row, here());
    // He looks down the screen: what follows him stands above him.
    let there = here() + Vec2::new(-behind.y(), behind.x());
    let push = meet(
        &mut bump,
        &mut core,
        &mut street,
        there + Vec2::new(6.0, 0.0),
    );
    assert!(push.x() > 0.0, "{push:?}");
    assert_eq!(core.place, here());
}

#[test]
fn as_far_aside_as_he_goes_or_on_his_way_back_he_is_moved_no_more() {
    let row = walker(false);
    let (mut bump, mut street) = (Bump::of(&row), Street::new());
    let mut core = FakeCore::of(&row, here());
    for _ in 0..40 {
        let her = core.place + Vec2::new(-6.0, 0.0);
        meet(&mut bump, &mut core, &mut street, her);
    }
    let far = core.place;
    assert!((far.x() - here().x() - tuning::BUMP_STEP_ASIDE).abs() < 0.1);
    meet(&mut bump, &mut core, &mut street, far + Vec2::new(6.0, 0.0));
    assert_eq!(core.place, far);

    let (mut bump, mut core) = (Bump::of(&row), FakeCore::of(&row, here()));
    meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-10.0, 0.0),
    );
    let aside = core.place;
    street.around(|around| bump.step_aside(Aside::GoesBackTo(here()), &mut core, around));
    meet(
        &mut bump,
        &mut core,
        &mut street,
        aside + Vec2::new(-4.0, 0.0),
    );
    assert_eq!(core.place, aside);
}

#[test]
fn a_walker_on_a_way_comes_back_to_it_only_as_his_way_is_walked_and_the_jolt_fades() {
    let row = walker(true);
    let (mut bump, mut street) = (Bump::of(&row), Street::new());
    let mut core = FakeCore::of(&row, here());
    meet(
        &mut bump,
        &mut core,
        &mut street,
        here() + Vec2::new(-10.0, 0.0),
    );
    let offset = core.place - here();
    let jolt = |bump: &Bump, core: &FakeCore| bump.adds_at(core, here());
    let at_first = jolt(&bump, &core);
    core.age = 0.6;
    assert!((jolt(&bump, &core) - at_first * 0.5).abs() < 1e-9 && at_first > 0.0);
    core.age = 1.2;
    assert_eq!(jolt(&bump, &core), 0.0);
    pass(&mut bump, &mut core, &mut street, 3.0);
    let way = Aside::Beside {
        on_its_way: here(),
        delta: STEP,
    };
    let beside = street.around(|around| bump.step_aside(way, &mut core, around));
    let left = beside.expect("he may stand there") - here();
    assert!(
        (offset.x() - left.x() - 1.5).abs() < 1e-2,
        "{offset:?} {left:?}"
    );
}
