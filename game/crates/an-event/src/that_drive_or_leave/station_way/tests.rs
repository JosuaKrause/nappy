use super::*;
use crate::the_event::testing::Street;
use base::{CellRect, StreetId};
use facts::BodyOwner;

const ON_FOOT: f64 = 9.0;

/// A small map drawn as letters, with the station's door on `door` and no house drawn but what the letters say.
fn town(lines: &[String], door: Cell) -> Street {
    let lines: Vec<&str> = lines.iter().map(String::as_str).collect();
    Street::drawn_and(&lines, |draft| {
        let street = StreetId {
            junction: Cell::new(1, 0),
            runs_up: false,
        };
        let door = CellRect::new(door.x, door.y, 1, 1);
        draft.record_power_station(CellRect::new(1, 0, 2, 1), street, door);
    })
}
fn drawn(lines: &[&str]) -> Vec<String> {
    lines.iter().map(|&line| line.to_owned()).collect()
}
fn lay(street: &mut Street) -> StationWay {
    street.around(|around| StationWay::lay(&around.on, Mover::on_foot(ON_FOOT)))
}
fn shut(street: &mut Street, tile: Cell) {
    (street.ground.today).obstruct_tiles(BodyOwner::Garbage(1), &[tile], false);
}
/// The corners of the way from the middle of `from`, as tiles, `from`'s own left out.
fn way(street: &mut Street, laid: &StationWay, from: Cell) -> Vec<(i32, i32)> {
    let at = street
        .ground
        .map
        .grid()
        .rect_of(CellRect::new(from.x, from.y, 1, 1))
        .center();
    let places = street.around(|around| laid.way_from(&around.on, at, Mover::on_foot(ON_FOOT)));
    let world = &street.ground;
    assert!(places.is_empty() || places[0] == at);
    (places.iter().skip(1))
        .map(|&place| world.world_to_tile(place))
        .map(|tile| (tile.x, tile.y))
        .collect()
}

#[test]
fn a_way_is_the_places_where_it_turns_and_ends_and_none_from_the_door_itself() {
    let mut street = town(&drawn(&[".....", ".....", "....."]), Cell::new(4, 2));
    let laid = lay(&mut street);
    assert_eq!(way(&mut street, &laid, Cell::new(0, 2)), [(4, 2)]);
    let corners = way(&mut street, &laid, Cell::new(0, 0));
    assert_eq!(corners.last(), Some(&(4, 2)));
    // Every leg runs one way, and the way turns at every place but its end.
    let legs: Vec<(i32, i32)> = std::iter::once((0, 0))
        .chain(corners.iter().copied())
        .collect::<Vec<_>>()
        .windows(2)
        .map(|leg| (leg[1].0 - leg[0].0, leg[1].1 - leg[0].1))
        .collect();
    assert!(
        legs.iter().all(|&(x, y)| (x == 0) != (y == 0)),
        "{corners:?}"
    );
    let turns = legs
        .windows(2)
        .all(|two| (two[0].0 == 0) != (two[1].0 == 0));
    assert!(turns, "{corners:?}");
    assert_eq!(way(&mut street, &laid, Cell::new(4, 2)), []);
}

#[test]
fn it_takes_the_carriageway_only_where_every_way_round_costs_more_than_so_many_tiles() {
    for (down, round) in [(12, true), (14, false)] {
        // Across the middle column: one tile of road at the top, or `down` rows of sidewalk each way.
        let mut lines = vec![".=.".to_owned()];
        lines.extend(vec![".#.".to_owned(); down - 1]);
        lines.push("...".to_owned());
        let mut street = town(&lines, Cell::new(2, 0));
        let laid = lay(&mut street);
        let far = i32::try_from(down).expect("a few");
        let by_the_sidewalk = vec![(0, far), (2, far), (2, 0)];
        let corners = way(&mut street, &laid, Cell::new(0, 0));
        assert_eq!(corners, if round { by_the_sidewalk } else { vec![(2, 0)] });
    }
}

#[test]
fn what_has_shut_since_it_was_sent_is_walked_round_and_what_shut_every_way_leaves_it_none() {
    let lines = drawn(&["......", "......", "......"]);
    let mut street = town(&lines, Cell::new(5, 0));
    let laid = lay(&mut street);
    shut(&mut street, Cell::new(2, 0));
    let corners = way(&mut street, &laid, Cell::new(0, 0));
    assert!(
        corners.contains(&(5, 0)) && corners.len() >= 3,
        "{corners:?}"
    );
    for row in 0..3 {
        (street.ground.today).obstruct_tiles(
            BodyOwner::Garbage(row),
            &[Cell::new(2, row as i32)],
            false,
        );
    }
    assert_eq!(way(&mut street, &laid, Cell::new(0, 0)), []);
}

#[test]
fn ground_the_door_could_not_be_reached_from_when_it_was_sent_has_no_way() {
    let mut street = town(&drawn(&["..#..", "..#..", "..#.."]), Cell::new(4, 0));
    let laid = lay(&mut street);
    assert_eq!(way(&mut street, &laid, Cell::new(0, 0)), []);
    assert_eq!(
        way(&mut street, &laid, Cell::new(3, 2)).last(),
        Some(&(4, 0))
    );
}

#[test]
fn a_way_round_longer_than_so_many_tiles_is_not_found() {
    for (far, is_found) in [(599, true), (600, false)] {
        let line = ".".repeat(620);
        let mut street = town(&[line], Cell::new(far, 0));
        let laid = lay(&mut street);
        let corners = way(&mut street, &laid, Cell::new(0, 0));
        assert_eq!(!corners.is_empty(), is_found, "{far}: {corners:?}");
    }
}

#[test]
fn it_steps_half_a_tile_into_the_building_beside_the_door_and_is_gone_where_there_is_none() {
    let mut street = town(&drawn(&["###", "...", "==="]), Cell::new(1, 1));
    let laid = lay(&mut street);
    let at = street
        .ground
        .map
        .grid()
        .rect_of(CellRect::new(1, 1, 1, 1))
        .center();
    assert!(laid.is_at_the_door(&street.ground, at));
    assert!(!laid.is_at_the_door(&street.ground, at + Vec2::new(32.0, 0.0)));
    let into = street.around(|around| laid.doorway_at(&around.on, at));
    let tile = street.ground.map.grid().size_of(Cell::new(1, 1));
    assert_eq!(into, Some(at + Vec2::new(0.0, -tile.y() * 0.5)));
    let mut bare = town(&drawn(&["...", "..."]), Cell::new(1, 1));
    let laid = lay(&mut bare);
    assert_eq!(bare.around(|around| laid.doorway_at(&around.on, at)), None);
}

#[test]
fn a_city_with_no_station_has_no_door_and_no_way() {
    let mut street = Street::drawn(&["....", "...."]);
    let laid = lay(&mut street);
    assert!(!laid.is_at_the_door(&street.ground, Vec2::new(16.0, 16.0)));
    assert_eq!(way(&mut street, &laid, Cell::new(3, 1)), []);
}

#[test]
fn places_of_one_priority_come_off_in_the_old_heaps_order() {
    let mut heap = Heap::default();
    for item in 0..4 {
        heap.push(1, item);
    }
    heap.push(0, 4);
    let popped: Vec<usize> = std::iter::from_fn(|| heap.pop()).collect();
    assert_eq!(popped, [4, 1, 3, 2, 0]);
}

#[test]
fn from_the_door_itself_no_way_is_given() {
    let mut street = town(&drawn(&["...."]), Cell::new(2, 0));
    let laid = lay(&mut street);
    let at = street
        .ground
        .map
        .grid()
        .rect_of(CellRect::new(2, 0, 1, 1))
        .center();
    let places = street.around(|around| laid.way_from(&around.on, at, Mover::on_foot(ON_FOOT)));
    assert_eq!(places, []);
}

#[test]
fn it_looks_toward_the_door_first_so_an_open_square_costs_it_little() {
    let line = ".".repeat(60);
    let lines = vec![line; 40];
    let mut street = town(&lines, Cell::new(59, 20));
    let laid = lay(&mut street);
    assert_eq!(way(&mut street, &laid, Cell::new(0, 20)), [(59, 20)]);
}

#[test]
fn a_place_found_again_by_a_cheaper_step_is_walked_by_that_one() {
    // From the top of the way through the carriageway, or round by the sidewalk above; the short way past the
    // carriageway to the door shuts after the figure is sent.
    let lines = drawn(&[
        "...########",
        ".#.########",
        ".#.########",
        ".#.########",
        ".#.########",
        ".#.########",
        ".=.........",
        "#.########.",
        "#.########.",
        "#..........",
    ]);
    let mut street = town(&lines, Cell::new(1, 9));
    let laid = lay(&mut street);
    shut(&mut street, Cell::new(1, 7));
    let corners = way(&mut street, &laid, Cell::new(0, 6));
    assert_eq!(corners, [(0, 0), (2, 0), (2, 6), (10, 6), (10, 9), (1, 9)]);
}
