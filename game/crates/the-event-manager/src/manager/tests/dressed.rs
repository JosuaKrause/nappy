//! How each event of a test is made different from one that only stands there.

use base::{CitySizes, GroundShape, Rect, StreetLattice, Vec2};
use facts::{BodyStance, CityDraft};
use ports::{EventWord, FakeCity, FakeLiveEvent, GuardNow};
use std::rc::Rc;

pub fn nothing(_: &mut FakeLiveEvent) {}
pub fn the_first_leaves_one(event: &mut FakeLiveEvent) {
    if event.now.id.seat == 1 && event.now.id.filling == 1 {
        event.leaves = Some(Rc::clone(&event.now.row));
    }
}
pub fn the_first_calls_the_second_off(event: &mut FakeLiveEvent) {
    if event.now.id.seat == 0 {
        let second = facts::EventId {
            seat: 1,
            filling: 1,
        };
        event.says.push((second, EventWord::Retire));
    }
}
pub fn pushes_east(event: &mut FakeLiveEvent) {
    event.pushes = Vec2::new(3.0, 0.0);
}
pub fn ends_her_day_everywhere(event: &mut FakeLiveEvent) {
    event.ends_her_day_within = 10_000.0;
}
/// Each gives as much as it stands to the east; the two further than 150 px count as one.
pub fn barriers_that_give_their_place(event: &mut FakeLiveEvent) {
    event.gives = event.now.place.x();
    event.now.is.counted_as_one_barrier = event.now.place.x() > 150.0;
}
fn a_guard() -> GuardNow {
    GuardNow {
        is_a_boom: false,
        is_raised: false,
        moved_at: 0.0,
        detains_her: true,
        detains_again: true,
        inspects_her: true,
        is_chatting: false,
        has_chatted: false,
        is_warning: false,
        is_gone: false,
        detain_distance: 60.0,
        detains_for: 2.0,
        feet: Vec2::ZERO,
    }
}
pub fn a_hut(event: &mut FakeLiveEvent) {
    event.now.guard = Some(a_guard());
    event.now.reach.solid = 20.0;
}
/// The first is a boom with its arm up, the second the hut beside it, too far to hold her.
pub fn a_boom_and_a_hut(event: &mut FakeLiveEvent) {
    if event.now.id.seat > 1 {
        return;
    }
    a_hut(event);
    let is_a_boom = event.now.id.seat == 0;
    let guard = event.now.guard.as_mut().expect("it was just given");
    guard.is_a_boom = is_a_boom;
    guard.is_raised = is_a_boom;
    guard.detains_her = !is_a_boom;
    guard.detains_again = !is_a_boom;
    guard.detain_distance = 30.0;
}
/// Solid as its row is, where it stands.
pub fn solid(event: &mut FakeLiveEvent) {
    let (row, at) = (&event.now.row, event.now.place);
    event.stance = Some(facts::BodyStance::by_the_lattice(row, at, event.now.facing));
}
pub fn ends_her_day_and_is_solid(event: &mut FakeLiveEvent) {
    solid(event);
    ends_her_day_everywhere(event);
}

/// A thing that ends the day where she stands, drawn as the pelican.
pub(super) fn a_pelican_that_strikes(event: &mut FakeLiveEvent) {
    ends_her_day_everywhere(event);
    event.now.is.drawn_as_the_pelican = true;
    event.now.logged_name = "pelican".to_owned();
    event.now.loss_name = "pelican".to_owned();
}

/// The ground under the car of the tests.
pub(super) fn the_cars_ground() -> GroundShape {
    GroundShape::new(30.0, 20.0)
}

/// It stands on the ground its row gives it.
pub(super) fn a_body_that_stands(event: &mut FakeLiveEvent) {
    let plan = facts::EventPlan::as_it_stands(&event.now.row, event.now.place, event.now.facing);
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let map = CityDraft::drawn(&lattice, &["..."])
        .expect("letters it knows")
        .finish();
    event.stance = Some(BodyStance::of_plan(&FakeCity::new(map), &plan));
    let at = event.now.place - Vec2::new(8.0, 8.0);
    event.now.solid_box = Some(Rect::at(at, Vec2::new(16.0, 16.0)));
}

/// The same with no box: hidden, say.
pub(super) fn a_body_that_is_up(event: &mut FakeLiveEvent) {
    a_body_that_stands(event);
    event.now.solid_box = None;
}

pub(super) fn a_car_that_drives(event: &mut FakeLiveEvent) {
    event.now.solid = Some((the_cars_ground(), Vec2::ZERO));
    event.now.solid_box = Some(Rect::default());
}

/// It stands in this hut's line.
pub(super) fn waits_at_a_hut(event: &mut FakeLiveEvent) {
    event.in_the_line_of = Some(facts::GateId(3));
}

/// It ends the day where she stands, and pushes whoever it meets.
pub(super) fn pushes_and_ends_nothing(event: &mut FakeLiveEvent) {
    pushes_east(event);
    a_hut(event);
}

/// What it draws is a square round its place, wherever it goes.
pub(super) fn draws_a_square(event: &mut FakeLiveEvent) {
    let at = event.now.place - Vec2::new(8.0, 8.0);
    event.now.drawn = Rect::at(at, Vec2::new(16.0, 16.0));
}

/// Its guard has gone and left the barrier.
pub(super) fn a_barrier_whose_guard_left(event: &mut FakeLiveEvent) {
    a_hut(event);
    if let Some(guard) = &mut event.now.guard {
        guard.is_gone = true;
    }
}

/// A hut that gives ten.
pub(super) fn a_hut_that_gives(event: &mut FakeLiveEvent) {
    a_hut(event);
    event.gives = 10.0;
}

/// The very first one made leaves one of its own row behind.
pub(super) fn the_first_of_all_leaves_one(event: &mut FakeLiveEvent) {
    if event.now.id.seat == 0 {
        event.leaves = Some(Rc::clone(&event.now.row));
    }
}

/// Nobody sees it go from farther than this.
pub(super) const WATCHED_WITHIN: f64 = 500.0;

pub(super) fn watched_from_far(event: &mut FakeLiveEvent) {
    event.now.reach.out_of_sight = WATCHED_WITHIN;
}
