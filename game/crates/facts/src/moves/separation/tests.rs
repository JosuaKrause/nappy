//! Who gives way to whom: the keepers gathered each tick, and how near a step may come before two bodies touch.

use super::*;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

/// A figure that keeps its course, `radius` round, standing at `place`.
fn figure(moves: &mut ProposedMoves, place: Vec2, radius: f64) -> MoveId {
    let mut the_move = MoveProposal::new(false);
    the_move.use_body_radius(radius);
    moves.join(the_move, place)
}

/// A thing that stands and that a walker goes round, `radius` round at `place`: a keeper from its first gathering on.
fn thing(moves: &mut ProposedMoves, place: Vec2, radius: f64) -> MoveId {
    let id = figure(moves, place, radius);
    moves
        .the_move_mut(id)
        .expect("joined")
        .be_walked_round(true);
    id
}

/// A walker who gives way, `radius` round, about to step to `to`.
fn walker(moves: &mut ProposedMoves, from: Vec2, to: Vec2, radius: f64) -> MoveId {
    let mut the_move = MoveProposal::new(true);
    the_move.use_body_radius(radius);
    let id = moves.join(the_move, from);
    moves.the_move_mut(id).expect("joined").step_to(to);
    id
}

fn step_figure(moves: &mut ProposedMoves, id: MoveId, place: Vec2) {
    moves.the_move_mut(id).expect("listed").place(place);
}

fn gathered(moves: &ProposedMoves) -> SeparationPass {
    let mut pass = SeparationPass::default();
    pass.gather(moves);
    pass
}

#[test]
fn a_walker_gives_way_to_a_figure_but_not_to_another_walker_or_one_with_no_body() {
    let mut moves = ProposedMoves::default();
    thing(&mut moves, at(0.0, 0.0), 0.0);
    walker(&mut moves, at(0.0, 0.0), at(0.0, 0.0), 5.0);
    let pass = gathered(&moves);
    assert!(!pass.has_any());
    assert!(pass.walker_keepers_near(Vec2::ZERO).is_empty());
    thing(&mut moves, at(10.0, 0.0), 8.0);
    let pass = gathered(&moves);
    assert!(pass.has_any());
    assert_eq!(pass.walker_keepers_near(Vec2::ZERO).len(), 1);
}

/// A figure that has not moved since it was first seen, and is no thing to go round, is nothing to anybody yet.
#[test]
fn a_figure_that_has_never_moved_is_given_way_to_by_nobody() {
    let mut moves = ProposedMoves::default();
    figure(&mut moves, at(10.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    pass.gather(&moves);
    assert!(!pass.has_any());
    assert!(!pass.has_keepers_for_cars());
}

/// A keeper is noticed from the cells its notice square touches, `NOTICE_REACH` each way.
#[test]
fn a_keeper_is_asked_of_from_as_far_as_it_is_noticed() {
    assert_eq!(SeparationPass::NOTICE_REACH, tuning::CROWD_YIELD_DISTANCE);
    let reach = SeparationPass::NOTICE_REACH;
    let mut moves = ProposedMoves::default();
    thing(&mut moves, at(0.0, 0.0), 8.0);
    let pass = gathered(&moves);
    assert_eq!(pass.walker_keepers_near(at(reach - 1.0, 0.0)).len(), 1);
    assert_eq!(pass.walker_keepers_near(at(-reach, 0.0)).len(), 1);
    assert!(pass.walker_keepers_near(at(4.0 * reach, 0.0)).is_empty());
    assert!(pass.has_a_changed_one_near(at(reach, 0.0)));
    assert!(!pass.has_a_changed_one_near(at(reach + 1.0, 0.0)));
}

#[test]
fn a_keeper_is_changed_until_it_is_gathered_again_unchanged() {
    let mut moves = ProposedMoves::default();
    let id = thing(&mut moves, at(0.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    assert!(pass.has_a_changed_one_near(Vec2::ZERO), "new");
    pass.gather(&moves);
    assert!(!pass.has_a_changed_one_near(Vec2::ZERO));
    moves.the_move_mut(id).expect("listed").use_body_radius(9.0);
    pass.gather(&moves);
    assert!(pass.has_a_changed_one_near(Vec2::ZERO), "reaches further");
    pass.gather(&moves);
    step_figure(&mut moves, id, at(1.0, 0.0));
    pass.gather(&moves);
    assert!(pass.has_a_changed_one_near(Vec2::ZERO), "moved");
    moves
        .the_move_mut(id)
        .expect("listed")
        .be_walked_round(false);
    pass.gather(&moves);
    assert!(
        pass.has_a_changed_one_near(Vec2::ZERO),
        "no longer one to go round"
    );
}

/// A figure that has stood for longer than a third of a second is standing to a walker and no longer given way to,
/// unless it is an object or a vehicle, which he goes round while it stands.
#[test]
fn a_keeper_that_stands_is_given_way_to_for_ten_gatherings_and_then_only_as_a_thing() {
    let mut moves = ProposedMoves::default();
    let id = figure(&mut moves, at(0.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    step_figure(&mut moves, id, at(1.0, 0.0));
    pass.gather(&moves);
    for still in 1..=10 {
        pass.gather(&moves);
        assert_eq!(
            pass.walker_keepers_near(Vec2::ZERO).len(),
            1,
            "still {still}"
        );
    }
    pass.gather(&moves);
    assert!(pass.walker_keepers_near(Vec2::ZERO).is_empty());
    assert!(pass.has_keepers_for_cars(), "a car still minds it");
    moves
        .the_move_mut(id)
        .expect("listed")
        .be_walked_round(true);
    pass.gather(&moves);
    assert_eq!(pass.walker_keepers_near(Vec2::ZERO).len(), 1);
}

/// A step over more than a tile is a placement: no velocity to project.
#[test]
fn how_far_a_keeper_went_is_its_step_unless_it_was_set_down() {
    let mut moves = ProposedMoves::default();
    let id = figure(&mut moves, at(0.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    step_figure(&mut moves, id, at(3.0, 4.0));
    pass.gather(&moves);
    let near = pass.walker_keepers_near(Vec2::ZERO);
    assert_eq!((near[0].at(), near[0].step()), (at(3.0, 4.0), at(3.0, 4.0)));
    step_figure(&mut moves, id, at(35.0, 4.0));
    pass.gather(&moves);
    assert_eq!(
        pass.walker_keepers_near(Vec2::ZERO)[0].step(),
        at(32.0, 0.0)
    );
    step_figure(&mut moves, id, at(68.0, 4.0));
    pass.gather(&moves);
    assert_eq!(pass.walker_keepers_near(Vec2::ZERO)[0].step(), Vec2::ZERO);
}

#[test]
fn a_walker_counts_the_steps_to_the_first_touch_and_never_past_his_notice() {
    let mut moves = ProposedMoves::default();
    thing(&mut moves, at(50.0, 0.0), 8.0);
    let pass = gathered(&moves);
    // Touching at a center distance of 8 + 6 and the hair: after 35.95 px of steps of 2.
    assert_eq!(SeparationPass::A_HAIR, 0.05);
    assert_eq!(
        pass.steps_before_a_touch(Vec2::ZERO, at(2.0, 0.0), 6.0, 100),
        17
    );
    assert_eq!(
        pass.steps_before_a_touch(Vec2::ZERO, at(2.0, 0.0), 6.0, 5),
        5
    );
    assert_eq!(
        pass.steps_before_a_touch(at(36.0, 0.0), at(2.0, 0.0), 6.0, 100),
        0
    );
    // Walking away, only his notice ends the count: it stops where an unnoticed keeper might stand.
    let away = pass.steps_before_a_touch(Vec2::ZERO, at(-2.0, 0.0), 6.0, 100);
    let ends = (SeparationPass::NOTICE_REACH - 64.0 - 6.0) / 2.0;
    assert_eq!(away, floori(ends).min(100));
    assert_eq!(
        pass.steps_before_a_touch(Vec2::ZERO, Vec2::ZERO, 6.0, 40),
        40
    );
}

#[test]
fn a_walker_is_moved_clear_of_the_bodies_he_would_be_in() {
    let mut moves = ProposedMoves::default();
    thing(&mut moves, at(10.0, 0.0), 8.0);
    let through = walker(&mut moves, Vec2::ZERO, at(4.0, 0.0), 6.0);
    let pass = gathered(&moves);
    let near = pass.walker_keepers_near(Vec2::ZERO);
    assert!(pass.touches_one_of(&moves, near, through));
    assert_eq!(
        pass.clear_of_the_keepers(&moves, through, Vec2::UP),
        at(-4.0, 0.0)
    );
    assert_eq!(
        pass.clear_along(&moves, through, Vec2::RIGHT),
        at(-4.0, 0.0)
    );
    let on_it = walker(&mut moves, Vec2::ZERO, at(10.0, 0.0), 6.0);
    assert_eq!(
        pass.clear_of_the_keepers(&moves, on_it, Vec2::UP),
        at(10.0, -14.0)
    );
    // Along the axis he goes on past it where he is past its middle, and across it he stays.
    let past = walker(&mut moves, Vec2::ZERO, at(12.0, 6.0), 6.0);
    let found = pass.clear_along(&moves, past, Vec2::RIGHT);
    assert_eq!(found.y(), 6.0);
    assert!(found.x() > 12.0);
    let clear = walker(&mut moves, Vec2::ZERO, at(-20.0, 0.0), 6.0);
    assert!(!pass.touches_one_of(&moves, near, clear));
    assert_eq!(
        pass.clear_of_the_keepers(&moves, clear, Vec2::UP),
        at(-20.0, 0.0)
    );
}

/// Just the touch of the two bodies is not in one another.
#[test]
fn bodies_that_only_touch_are_not_moved() {
    let mut moves = ProposedMoves::default();
    thing(&mut moves, at(14.0, 0.0), 8.0);
    let touching = walker(&mut moves, Vec2::ZERO, Vec2::ZERO, 6.0);
    let pass = gathered(&moves);
    assert!(!pass.touches_one_of(&moves, pass.walker_keepers_near(Vec2::ZERO), touching));
    assert_eq!(
        pass.clear_of_the_keepers(&moves, touching, Vec2::UP),
        Vec2::ZERO
    );
}

#[test]
fn a_walker_waits_behind_a_keeper_standing_still() {
    let mut moves = ProposedMoves::default();
    let id = thing(&mut moves, at(10.0, 0.0), 8.0);
    let through = walker(&mut moves, Vec2::ZERO, at(4.0, 0.0), 6.0);
    let mut pass = gathered(&moves);
    assert!(
        pass.overlaps_one_standing(&moves, through),
        "not moved yet: standing"
    );
    step_figure(&mut moves, id, at(11.0, 0.0));
    pass.gather(&moves);
    assert!(!pass.overlaps_one_standing(&moves, through), "under way");
}

/// A car gives way to the movers that have moved and to any long vehicle, standing or not.
#[test]
fn a_car_gives_way_to_movers_and_to_vehicles() {
    let mut moves = ProposedMoves::default();
    let mut van = MoveProposal::new(false);
    van.use_a_long_body(at(60.0, 20.0), Vec2::RIGHT);
    moves.join(van, at(0.0, 0.0));
    let pass = gathered(&moves);
    assert!(
        pass.has_keepers_for_cars(),
        "a vehicle comes into the world standing"
    );
    assert_eq!(
        pass.room_ahead(at(-130.0, 0.0), Vec2::RIGHT, at(30.0, 16.0)),
        40.0
    );
    // Further off than every keeper's body could reach, none is looked at.
    assert_eq!(
        pass.room_ahead(at(-200.0, 0.0), Vec2::RIGHT, at(30.0, 16.0)),
        f64::INFINITY
    );
}

#[test]
fn the_room_before_a_car_is_to_the_first_keeper_near_its_line() {
    let mut moves = ProposedMoves::default();
    let id = figure(&mut moves, at(100.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    step_figure(&mut moves, id, at(100.0, 1.0));
    pass.gather(&moves);
    let room = |pass: &SeparationPass, from: Vec2, forward: Vec2| {
        pass.room_ahead(from, forward, at(30.0, 16.0))
    };
    let from = at(10.0, 0.0);
    assert_eq!(room(&pass, from, Vec2::RIGHT), 90.0 - 30.0 - 8.0);
    assert_eq!(room(&pass, from, Vec2::LEFT), f64::INFINITY, "behind");
    // Beside the line by as much as half its width and the keeper's: nothing of it is in the way.
    assert_eq!(room(&pass, at(10.0, -23.0), Vec2::RIGHT), f64::INFINITY);
    assert!(room(&pass, at(10.0, -22.0), Vec2::RIGHT).is_finite());
    assert_eq!(
        room(&pass, at(90.0, 0.0), Vec2::RIGHT),
        0.0,
        "already touching"
    );
}

#[test]
fn the_edge_before_a_car_lies_within_its_reach_and_the_band() {
    let mut moves = ProposedMoves::default();
    let id = figure(&mut moves, at(100.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    step_figure(&mut moves, id, at(100.0, 1.0));
    pass.gather(&moves);
    let edge =
        |from: Vec2, reach: f64| pass.edge_ahead(from, Vec2::RIGHT, 16.0, 40.0, reach, 0.0, false);
    assert_eq!(edge(Vec2::ZERO, 200.0), 92.0);
    assert_eq!(edge(Vec2::ZERO, 92.0), 92.0);
    assert_eq!(edge(Vec2::ZERO, 91.0), f64::INFINITY);
    assert_eq!(edge(at(0.0, -23.0), 200.0), 92.0);
    assert_eq!(edge(at(0.0, -24.0), 200.0), f64::INFINITY);
    assert_eq!(edge(at(150.0, 0.0), 200.0), f64::INFINITY, "behind");
}

/// Coming into the band within the lead counts from where its line of travel crosses the band's edge.
#[test]
fn a_keeper_coming_into_the_band_counts_from_where_it_crosses() {
    let mut moves = ProposedMoves::default();
    let id = figure(&mut moves, at(100.0, -60.0), 8.0);
    let mut pass = gathered(&moves);
    step_figure(&mut moves, id, at(100.0, -58.0));
    pass.gather(&moves);
    let edge = |lead: f64| pass.edge_ahead(Vec2::ZERO, Vec2::RIGHT, 16.0, 40.0, 300.0, lead, false);
    assert_eq!(edge(0.0), f64::INFINITY);
    assert_eq!(edge(10.0), f64::INFINITY, "not yet in");
    assert_eq!(edge(30.0), 92.0);
}

/// A walker who has stood long enough is what a car turns round behind.
#[test]
fn the_parked_are_those_who_parked_and_stand_still() {
    let mut moves = ProposedMoves::default();
    let id = figure(&mut moves, at(100.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    step_figure(&mut moves, id, at(100.0, 1.0));
    pass.gather(&moves);
    let parked = |pass: &SeparationPass| {
        pass.edge_ahead(Vec2::ZERO, Vec2::RIGHT, 16.0, 40.0, 300.0, 0.0, true)
    };
    assert_eq!(parked(&pass), f64::INFINITY);
    moves.the_move_mut(id).expect("listed").be_parked(true);
    step_figure(&mut moves, id, at(100.0, 2.0));
    pass.gather(&moves);
    assert_eq!(parked(&pass), f64::INFINITY, "still moving");
    pass.gather(&moves);
    assert_eq!(parked(&pass), 92.0);
}

/// A car a long vehicle came into the world on drives out before it, so the vehicle waits for it: its nose does not
/// count for the car.
#[test]
fn a_vehicle_whose_middle_is_behind_the_car_does_not_hold_it() {
    let mut moves = ProposedMoves::default();
    let mut van = MoveProposal::new(false);
    van.use_a_long_body(at(60.0, 20.0), Vec2::RIGHT);
    moves.join(van, at(0.0, 0.0));
    let pass = gathered(&moves);
    let car = at(20.0, 0.0);
    assert_eq!(
        pass.room_ahead(car, Vec2::RIGHT, at(30.0, 16.0)),
        f64::INFINITY
    );
    assert_eq!(
        pass.edge_ahead(car, Vec2::RIGHT, 16.0, 40.0, 300.0, 0.0, false),
        f64::INFINITY
    );
}

/// A vehicle 120 px long and 40 wide, five circles from nose to tail, standing with its middle at `place`.
fn a_van(moves: &mut ProposedMoves, place: Vec2, heading: Vec2) -> MoveId {
    let mut the_move = MoveProposal::new(false);
    the_move.use_a_long_body(at(60.0, 20.0), heading);
    moves.join(the_move, place)
}

fn lay_the_body(moves: &mut ProposedMoves, id: MoveId, half: Vec2, heading: Vec2) {
    moves
        .the_move_mut(id)
        .expect("listed")
        .use_a_long_body(half, heading);
}

/// A vehicle that turns is laid out anew, and its middle is where the new layout has it: a car just past that middle
/// drives out before it, one short of it minds its nose.
#[test]
fn a_long_body_that_turns_is_minded_by_where_its_middle_is_now() {
    let mut moves = ProposedMoves::default();
    let id = a_van(&mut moves, Vec2::ZERO, Vec2::RIGHT);
    let mut pass = gathered(&moves);
    lay_the_body(&mut moves, id, at(60.0, 20.0), Vec2::DOWN);
    pass.gather(&moves);
    let room = |from: Vec2| pass.room_ahead(from, Vec2::DOWN, at(30.0, 16.0));
    let edge = |from: Vec2| pass.edge_ahead(from, Vec2::DOWN, 16.0, 40.0, 300.0, 0.0, false);
    assert_eq!(room(at(0.0, 10.0)), f64::INFINITY);
    assert_eq!(edge(at(0.0, 10.0)), f64::INFINITY);
    // Its tail lies 40 px short of its middle.
    assert_eq!(room(at(0.0, -100.0)), 10.0);
    assert_eq!(edge(at(0.0, -100.0)), 40.0);
}

/// A vehicle of two circles is a vehicle: standing since it came, a car minds it all the same.
#[test]
fn a_vehicle_of_two_circles_that_never_moved_is_not_driven_into() {
    let mut moves = ProposedMoves::default();
    let id = a_van(&mut moves, Vec2::ZERO, Vec2::RIGHT);
    lay_the_body(&mut moves, id, at(60.0, 40.0), Vec2::RIGHT);
    let places = moves.the_move(id).expect("listed").body_places().len();
    assert_eq!(places, 2);
    let mut pass = gathered(&moves);
    pass.gather(&moves);
    assert!(pass.has_keepers_for_cars());
    assert_eq!(
        pass.room_ahead(at(-100.0, 0.0), Vec2::RIGHT, at(30.0, 16.0)),
        10.0
    );
}

/// A body that gets shorter has no more parts than it is made of now.
#[test]
fn a_body_that_gets_shorter_keeps_no_part_it_has_no_longer() {
    let mut moves = ProposedMoves::default();
    let id = a_van(&mut moves, Vec2::ZERO, Vec2::RIGHT);
    moves
        .the_move_mut(id)
        .expect("listed")
        .be_walked_round(true);
    let mut pass = gathered(&moves);
    assert_eq!(pass.walker_keepers_near(Vec2::ZERO).len(), 5);
    lay_the_body(&mut moves, id, at(30.0, 20.0), Vec2::RIGHT);
    pass.gather(&moves);
    assert_eq!(pass.walker_keepers_near(Vec2::ZERO).len(), 2);
    assert_eq!(
        pass.room_ahead(at(-100.0, 0.0), Vec2::RIGHT, at(30.0, 16.0)),
        40.0
    );
}

/// What the pass knew of a figure goes with the gathering that finds no body on it: it comes back as a new one.
#[test]
fn a_figure_with_no_body_for_one_gathering_is_new_when_it_has_one_again() {
    let mut moves = ProposedMoves::default();
    let id = figure(&mut moves, at(100.0, 0.0), 8.0);
    let mut pass = gathered(&moves);
    step_figure(&mut moves, id, at(100.0, 1.0));
    pass.gather(&moves);
    assert!(pass.has_keepers_for_cars(), "it has moved");
    moves.the_move_mut(id).expect("listed").use_body_radius(0.0);
    pass.gather(&moves);
    moves.the_move_mut(id).expect("listed").use_body_radius(8.0);
    pass.gather(&moves);
    assert!(!pass.has_any(), "and is not known to have");
}

#[test]
fn a_keeper_stands_where_its_part_of_the_body_does() {
    let mut moves = ProposedMoves::default();
    let id = a_van(&mut moves, at(100.0, 8.0), Vec2::RIGHT);
    let the_move = moves.the_move(id).expect("listed");
    let keeper = CourseKeeper::new(id, the_move, 4);
    assert_eq!((keeper.at(), keeper.step()), (at(140.0, 8.0), Vec2::ZERO));
}
