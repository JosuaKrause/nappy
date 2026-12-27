use super::{
    ChaseWays, FakeWays, LOOKS_ROUND_AFTER, PathAsk, StartRule, WayFinder, goal_of, lead_up_a_lane,
};
use base::{Cell, CellRect, CitySizes, Rect, StreetLattice, StreetSizes, Vec2};
use facts::{CityDraft, CityMap, CityNow, Mover, Today};

/// Open sidewalk, 14 tiles by 6, of 32 px each.
fn yard() -> (CityMap, Today) {
    let street = StreetSizes::new(64, 64, 2, 2);
    let game = CitySizes::of_the_game();
    let sizes = CitySizes::new(
        Cell::new(8, 8),
        Cell::new(32, 32),
        &street,
        &street,
        2,
        game.archways(),
        game.roof_reach(),
    );
    let lattice = StreetLattice::new(&sizes, None);
    let map = CityDraft::drawn(&lattice, &[".............."; 6])
        .expect("letters it knows")
        .finish();
    let today = Today::new(&map);
    (map, today)
}

/// The middle of the tile at (`x`, `y`).
fn middle(x: i32, y: i32) -> Vec2 {
    Vec2::new((f64::from(x) + 0.5) * 32.0, (f64::from(y) + 0.5) * 32.0)
}

/// A tile and the eight round it, row by row.
fn square(x: i32, y: i32) -> Vec<Cell> {
    CellRect::new(x - 1, y - 1, 3, 3).cells().collect()
}

/// A tile and the four beside it, row by row.
fn plus(x: i32, y: i32) -> [Cell; 5] {
    [(0, -1), (-1, 0), (0, 0), (1, 0), (0, 1)].map(|(across, down)| Cell::new(x + across, y + down))
}

#[test]
fn a_goal_is_told_apart_by_where_its_beat_starts_and_touched_along_the_whole_of_it() {
    let (map, today) = yard();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let beat = [middle(8, 2), middle(10, 2)];
    let (number, tiles) = goal_of(&now, 7, middle(2, 2), 16.0, &beat);
    let mut wanted = vec![Cell::new(8, 2)];
    for x in [2, 8, 9, 10] {
        wanted.extend(square(x, 2));
    }
    assert_eq!((number, tiles), (7, wanted));
}

#[test]
fn a_goal_with_no_beat_stands_where_it_is_and_keeps_to_the_map() {
    let (map, today) = yard();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let corner = Cell::new(0, 0);
    let wanted = vec![corner, corner, Cell::new(1, 0), Cell::new(0, 1)];
    assert_eq!(goal_of(&now, 0, middle(0, 0), 0.0, &[]).1, wanted);
}

#[test]
fn a_beat_is_looked_at_a_tile_apart_at_most_and_once_at_the_least() {
    let (map, today) = yard();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let from = middle(4, 3);
    let beat = [from, from + Vec2::new(40.0, 0.0)];
    let mut wanted = vec![Cell::new(4, 3)];
    wanted.extend(plus(4, 3));
    wanted.extend(plus(4, 3));
    wanted.extend([(4, 3), (5, 3), (5, 3), (6, 3)].map(|(x, y)| Cell::new(x, y)));
    assert_eq!(goal_of(&now, 0, from, 0.0, &beat).1, wanted);

    // A leg of no length is still looked at, at both its ends.
    let stands = [middle(8, 2), middle(8, 2)];
    let mut wanted = vec![Cell::new(8, 2)];
    for x in [2, 8, 8] {
        wanted.extend(plus(x, 2));
    }
    assert_eq!(goal_of(&now, 0, middle(2, 2), 0.0, &stands).1, wanted);
}

#[test]
fn the_front_of_a_column_starts_the_height_of_its_drawing_past_the_view() {
    let drawing = Rect::new(3.0, -70.0, 10.0, 40.0);
    let past_the_view = lead_up_a_lane(drawing) - base::offscreen::min_boundary();
    assert_eq!(past_the_view, 40.0);
}

#[test]
fn the_numbers_and_rules_named_here_are_the_old_games() {
    // `Navigator.LOOKS_ROUND_AFTER`, half a second.
    assert_eq!(LOOKS_ROUND_AFTER, 0.5);
    // `ParkCordon.EDGE_ROW_SLACK`, four tiles.
    assert_eq!(PathAsk::EDGE_ROW_SLACK, 128.0);
    // `SpawnSiting.CONTACT_GROUND` and `HELD_CONTACT_GROUND`: only the second stands on a held street.
    let contact = [StartRule::LegalGround, StartRule::OpenToIt];
    let held = [StartRule::GroundEvenIfHeld, StartRule::OpenToIt];
    assert_eq!(StartRule::CONTACT_GROUND, contact);
    assert_eq!(StartRule::HELD_CONTACT_GROUND, held);
}

#[test]
fn the_stand_ins_ways_leave_the_askers_place_out_as_the_contract_says() {
    let (map, today) = yard();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let walker = Mover::on_foot(9.0);
    let none = CellRect::default();
    let ways = FakeWays {
        round: vec![middle(2, 1), middle(3, 1)],
        ..FakeWays::default()
    };
    let ask = |from, to| PathAsk {
        from,
        to,
        mover: walker,
        avoid: none,
        inner: none,
        near: 0.0,
    };
    let there = ask(middle(1, 1), middle(3, 1));
    assert_eq!(ways.path(&now, &there), [middle(3, 1)]);
    let same_tile = ask(middle(1, 1), middle(1, 1) + Vec2::new(8.0, 0.0));
    assert_eq!(ways.path(&now, &same_tile), []);

    let her = middle(1, 1);
    let from = middle(3, 1);
    let out = ways.way_out(&now, from, her, 100.0, walker, none);
    assert_eq!(out, [her + Vec2::new(164.0, 0.0)]);
    assert_eq!(ways.way_out(&now, from, her, 31.0, walker, none), []);

    assert_eq!(ways.way_from(&now, walker, middle(1, 1)), ways.round);
}

#[test]
fn the_stand_in_says_what_is_left_of_a_walk_and_whether_it_knows_a_way() {
    let (map, today) = yard();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let walker = Mover::on_foot(9.0);
    let mut ways = FakeWays::default();
    let walked = ways.walk(&now, middle(1, 1), &[middle(3, 1)], 100.0, walker);
    assert_eq!(
        (walked.toward, walked.unwalked),
        (Vec2::new(1.0, 0.0), 36.0)
    );

    assert!(!ways.knows_the_way(&now, middle(1, 1)));
    ways.round = vec![middle(3, 1)];
    assert!(ways.knows_the_way(&now, middle(1, 1)));
}

#[test]
fn the_stand_ins_ways_refuse_one_move_alone_where_a_test_says_so() {
    let (map, today) = yard();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let walker = Mover::on_foot(9.0);
    let ways = FakeWays::default();
    let (from, to, short) = (middle(1, 1), middle(3, 1), middle(2, 1));
    ways.stops_once.set(Some(short));
    assert_eq!(ways.move_to(&now, from, to, walker), short);
    assert_eq!(ways.move_to(&now, from, to, walker), to);
}
