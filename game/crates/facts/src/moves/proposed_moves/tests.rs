//! One mover's move, and the list of every mover's move.

use super::*;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

#[test]
fn a_move_is_opened_stepped_and_committed() {
    let mut the_move = MoveProposal::new(false);
    the_move.propose(at(3.0, 4.0));
    assert!(the_move.is_mid_step());
    assert_eq!(
        (the_move.stands_at(), the_move.steps_to()),
        (at(3.0, 4.0), at(3.0, 4.0))
    );
    the_move.step_to(at(5.0, 4.0));
    assert_eq!(the_move.stands_at(), at(3.0, 4.0), "where the step began");
    assert_eq!(the_move.commit(), at(5.0, 4.0));
    assert!(!the_move.is_mid_step());
    assert_eq!(the_move.stands_at(), at(5.0, 4.0));
    the_move.propose_to(at(1.0, 1.0), at(2.0, 1.0));
    assert!(the_move.is_mid_step());
    assert_eq!(
        (the_move.stands_at(), the_move.steps_to()),
        (at(1.0, 1.0), at(2.0, 1.0))
    );
}

/// Moved outside its own step, both ends are there and an open move stays open.
#[test]
fn a_mover_placed_somewhere_is_there_at_both_ends() {
    let mut the_move = MoveProposal::new(false);
    the_move.propose_to(at(1.0, 1.0), at(2.0, 1.0));
    the_move.place(at(9.0, 9.0));
    assert_eq!(
        (the_move.stands_at(), the_move.steps_to()),
        (at(9.0, 9.0), at(9.0, 9.0))
    );
    assert!(the_move.is_mid_step());
}

/// A vehicle at its real size is circles as wide as it is, from its nose to its tail: enough of them that neighbors are
/// no farther apart than the radius of one.
#[test]
fn a_long_body_is_circles_from_nose_to_tail() {
    let mut the_move = MoveProposal::new(false);
    assert_eq!(the_move.body_places(), [Vec2::ZERO]);
    the_move.use_a_long_body(at(60.0, 20.0), Vec2::RIGHT);
    assert_eq!(the_move.body_radius(), 20.0);
    let along: Vec<f64> = the_move
        .body_places()
        .iter()
        .map(|place| place.x())
        .collect();
    assert_eq!(along, [-40.0, -20.0, 0.0, 20.0, 40.0]);
    the_move.use_a_long_body(at(60.0, 40.0), Vec2::DOWN);
    assert_eq!(the_move.body_places(), [at(0.0, -20.0), at(0.0, 20.0)]);
    // One no longer than it is wide is one circle.
    the_move.use_a_long_body(at(20.0, 20.0), Vec2::DOWN);
    assert_eq!(the_move.body_places(), [Vec2::ZERO]);
    the_move.use_a_long_body(at(10.0, 20.0), Vec2::DOWN);
    assert_eq!(the_move.body_places(), [Vec2::ZERO]);
}

#[test]
fn what_a_mover_says_of_itself_is_told_back() {
    let mut the_move = MoveProposal::new(true);
    assert!(the_move.gives_way());
    assert!(!MoveProposal::new(false).gives_way());
    assert!(!the_move.is_on_the_list() && !the_move.is_walked_round() && !the_move.has_parked());
    the_move.stand_on_the_list(true);
    the_move.be_walked_round(true);
    the_move.be_parked(true);
    the_move.use_body_radius(7.0);
    assert!(the_move.is_on_the_list() && the_move.is_walked_round() && the_move.has_parked());
    assert_eq!(the_move.body_radius(), 7.0);
}

#[test]
fn the_list_keeps_who_joined_in_their_order_and_tells_who_keeps_their_course() {
    let mut list = ProposedMoves::default();
    let walker = list.join(MoveProposal::new(true), at(1.0, 0.0));
    let figure = list.join(MoveProposal::new(false), at(2.0, 0.0));
    let second = list.join(MoveProposal::new(false), at(3.0, 0.0));
    let numbers: Vec<MoveId> = list.all().iter().map(|&(id, _)| id).collect();
    assert_eq!(numbers, [walker, figure, second]);
    assert_eq!(list.keeping_their_course(), [figure, second]);
    assert_eq!(list.size(), 3);
    let joined = list.the_move(figure).expect("on the list");
    assert!(joined.is_on_the_list());
    assert_eq!(
        (joined.stands_at(), joined.steps_to()),
        (at(2.0, 0.0), at(2.0, 0.0))
    );
}

#[test]
fn who_left_is_found_no_more_and_leaving_twice_does_nothing() {
    let mut list = ProposedMoves::default();
    let figure = list.join(MoveProposal::new(false), Vec2::ZERO);
    let second = list.join(MoveProposal::new(false), Vec2::ZERO);
    list.leave(figure);
    assert!(!list.has(figure) && list.has(second));
    assert!(list.the_move(figure).is_none() && list.the_move_mut(figure).is_none());
    assert_eq!(list.keeping_their_course(), [second]);
    list.leave(figure);
    assert_eq!(list.size(), 1);
    let again = list.join(MoveProposal::new(false), Vec2::ZERO);
    assert_ne!(again, figure, "a number is not given out twice");
}
