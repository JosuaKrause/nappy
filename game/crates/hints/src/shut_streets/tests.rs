use super::*;
use crate::testing::Ground;
use facts::HeldFor;

fn row_across(ground: &Ground, side: usize, along: i32) -> Vec<Cell> {
    (0..2).map(|lane| ground.tile(side, along, lane)).collect()
}

#[test]
fn a_street_is_shut_only_when_neither_sidewalk_can_be_walked_through() {
    let mut ground = Ground::new();
    let here = ground.tile(0, 3, 0);
    assert!(!is_shut(ground.now(), here));
    let upper = row_across(&ground, 0, 5);
    ground.close(&upper);
    assert!(!is_shut(ground.now(), here), "the other sidewalk is a way");
    let lower = row_across(&ground, 1, 2);
    ground.close(&lower);
    assert!(is_shut(ground.now(), here), "both are cut");
}

#[test]
fn a_gap_of_one_lane_keeps_a_sidewalk_open() {
    let mut ground = Ground::new();
    let one_lane = [ground.tile(0, 5, 0), ground.tile(1, 5, 0)];
    ground.close(&one_lane);
    assert!(!is_shut(ground.now(), ground.tile(0, 3, 0)));
}

#[test]
fn a_seal_that_shuts_by_noise_shuts_a_street_with_free_sidewalks() {
    let mut ground = Ground::new();
    let street = ground
        .map
        .street_network()
        .segment_containing(ground.tile(0, 3, 0));
    let key = street.expect("on a street").key();
    ground.today.hold_segment(key, HeldFor::Noise);
    assert!(is_shut(ground.now(), ground.tile(0, 3, 0)));
}

#[test]
fn off_a_street_nothing_is_shut() {
    let ground = Ground::new();
    let in_the_box = ground.lattice.box_rect(crate::testing::JUNCTION).position;
    assert!(!is_shut(ground.now(), in_the_box));
    assert!(!is_shut(
        ground.now(),
        ground.lattice.block_rect(crate::testing::JUNCTION).position
    ));
}

#[test]
fn a_body_is_a_barrier_only_on_a_shut_street_and_only_a_soft_seals_or_a_held_one() {
    let mut ground = Ground::new();
    let body = ground.tile(0, 3, 0);
    ground.today.seal_soft_tile(body);
    assert!(!shuts_its_street(ground.now(), body), "the street is open");
    let both: Vec<Cell> = [row_across(&ground, 0, 5), row_across(&ground, 1, 5)].concat();
    ground.close(&both);
    assert!(shuts_its_street(ground.now(), body));
    assert!(
        !shuts_its_street(ground.now(), ground.tile(0, 2, 0)),
        "a cafe on a shut street is no barrier"
    );
}
