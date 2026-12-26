//! The rules of `ground.rs`, carried over from `tests/test_scenery_ground.gd`, `tests/test_scenery_water.gd` and
//! `tests/test_scenery_residency.gd`: which squares a view asks for, that every tile fills the rectangle the map gives it
//! on tiles that are not 32 px, what reaches the list, and that the ground laid again is the same ground.

use super::*;
use crate::fakes::{Floors, Sheet, game_lattice, lattice_of, streets};
use base::{StreetLattice, Vec2};
use facts::CityDraft;
use paint::{HarborPicture, PictureNow};
use rows::ground_tiles as tiles;

mod old_game;

/// Two floors in turn, so that each tile's pieces come from another picture than those of the tiles beside it.
fn floor_of(tile: Cell) -> i64 {
    if (tile.x + tile.y).rem_euclid(2) == 0 {
        tiles::SIDEWALK
    } else {
        tiles::ROAD
    }
}

/// A square of tiles of each size the game's streets and blocks have, or, on `uneven`, of other sizes.
fn uneven() -> StreetLattice {
    lattice_of(&[
        ("block", "11x12"),
        ("tile", "40x28"),
        ("streets-up", "96,176"),
        ("streets-across", "64,80"),
    ])
}

/// A city of 24 by 24 tiles of buildings, which the ground painted by a fake lays.
fn city_on(lattice: &StreetLattice) -> CityDraft {
    streets(lattice, Cell::new(24, 24), |_| Some('#'))
}

fn view_of(view: Rect) -> DrawList {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view,
        ..PictureNow::default()
    });
    list
}

/// What `ground` writes of the view `view`.
fn drawn(ground: &mut Ground, city: &CityDraft, floors: &Floors, view: Rect) -> Vec<Drawn> {
    let sheet = Sheet::of_the_ground_pictures();
    let asked = GroundAsk {
        city: city.so_far(),
        dressing: floors,
        route: None,
        pictures: &sheet,
    };
    let mut list = view_of(view);
    ground.draw(&asked, &mut list);
    list.drawn().to_vec()
}

#[test]
fn a_view_ending_on_a_tiles_line_asks_for_nothing_past_it() {
    let lattice = uneven();
    let city = city_on(&lattice);
    let grid = city.so_far().map.grid().clone();
    let line = grid.start_of(Cell::new(CHUNK_TILES, CHUNK_TILES));
    let keys = |position: Vec2, size: Vec2| keys_in(Rect::at(position, size), &grid);
    let (here, east, south) = (Cell::ZERO, Cell::new(1, 0), Cell::new(0, 1));
    assert_eq!(keys(Vec2::ZERO, line), [here]);
    assert_eq!(keys(Vec2::ZERO, line + Vec2::new(1.0, 0.0)), [here, east]);
    assert_eq!(keys(Vec2::ZERO, line + Vec2::new(0.0, 1.0)), [here, south]);
    assert_eq!(keys(line, Vec2::ONE), [Cell::ONE]);
    assert_eq!(
        keys(Vec2::ZERO, Vec2::ZERO),
        [] as [Cell; 0],
        "a view of no area"
    );
    let before = Vec2::new(-1.0, -1.0);
    assert_eq!(keys(before, Vec2::ONE), [Cell::new(-1, -1)]);
}

#[test]
fn every_tiles_floor_fills_the_rectangle_the_map_gives_it() {
    for lattice in [game_lattice(), uneven()] {
        let city = city_on(&lattice);
        let floors = Floors::new(floor_of);
        let sheet = &Sheet::of_the_ground_pictures();
        let asked = GroundAsk {
            city: city.so_far(),
            dressing: &floors,
            route: None,
            pictures: sheet,
        };
        let grid = asked.city.map.grid();
        let mut paving = Paving::new(asked.city);
        for key in [Cell::new(0, 0), Cell::new(1, 2), Cell::new(1, 1)] {
            let region = lay(&mut paving, &asked, key);
            let first = key * CHUNK_TILES;
            let square = CellRect::at(first, Cell::new(CHUNK_TILES, CHUNK_TILES));
            // Only the floors: what the streets lay over them is `paving.rs`'s.
            let floors_of = |source| {
                region
                    .pieces
                    .iter()
                    .filter(move |piece| sheet.what(piece.picture).0 == source)
            };
            for tile in square.cells() {
                let rect = grid.rect_of(CellRect::at(tile, Cell::ONE));
                let own: f64 = floors_of(floor_of(tile))
                    .filter(|piece| rect.has_point(piece.on.center()))
                    .map(|piece| piece.on.area())
                    .sum();
                assert_eq!(own, rect.area(), "{tile:?}");
            }
        }
    }
}

#[test]
fn the_list_holds_what_the_view_shows_and_no_more() {
    let lattice = game_lattice();
    let city = city_on(&lattice);
    let floors = Floors::new(floor_of);
    let mut ground = Ground::new(city.so_far());
    let one_tile = city.so_far().map.grid().rect_of(CellRect::new(3, 3, 1, 1));
    let shown = drawn(&mut ground, &city, &floors, one_tile.grow(-1.0));
    assert!(!shown.is_empty());
    for thing in &shown {
        let Shape::Part { on, .. } = thing.what else {
            panic!("the ground writes parts of pictures: {thing:?}");
        };
        assert_eq!(thing.layer, Layer::Ground);
        assert_eq!(thing.feet, on.end().y());
        assert!(on.intersects(one_tile), "{on:?}");
    }
}

#[test]
fn a_square_is_laid_when_the_view_first_reaches_it_and_again_after_a_repaint() {
    let lattice = game_lattice();
    let city = city_on(&lattice);
    let floors = Floors::new(floor_of);
    let mut ground = Ground::new(city.so_far());
    let view = city.so_far().map.grid().rect_of(CellRect::new(0, 0, 2, 2));
    let first = drawn(&mut ground, &city, &floors, view);
    let asked_once = floors.asked.borrow().len();
    assert!(asked_once > 0);
    assert_eq!(drawn(&mut ground, &city, &floors, view), first);
    assert_eq!(floors.asked.borrow().len(), asked_once, "it is kept");
    // Elsewhere and back: the same ground, and nothing of what was laid is laid anew.
    let far = city
        .so_far()
        .map
        .grid()
        .rect_of(CellRect::new(16, 16, 2, 2));
    drawn(&mut ground, &city, &floors, far);
    let asked_both = floors.asked.borrow().len();
    assert_eq!(drawn(&mut ground, &city, &floors, view), first);
    assert_eq!(floors.asked.borrow().len(), asked_both);
    ground.repaint();
    assert_eq!(drawn(&mut ground, &city, &floors, view), first);
    assert!(floors.asked.borrow().len() > asked_both, "laid anew");
}

#[test]
fn open_water_is_the_harbors_from_the_foot_of_the_wall_and_the_splash_stands_over_the_wall() {
    let lattice = game_lattice();
    let city = city_on(&lattice);
    let floors = Floors::new(floor_of);
    let grid = city.so_far().map.grid();
    let size = city.so_far().map.size_in_tiles();
    let wall = grid.rect_of(CellRect::new(2, size.y, 1, 1));
    let water = grid.rect_of(CellRect::new(2, size.y + 1, 1, 1));
    let mut ground = Ground::new(city.so_far());
    let shown = drawn(&mut ground, &city, &floors, wall.merge(water).grow(-1.0));
    let foot = wall.end().y();
    let parts = |of: HarborPicture, on_water: bool| {
        shown
            .iter()
            .filter_map(|thing| match thing.what {
                Shape::Harbor { picture, on, .. } if picture == of => Some(on),
                _ => None,
            })
            .filter(|on| (on.position.y() >= foot) == on_water)
            .count()
    };
    assert!(parts(HarborPicture::Water, true) > 0, "open water");
    assert_eq!(parts(HarborPicture::WetStone, false), 1);
    assert_eq!(parts(HarborPicture::Water, false), 1, "the splash");
    assert_eq!(parts(HarborPicture::WetStone, true), 0);
    // The splash is laid over the wall's own picture, not under it.
    let splash = shown
        .iter()
        .position(|thing| matches!(thing.what, Shape::Harbor { on, .. } if on.position.y() < foot));
    let wall_picture = shown
        .iter()
        .position(|thing| matches!(thing.what, Shape::Part { on, .. } if on.intersects(wall)));
    assert!(wall_picture < splash, "{wall_picture:?} {splash:?}");
}

#[test]
fn the_splash_stands_over_a_sea_wall_only_where_open_water_lies_south_of_it() {
    let lattice = game_lattice();
    let city = city_on(&lattice);
    // A wall in the middle of the city, with a floor south of it.
    let floors = Floors::new(|tile| {
        if tile.y == 2 {
            tiles::BULKHEAD
        } else {
            tiles::PRECINCT
        }
    });
    let mut ground = Ground::new(city.so_far());
    let view = city.so_far().map.grid().rect_of(CellRect::new(0, 0, 4, 4));
    let shown = drawn(&mut ground, &city, &floors, view);
    assert!(!shown.is_empty());
    assert!(
        shown
            .iter()
            .all(|thing| !matches!(thing.what, Shape::Harbor { .. }))
    );
}
