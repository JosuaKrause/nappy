//! The seal of one picture on one street, as a scene recipe asks for it.

use super::*;

mod shut;
use crate::drawn::{City, city, city_with, city_with_trees, key, rows};
use base::Vec2;
use facts::DayWalk;
use facts::map::street_network::Segment;
use facts::{CityFixtures, WorldMap};
use rows::fixture::{Fixture, Kind as FixtureKind};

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

#[test]
fn a_tree_is_felled_off_her_walk_where_one_can_be_and_off_the_end_of_a_route_before_anywhere() {
    let segment_key = key(8, 2, false);
    let bare = city();
    let segment = bare.street(8, 2, false);
    let rect = segment.tile_rect();
    let middle = rect.size.x / 2;
    // A tree at the middle of the street and one five tiles along.
    let [near, far] = [middle, middle + 5].map(|column| rect.position + Cell::new(column, 1));
    let trees = [near, far].map(|tile| {
        let at = bare.map().grid().middle_of(tile);
        Fixture::new(FixtureKind::StreetTree, at, tile, segment_key, Vec2::ZERO)
    });
    let fixtures = CityFixtures::new(&trees, bare.map().grid());
    let city = city_with(|draft| draft.lay_fixtures(fixtures));
    // A walk that carries routes on the upper row of tiles at `carried`, with a route's end on those at `ends`.
    let felled = |carried: &[Cell], ends: &[Cell]| {
        let DayWalk::Escape(mut walk) = city.walk(&[]) else {
            unreachable!("the plain walk");
        };
        for tile in carried {
            let upper = Cell::new(tile.x, rect.position.y);
            walk.tiles.insert(upper);
        }
        walk.end_tiles = ends
            .iter()
            .map(|tile| Cell::new(tile.x, rect.position.y))
            .collect();
        let walk = DayWalk::Escape(walk);
        sealed(&city, &walk, &segment, FALLEN_TREE_SEAL_ID).1
    };
    let beside = rect.position + Cell::new(0, 0);
    assert_eq!(felled(&[near], &[beside]), Some(far), "off the walk");
    assert_eq!(
        felled(&[near, far], &[near]),
        Some(far),
        "off the route's end"
    );
    assert_eq!(
        felled(&[near, far], &[near, far]),
        Some(near),
        "a tree all the same"
    );
}

#[test]
fn where_no_tile_is_clear_of_the_walk_a_seal_still_stands_off_the_end_of_a_route() {
    let city = city();
    let segment = city.street(8, 2, false);
    let rect = segment.tile_rect();
    let middle = rect.position.x + rect.size.x / 2;
    let DayWalk::Escape(mut walk) = city.walk(&[]) else {
        unreachable!("the plain walk");
    };
    // Routes touch the upper sidewalk every few tiles, so that the pair reaches one wherever it stands.
    for column in [4, 7] {
        walk.tiles.insert(rect.position + Cell::new(column, 0));
    }
    let ends = base::CellRect::new(middle, rect.position.y, 1, rect.size.y);
    walk.end_tiles = ends.cells().collect();
    let (seal, _) = sealed(
        &city,
        &DayWalk::Escape(walk),
        &segment,
        "skip_scaffolding_pair",
    );
    let ground = city.now().tile_rect_to_world(ends);
    for body in seal.bodies() {
        assert!(!ground.has_point(body.body_at()));
    }
}
