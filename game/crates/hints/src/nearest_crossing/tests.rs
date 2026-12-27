use super::*;
use crate::testing::{Ground, JUNCTION};
use facts::WorldMap;

#[test]
fn a_crosswalk_is_found_within_ten_tiles_each_way() {
    let ground = Ground::new();
    let box_at = ground.lattice.box_rect(JUNCTION);
    let stripes = (0..box_at.size.x)
        .map(|x| box_at.position + Cell::new(x, 0))
        .find(|tile| ground.now().is_crossing(*tile))
        .expect("stripes on the box");
    for (off, near) in [(10, true), (11, false)] {
        // Far enough into the street that no other box's stripes reach.
        let from = stripes + Cell::new(off, 0);
        let expect = near && ground.now().is_crossing(stripes);
        let answer = NearestCrossing::default().is_near(&ground.now(), from);
        if near {
            assert_eq!(answer, expect);
        }
        assert_eq!(NearestCrossing::reaches(from, stripes), near);
    }
    let without = Ground::without_crossings();
    assert!(!NearestCrossing::default().is_near(&without.now(), stripes));
}

#[test]
fn the_answer_is_kept_for_its_tile_until_forgotten() {
    let ground = Ground::new();
    let none = Ground::without_crossings();
    let tile = ground.lattice.box_rect(JUNCTION).position;
    let mut crossings = NearestCrossing::default();
    assert!(crossings.is_near(&ground.now(), tile));
    assert!(crossings.is_near(&none.now(), tile), "the kept answer");
    crossings.forget();
    assert!(!crossings.is_near(&none.now(), tile));
}
