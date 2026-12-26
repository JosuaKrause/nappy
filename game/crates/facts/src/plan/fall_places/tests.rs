//! Carried over from `tests/test_fall_places.gd`: each side of a street comes first as often as the others however few
//! places it has, every place is tried once, and a house that lost a wall offers no other that day.

use super::*;

const STREET: StreetId = StreetId {
    junction: Cell::new(1, 2),
    runs_up: false,
};

const FAR_OFF: StreetId = StreetId {
    junction: Cell::new(5, 5),
    runs_up: true,
};

/// Five places for the west wall of one house and one for the east wall of the house across the street, at the middle of
/// the first.
fn places() -> FallPlaces {
    let mut places = FallPlaces::default();
    let across = CellRect::new(10, 0, 8, 9);
    for n in 0..5 {
        let at = Vec2::new(100.0, 16.0 * f64::from(n));
        places.add(STREET, WallFall::new(across, Wall::West, at, 2, 1));
    }
    let one = WallFall::new(
        CellRect::new(0, 0, 4, 9),
        Wall::East,
        Vec2::new(100.0, 0.0),
        2,
        1,
    );
    places.add(STREET, one);
    places
}

#[test]
fn the_side_with_one_place_comes_first_as_often() {
    let west_first = (0..100)
        .filter(|&pick| places().on(STREET, pick)[0].side() == Wall::West)
        .count();
    assert_eq!(west_first, 50);
    assert!(places().on(FAR_OFF, 3).is_empty());
}

#[test]
fn every_place_is_tried_once() {
    for pick in 0..12 {
        let tried = places().on(STREET, pick);
        assert_eq!(tried.len(), 6, "{pick}");
        for (n, fall) in tried.iter().enumerate() {
            assert!(!tried[..n].contains(fall), "{pick}");
        }
    }
}

/// Which place of a side is asked first goes on with every second pick, so that both sides and all places come up.
#[test]
fn where_on_a_side_it_begins_goes_on_by_every_second_pick() {
    let begins = |pick| {
        let tried = places().on(STREET, pick);
        let first = tried.iter().find(|fall| fall.side() == Wall::West);
        first.expect("it has places").middle().y() / 16.0
    };
    let found: Vec<f64> = (0..12).map(begins).collect();
    let wanted = [0.0, 0.0, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 4.0, 4.0, 0.0, 0.0];
    assert_eq!(found, wanted);
}

/// The sides are asked in the order of their numbers, whichever was added first.
#[test]
fn the_sides_have_one_order_whatever_was_added_first() {
    let mut places = FallPlaces::default();
    let lot = |x| CellRect::new(x, 0, 4, 4);
    for (x, wall) in [(0, Wall::East), (10, Wall::South), (20, Wall::North)] {
        places.add(STREET, WallFall::new(lot(x), wall, Vec2::ZERO, 2, 0));
    }
    let sides: Vec<Wall> = places.on(STREET, 1).iter().map(WallFall::side).collect();
    assert_eq!(sides, [Wall::South, Wall::East, Wall::North]);
}

#[test]
fn a_house_loses_one_wall_a_day() {
    let mut places = places();
    assert!(places.fallen().is_empty());
    let fall = places.on(STREET, 0)[0];
    places.let_fall(fall);
    assert_eq!(places.fallen(), [fall]);
    // The house across the street still has its wall to lose.
    let left = places.on(STREET, 0);
    assert!(!left.is_empty());
    assert!(
        left.iter()
            .all(|other| other.lot_of_the_house() != fall.lot_of_the_house())
    );
}
