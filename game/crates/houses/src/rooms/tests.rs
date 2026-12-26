//! Which rooms run of all that could.

use super::{MOST_ROOMS, Rooms};
use crate::a_city::{ACity, BLOCK, DealtWindows, no_sizes};
use crate::house::Light;
use crate::put_up::{Standing, put_up};
use base::{Cell, Rect, Vec2};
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
    let houses = put_up(&map, &map, &no_sizes(), &mut windows);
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
        put_up(&map, &map, &no_sizes(), &mut windows)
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
