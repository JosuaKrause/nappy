use super::*;
use crate::tests::stand_ins::{roads_of, sizes_named};
use facts::CityDraft;

fn block(x: i32, y: i32) -> CellRect {
    CellRect::new(x, y, 1, 1)
}

/// Periods of 19 and 14 on blocks of eight: 36 tiles, so three blocks clear it across and four down.
#[test]
fn how_near_is_too_near_follows_from_the_least_walk() {
    let lattice = roads_of(7, 2);
    assert_eq!(least_walk_to_calm(&lattice), 36);
    assert_eq!(least_walk_to_calm(&roads_of(2, 2)), 30);
    for (across, down, is_near) in [
        (2, 3, true),
        (3, 1, false),
        (1, 4, false),
        (3, 3, false),
        (0, 0, true),
    ] {
        for way in [1, -1] {
            let at = block(5 + across * way, 5 + down * way);
            assert_eq!(is_too_near_the_home(at, &lattice), is_near, "{at:?}");
        }
    }
    assert!(
        is_too_near_the_home(CellRect::new(1, 5, 3, 1), &lattice),
        "one block of it"
    );
}

#[test]
fn calm_keeps_off_the_edge_and_the_two_columns_beside_the_main_road() {
    let mut city = CityDraft::new(&sizes_named("even"), sizes_named("even").ground_rule());
    city.lay_main_road(8);
    let may = |at: CellRect| calm_may_lie_here(at, city.laid());
    for edge in [block(0, 1), block(1, 0), block(10, 1), block(1, 10)] {
        assert!(!may(edge), "{edge:?}");
    }
    assert!(may(block(1, 1)) && may(block(9, 9)));
    assert!(!may(block(7, 1)) && !may(block(8, 1)));
    assert!(may(block(6, 1)) && may(block(9, 1)));
    assert!(
        !may(CellRect::new(6, 1, 2, 1)),
        "one of its columns is beside it"
    );
}

/// Corners count, and every kind of calm.
#[test]
fn a_neighbor_is_calm_of_any_kind_in_the_whole_ring() {
    for kind in [
        BlockPurpose::Park,
        BlockPurpose::Forest,
        BlockPurpose::QuietSquare,
        BlockPurpose::Courtyard,
    ] {
        let mut purposes = Purposes::new();
        purposes.insert(Cell::new(3, 3), kind);
        assert!(has_a_calm_neighbor(&purposes, block(4, 4)));
        assert!(has_a_calm_neighbor(&purposes, block(3, 2)));
        assert!(has_a_calm_neighbor(&purposes, CellRect::new(1, 1, 2, 2)));
        assert!(
            !has_a_calm_neighbor(&purposes, block(3, 3)),
            "it is no neighbor of itself"
        );
        assert!(!has_a_calm_neighbor(&purposes, block(5, 3)));
    }
    let mut purposes = Purposes::new();
    purposes.insert(Cell::new(3, 3), BlockPurpose::Civic);
    assert!(!has_a_calm_neighbor(&purposes, block(4, 4)));
}
