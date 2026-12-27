use super::*;
use crate::testing::{Ground, JUNCTION};

fn walked(ground: &Ground, tiles: &[Cell]) -> WayBack {
    let mut way = WayBack::default();
    for &tile in tiles {
        way.walked(ground.now(), tile);
    }
    way
}

#[test]
fn on_the_barriers_street_the_way_back_leads_away_from_it() {
    let ground = Ground::new();
    let barrier = ground.tile(0, 4, 0);
    let east = ground.tile(0, 7, 0);
    let west = ground.tile(0, 1, 1);
    assert_eq!(
        walked(&ground, &[east]).from(ground.now(), barrier),
        Cell::RIGHT
    );
    assert_eq!(
        walked(&ground, &[west]).from(ground.now(), barrier),
        Cell::LEFT
    );
    let abreast = ground.tile(0, 4, 1);
    assert_eq!(
        walked(&ground, &[abreast]).from(ground.now(), barrier),
        Cell::ZERO
    );
}

#[test]
fn no_way_back_from_nowhere_from_no_street_or_from_another_street() {
    let ground = Ground::new();
    let her = ground.tile(0, 7, 0);
    assert_eq!(WayBack::default().from(ground.now(), her), Cell::ZERO);
    let in_box = ground.lattice.box_rect(JUNCTION).position;
    assert_eq!(
        walked(&ground, &[her]).from(ground.now(), in_box),
        Cell::ZERO
    );
    let another = ground
        .lattice
        .street_rect(JUNCTION + Cell::DOWN, true)
        .position;
    assert_eq!(
        walked(&ground, &[her]).from(ground.now(), another),
        Cell::ZERO
    );
}

#[test]
fn a_second_barrier_between_her_and_the_box_leaves_no_way() {
    let mut ground = Ground::new();
    let barrier = ground.tile(0, 4, 0);
    let her = ground.tile(0, 7, 0);
    let next = [ground.tile(1, 9, 1)];
    ground.close(&next);
    assert_eq!(
        walked(&ground, &[her]).from(ground.now(), barrier),
        Cell::ZERO
    );
    let mut ground = Ground::new();
    let level_with_her = [ground.tile(1, 7, 1)];
    ground.close(&level_with_her);
    assert_eq!(
        walked(&ground, &[her]).from(ground.now(), barrier),
        Cell::ZERO,
        "a fence on her own row, in another lane"
    );
}

#[test]
fn a_body_that_shuts_nothing_leaves_the_way_back_though_the_street_is_shut() {
    let mut ground = Ground::new();
    let behind_the_barrier =
        [(0, 0), (0, 1), (1, 0), (1, 1)].map(|(side, lane)| ground.tile(side, 1, lane));
    ground.close(&behind_the_barrier);
    let cafe = [ground.tile(0, 9, 1)];
    ground
        .today
        .obstruct_tiles(facts::BodyOwner::Garbage(0), &cafe, false);
    let her = ground.tile(0, 7, 0);
    assert_eq!(
        walked(&ground, &[her]).from(ground.now(), ground.tile(0, 4, 0)),
        Cell::RIGHT
    );
}

#[test]
fn on_a_street_up_the_screen_the_way_back_leads_away_from_the_barrier_too() {
    let ground = Ground::new();
    let street = ground.lattice.street_rect(JUNCTION, false).position;
    let barrier = street + Cell::new(0, 4);
    for (along, step) in [(7, Cell::DOWN), (1, Cell::UP), (4, Cell::ZERO)] {
        let way = walked(&ground, &[street + Cell::new(1, along)]);
        assert_eq!(way.from(ground.now(), barrier), step, "{along}");
    }
}

#[test]
fn from_the_box_back_is_the_arm_she_came_by_whichever_side_it_lies_on() {
    let ground = Ground::new();
    let barrier = ground.tile(0, 0, 0);
    let in_box = ground.lattice.box_rect(JUNCTION).position + Cell::new(1, 3);
    let street = |junction: Cell, runs_up: bool| {
        ground.lattice.street_rect(junction, !runs_up).position + Cell::new(1, 1)
    };
    let left = street(JUNCTION + Cell::LEFT, false);
    for (came_by, step) in [
        (left, Cell::LEFT),
        (street(JUNCTION + Cell::UP, true), Cell::UP),
        // A street of another box, which she left by an alley.
        (street(JUNCTION + Cell::DOWN, false), Cell::ZERO),
    ] {
        let way = walked(&ground, &[came_by, in_box]);
        assert_eq!(way.from(ground.now(), barrier), step, "{came_by:?}");
    }
    let up_the_arm = ground.tile(0, 2, 0);
    assert_eq!(
        walked(&ground, &[left, in_box]).from(ground.now(), up_the_arm),
        Cell::ZERO,
        "a barrier up an arm does not stand against the box"
    );
}

#[test]
fn from_the_box_back_is_the_arm_of_the_street_she_last_walked() {
    let ground = Ground::new();
    // The barrier stands on the first row of the arm that runs right from the box, and she came up the arm below.
    let barrier = ground.tile(0, 0, 0);
    let below = ground.lattice.street_rect(JUNCTION, false);
    let street_tile = below.position + Cell::new(0, 3);
    let in_box = ground.lattice.box_rect(JUNCTION).position + Cell::new(1, 3);
    let way = walked(&ground, &[street_tile, in_box]);
    assert_eq!(way.from(ground.now(), barrier), Cell::DOWN);
    assert_eq!(
        walked(&ground, &[in_box]).from(ground.now(), barrier),
        Cell::ZERO
    );
}

#[test]
fn a_street_the_day_has_shut_is_not_remembered_as_the_way_back() {
    let mut ground = Ground::new();
    let barrier = ground.tile(0, 0, 0);
    let below = ground.lattice.street_rect(JUNCTION, false);
    let shut: Vec<Cell> = (0..below.size.x)
        .map(|x| below.position + Cell::new(x, 5))
        .collect();
    ground.close(&shut);
    let street_tile = below.position + Cell::new(0, 3);
    let in_box = ground.lattice.box_rect(JUNCTION).position + Cell::new(1, 3);
    assert_eq!(
        walked(&ground, &[street_tile, in_box]).from(ground.now(), barrier),
        Cell::ZERO
    );
}

#[test]
fn on_the_barriers_own_row_and_inside_a_closed_street_there_is_no_way() {
    let mut ground = Ground::new();
    let barrier = ground.tile(0, 5, 0);
    ground.close(&[barrier]);
    let mut back = WayBack::default();
    back.walked(ground.now(), ground.tile(0, 5, 1));
    assert_eq!(back.from(ground.now(), barrier), Cell::ZERO);
    let street: Vec<Cell> = (0..2)
        .flat_map(|side| (0..10).flat_map(move |along| [(side, along, 0), (side, along, 1)]))
        .map(|(side, along, lane)| ground.tile(side, along, lane))
        .collect();
    ground.close(&street);
    back.walked(ground.now(), ground.tile(0, 8, 0));
    assert_eq!(back.from(ground.now(), barrier), Cell::ZERO);
}
