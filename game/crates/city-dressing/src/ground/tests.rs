//! The ground's pieces on a recorded city. Carries `test_ground_tiles.gd` and the cracks of `test_city_decay.gd`.

use super::*;
use crate::fixtures::tests::recorded;
use base::tuning::RUN_LENGTH_DAYS;

#[test]
fn cracks_grow_with_the_days_and_keep_off_painted_road() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let size = map.size_in_tiles();
    let mut before = Vec::new();
    let mut cracked = Vec::new();
    for day in [1, 6, 10, RUN_LENGTH_DAYS] {
        let now: Vec<(Cell, i64)> = (0..size.y)
            .flat_map(|y| (0..size.x).map(move |x| Cell::new(x, y)))
            .filter_map(|tile| {
                let piece = ground_of(city, tile, day);
                let whole = ground_of(city, tile, 1);
                (piece != whole).then_some((tile, piece))
            })
            .collect();
        for &(tile, _) in &now {
            if city.tile_at(tile) == TileType::Road {
                assert!(may_crack(city, tile), "painted road at {tile:?}");
            }
        }
        for tile in before {
            assert!(
                now.iter().any(|&(other, _)| other == tile),
                "{tile:?} mended"
            );
        }
        before = now.iter().map(|&(tile, _)| tile).collect();
        cracked.push(now.len());
    }
    assert!(cracked[0] == 0 && cracked[1] > 0, "{cracked:?}");
    assert!(
        cracked.is_sorted() && cracked[3] > cracked[1],
        "{cracked:?}"
    );
}
