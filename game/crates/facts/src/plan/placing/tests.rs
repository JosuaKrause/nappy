//! The rules of placing that need no city. What a body shuts and how much room it has are held to the old game's answers
//! in `tests/old_game_plans`.

use super::*;

#[test]
fn a_barrier_stands_in_the_last_tile_at_either_end_of_an_alley() {
    let up = CellRect::new(10, 20, 2, 8);
    assert_eq!(
        alley_mouth_rect(up, true, true),
        CellRect::new(10, 20, 2, 1)
    );
    assert_eq!(
        alley_mouth_rect(up, true, false),
        CellRect::new(10, 27, 2, 1)
    );
    let across = CellRect::new(10, 20, 8, 2);
    assert_eq!(
        alley_mouth_rect(across, false, true),
        CellRect::new(10, 20, 1, 2)
    );
    assert_eq!(
        alley_mouth_rect(across, false, false),
        CellRect::new(17, 20, 1, 2)
    );
}

#[test]
fn a_car_comes_level_with_her_or_further_up_its_road_and_never_nearer_than_a_tile() {
    assert_eq!(place_on_its_road(100.0, 400.0, &mut |_| true), Some(100.0));
    assert_eq!(place_on_its_road(-50.0, 400.0, &mut |_| true), Some(32.0));
}

#[test]
fn a_car_comes_from_the_first_place_that_allows_it_and_from_none_past_its_road() {
    let mut asked = Vec::new();
    let from = place_on_its_road(100.0, 400.0, &mut |up| {
        asked.push(up);
        up > 110.0
    });
    assert_eq!(from, Some(116.0));
    assert_eq!(asked, [100.0, 108.0, 116.0]);
    assert_eq!(place_on_its_road(100.0, 400.0, &mut |_| false), None);
    assert_eq!(place_on_its_road(401.0, 400.0, &mut |_| true), None);
}
