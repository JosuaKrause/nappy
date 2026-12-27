//! Litter on a recorded city. Carries the litter of `test_city_decay.gd`.

use super::*;
use crate::fixtures::tests::recorded;
use base::CellRect;

/// On the last day one tile in twenty has a piece, half as many on a day half as damaged, none before the fifth. In the
/// middle of a sidewalk it lies loose within 8 px; of what lies beside a curb or a wall a quarter has drifted to 5 px
/// from it, as a drift that lies along it.
#[test]
fn litter_grows_with_the_days_and_drifts_against_what_stands_beside_it() {
    let (_, mut draft) = recorded(4242, false);
    let block = draft.laid().lattice().block_rect(Cell::new(5, 5));
    draft.fill_rect(block, TileType::Square);
    let today = draft.so_far().today.clone();
    let map = draft.finish();
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let marks = map.chalk_marks();
    let ground = [TileType::Sidewalk, TileType::Alley, TileType::Square];
    let tiles: usize = ground
        .iter()
        .map(|&kind| city.tiles_of_type(kind).len())
        .sum();
    assert!(placed(city, 4, marks).is_empty());
    for (day, share) in [(9, 0.025), (14, 0.05)] {
        let there = placed(city, day, marks).len() as f64 / tiles as f64;
        assert!((there / share - 1.0).abs() < 0.12, "day {day}: {there}");
    }
    let (mut beside, mut drifted) = (0, 0);
    let mut pictures = std::collections::BTreeSet::new();
    let mut kinds = std::collections::BTreeSet::new();
    for (picture, at) in placed(city, 14, marks) {
        pictures.insert(picture);
        let tile = city.world_to_tile(at);
        assert!(ground.contains(&city.tile_at(tile)));
        kinds.insert(city.tile_at(tile) as u8);
        let edge = edge_beside(city, tile);
        beside += i32::from(edge != Cell::ZERO);
        let rect = map.grid().rect_of(CellRect::at(tile, Cell::ONE));
        let off = (at - rect.center()).abs();
        if !picture.contains("drift") {
            assert!(off.x() <= 8.0 && off.y() <= 8.0, "{at:?}");
            continue;
        }
        drifted += 1;
        assert_eq!(picture.ends_with("up"), edge.x != 0, "along the edge");
        let half = rect.size * 0.5;
        let wanted = Vec2::new(
            if edge.x == 0 { 0.0 } else { half.x() - 5.0 },
            if edge.y == 0 { 0.0 } else { half.y() - 5.0 },
        );
        assert!(off.distance_to(wanted) < 0.01, "{off:?} for {wanted:?}");
    }
    let share = f64::from(drifted) / f64::from(beside);
    assert!((share - 0.25).abs() < 0.04, "{share}");
    assert_eq!(kinds.len(), 3, "on squares too");
    assert_eq!(
        pictures.len(),
        PICTURES.len(),
        "every picture lies somewhere"
    );
}

/// Wind leaves things at a curb and at a wall, but not at the wall below a sidewalk, whose roof would hide them.
#[test]
fn litter_drifts_to_the_curb_and_to_a_wall_she_can_see() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let mut seen = std::collections::BTreeSet::new();
    let size = map.size_in_tiles();
    for tile in CellRect::at(Cell::ZERO, size).cells() {
        let edge = edge_beside(city, tile);
        if edge == Cell::ZERO {
            continue;
        }
        let beside = city.tile_at(tile + edge);
        let is_wall = beside == TileType::Building;
        assert!(is_wall || beside == TileType::Road, "{beside:?}");
        assert!(!(is_wall && edge == Cell::DOWN), "{tile:?}");
        seen.insert((is_wall, edge.x, edge.y));
    }
    assert_eq!(seen.len(), 7, "four curbs and three walls: {seen:?}");
}
