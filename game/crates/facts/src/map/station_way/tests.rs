use super::*;
use crate::{BodyOwner, CityDraft, CityMap, CityNow, Mover, Today};
use base::{CitySizes, StreetId, StreetLattice};

const ON_FOOT: f64 = 9.0;

/// A small map drawn as letters and the day on it.
struct Town {
    map: CityMap,
    today: Today,
}

impl Town {
    fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
    /// The middle of a tile.
    fn middle(&self, tile: Cell) -> Vec2 {
        self.now().tile_to_world(tile)
    }
}

fn drawn_and(lines: &[String], write: impl FnOnce(&mut CityDraft)) -> Town {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let lines: Vec<&str> = lines.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &lines).expect("letters it knows");
    write(&mut draft);
    let map = draft.finish();
    let today = Today::new(&map);
    Town { map, today }
}
/// The map with the station's door on `door` and no house drawn but what the letters say.
fn town(lines: &[String], door: Cell) -> Town {
    drawn_and(lines, |draft| {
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
fn lay(town: &Town) -> StationWay {
    StationWay::lay(town.now(), Mover::on_foot(ON_FOOT))
}
fn shut(town: &mut Town, tile: Cell) {
    town.today
        .obstruct_tiles(BodyOwner::Garbage(1), &[tile], false);
}
fn as_tiles(town: &Town, places: &[Vec2]) -> Vec<(i32, i32)> {
    (places.iter())
        .map(|&place| town.now().world_to_tile(place))
        .map(|tile| (tile.x, tile.y))
        .collect()
}
/// The corners of the way from the middle of `from`, as tiles, `from`'s own left out.
fn way(town: &Town, laid: &StationWay, from: Cell) -> Vec<(i32, i32)> {
    let at = town.middle(from);
    let places = laid.way_from(town.now(), at);
    assert!(places.is_empty() || places[0] == at);
    as_tiles(town, places.get(1..).unwrap_or_default())
}
/// Whether the first way from the middle of `from` reaches the door, and its corners as tiles, `from`'s own left out.
fn first(town: &Town, laid: &StationWay, from: Cell) -> (bool, Vec<(i32, i32)>) {
    let at = town.middle(from);
    let way = laid.first_way(town.now(), at);
    assert!(way.places.is_empty() || way.places[0] == at);
    (
        way.reaches_the_door,
        as_tiles(town, way.places.get(1..).unwrap_or_default()),
    )
}

#[test]
fn a_way_is_the_places_where_it_turns_and_ends_and_none_from_the_door_itself() {
    let here = town(&drawn(&[".....", ".....", "....."]), Cell::new(4, 2));
    let laid = lay(&here);
    assert_eq!(way(&here, &laid, Cell::new(0, 2)), [(4, 2)]);
    let corners = way(&here, &laid, Cell::new(0, 0));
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
    assert_eq!(way(&here, &laid, Cell::new(4, 2)), []);
}

/// How far it is to the door is the sum of what the tiles on the way cost, over a road and over what lies past it.
#[test]
fn how_far_the_door_is_counts_a_tile_of_road_as_so_many_others() {
    let here = town(&drawn(&["..==.."]), Cell::new(5, 0));
    let laid = lay(&here);
    assert_eq!(laid.to_go[..6], [57, 56, 55, 28, 1, 0]);
}

#[test]
fn it_takes_the_carriageway_only_where_every_way_round_costs_more_than_so_many_tiles() {
    for (down, round) in [(12, true), (14, false)] {
        // Across the middle column: one tile of road at the top, or `down` rows of sidewalk each way.
        let mut lines = vec![".=.".to_owned()];
        lines.extend(vec![".#.".to_owned(); down - 1]);
        lines.push("...".to_owned());
        let here = town(&lines, Cell::new(2, 0));
        let laid = lay(&here);
        let far = i32::try_from(down).expect("a few");
        let by_the_sidewalk = vec![(0, far), (2, far), (2, 0)];
        let corners = way(&here, &laid, Cell::new(0, 0));
        assert_eq!(
            first(&here, &laid, Cell::new(0, 0)),
            (true, corners.clone())
        );
        assert_eq!(corners, if round { by_the_sidewalk } else { vec![(2, 0)] });
    }
}

#[test]
fn what_has_shut_since_it_was_sent_is_walked_round_and_what_shut_every_way_leaves_it_none() {
    let lines = drawn(&["......", "......", "......"]);
    let mut here = town(&lines, Cell::new(5, 0));
    let laid = lay(&here);
    shut(&mut here, Cell::new(2, 0));
    let corners = way(&here, &laid, Cell::new(0, 0));
    assert!(
        corners.contains(&(5, 0)) && corners.len() >= 3,
        "{corners:?}"
    );
    for row in 0..3 {
        here.today
            .obstruct_tiles(BodyOwner::Garbage(row), &[Cell::new(2, row as i32)], false);
    }
    assert_eq!(way(&here, &laid, Cell::new(0, 0)), []);
}

#[test]
fn ground_the_door_could_not_be_reached_from_when_it_was_sent_has_no_way() {
    let here = town(&drawn(&["..#..", "..#..", "..#.."]), Cell::new(4, 0));
    let laid = lay(&here);
    assert_eq!(way(&here, &laid, Cell::new(0, 0)), []);
    assert_eq!(way(&here, &laid, Cell::new(3, 2)).last(), Some(&(4, 0)));
}

#[test]
fn a_way_round_longer_than_so_many_tiles_is_not_found() {
    for (far, is_found) in [(599, true), (600, false)] {
        let line = ".".repeat(620);
        let here = town(&[line], Cell::new(far, 0));
        let laid = lay(&here);
        let corners = way(&here, &laid, Cell::new(0, 0));
        assert_eq!(!corners.is_empty(), is_found, "{far}: {corners:?}");
    }
}

#[test]
fn it_steps_half_a_tile_into_the_building_beside_the_door_and_is_gone_where_there_is_none() {
    let here = town(&drawn(&["###", "...", "==="]), Cell::new(1, 1));
    let laid = lay(&here);
    let at = here.middle(Cell::new(1, 1));
    assert!(laid.is_at_the_door(here.now(), at));
    assert!(!laid.is_at_the_door(here.now(), at + Vec2::new(32.0, 0.0)));
    let into = laid.doorway_at(here.now(), at);
    let tile = here.map.grid().size_of(Cell::new(1, 1));
    assert_eq!(into, Some(at + Vec2::new(0.0, -tile.y() * 0.5)));
    let bare = town(&drawn(&["...", "..."]), Cell::new(1, 1));
    assert_eq!(lay(&bare).doorway_at(bare.now(), at), None);
}

#[test]
fn a_city_with_no_station_has_no_door_and_no_way() {
    let here = drawn_and(&drawn(&["....", "...."]), |_| {});
    let laid = lay(&here);
    assert!(!laid.is_at_the_door(here.now(), here.middle(Cell::new(0, 0))));
    assert_eq!(way(&here, &laid, Cell::new(3, 1)), []);
    assert_eq!(first(&here, &laid, Cell::new(3, 1)), (false, Vec::new()));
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
fn from_the_door_itself_no_way_is_given_and_the_door_is_reached() {
    let here = town(&drawn(&["...."]), Cell::new(2, 0));
    let laid = lay(&here);
    let at = here.middle(Cell::new(2, 0));
    assert_eq!(laid.way_from(here.now(), at), []);
    let none = laid.first_way(here.now(), here.middle(Cell::new(2, 0)));
    assert_eq!((none.reaches_the_door, none.places), (true, Vec::new()));
}

#[test]
fn it_looks_toward_the_door_first_so_an_open_square_costs_it_little() {
    let line = ".".repeat(60);
    let lines = vec![line; 40];
    let here = town(&lines, Cell::new(59, 20));
    let laid = lay(&here);
    assert_eq!(way(&here, &laid, Cell::new(0, 20)), [(59, 20)]);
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
    let mut here = town(&lines, Cell::new(1, 9));
    let laid = lay(&here);
    shut(&mut here, Cell::new(1, 7));
    let corners = way(&here, &laid, Cell::new(0, 6));
    assert_eq!(corners, [(0, 0), (2, 0), (2, 6), (10, 6), (10, 9), (1, 9)]);
}

#[test]
fn the_first_way_keeps_its_heading_where_it_can_and_goes_round_on_the_sidewalk() {
    let lines = drawn(&["......", "......", "......"]);
    let here = town(&lines, Cell::new(5, 2));
    // Every step down the field keeps its heading where that is one, so there is a single corner.
    assert_eq!(
        first(&here, &lay(&here), Cell::new(0, 0)),
        (true, vec![(5, 0), (5, 2)])
    );
    // It takes the sidewalk round and not the road across where that costs less.
    let here = town(&drawn(&[".=.", ".#.", "..."]), Cell::new(2, 0));
    let (_, corners) = first(&here, &lay(&here), Cell::new(0, 0));
    assert_eq!(corners, [(0, 2), (2, 2), (2, 0)]);
}

#[test]
fn where_no_way_leads_to_the_door_the_first_way_goes_as_near_it_as_the_ground_does() {
    // A wall between: the tile nearest the door's middle on this side is the one beside the wall on the door's row.
    let here = town(&drawn(&["..#..", "..#..", "..#.."]), Cell::new(4, 1));
    let laid = lay(&here);
    assert_eq!(
        first(&here, &laid, Cell::new(0, 0)),
        (false, vec![(0, 1), (1, 1)])
    );
    // Already at the nearest tile: nowhere to go.
    assert_eq!(first(&here, &laid, Cell::new(1, 1)), (false, Vec::new()));
}

#[test]
fn of_two_places_as_near_the_door_the_first_way_takes_the_one_that_costs_less() {
    // (2, 0) and (2, 2) are as near the door's middle and nearer than all else on this side of the wall.
    let here = town(&drawn(&["...#.", ".###.", "...#."]), Cell::new(4, 1));
    let laid = lay(&here);
    for (from, end) in [((0, 2), (2, 2)), ((0, 0), (2, 0))] {
        let (reaches, corners) = first(&here, &laid, Cell::new(from.0, from.1));
        assert!(!reaches);
        assert_eq!(corners.last(), Some(&end), "{corners:?}");
    }
}

#[test]
fn of_two_ways_of_one_cost_it_takes_the_one_that_steps_first_in_the_old_order() {
    // Across one tile of road costs what thirteen rows of sidewalk each way do, so the order of the four steps decides:
    // to the right before down, and down before to the left.
    let lines = |road: &str, wall: &str| {
        let mut lines = vec![road.to_owned()];
        lines.extend(vec![wall.to_owned(); 12]);
        lines.push("...".to_owned());
        lines
    };
    let here = town(&lines(".=.", ".#."), Cell::new(2, 0));
    let (_, corners) = first(&here, &lay(&here), Cell::new(0, 0));
    assert_eq!(corners, [(2, 0)]);
    let here = town(&lines(".=.", ".#."), Cell::new(0, 0));
    let (_, corners) = first(&here, &lay(&here), Cell::new(2, 0));
    assert_eq!(corners, [(2, 13), (0, 13), (0, 0)]);
}

#[test]
fn the_first_way_keeps_its_heading_past_where_it_could_turn() {
    // It has to start down; from there it goes on down to the far row and turns once.
    let here = town(&drawn(&[".#..", "....", "....", "...."]), Cell::new(3, 3));
    let (_, corners) = first(&here, &lay(&here), Cell::new(0, 0));
    assert_eq!(corners, [(0, 3), (3, 3)]);
}

#[test]
fn what_is_shut_for_the_figure_as_it_is_sent_is_no_way_and_a_shut_door_is_not_reached() {
    let lines = drawn(&["...", "...", "..."]);
    let mut here = town(&lines, Cell::new(2, 0));
    here.today.seal_soft_tile(Cell::new(1, 0));
    let (reaches, corners) = first(&here, &lay(&here), Cell::new(0, 0));
    assert!(reaches);
    assert!(corners.len() > 1, "round the seal: {corners:?}");
    let mut here = town(&lines, Cell::new(2, 0));
    shut(&mut here, Cell::new(2, 0));
    let (reaches, corners) = first(&here, &lay(&here), Cell::new(0, 0));
    assert_eq!((reaches, corners.last()), (false, Some(&(1, 0))));
}

#[test]
fn the_nearest_to_the_door_is_measured_from_the_middle_of_its_ground() {
    // The door's ground is two tiles, built over, and its middle the second of them: the tile below that one is nearer
    // it than any beside the first.
    let here = drawn_and(&drawn(&["...##", "....."]), |draft| {
        let street = StreetId {
            junction: Cell::new(1, 0),
            runs_up: false,
        };
        draft.record_power_station(CellRect::new(1, 0, 2, 1), street, CellRect::new(3, 0, 2, 1));
    });
    let (reaches, corners) = first(&here, &lay(&here), Cell::new(0, 1));
    assert!(!reaches);
    assert_eq!(corners, [(4, 1)]);
}

#[test]
fn ground_shut_as_it_was_sent_is_not_walked_once_it_opens() {
    let mut here = town(&drawn(&["...", "...", "..."]), Cell::new(2, 0));
    shut(&mut here, Cell::new(1, 0));
    let laid = lay(&here);
    here.today.release_obstruction(BodyOwner::Garbage(1));
    let corners = way(&here, &laid, Cell::new(0, 0));
    assert_eq!(corners, [(0, 1), (2, 1), (2, 0)]);
}
