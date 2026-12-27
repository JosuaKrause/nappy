use super::*;
use crate::drawn_ground::{Ground, TILE, middle, tiles};
use base::CellRect;

fn walker() -> Mover {
    Mover::on_foot(9.0)
}

/// A way asked to be kept fresh `times` times over.
fn kept(way: &mut ChaseWay, ground: &Ground, her: Vec2, from: Vec2, times: usize) {
    for _ in 0..times {
        way.keep_fresh(&ground.now(), walker(), her, from);
    }
}

/// A way swept until it knows of `from`.
fn swept(ground: &Ground, her: Vec2, from: Vec2) -> ChaseWay {
    let mut way = ChaseWay::new();
    kept(&mut way, ground, her, from, 3);
    while !way.knows_the_way(&ground.now(), from) || way.is_sweeping {
        way.keep_fresh(&ground.now(), walker(), her, from);
    }
    way
}

fn tiles_from(way: &ChaseWay, ground: &Ground, from: Vec2) -> Option<u32> {
    way.tiles_from(&ground.now(), walker(), from)
}

fn knows(way: &ChaseWay, ground: &Ground, from: Vec2) -> bool {
    way.knows_the_way(&ground.now(), from)
}

fn way_from(way: &ChaseWay, ground: &Ground, from: Vec2) -> Vec<Vec2> {
    way.way_from(&ground.now(), walker(), from)
}

fn toward(way: &ChaseWay, ground: &Ground, from: Vec2, her: Vec2) -> Vec2 {
    way.toward(&ground.now(), walker(), from, her, Vec2::LEFT)
}

/// Sidewalk with a wall down the eleventh column that ends two tiles above the bottom.
fn walled() -> Ground {
    Ground::yard(20, 10, &[CellRect::new(10, 0, 1, 8)])
}

#[test]
fn nothing_is_known_until_a_sweep_has_come_to_the_chaser() {
    let ground = Ground::yard(40, 10, &[]);
    let (her, from) = (middle(2, 5), middle(12, 5));
    let mut way = ChaseWay::new();
    for times in 0..2 {
        assert_eq!(tiles_from(&way, &ground, from), None, "{times}");
        assert!(!knows(&way, &ground, from));
        assert_eq!(way.tiles_straight_from(from), 0);
        assert!(way_from(&way, &ground, from).is_empty());
        assert_eq!(toward(&way, &ground, from, her), Vec2::LEFT);
        // The first lays the ground out, the second the sweep.
        kept(&mut way, &ground, her, from, 1);
    }
    assert!(!knows(&way, &ground, from), "seeded and not yet swept");
    kept(&mut way, &ground, her, from, 1);
    assert!(knows(&way, &ground, from));
    assert_eq!(
        tiles_from(&way, &ground, from),
        Some(9),
        "beside her is there"
    );
    assert_eq!(way.tiles_straight_from(from), 10);
}

#[test]
fn with_nobody_to_go_to_nothing_is_swept() {
    let ground = Ground::yard(10, 10, &[]);
    let mut way = ChaseWay::new();
    kept(&mut way, &ground, Vec2::INF, middle(2, 2), 5);
    assert!(!knows(&way, &ground, middle(2, 2)));
    assert!(!way.is_sweeping && !way.has_followed);
}

#[test]
fn a_sweep_is_taken_up_once_it_has_come_to_the_chaser_and_one_further_out_waits_for_the_next() {
    let ground = Ground::yard(80, 40, &[]);
    let (her, near, far) = (middle(5, 20), middle(12, 20), middle(75, 20));
    let mut way = ChaseWay::new();
    kept(&mut way, &ground, her, near, 3);
    assert!(knows(&way, &ground, near));
    assert!(!way.followed.field.is_done(), "taken up before its end");
    assert!(!knows(&way, &ground, far));
    assert_eq!(tiles_from(&way, &ground, far), None);
    // She has not moved, and a sweep is begun all the same.
    kept(&mut way, &ground, her, far, 1);
    assert!(way.is_sweeping);
    while way.is_sweeping {
        kept(&mut way, &ground, her, far, 1);
    }
    assert_eq!(tiles_from(&way, &ground, far), Some(69));
}

#[test]
fn a_new_sweep_is_begun_once_she_is_two_tiles_on_or_a_quarter_of_a_long_walk() {
    let ground = Ground::yard(40, 20, &[]);
    for (from, stale) in [(middle(8, 10), 2), (middle(31, 10), 7)] {
        let her = middle(2, 10);
        let way = swept(&ground, her, from);
        for (by, begins) in [
            (Vec2::new(TILE * f64::from(stale - 1), 0.0), false),
            (Vec2::new(0.0, TILE * f64::from(stale - 1)), false),
            (Vec2::new(TILE * f64::from(stale), 0.0), true),
            (Vec2::new(0.0, TILE * f64::from(stale)), true),
            (Vec2::new(0.0, -TILE * f64::from(stale)), true),
        ] {
            let mut way = way.clone();
            kept(&mut way, &ground, her + by, from, 1);
            assert_eq!(way.is_sweeping, begins, "{stale} {by:?}");
        }
    }
}

#[test]
fn ground_shut_or_opened_since_begins_a_new_sweep() {
    let mut ground = Ground::yard(20, 10, &[]);
    let (her, from) = (middle(2, 5), middle(12, 5));
    let mut way = swept(&ground, her, from);
    kept(&mut way, &ground, her, from, 1);
    assert!(!way.is_sweeping);
    ground.body(&tiles(7, 0, 1, 9));
    kept(&mut way, &ground, her, from, 1);
    assert!(way.is_sweeping);
    while way.is_sweeping {
        kept(&mut way, &ground, her, from, 1);
    }
    // Round the end of the bodies, four rows down and four back.
    assert_eq!(tiles_from(&way, &ground, from), Some(17));
    ground.today.seal_soft_tile(Cell::new(7, 9));
    kept(&mut way, &ground, her, from, 1);
    assert!(way.is_sweeping, "a soft seal since");
}

#[test]
fn where_nothing_leads_to_the_chaser_it_is_known_that_there_is_no_way() {
    let court = [
        CellRect::new(14, 2, 5, 1),
        CellRect::new(14, 6, 5, 1),
        CellRect::new(14, 2, 1, 5),
        CellRect::new(18, 2, 1, 5),
    ];
    let ground = Ground::yard(20, 10, &court);
    let (her, from) = (middle(2, 5), middle(16, 4));
    let way = swept(&ground, her, from);
    assert!(knows(&way, &ground, from));
    assert_eq!(tiles_from(&way, &ground, from), None);
    assert!(way_from(&way, &ground, from).is_empty());
    assert_eq!(toward(&way, &ground, from, her), Vec2::LEFT);
}

#[test]
fn the_way_is_told_a_tile_at_a_time_each_one_nearer_her() {
    let ground = walled();
    let (her, from) = (middle(14, 4), middle(9, 4));
    let way = swept(&ground, her, from);
    let told = way_from(&way, &ground, from);
    assert_eq!(told.len() as u32, tiles_from(&way, &ground, from).unwrap());
    assert_eq!(told.len(), 12);
    let lengths: Vec<u32> = told
        .iter()
        .map(|&at| tiles_from(&way, &ground, at).unwrap())
        .collect();
    assert_eq!(lengths, (0..12).rev().collect::<Vec<u32>>());
    // Down to the gap, through it, and up the other side.
    assert_eq!(told[0], middle(9, 5));
    assert_eq!(told[3], middle(9, 8));
    assert_eq!(told[4], middle(10, 8));
    // Along the bottom to under the nearest tile she can be touched from, and up to it.
    assert_eq!(told[11], middle(14, 5));
}

#[test]
fn of_two_tiles_as_near_the_left_one_is_taken_then_the_right_then_the_upper() {
    let ground = Ground::yard(20, 20, &[]);
    let way = swept(&ground, middle(10, 10), middle(6, 6));
    assert_eq!(way_from(&way, &ground, middle(6, 6))[0], middle(7, 6));
    assert_eq!(way_from(&way, &ground, middle(14, 6))[0], middle(13, 6));
    assert_eq!(way_from(&way, &ground, middle(10, 16))[0], middle(10, 15));
}

#[test]
fn a_tile_she_cannot_walk_is_never_on_the_way_though_the_sweep_measures_it() {
    let mut ground = Ground::yard(20, 3, &[]);
    ground.body(&tiles(8, 1, 1, 1));
    let way = swept(&ground, middle(2, 1), middle(12, 1));
    assert_eq!(
        way.followed.field.length_at(Cell::new(8, 1)),
        Some(5),
        "through its neighbor"
    );
    let told = way_from(&way, &ground, middle(12, 1));
    assert_eq!(told.len(), 11, "two more than straight, round it");
    assert!(!told.contains(&middle(8, 1)));
    // Nor a tile of the grid's outside.
    let edge = way_from(&way, &ground, middle(12, 0));
    assert!(edge.iter().all(|at| at.y() >= 0.0));
}

#[test]
fn with_a_clear_line_to_her_it_goes_straight() {
    let ground = walled();
    let (her, from) = (middle(8, 9), middle(2, 2));
    let way = swept(&ground, her, from);
    assert_eq!(toward(&way, &ground, from, her), Vec2::LEFT);
}

#[test]
fn with_a_wall_between_it_aims_at_the_farthest_tile_down_the_way_that_it_can_see() {
    let ground = walled();
    let (her, from) = (middle(14, 4), middle(9, 5));
    let way = swept(&ground, her, from);
    // The tiles below are in sight; the first one in the gap is behind the wall's corner.
    assert_eq!(
        toward(&way, &ground, from, her),
        (middle(9, 8) - from).normalized()
    );
}

#[test]
fn it_looks_no_further_down_the_way_than_six_tiles() {
    let ground = Ground::yard(20, 20, &[CellRect::new(10, 0, 1, 18)]);
    let (her, from) = (middle(14, 1), middle(9, 1) + Vec2::new(-10.0, 0.0));
    let way = swept(&ground, her, from);
    assert_eq!(
        toward(&way, &ground, from, her),
        (middle(9, 7) - from).normalized()
    );
}

#[test]
fn one_that_keeps_to_the_street_sees_her_off_it() {
    let ground = walled();
    let (her, from) = (middle(2, 2), middle(7, 2));
    let way = swept(&ground, her, from);
    let car = Mover::of(walker().layers_blocked() | Mover::STREETS);
    assert_eq!(
        way.toward(&ground.now(), car, from, her, Vec2::DOWN),
        Vec2::DOWN
    );
}

#[test]
fn the_sweep_is_over_the_ground_its_own_chaser_is_stopped_by() {
    let mut ground = Ground::yard(20, 3, &[]);
    for y in 0..3 {
        ground.today.seal_soft_tile(Cell::new(7, y));
    }
    let (her, from) = (middle(2, 1), middle(12, 1));
    let mut on_foot = ChaseWay::new();
    let mut car = ChaseWay::new();
    for _ in 0..4 {
        on_foot.keep_fresh(&ground.now(), walker(), her, from);
        car.keep_fresh(&ground.now(), Mover::vehicle(9.0), her, from);
    }
    assert_eq!(tiles_from(&on_foot, &ground, from), None);
    assert_eq!(tiles_from(&car, &ground, from), Some(9));
}

/// Round a wall that leaves two ways as long, on either side of it.
#[test]
fn of_two_ways_round_a_wall_the_left_one_is_taken_and_of_up_and_down_the_upper() {
    let below = Ground::yard(21, 20, &[CellRect::new(8, 8, 5, 1)]);
    let way = swept(&below, middle(10, 12), middle(10, 6));
    let told = way_from(&way, &below, middle(10, 6));
    assert!(told.contains(&middle(7, 8)), "{told:?}");
    assert!(!told.contains(&middle(13, 8)));
    let aside = Ground::yard(20, 21, &[CellRect::new(8, 8, 1, 5)]);
    let way = swept(&aside, middle(12, 10), middle(6, 10));
    let told = way_from(&way, &aside, middle(6, 10));
    assert!(told.contains(&middle(8, 7)), "{told:?}");
    assert!(!told.contains(&middle(8, 13)));
}

#[test]
fn how_far_off_she_is_straight_counts_both_ways() {
    let ground = Ground::yard(20, 20, &[]);
    let way = swept(&ground, middle(2, 2), middle(6, 5));
    assert_eq!(way.tiles_straight_from(middle(6, 5)), 7);
}

/// A car sees her across a park it cannot drive over, and goes straight at her.
#[test]
fn a_car_sees_her_over_ground_it_does_not_drive_on() {
    let mut rows = vec![".".repeat(20); 6];
    for row in rows.iter_mut().take(5) {
        row.replace_range(8..10, ",,");
    }
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let ground = Ground::drawn(&rows);
    let (her, from) = (middle(14, 2), middle(3, 2));
    let car = Mover::vehicle(9.0);
    let mut way = ChaseWay::new();
    for _ in 0..4 {
        way.keep_fresh(&ground.now(), car, her, from);
    }
    assert!(way.tiles_from(&ground.now(), car, from).is_some());
    let toward = way.toward(&ground.now(), car, from, her, Vec2::UP);
    assert_eq!(toward, Vec2::UP);
}

/// Where the first tile of the way is the only one it can see, it makes for that.
#[test]
fn round_a_corner_it_makes_for_the_next_tile() {
    let ground = Ground::yard(20, 12, &[CellRect::new(0, 5, 11, 1)]);
    let (her, from) = (middle(5, 7), middle(10, 4));
    let way = swept(&ground, her, from);
    assert_eq!(toward(&way, &ground, from, her), Vec2::RIGHT);
}
