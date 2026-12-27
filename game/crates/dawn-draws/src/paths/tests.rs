//! Rules of the shut ground and her paths over it, on squares of sidewalk with houses drawn into them.

use super::*;
use crate::tests::{city, lattice, rows};
use base::TileType;
use facts::map::city_draft::CityDraft;

/// Twelve tiles square, a row of houses across it but for a gap at x 5 and another at x 10.
fn walled() -> CityDraft {
    let walls: Vec<(i32, i32)> = (0..12)
        .filter(|x| *x != 5 && *x != 10)
        .map(|x| (x, 6))
        .collect();
    city(12, &walls)
}

const GAP: Cell = Cell { x: 5, y: 6 };
const OTHER_GAP: Cell = Cell { x: 10, y: 6 };
const FROM: Cell = Cell { x: 5, y: 3 };

fn body(city: CityNow<'_>, tile: Cell) -> EventPlan {
    let row = rows().by_id("market_stall").expect("a row with a body");
    EventPlan::new(&row, city.tile_to_world(tile), &[])
}

fn reached(city: CityNow<'_>, paths: &dyn DayPaths) -> Vec<Cell> {
    let center = city.tile_to_world(FROM);
    let found = paths.paths_over(city, &[FROM], center, 1000.0);
    found.into_iter().map(|(tile, _)| tile).collect()
}

#[test]
fn more_is_shut_on_a_value_of_its_own_and_as_if_it_had_stood_from_the_first() {
    let draft = walled();
    let city = draft.so_far();
    let (first, second) = (body(city, GAP), body(city, OTHER_GAP));
    let far = Cell::new(5, 10);
    let one = Paths::of(city, &[&first]);
    let two = one.with_more(city, &[&second]);
    assert!(two.is_shut(GAP) && two.is_shut(OTHER_GAP));
    assert!(!one.is_shut(OTHER_GAP), "the first value is as it was");
    assert!(reached(city, &one).contains(&far));
    assert!(!reached(city, two.as_ref()).contains(&far));
    assert_eq!(
        reached(city, two.as_ref()),
        reached(city, &Paths::of(city, &[&first, &second]))
    );
    // A plan with no body shuts nothing more, nor does a door's.
    let mut door = body(city, OTHER_GAP);
    door.stand_as_a_door();
    let unplaced = EventPlan::new(second.row(), Vec2::INF, &[]);
    let same = one.with_more(city, &[&door, &unplaced]);
    assert!(!same.is_shut(OTHER_GAP));
    assert_eq!(reached(city, same.as_ref()), reached(city, &one));
}

/// A body at the map's edge shuts tiles past it too, and each tile is shut that is on the list and no other.
#[test]
fn a_tile_is_shut_where_the_list_of_what_is_shut_has_it_past_the_edge_too() {
    let draft = walled();
    let city = draft.so_far();
    let paths = Paths::of(city, &[&body(city, Cell::ZERO), &body(city, GAP)]);
    assert!(paths.shut().iter().any(|tile| !city.in_bounds(*tile)));
    for tile in CellRect::new(-4, -4, 24, 24).cells() {
        assert_eq!(paths.is_shut(tile), paths.shut().has(&tile), "{tile:?}");
    }
}

#[test]
fn closed_streets_and_soft_seals_are_shut_with_no_plan_at_all() {
    let draft = walled();
    let mut today = facts::Today::new(draft.laid());
    today.seal_soft_tile(GAP);
    let city = CityNow {
        map: draft.laid(),
        today: &today,
    };
    let none = Paths::of(city, &[]);
    assert!(none.is_shut(GAP) && !none.is_shut(OTHER_GAP));
    assert!(none.with_more(city, &[]).is_shut(GAP));
    assert!(!Paths::of(draft.so_far(), &[]).is_shut(GAP));

    // A street is closed on a generated lattice's ground, since a drawn map has no street to close.
    let lattice = lattice();
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    let size = draft.so_far().size_in_tiles();
    draft.fill_rect(CellRect::at(Cell::ZERO, size), TileType::Sidewalk);
    let mut today = facts::Today::new(draft.laid());
    let street = draft.so_far().map.street_segments()[20];
    let closure = facts::RoadClosure::of_a_street(facts::ClosureKind::Crane, street);
    today.close_streets(draft.laid(), &[closure], &[]);
    let city = CityNow {
        map: draft.laid(),
        today: &today,
    };
    let closed: Vec<Cell> = today.closed_tile_set().iter().copied().collect();
    let paths = Paths::of(city, &[]);
    assert!(!closed.is_empty() && closed.iter().all(|tile| paths.is_shut(*tile)));
    assert!(!Paths::of(draft.so_far(), &[]).is_shut(closed[0]));
}

/// The walk ends at the circle and begins from shut ground she stands in, but not from a house.
#[test]
fn her_paths_over_it_keep_inside_the_circle_and_walk_out_of_a_body() {
    let draft = walled();
    let city = draft.so_far();
    let paths = Paths::of(city, &[&body(city, GAP)]);
    let center = city.tile_to_world(FROM);
    let radius = city.tile_to_world(Cell::new(8, 3)).distance_to(center);
    let found = paths.paths_over(city, &[FROM], center, radius);
    assert_eq!(found[0], (FROM, 0.0));
    let has = |found: &[(Cell, f64)], x, y| found.iter().any(|(at, _)| *at == Cell::new(x, y));
    assert!(has(&found, 7, 3) && !has(&found, 8, 3));
    for (tile, far) in &found {
        assert_eq!(*far, city.tile_to_world(*tile).distance_to(center));
    }
    let out = paths.paths_over(city, &[GAP], city.tile_to_world(GAP), 100.0);
    assert!(has(&out, 5, 5) && has(&out, 5, 7));
    let house = Cell::new(2, 6);
    assert!(
        paths
            .paths_over(city, &[house], city.tile_to_world(house), 100.0)
            .is_empty()
    );
}
