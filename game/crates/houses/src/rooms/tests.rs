//! Which rooms run of all that could.

use super::{MOST_ROOMS, Rooms};
use crate::a_city::{ACity, AllPictures, BLOCK, DealtWindows, no_sizes};
use crate::house::Light;
use crate::put_up::{Standing, put_up};
use base::{Cell, Rect, TileType, Vec2};
use paint::{DrawList, PictureNow, Shape};
use rows::room_moves::Kind;

const DAY: Light = Light {
    has_power: true,
    share: 0.1,
};

/// One wide house on the street with this moving behind its windows of the first floor over the ground, by bay.
fn a_house(moves: &[Kind]) -> (Vec<Standing>, Rect) {
    let mut city = ACity::new(7);
    let deep = city.block(BLOCK).size.y;
    let lot = city.lot(BLOCK, (0, 0), (10, deep));
    city.lot(Cell::new(2, 1), (0, 0), (10, deep));
    let map = city.map();
    let cells = (0..)
        .map(|bay| Cell::new(bay, 1))
        .zip(moves.iter().copied());
    let mut windows = DealtWindows {
        moves: cells.collect(),
        ..DealtWindows::default()
    };
    let houses = put_up(&map, &map, &no_sizes(), &mut windows).expect("a city");
    (houses, map.grid().rect_of(lot))
}

#[test]
fn no_more_rooms_with_a_loop_run_at_once_than_that_and_a_light_is_none() {
    let loops = [Kind::Pot, Kind::Pot, Kind::Pot, Kind::Pot, Kind::Light];
    let (houses, lot) = a_house(&loops);
    let mut rooms = Rooms::of(7);
    // Both houses are in view: eight loops and two lights.
    rooms.follow(&houses, DAY, 0.0, lot.grow(2000.0));
    let lights = rooms.running.iter().filter(|(_, cell)| cell.x == 4);
    assert_eq!(lights.count(), 2);
    assert_eq!(rooms.running.len(), MOST_ROOMS + 2);
    assert_eq!(MOST_ROOMS, 6, "no more than six rooms move at once");
}

#[test]
fn it_is_looked_which_run_a_few_times_a_second_and_near_the_view_alone() {
    let (houses, lot) = a_house(&[Kind::Pot]);
    let mut rooms = Rooms::of(7);
    let far = Rect::at(
        lot.position - Vec2::new(5000.0, 5000.0),
        Vec2::new(10.0, 10.0),
    );
    let beside = Rect::new(
        lot.position.x() - 150.0,
        lot.position.y(),
        10.0,
        lot.size.y(),
    );
    rooms.follow(&houses, DAY, 10.0, far);
    assert!(rooms.running.is_empty());
    rooms.follow(&houses, DAY, 10.3, beside);
    assert!(rooms.running.is_empty(), "it is not time to look yet");
    rooms.follow(&houses, DAY, 10.4 + 1.0e-9, beside);
    assert_eq!(rooms.running, [(0, Cell::new(0, 1))]);
}

#[test]
fn a_room_that_runs_in_view_goes_on_before_one_that_comes_into_it() {
    let (houses, lot) = a_house(&[Kind::Pot; 5]);
    let mut rooms = Rooms::of(7);
    let second = houses[1].house.place;
    // Only the second house is in view, and all its rooms run.
    rooms.follow(&houses, DAY, 0.0, Rect::at(second, Vec2::ZERO).grow(150.0));
    let running = rooms.running.clone();
    assert_eq!(running.iter().filter(|(of, _)| *of == 1).count(), 5);
    rooms.follow(&houses, DAY, 1.0, lot.grow(2000.0));
    let still = running.iter().filter(|(of, _)| *of == 1);
    assert!(still.clone().all(|one| rooms.running.contains(one)));
    assert_eq!(rooms.running.len(), MOST_ROOMS);
}

#[test]
fn a_citys_time_begins_by_its_seed() {
    let (one, other) = (Rooms::of(1).began, Rooms::of(2).began);
    assert!(one != other && one == Rooms::of(1).began);
    assert!((0.0..3600.0).contains(&one) && (0.0..3600.0).contains(&other));
}

#[test]
fn a_room_runs_in_all_its_windows_or_in_none() {
    let (houses_of_pots, lot) = a_house(&[Kind::Pot; 5]);
    let one_room = {
        let mut city = ACity::new(7);
        let deep = city.block(BLOCK).size.y;
        city.lot(BLOCK, (0, 0), (10, deep));
        let map = city.map();
        let cells = (0..5).map(|bay| (Cell::new(bay, 1), Kind::Pot));
        let mut windows = DealtWindows {
            moves: cells.collect(),
            lit_with: vec![(Cell::new(4, 1), Cell::new(3, 1))],
            ..DealtWindows::default()
        };
        put_up(&map, &map, &no_sizes(), &mut windows).expect("a city")
    };
    let mut rooms = Rooms::of(7);
    rooms.follow(&one_room, DAY, 0.0, lot.grow(2000.0));
    assert_eq!(rooms.running.len(), 5, "four rooms in five windows");
    rooms.follow(&houses_of_pots, DAY, 1.0, lot.grow(2000.0));
    assert_eq!(rooms.running.len(), MOST_ROOMS);
}

#[test]
fn a_room_that_left_the_view_is_dropped_and_none_beside_the_screen_runs_before_one_on_it() {
    let (houses, lot) = a_house(&[Kind::Pot; 5]);
    let second = houses[1].house.place;
    let mut rooms = Rooms::of(7);
    let at_the_second = Rect::at(second, Vec2::ZERO).grow(150.0);
    rooms.follow(&houses, DAY, 0.0, lot.grow(20.0));
    assert!(rooms.running.iter().filter(|(of, _)| *of == 0).count() == 5);
    // The first house lies beside the screen now, the second on it.
    rooms.follow(&houses, DAY, 1.0, at_the_second);
    assert_eq!(rooms.running.iter().filter(|(of, _)| *of == 1).count(), 5);
    let far = Rect::new(-9000.0, -9000.0, 10.0, 10.0);
    rooms.follow(&houses, DAY, 2.0, far);
    assert!(rooms.running.is_empty());
}

#[test]
fn the_clock_going_back_is_a_time_to_look_and_an_hour_holds_every_citys_start() {
    let (houses, lot) = a_house(&[Kind::Pot]);
    let mut rooms = Rooms::of(7);
    let far = Rect::new(-9000.0, -9000.0, 10.0, 10.0);
    rooms.follow(&houses, DAY, 100.0, far);
    rooms.follow(&houses, DAY, 5.0, lot.grow(20.0));
    assert_eq!(rooms.running.len(), 1);
    let late = (0..60).filter(|seed| Rooms::of(*seed).began > 1800.0);
    assert!((15..45).contains(&late.count()));
    let all = (0..600).map(|seed| Rooms::of(seed).began);
    let latest = all.fold(0.0, f64::max);
    assert!((3550.0..3600.0).contains(&latest), "{latest}");
}

/// Of more rooms than run, those on the screen run before those beside it, and a room with a window on the screen counts
/// as on it, in every window it has.
#[test]
fn rooms_on_the_screen_run_before_those_beside_it() {
    let mut city = ACity::new(7);
    let size = city.block(BLOCK).size;
    // A front of twelve bays, over the block's own edge.
    let lot = city.lot(BLOCK, (0, 0), (24, size.y));
    city.lay(lot, TileType::Building);
    let map = city.map();
    let bays = 12;
    let mut windows = DealtWindows {
        moves: (0..bays)
            .map(|bay| (Cell::new(bay, 1), Kind::Pot))
            .collect(),
        lit_with: vec![(Cell::new(bays - 1, 1), Cell::new(bays - 6, 1))],
        ..DealtWindows::default()
    };
    let houses = put_up(&map, &map, &no_sizes(), &mut windows).expect("a city");
    let ground = map.grid().rect_of(lot);
    // Five bays on the screen, and more rooms with those beside it than run at once.
    let from = ground.end().x() - 5.0 * 64.0 + 1.0;
    let east = Rect::new(from, ground.position.y(), 5.0 * 64.0, ground.size.y());
    let mut rooms = Rooms::of(7);
    rooms.follow(&houses, DAY, 0.0, east);
    let running: Vec<i32> = rooms.running.iter().map(|(_, cell)| cell.x).collect();
    for on_screen in [bays - 5, bays - 4, bays - 3, bays - 2, bays - 1, bays - 6] {
        assert!(running.contains(&on_screen), "{running:?}");
    }
}

#[test]
fn what_is_seen_in_a_room_is_asked_at_the_citys_own_second() {
    let (houses, lot) = a_house(&[Kind::Pot]);
    let windows = DealtWindows {
        is_seen_moving: true,
        ..DealtWindows::default()
    };
    let mut rooms = Rooms::of(7);
    rooms.follow(&houses, DAY, 0.0, lot.grow(20.0));
    let mut list = DrawList::default();
    list.begin(PictureNow {
        seconds: 5.0,
        ..PictureNow::default()
    });
    let pictures = AllPictures::default();
    let house = &houses[0].house;
    rooms.draw(0, house, DAY, &windows, &pictures, &mut list);
    assert_eq!(windows.asked_at.get(), rooms.began + 5.0);
    // What is seen lies by its own corner in its window, as large as its picture, at the house's feet.
    let [drawn] = list.drawn() else {
        panic!("one window moves");
    };
    let window = house.place_of_a_window(Cell::new(0, 1), DAY);
    let on = house.place + window + Vec2::new(3.0, 5.0);
    let Shape::Part { on: laid, .. } = drawn.what else {
        panic!("a part of a picture");
    };
    assert_eq!(laid, Rect::at(on, Vec2::new(32.0, 32.0)));
    assert_eq!(drawn.feet, house.place.y());
}

/// One house of twelve bays over the block's own edge, with a pot moving behind these windows, listed in this order.
fn a_long_house(moves: &[Cell], lit_with: Vec<(Cell, Cell)>) -> (Vec<Standing>, Rect) {
    let mut city = ACity::new(7);
    let deep = city.block(BLOCK).size.y;
    let lot = city.lot(BLOCK, (0, 0), (24, deep));
    city.lay(lot, TileType::Building);
    let map = city.map();
    let mut windows = DealtWindows {
        moves: moves.iter().map(|cell| (*cell, Kind::Pot)).collect(),
        lit_with,
        ..DealtWindows::default()
    };
    let houses = put_up(&map, &map, &no_sizes(), &mut windows).expect("a city");
    (houses, map.grid().rect_of(lot))
}

/// The bays of the windows that run after one look at the house from a screen over its bays from `first` on.
fn running_from(houses: &[Standing], ground: Rect, first: f64) -> Vec<i32> {
    let left = ground.position.x() + first * 64.0 + 1.0;
    let screen = Rect::new(
        left,
        ground.position.y(),
        ground.end().x() - left,
        ground.size.y(),
    );
    let mut rooms = Rooms::of(7);
    rooms.follow(houses, DAY, 0.0, screen);
    let mut bays: Vec<i32> = rooms.running.iter().map(|(_, cell)| cell.x).collect();
    bays.sort_unstable();
    bays
}

fn row(bays: impl IntoIterator<Item = i32>) -> Vec<Cell> {
    bays.into_iter().map(|bay| Cell::new(bay, 1)).collect()
}

/// Of rooms that matter alike the first found run.
#[test]
fn of_rooms_that_matter_alike_the_first_ones_run() {
    let (houses, ground) = a_long_house(&row(0..12), Vec::new());
    assert_eq!(running_from(&houses, ground, -1.0), [0, 1, 2, 3, 4, 5]);
}

/// The two rooms just west of the screen are near enough to run, and give way to the six on it.
#[test]
fn a_room_beside_the_screen_gives_way_to_every_room_on_it() {
    let (houses, ground) = a_long_house(&row(4..12), Vec::new());
    assert_eq!(running_from(&houses, ground, 6.0), [6, 7, 8, 9, 10, 11]);
}

/// A room with one window on the screen and one beside it counts as on it, whichever of the two is found first: it runs
/// in both, and the second of the rooms beside the screen is the one left out.
#[test]
fn a_room_with_a_window_on_the_screen_counts_as_on_it() {
    let shared = vec![(Cell::new(6, 1), Cell::new(7, 1))];
    for pair in [[6, 7], [7, 6]] {
        let moves = row([4, 5, 8, 9, 10, 11].into_iter().chain(pair));
        let (houses, ground) = a_long_house(&moves, shared.clone());
        assert_eq!(running_from(&houses, ground, 7.0), [4, 6, 7, 8, 9, 10, 11]);
    }
}

/// A window is near while any of its own 64 px square lies within 160 px of the view, on each of the four sides.
#[test]
fn a_window_is_near_from_160_px_past_the_view() {
    let (houses, _) = a_house(&[Kind::Pot]);
    let house = &houses[0].house;
    let at = house.place + house.place_of_a_window(Cell::new(0, 1), DAY);
    let runs = |left: f64, top: f64| {
        let mut rooms = Rooms::of(7);
        rooms.follow(&houses[..1], DAY, 0.0, Rect::new(left, top, 10.0, 10.0));
        !rooms.running.is_empty()
    };
    let (x, y) = (at.x(), at.y());
    let (west, east) = (x - 160.0 - 10.0, x + 64.0 + 160.0);
    let (north, south) = (y - 160.0 - 10.0, y + 64.0 + 160.0);
    for (left, top, beyond) in [
        (west, y, (-2.0, 0.0)),
        (east, y, (2.0, 0.0)),
        (x, north, (0.0, -2.0)),
        (x, south, (0.0, 2.0)),
    ] {
        let near = (left - beyond.0 / 2.0, top - beyond.1 / 2.0);
        assert!(runs(near.0, near.1), "{left} {top}");
        assert!(
            !runs(left + beyond.0 / 2.0, top + beyond.1 / 2.0),
            "{left} {top}"
        );
    }
}

/// It is looked again 0.4 s after the last look, not sooner, and a second look at the same second is none.
#[test]
fn it_is_looked_again_after_exactly_that_long() {
    let (houses, lot) = a_house(&[Kind::Pot]);
    let mut rooms = Rooms::of(7);
    let far = Rect::new(-9000.0, -9000.0, 10.0, 10.0);
    rooms.follow(&houses, DAY, 0.0, far);
    rooms.follow(&houses, DAY, 0.0, lot.grow(20.0));
    assert!(rooms.running.is_empty());
    rooms.follow(&houses, DAY, 0.4, lot.grow(20.0));
    assert_eq!(rooms.running.len(), 1);
}
