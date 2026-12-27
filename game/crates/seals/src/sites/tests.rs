//! The seal of one picture on one street, as a scene recipe asks for it.

use super::*;
use crate::drawn::{City, city, city_with_trees, key, rows};
use facts::DayWalk;
use facts::map::street_network::Segment;

fn sealed(city: &City, walk: &DayWalk, segment: &Segment, id: &str) -> (SitedSeal, Option<Cell>) {
    let rows = rows();
    let ground = SealGround {
        rows: &rows,
        city: city.now(),
        walk,
        trees: city.map().fixtures().refused_tiles(),
    };
    let candidate = candidate_named(id).expect("a picture");
    seal_street(ground, segment, &candidate, true, &[])
}

#[test]
fn a_street_is_sealed_with_the_picture_asked_for_on_that_street() {
    let city = city();
    let walk = city.walk(&[]);
    let segment = city.street(8, 2, false);
    let street = city.now().tile_rect_to_world(segment.tile_rect());
    for (id, row) in [
        ("barricade_seal", "barricade"),
        ("cafe_pair", "cafe_tables"),
    ] {
        let (seal, pit) = sealed(&city, &walk, &segment, id);
        assert_eq!(seal.candidate().id, id);
        assert!(!seal.bodies().is_empty(), "{id}");
        for body in seal.bodies() {
            assert_eq!(body.row_id(), row);
            assert!(street.has_point(body.placed_at()), "{id}");
        }
        assert_eq!(pit, None, "no tree is felled");
    }
}

#[test]
fn a_felled_tree_is_told_with_the_pit_it_leaves() {
    let city = city_with_trees(&[key(8, 2, false)]);
    let walk = city.walk(&[]);
    let segment = city.street(8, 2, false);
    let (seal, pit) = sealed(&city, &walk, &segment, FALLEN_TREE_SEAL_ID);
    assert!(!seal.bodies().is_empty());
    let pit = pit.expect("a pit");
    assert!(city.map().fixtures().refused_tiles().has(&pit));
}
