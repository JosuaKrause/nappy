//! The walk back to the lesson's route on the drawn city: the route runs along [`Ground::street`] to its junction
//! and up to the next.

use super::*;
use crate::testing::{Ground, JUNCTION};
use base::CellRect;

fn laid() -> Ground {
    let mut ground = Ground::new();
    ground.lay_route(false, false);
    ground
}

fn cells(rect: CellRect) -> Vec<Cell> {
    (rect.position.x..rect.end().x)
        .flat_map(|x| (rect.position.y..rect.end().y).map(move |y| Cell::new(x, y)))
        .collect()
}

/// The steps from `tile` and the step toward the route, facing `heading`.
fn ask(ground: &Ground, way: &mut WayToRoute, tile: Cell, heading: Vec2) -> (i64, Cell) {
    let route = ground.route.as_ref().expect("laid");
    (
        way.steps_from(ground.now(), route, tile),
        way.toward(ground.now(), route, tile, heading),
    )
}

/// A street that leads away from the route: the one past the next junction box to the right.
fn away(ground: &Ground) -> CellRect {
    ground.lattice.street_rect(JUNCTION + Cell::RIGHT, true)
}

#[test]
fn on_the_route_there_is_no_step_and_no_way() {
    let ground = laid();
    let on = ground.tile(0, 4, 0);
    assert_eq!(
        ask(&ground, &mut WayToRoute::default(), on, Vec2::RIGHT),
        (0, Cell::ZERO)
    );
}

#[test]
fn every_lane_of_a_street_that_leads_away_points_along_it_back_and_one_step_is_one_nearer() {
    let ground = laid();
    let mut way = WayToRoute::default();
    let street = away(&ground);
    for along in [0, 3, 7] {
        for lane in 0..street.size.y {
            let tile = street.position + Cell::new(along, lane);
            let (steps, step) = ask(&ground, &mut way, tile, Vec2::RIGHT);
            assert_eq!(step, Cell::LEFT, "{along} along, lane {lane}");
            let (nearer, _) = ask(&ground, &mut way, tile + step, Vec2::RIGHT);
            assert_eq!(nearer, steps - 1);
        }
    }
    let first = ask(&ground, &mut way, street.position, Vec2::ZERO).0;
    let third = ask(
        &ground,
        &mut way,
        street.position + Cell::new(2, 0),
        Vec2::ZERO,
    )
    .0;
    assert_eq!(third, first + 2);
}

#[test]
fn on_a_street_the_step_runs_along_it_though_another_way_round_is_as_short() {
    let mut ground = laid();
    let street = away(&ground);
    // A wall across the street but for its far lane: from her lane the walk goes down and along, in either order.
    for lane in 0..street.size.y - 1 {
        ground
            .today
            .seal_soft_tile(street.position + Cell::new(3, lane));
    }
    let mut way = WayToRoute::default();
    let tile = street.position + Cell::new(5, 0);
    let (steps, step) = ask(&ground, &mut way, tile, Vec2::RIGHT);
    assert_eq!(
        ask(&ground, &mut way, tile + Cell::DOWN, Vec2::RIGHT).0,
        steps - 1,
        "down is one nearer too"
    );
    assert_eq!(step, Cell::LEFT);
}

#[test]
fn on_a_street_up_the_screen_the_step_runs_along_it_too() {
    let mut ground = laid();
    let street = ground.lattice.street_rect(JUNCTION, false);
    for lane in 0..street.size.x - 1 {
        ground
            .today
            .seal_soft_tile(street.position + Cell::new(lane, 3));
    }
    let mut way = WayToRoute::default();
    let tile = street.position + Cell::new(0, 5);
    let (steps, step) = ask(&ground, &mut way, tile, Vec2::DOWN);
    assert_eq!(
        ask(&ground, &mut way, tile + Cell::RIGHT, Vec2::DOWN).0,
        steps - 1,
        "across is one nearer too"
    );
    assert_eq!(step, Cell::UP);
}

#[test]
fn a_box_off_the_route_points_into_the_street_that_leads_back() {
    let ground = laid();
    let mut way = WayToRoute::default();
    for (side, back) in [
        (Cell::RIGHT, Cell::LEFT),
        (Cell::LEFT, Cell::RIGHT),
        (Cell::DOWN, Cell::UP),
    ] {
        for tile in cells(ground.lattice.box_rect(JUNCTION + side)) {
            let (steps, step) = ask(&ground, &mut way, tile, Vec2::ZERO);
            assert!(steps > 0 && step == back, "{tile:?}: {steps} {step:?}");
        }
    }
}

#[test]
fn from_open_ground_it_points_straight_and_a_tie_goes_against_her_heading() {
    let mut ground = Ground::with_a_square();
    ground.lay_route(false, false);
    let mut way = WayToRoute::default();
    let corner = ground.lattice.block_rect(JUNCTION + Cell::UP);
    // Three tiles from the street below and farther from the street to the left.
    let below = Cell::new(corner.position.x + 6, corner.end().y - 3);
    assert_eq!(ask(&ground, &mut way, below, Vec2::UP), (3, Cell::DOWN));
    // As far from the one as from the other.
    let tie = Cell::new(corner.position.x + 2, corner.end().y - 3);
    for (heading, step) in [
        (Vec2::UP, Cell::DOWN),
        (Vec2::RIGHT, Cell::LEFT),
        (Vec2::DOWN, Cell::LEFT),
        (Vec2::LEFT, Cell::DOWN),
    ] {
        assert_eq!(
            ask(&ground, &mut way, tie, heading),
            (3, step),
            "{heading:?}"
        );
    }
}

#[test]
fn a_seal_on_her_lane_is_walked_round() {
    let mut ground = laid();
    let street = away(&ground);
    let seal = street.position + Cell::new(5, 0);
    ground.today.seal_soft_tile(seal);
    let mut way = WayToRoute::default();
    let behind = seal + Cell::new(2, 0);
    let beside = seal + Cell::RIGHT;
    assert_eq!(ask(&ground, &mut way, behind, Vec2::RIGHT).1, Cell::LEFT);
    let (steps, step) = ask(&ground, &mut way, beside, Vec2::RIGHT);
    assert_eq!(step, Cell::DOWN, "never into the seal");
    assert_eq!(
        ask(&ground, &mut way, beside + step, Vec2::RIGHT).0,
        steps - 1
    );
    let (on_it, off_it) = ask(&ground, &mut way, seal, Vec2::RIGHT);
    assert_eq!(off_it, Cell::LEFT);
    assert_eq!(
        on_it,
        ask(&ground, &mut way, seal + Cell::LEFT, Vec2::RIGHT).0 + 1,
        "on the seal it is one more than its best neighbor"
    );
}

#[test]
fn ground_behind_closed_streets_has_no_way_and_a_new_walk_forgets_the_last_field() {
    let mut ground = laid();
    let junction = JUNCTION + Cell::RIGHT + Cell::RIGHT;
    let tile = ground.lattice.box_rect(junction).position + Cell::new(2, 2);
    let mut way = WayToRoute::default();
    assert!(ask(&ground, &mut way, tile, Vec2::ZERO).0 > 0);
    let arms = [
        ground.lattice.street_rect(junction, true),
        ground.lattice.street_rect(junction + Cell::LEFT, true),
        ground.lattice.street_rect(junction, false),
        ground.lattice.street_rect(junction + Cell::UP, false),
    ];
    for arm in arms {
        ground.close(&cells(arm));
    }
    assert!(
        ask(&ground, &mut way, tile, Vec2::ZERO).0 > 0,
        "the field stands through a walk"
    );
    way.begin_walk();
    assert_eq!(
        ask(&ground, &mut way, tile, Vec2::ZERO),
        (NO_WAY, Cell::ZERO)
    );
}

#[test]
fn a_sealed_tile_of_the_route_is_still_on_it() {
    let mut ground = laid();
    let on = ground.tile(0, 4, 0);
    ground.today.seal_soft_tile(on);
    assert_eq!(
        ask(&ground, &mut WayToRoute::default(), on, Vec2::RIGHT),
        (0, Cell::ZERO)
    );
}
