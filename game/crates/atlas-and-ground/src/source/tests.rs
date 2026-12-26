//! The rules of `source.rs`: what a tile past the city's edge is painted with and the route's yellow on a curb.

use super::*;
use crate::fakes::{Floors, Sheet, game_lattice, streets};
use base::{CellRect, TileType, Vec2};
use facts::{AuthoredScene, CityNow, DayWalk, EscapeWalk, Stretch};

const SIDE: i32 = 40;

fn source(city: CityNow<'_>, floors: &Floors, route: Option<&DayWalk>, tile: Cell) -> i64 {
    let sheet = Sheet::new([]);
    let asked = GroundAsk {
        city,
        dressing: floors,
        route,
        pictures: &sheet,
    };
    source_of(&asked, tile)
}

#[test]
fn past_the_edge_lies_what_the_city_stops_at_and_the_main_road_goes_on() {
    let lattice = game_lattice();
    let mut city = streets(&lattice, Cell::new(SIDE, SIDE), |_| None);
    city.lay_main_road(1);
    let floors = Floors::new(|tile| i64::from(tile.y) + 100);
    let ground = |x, y| source(city.so_far(), &floors, None, Cell::new(x, y));
    for (x, y, expected) in [
        (0, -12, tiles::MOUNTAIN_FOOT),
        (0, -13, tiles::MOUNTAIN),
        (-9, -1, tiles::MOUNTAIN_FOOT),
        (0, SIDE, tiles::BULKHEAD),
        (0, SIDE + 1, tiles::WATER),
        (-1, 5, tiles::FENCE),
        (SIDE, 5, tiles::FENCE_EAST),
        (-3, 5, tiles::GRASS),
        (-4, 5, tiles::FOREST),
        (SIDE + 3, 5, tiles::FOREST),
    ] {
        assert_eq!(ground(x, y), expected, "{x},{y}");
    }
    let spine = (lattice.up().start_of(1) + lattice.up().road_start()) as i32;
    assert_eq!(ground(spine, SIDE + 35), 139, "the bridge");
    assert_eq!(ground(spine, -2), 100, "the tunnel");
    assert_eq!(ground(spine, -3), tiles::MOUNTAIN_FOOT);
}

#[test]
fn a_curb_on_the_walk_is_the_yellow_one() {
    let lattice = game_lattice();
    let city = streets(&lattice, Cell::new(SIDE, SIDE), |_| None);
    let (marked, plain) = (Cell::new(3, 3), Cell::new(4, 3));
    let walk = DayWalk::Escape(Box::new(EscapeWalk {
        streets: Vec::new(),
        tiles: base::OrderedSet::new(),
        street_tiles: [marked].into_iter().collect(),
        end_tiles: base::OrderedSet::new(),
        starts_in: None,
        start: Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }));
    for &(curb, twin) in tiles::ROUTE_KERB_TWIN {
        let floors = Floors::new(move |_| curb);
        assert_eq!(source(city.so_far(), &floors, Some(&walk), marked), twin);
        assert_eq!(source(city.so_far(), &floors, Some(&walk), plain), curb);
        assert_eq!(source(city.so_far(), &floors, None, marked), curb);
    }
}

/// The paint of `tile` of a city with `scene` laid over it, all sidewalk by the day.
fn source_in_a_scene(scene: AuthoredScene, tile: Cell) -> i64 {
    let lattice = game_lattice();
    let mut city = streets(&lattice, Cell::new(SIDE, SIDE), |_| None);
    city.lay_a_scene(scene);
    let floors = Floors::new(|_| tiles::SIDEWALK);
    source(city.so_far(), &floors, None, tile)
}

#[test]
fn a_scene_that_shows_a_window_of_its_city_has_an_alleys_floor_all_round_it() {
    let window = CellRect::new(4, 4, 8, 8);
    let scene = |has_exterior| AuthoredScene {
        window,
        has_exterior,
        ..AuthoredScene::default()
    };
    for tile in [
        Cell::new(3, 4),
        Cell::new(12, 4),
        Cell::new(-3, 4),
        Cell::new(4, SIDE + 5),
    ] {
        assert_eq!(
            source_in_a_scene(scene(true), tile),
            tiles::ALLEY,
            "{tile:?}"
        );
    }
    assert_eq!(
        source_in_a_scene(scene(true), Cell::new(4, 4)),
        tiles::SIDEWALK
    );
    assert_eq!(
        source_in_a_scene(scene(false), Cell::new(3, 4)),
        tiles::SIDEWALK
    );
}

#[test]
fn a_stretch_laid_by_hand_has_nothing_painted_round_it() {
    let inside = Cell::new(5, 5);
    let scene = AuthoredScene {
        stretch: Some(Stretch {
            tiles: [(inside, TileType::Sidewalk)].into_iter().collect(),
            ..Stretch::default()
        }),
        ..AuthoredScene::default()
    };
    assert_eq!(source_in_a_scene(scene.clone(), inside), tiles::SIDEWALK);
    for tile in [Cell::new(6, 5), Cell::new(-3, 5), Cell::new(5, SIDE + 5)] {
        assert_eq!(source_in_a_scene(scene.clone(), tile), -1, "{tile:?}");
    }
}

#[test]
fn a_tile_of_grass_or_forest_is_one_of_eight_by_its_seed_and_place_and_every_other_the_only_one() {
    for ground in [tiles::GRASS, tiles::FOREST] {
        let mut seen = std::collections::BTreeSet::new();
        for x in 0..200 {
            seen.insert(variant_of(ground, 4242, Cell::new(x, 0)));
        }
        assert_eq!(
            seen.into_iter().collect::<Vec<_>>(),
            [0, 1, 2, 3, 4, 5, 6, 7]
        );
        let another_seed = (0..200).any(|x| {
            let tile = Cell::new(x, 0);
            variant_of(ground, 4242, tile) != variant_of(ground, 4243, tile)
        });
        assert!(another_seed);
    }
    assert!((0..200).all(|x| variant_of(tiles::ROAD, 4242, Cell::new(x, 0)) == 0));
}
