//! The checks on a pinned city that no whole recipe reaches in a set time, each asked on the maker's real city.

use super::*;
use crate::city::tests::{Checks, built, plain, with};

/// The maker rarely gives a pin up, so the check is handed a city and a pin it does not have.
#[test]
fn a_lot_that_did_not_get_its_purpose_is_refused() {
    let city = built(&plain()).expect("a plain scene");
    let map = city.map();
    let has = |blocks, purpose| {
        let pins = CityPins {
            lots: vec![PinnedLot { blocks, purpose }],
            ..CityPins::default()
        };
        let mut errors = Vec::new();
        let lattice = crate::tests::catalogue().lattice().clone();
        let draft = city_with_pins(
            1917503,
            &lattice,
            &CityPins::default(),
            &Checks,
            &mut RunTrace::new(),
        );
        survived(&draft, &pins, &mut errors);
        errors
    };
    let blocks = map.lot_blocks(Cell::new(1, 1));
    let purpose = map.starting_purpose(blocks.position);
    let other = if purpose == BlockPurpose::Park {
        BlockPurpose::Courtyard
    } else {
        BlockPurpose::Park
    };
    assert_eq!(has(blocks, purpose), Vec::<String>::new());
    assert_eq!(
        has(blocks, other),
        ["lot.replaced: requested purpose or footprint did not survive construction"]
    );
}

/// Her door is the tile under the home's left corner. City 47 has a tree whose other curb is a tile from it, and city 54
/// one whose other curb is two.
#[test]
fn no_tree_moves_to_beside_her_door() {
    let moved = |seed: i64, from: &str, to: &str| {
        let city = with(&plain(), "city.context_seed", &seed.to_string());
        let entry = format!(r#"[{{"from": {from}, "to": {to}}}]"#);
        built(&with(&city, "city.tree_moves", &entry))
            .err()
            .unwrap_or_default()
    };
    assert_eq!(
        moved(47, "[95, 112]", "[95, 109]"),
        ["tree_moves.to: must be the clear opposite curb of the same street"]
    );
    assert_eq!(moved(54, "[94, 112]", "[94, 109]"), Vec::<String>::new());
}

#[test]
fn a_closure_outside_the_window_is_refused() {
    let plain_city = built(&plain()).expect("a plain scene");
    let streets = plain_city.map().street_segments();
    let closed = streets.iter().find_map(|street| {
        let (at, axis) = (street.a(), i32::from(!street.is_horizontal()));
        let pin = format!(
            r#"[{{"segment": [{}, {}, {axis}], "kind": "roadworks"}}]"#,
            at.x, at.y
        );
        built(&with(&plain(), "city.closures", &pin)).ok()
    });
    let closed = closed.expect("the day may close a street");
    let map = closed.map();
    let scene = AuthoredScene {
        closures: map.scene().expect("a scene").closures.clone(),
        ..AuthoredScene::default()
    };
    let said = |bounds| {
        let mut errors = Vec::new();
        fits_the_window(map, &scene, bounds, &mut errors);
        errors.retain(|why| why.starts_with("extent.closure"));
        errors
    };
    let size = map.size_in_tiles();
    assert!(said(CellRect::new(0, 0, size.x, size.y)).is_empty());
    assert_eq!(
        said(CellRect::new(0, 0, 1, 1)),
        ["extent.closure: authored closure must fit inside the bounds"]
    );
}
