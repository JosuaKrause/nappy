use super::*;

const LANE: LaneKey = LaneKey(7);
const OTHER: LaneKey = LaneKey(9);

fn of(places: &[f64]) -> TrafficIndex {
    let mut index = TrafficIndex::default();
    index.rebuild(places.iter().map(|along| (LANE, *along)));
    index
}

#[test]
fn a_place_is_free_from_the_gap_on_and_not_a_hair_before() {
    let index = of(&[300.0, 100.0]);
    assert!(index.has_room_at(LANE, 200.0, 100.0));
    assert!(!index.has_room_at(LANE, 199.0, 100.0));
    assert!(!index.has_room_at(LANE, 201.0, 100.0));
    assert!(!index.has_room_at(LANE, 100.0, 1.0));
    assert!(index.has_room_at(OTHER, 100.0, 1000.0));
}

#[test]
fn the_next_one_ahead_is_never_the_one_that_asks() {
    let index = of(&[300.0, 100.0, 200.0]);
    assert_eq!(index.next_ahead(LANE, 100.0), Some(200.0));
    assert_eq!(index.next_ahead(LANE, 300.0), None);
    assert_eq!(index.rearmost(LANE), Some(100.0));
    assert_eq!(index.rearmost(OTHER), None);
}

#[test]
fn a_claimed_place_is_taken_until_it_is_given_back_and_the_nearest_is_given() {
    let mut index = of(&[100.0]);
    index.claim(LANE, 260.0);
    assert!(!index.has_room_at(LANE, 250.0, 20.0));
    index.give_back(LANE, 259.0);
    assert!(index.has_room_at(LANE, 250.0, 20.0));
    assert_eq!(index.rearmost(LANE), Some(100.0));
}

#[test]
fn a_new_step_forgets_who_was_in_a_lane() {
    let mut index = of(&[100.0]);
    index.rebuild([(OTHER, 5.0)].into_iter());
    assert_eq!(index.rearmost(LANE), None);
    assert_eq!(index.rearmost(OTHER), Some(5.0));
}

#[test]
fn a_box_is_held_across_by_the_other_arm_alone() {
    let mut index = TrafficIndex::default();
    let at = Cell::new(2, 3);
    index.rebuild_boxes(&[(at, 1)]);
    assert!(!index.is_held_across(at, 1));
    assert!(index.is_held_across(at, 2));
    index.hold_box(at, 2);
    assert!(index.is_held_across(at, 1));
    assert!(!index.is_held_across(Cell::new(3, 2), 1));
}
