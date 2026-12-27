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
fn a_street_up_the_screen_is_shut_by_the_same_two_sidewalks() {
    let mut ground = Ground::new();
    let street = ground.lattice.street_rect(crate::testing::JUNCTION, false);
    let bands = ground.lattice.sidewalk_bands(street, false);
    let row =
        |side: usize, along: i32| [0, 1].map(|lane| bands[side].position + Cell::new(lane, along));
    ground.close(&row(0, 5));
    assert!(!is_shut(ground.now(), street.position));
    ground.close(&row(1, 2));
    assert!(is_shut(ground.now(), street.position));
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
fn a_hard_seal_or_a_wall_across_it_shuts_it_and_its_body_is_a_barrier() {
    for why in [HeldFor::Seal, HeldFor::Wall] {
        let mut ground = Ground::new();
        let across: Vec<Cell> = [row_across(&ground, 0, 4), row_across(&ground, 1, 4)].concat();
        let key = ground
            .map
            .street_network()
            .segment_containing(across[0])
            .expect("on a street")
            .key();
        ground.today.hold_segment(key, why);
        ground
            .today
            .obstruct_tiles(facts::BodyOwner::Garbage(0), &across, false);
        assert!(is_shut(ground.now(), across[0]), "{why:?}");
        assert!(shuts_its_street(ground.now(), across[0]), "{why:?}");
    }
}

#[test]
fn a_doors_street_stays_open_and_nothing_on_it_is_a_barrier() {
    let mut ground = Ground::new();
    let here = ground.tile(0, 3, 0);
    let key = ground
        .map
        .street_network()
        .segment_containing(here)
        .expect("on a street")
        .key();
    ground.today.hold_segment(key, HeldFor::Door);
    assert!(!is_shut(ground.now(), here));
    assert!(!shuts_its_street(ground.now(), here));
}

#[test]
fn barriers_at_both_ends_shut_a_street_whose_middle_is_open() {
    let mut ground = Ground::new();
    let end = ground.street().size.x - 1;
    let ends: Vec<Cell> = [0, end]
        .iter()
        .flat_map(|&along| [row_across(&ground, 0, along), row_across(&ground, 1, along)].concat())
        .collect();
    ground.close(&ends);
    let middle = ground.tile(0, end / 2, 0);
    assert!(is_shut(ground.now(), middle));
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

#[test]
fn the_body_of_an_accident_with_free_sidewalks_is_a_barrier() {
    let mut ground = Ground::new();
    let (upper, lower) = (ground.tile(0, 4, 0), ground.tile(1, 4, 0));
    let street = ground.map.street_network().segment_containing(upper);
    let key = street.expect("on a street").key();
    let road: Vec<Cell> = (upper.y.min(lower.y)..=upper.y.max(lower.y))
        .map(|y| Cell::new(upper.x, y))
        .filter(|tile| ground.now().tile_at(*tile) == base::TileType::Road)
        .collect();
    assert!(!road.is_empty());
    ground.today.hold_segment(key, HeldFor::Seal);
    ground
        .today
        .obstruct_tiles(facts::BodyOwner::Garbage(0), &road, false);
    assert!(
        !shuts_its_street(ground.now(), road[0]),
        "both sidewalks are free"
    );
    ground.today.hold_segment(key, HeldFor::Noise);
    assert!(shuts_its_street(ground.now(), road[0]));
}
