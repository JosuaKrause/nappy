//! What a seal that stands whole, as a scene recipe's does, writes on the day.

use super::*;
use crate::drawn::{City, city, rows};
use crate::ground::SealGround;
use crate::pictures::candidate_named;
use crate::sites::seal_street;
use base::TileType;
use facts::WorldMap;

/// The day's ground after the picture `id` stood whole on a street running across, and the bodies it stood.
fn stood(city: &City, id: &str) -> (Today, SitedSeal) {
    let rows = rows();
    let walk = city.walk(&[]);
    let ground = SealGround {
        rows: &rows,
        city: city.now(),
        walk: &walk,
        trees: city.map().fixtures().refused_tiles(),
    };
    let candidate = candidate_named(id).expect("a picture");
    let (seal, _) = seal_street(ground, &city.street(8, 2, false), &candidate, true, &[]);
    let mut today = city.today();
    seal.stand_whole(city.map(), &mut today);
    (today, seal)
}

#[test]
fn a_hard_seal_stood_whole_holds_its_street_and_a_loud_one_for_its_noise_too() {
    let city = city();
    let street = city.street(8, 2, false).key();
    for (id, is_loud) in [("barricade_seal", false), ("car_accident_seal", true)] {
        let (today, _) = stood(&city, id);
        assert!(today.held_streets().is_for(street, HeldFor::Seal), "{id}");
        assert_eq!(
            today.held_streets().is_for(street, HeldFor::Noise),
            is_loud,
            "{id}"
        );
        assert!(today.soft_sealed_tiles().is_empty(), "{id}");
    }
}

#[test]
fn a_soft_pair_stood_whole_takes_both_sidewalks_and_leaves_the_street_open() {
    let city = city();
    let segment = city.street(8, 2, false);
    let (today, seal) = stood(&city, "cafe_pair");
    assert!(!today.held_streets().is_for(segment.key(), HeldFor::Seal));
    assert_eq!(seal.bodies().len(), 2);
    let middle = city.now().tile_rect_to_world(segment.tile_rect()).center();
    let sides: Vec<bool> = seal
        .bodies()
        .iter()
        .map(|body| body.body_at().y() < middle.y())
        .collect();
    assert_ne!(sides[0], sides[1]);
    for body in seal.bodies() {
        let tile = city.map().grid().tile_at(body.placed_at());
        assert!(today.soft_sealed_tiles().has(&tile));
    }
    for &tile in today.soft_sealed_tiles().iter() {
        assert_eq!(city.now().tile_at(tile), TileType::Sidewalk);
    }
}
