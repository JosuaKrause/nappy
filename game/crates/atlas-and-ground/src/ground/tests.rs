//! The rules of `ground.rs`, carried over from `tests/test_scenery_ground.gd`, `tests/test_scenery_water.gd` and
//! `tests/test_scenery_residency.gd`: which squares a view asks for, that every tile fills the rectangle the map gives it
//! on tiles that are not 32 px, what reaches the list, and that the ground laid again is the same ground.

use super::*;
use crate::fakes::{Floors, Sheet, game_lattice, lattice_of, streets, three_streets};
use crate::source::variant_of;
use base::{OrderedSet, StreetLattice, Vec2};
use facts::{CityDraft, DayWalk, EscapeWalk};
use paint::{HarborPicture, PictureNow};
use rows::ground_kit::{source_of, tinted_source_of};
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

/// Where a thing of the list counts as lying: a piece where it is, a piece of the harbor in the tile whose water or wall
/// it is (the splash is a strip in the wall's tile).
fn tile_of(thing: &Drawn, grid: &base::TileGrid) -> Rect {
    match thing.what {
        Shape::Harbor { on, .. } => {
            grid.rect_of(CellRect::at(grid.tile_at(on.center()), Cell::ONE))
        }
        Shape::Part { on, .. } => on,
        _ => panic!("the ground writes parts of pictures: {thing:?}"),
    }
}

/// The views about one tile, on each of its four sides: one that reaches half a px into it, and one that ends on its
/// line.
fn about(tile: Rect) -> [Rect; 8] {
    let (at, end) = (tile.position, tile.end());
    let (x, y) = (at.x() + 2.0, at.y() + 2.0);
    let small = 4.0;
    [
        Rect::new(at.x() - 40.0, y, 40.5, small),
        Rect::new(at.x() - 40.0, y, 40.0, small),
        Rect::new(end.x() - 0.5, y, 40.0, small),
        Rect::new(end.x(), y, 40.0, small),
        Rect::new(x, at.y() - 40.0, small, 40.5),
        Rect::new(x, at.y() - 40.0, small, 40.0),
        Rect::new(x, end.y() - 0.5, small, 40.0),
        Rect::new(x, end.y(), small, 40.0),
    ]
}

#[test]
fn a_view_is_given_all_that_reaches_into_it_by_half_a_px_on_each_side_and_nothing_beside_it() {
    let lattice = game_lattice();
    let city = city_on(&lattice);
    let floors = Floors::new(floor_of);
    let grid = city.so_far().map.grid().clone();
    let size = city.so_far().map.size_in_tiles();
    let tile = |x, y| grid.rect_of(CellRect::new(x, y, 1, 1));
    // A floor in the middle of a square, the first floor of the next square, the wall with its splash and the water.
    for of in [
        tile(3, 3),
        tile(CHUNK_TILES, CHUNK_TILES),
        tile(9, size.y),
        tile(9, size.y + 2),
    ] {
        let around = of.grow(300.0);
        let all = drawn(&mut Ground::new(city.so_far()), &city, &floors, around);
        for view in about(of) {
            let shown = drawn(&mut Ground::new(city.so_far()), &city, &floors, view);
            let expected: Vec<Drawn> = all
                .iter()
                .filter(|thing| tile_of(thing, &grid).intersects(view))
                .cloned()
                .collect();
            assert!(!expected.is_empty(), "{view:?}");
            assert_eq!(shown, expected, "of {of:?}, view {view:?}");
        }
    }
}

#[test]
fn a_piece_stands_in_the_order_of_the_list_by_its_lower_edge() {
    let lattice = game_lattice();
    let city = city_on(&lattice);
    let floors = Floors::new(floor_of);
    let view = city.so_far().map.grid().rect_of(CellRect::new(1, 1, 2, 2));
    let shown = drawn(&mut Ground::new(city.so_far()), &city, &floors, view);
    assert!(!shown.is_empty());
    for thing in shown {
        let Shape::Part { on, .. } = thing.what else {
            panic!("the ground writes parts of pictures: {thing:?}");
        };
        assert_eq!(thing.feet, on.end().y(), "{on:?}");
    }
}

#[test]
fn the_splash_ends_on_the_foot_of_the_wall_and_the_water_begins_there() {
    for lattice in [game_lattice(), uneven()] {
        let city = city_on(&lattice);
        let floors = Floors::new(floor_of);
        let grid = city.so_far().map.grid();
        let size = city.so_far().map.size_in_tiles();
        let wall = grid.rect_of(CellRect::new(2, size.y, 1, 1));
        let water = grid.rect_of(CellRect::new(2, size.y + 1, 1, 1));
        let view = wall.merge(water).grow(-1.0);
        let shown = drawn(&mut Ground::new(city.so_far()), &city, &floors, view);
        let harbor = shown.iter().filter_map(|thing| match thing.what {
            Shape::Harbor { part, on, .. } => Some((part, on)),
            _ => None,
        });
        let (over, under): (Vec<_>, Vec<_>) =
            harbor.partition(|(_, on)| on.position.y() < wall.end().y());
        assert!(!over.is_empty() && !under.is_empty());
        for (_, on) in over {
            assert_eq!(on.end().y(), wall.end().y(), "{on:?}");
        }
        let top = under
            .iter()
            .map(|(part, _)| part.position.y())
            .fold(f64::INFINITY, f64::min);
        assert_eq!(top, Harbor::UP);
    }
}

#[test]
fn a_view_of_no_area_lays_nothing() {
    let grid = city_on(&game_lattice()).so_far().map.grid().clone();
    for (position, size) in [
        (Vec2::new(40.0, 40.0), Vec2::ZERO),
        (Vec2::new(40.0, 40.0), Vec2::new(10.0, 0.0)),
    ] {
        assert!(keys_in(Rect::at(position, size), &grid).is_empty());
    }
}

#[test]
fn a_repaint_lays_every_square_anew() {
    let lattice = game_lattice();
    let city = city_on(&lattice);
    let floors = Floors::new(floor_of);
    let mut ground = Ground::new(city.so_far());
    let grid = city.so_far().map.grid();
    let views = [CellRect::new(0, 0, 2, 2), CellRect::new(16, 16, 2, 2)].map(|of| grid.rect_of(of));
    for view in views {
        drawn(&mut ground, &city, &floors, view);
    }
    ground.repaint();
    for view in views {
        let before = floors.asked.borrow().len();
        drawn(&mut ground, &city, &floors, view);
        assert!(floors.asked.borrow().len() > before, "{view:?}");
    }
}

/// A city of 40 by 40 tiles, past its first street, block and second street.
fn larger_city(lattice: &StreetLattice) -> CityDraft {
    streets(lattice, Cell::new(40, 40), |_| Some('#'))
}

/// The square `key` laid of one ground, with what the table of pictures was asked for.
fn square_of(lattice: &StreetLattice, ground: i64, key: Cell) -> (Region, Sheet) {
    let city = larger_city(lattice);
    let floors = Floors::new(move |_| ground);
    let sheet = Sheet::of_the_ground_pictures();
    let asked = GroundAsk {
        city: city.so_far(),
        dressing: &floors,
        route: None,
        pictures: &sheet,
    };
    let region = lay(&mut Paving::new(asked.city), &asked, key);
    (region, sheet)
}

#[test]
fn open_water_is_listed_tile_by_tile_in_rows_and_has_no_picture_of_the_ground() {
    let lattice = game_lattice();
    let (region, sheet) = square_of(&lattice, tiles::WATER, Cell::ZERO);
    let grid = larger_city(&lattice).so_far().map.grid().clone();
    let rows: Vec<Rect> = (0..CHUNK_TILES)
        .flat_map(|y| (0..CHUNK_TILES).map(move |x| CellRect::new(x, y, 1, 1)))
        .map(|tile| grid.rect_of(tile))
        .collect();
    assert_eq!(region.water, rows);
    assert!(region.pieces.is_empty());
    assert!(sheet.asked.borrow().is_empty(), "{:?}", sheet.asked);
}

#[test]
fn each_tile_of_grass_shows_the_variant_of_its_place() {
    let lattice = game_lattice();
    let (region, sheet) = square_of(&lattice, tiles::GRASS, Cell::ZERO);
    let city = larger_city(&lattice);
    let grid = city.so_far().map.grid();
    let seed = city.so_far().map.city_seed();
    let mut seen = std::collections::BTreeSet::new();
    for y in 0..CHUNK_TILES {
        for x in 0..CHUNK_TILES {
            let tile = Cell::new(x, y);
            let rect = grid.rect_of(CellRect::at(tile, Cell::ONE));
            // The tile's own picture is the last of the tile, over whatever plain grass lies under it.
            let last = region
                .pieces
                .iter()
                .rfind(|piece| rect.has_point(piece.on.center()))
                .expect("every tile is grass");
            let (_, which) = sheet.what(last.picture);
            assert_eq!(which, variant_of(tiles::GRASS, seed, tile), "{tile:?}");
            seen.insert(which);
        }
    }
    assert!(seen.len() > 2, "{seen:?}");
}

#[test]
fn a_floors_repeats_count_from_where_the_paving_says() {
    // Tiles of 40 by 28, so that the sidewalk's joints are not on the city's.
    let lattice = uneven();
    let (region, sheet) = square_of(&lattice, tiles::SIDEWALK, Cell::new(3, 3));
    let city = larger_city(&lattice);
    let grid = city.so_far().map.grid();
    let paving = Paving::new(city.so_far());
    let mut off_the_corner = false;
    for piece in &region.pieces {
        if sheet.what(piece.picture).0 != tiles::SIDEWALK {
            continue;
        }
        let tile = grid.tile_at(piece.on.center());
        let from = paving.floor_from(city.so_far(), tile, tiles::SIDEWALK);
        off_the_corner |= from != Vec2::ZERO;
        let counted = piece.on.position - from - piece.part.position;
        assert_eq!(counted.x() % 64.0, 0.0, "{tile:?}");
        assert_eq!(counted.y() % 64.0, 0.0, "{tile:?}");
    }
    assert!(off_the_corner);
}

/// The ground's layer is drawn in the order it is listed, so a floor listed later hides what lies on it.
#[test]
fn a_tiles_floor_is_laid_before_the_curb_on_it() {
    let lattice = game_lattice();
    let city = streets(&lattice, three_streets(&lattice), |_| None);
    let floors = Floors::new(|_| tiles::SIDEWALK);
    let sheet = Sheet::of_the_ground_pictures();
    let asked = GroundAsk {
        city: city.so_far(),
        dressing: &floors,
        route: None,
        pictures: &sheet,
    };
    let tile = Cell::new(
        (lattice.up().start_of(1) + lattice.up().curb_lanes()[0]) as i32,
        lattice.block_rect(Cell::ONE).position.y + 1,
    );
    let key = scenery_regions::key_for(tile);
    let region = lay(&mut Paving::new(asked.city), &asked, key);
    let rect = asked.city.map.grid().rect_of(CellRect::at(tile, Cell::ONE));
    let laid: Vec<i64> = region
        .pieces
        .iter()
        .filter(|piece| rect.has_point(piece.on.center()))
        .map(|piece| sheet.what(piece.picture).0)
        .collect();
    let floor = laid.iter().rposition(|&of| of == tiles::SIDEWALK);
    let curb = laid.iter().position(|&of| of == source_of("curb_e"));
    assert!(
        floor.is_some() && curb.is_some() && floor < curb,
        "{laid:?}"
    );
}

#[test]
fn a_square_has_what_lies_on_its_streets_and_the_yellow_curb_of_the_days_walk() {
    let lattice = game_lattice();
    let city = streets(&lattice, three_streets(&lattice), |_| None);
    let curb = tiles::SIDEWALK_KERB_E;
    let floors = Floors::new(move |_| curb);
    let sheet = Sheet::of_the_ground_pictures();
    let block = lattice.block_rect(Cell::ONE);
    let beside = Cell::new(
        (lattice.up().start_of(1) + lattice.up().curb_lanes()[0]) as i32,
        block.position.y + 1,
    );
    let walk = DayWalk::Escape(Box::new(EscapeWalk {
        streets: Vec::new(),
        tiles: OrderedSet::new(),
        street_tiles: [beside].into_iter().collect(),
        end_tiles: OrderedSet::new(),
        starts_in: None,
        start: Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }));
    let view = city
        .so_far()
        .map
        .grid()
        .rect_of(CellRect::at(beside, Cell::ONE));
    for (route, picture, other) in [
        (Some(&walk), tinted_source_of("curb_e"), source_of("curb_e")),
        (None, source_of("curb_e"), tinted_source_of("curb_e")),
    ] {
        let asked = GroundAsk {
            city: city.so_far(),
            dressing: &floors,
            route,
            pictures: &sheet,
        };
        let mut list = view_of(view.grow(-1.0));
        Ground::new(asked.city).draw(&asked, &mut list);
        let has = |source| {
            list.drawn().iter().any(|thing| match thing.what {
                Shape::Part { picture, .. } => sheet.what(picture).0 == source,
                _ => false,
            })
        };
        assert!(has(picture) && !has(other), "{route:?}");
    }
}
