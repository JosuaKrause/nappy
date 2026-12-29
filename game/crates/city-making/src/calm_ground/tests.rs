use super::*;
use crate::tests::stand_ins::{roads_of, sizes_named};
use base::CitySizes;
use facts::CityDraft;

fn block(x: i32, y: i32) -> CellRect {
    CellRect::new(x, y, 1, 1)
}

/// The shortest day there can be, on the game's own streets: the least walk to calm ground in a straight line, the calm
/// stretch from what that walk banked, and the walk home. It stays near the minute the day is aimed at, so that dusk is a
/// grace and not the opponent: a floor under half a minute would be a day over before it starts.
#[test]
fn the_shortest_day_there_can_be_is_near_a_minute_and_leaves_dusk_far_off() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let (up, across) = (lattice.up(), lattice.across());
    let tile = (up.period_px() + across.period_px()) / (up.period() + across.period()) as f64;
    let leg = least_walk_to_calm(&lattice) as f64 * tile / tuning::WALK_SPEED;
    let banked = tuning::SLEEPINESS_GAIN_WALKING * leg;
    let zone = tuning::CALM_ZONE_BLOCKS * tuning::CALM_ZONE_BLOCKS;
    let stretch = (tuning::METER_MAX - banked) / tuning::sleepiness_gain_calm(zone as f64);
    let shortest = leg + stretch + leg;
    assert!(shortest > 30.0, "{shortest} s is no walk at all");
    assert!(shortest < 90.0, "{shortest} s is far past the minute");
    for day in 1..=tuning::RUN_LENGTH_DAYS {
        let whole = tuning::day_length(day);
        assert!(shortest < whole * 0.6, "day {day}: {shortest} s of {whole}");
    }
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
