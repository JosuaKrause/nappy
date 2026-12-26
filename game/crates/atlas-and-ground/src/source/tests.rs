//! The rules of `source.rs`: what a tile past the city's edge is painted with and the route's yellow on a curb.

use super::*;
use crate::fakes::{Floors, Sheet, game_lattice, streets};
use base::Vec2;
use facts::{CityNow, DayWalk, EscapeWalk};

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
