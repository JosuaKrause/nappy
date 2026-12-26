//! The rules of shut ground on places drawn by hand; the many places are held to the old game in `tests/old_game`.

use crate::below::*;

const HER_RADIUS: f64 = 14.0;

#[test]
fn a_parked_vehicle_shuts_the_rectangle_it_is_solid_on() {
    let ground = ShutGround::rect(Rect::new(100.0, 100.0, 160.0, 40.0));
    let past_its_end = Vec2::new(275.0, 120.0);
    assert!(ground.is_within(Vec2::new(250.0, 120.0), 0.0));
    assert!(!ground.is_within(past_its_end, HER_RADIUS));
    assert!(ground.is_within(past_its_end, 15.0));
}

/// A place just as far off as she reaches is still within it, of a disc as of a rectangle.
#[test]
fn a_place_on_the_edge_is_within() {
    let disc = ShutGround::disc(Vec2::new(0.0, 0.0), 10.0);
    assert!(disc.is_within(Vec2::new(10.0, 0.0), 0.0));
    assert!(disc.is_within(Vec2::new(24.0, 0.0), HER_RADIUS));
    assert!(!disc.is_within(Vec2::new(24.5, 0.0), HER_RADIUS));
    let rect = ShutGround::rect(Rect::new(0.0, 0.0, 10.0, 10.0));
    assert!(rect.is_within(Vec2::new(24.0, 5.0), HER_RADIUS));
}

#[test]
fn two_that_only_touch_do_not_overlap() {
    let one = ShutGround::disc(Vec2::new(0.0, 0.0), 10.0);
    assert!(!one.overlaps(&ShutGround::disc(Vec2::new(20.0, 0.0), 10.0)));
    assert!(one.overlaps(&ShutGround::disc(Vec2::new(19.0, 0.0), 10.0)));
    let beside = ShutGround::rect(Rect::new(10.0, -5.0, 10.0, 10.0));
    assert!(!one.overlaps(&beside) && !beside.overlaps(&one));
}

#[test]
fn the_widest_way_is_the_largest_gap_between_what_stands_there() {
    let strip = Rect::new(0.0, 0.0, 100.0, 10.0);
    let ground = ShutGround::new(
        &[Disc::new(Vec2::new(30.0, 5.0), 10.0)],
        &[Rect::new(80.0, 0.0, 30.0, 10.0)],
    );
    assert_eq!(ground.widest_way_through(strip, Vec2::RIGHT), 40.0);
    assert_eq!(
        ShutGround::nothing().widest_way_through(strip, Vec2::RIGHT),
        100.0
    );
}

#[test]
fn ground_that_is_not_there_has_no_box_and_no_tiles() {
    let nothing = ShutGround::disc(Vec2::new(5.0, 5.0), 0.0);
    assert!(nothing.is_empty());
    assert_eq!(nothing.bounds(20.0), Rect::default());
    assert!(nothing.tiles_within(&TileGrid::even(), 100.0).is_empty());
}

/// The strip the old suite asks across, 64 px wide and 32 deep.
const STRIP: Rect = Rect {
    position: Vec2 { x: 100.0, y: 40.0 },
    size: Vec2 { x: 64.0, y: 32.0 },
};

#[test]
fn what_stands_beside_a_strip_or_only_touches_it_takes_none_of_it() {
    let way_past = |ground: ShutGround| ground.widest_way_through(STRIP, Vec2::RIGHT);
    assert_eq!(way_past(ShutGround::nothing()), 64.0);
    assert_eq!(
        way_past(ShutGround::disc(Vec2::new(130.0, 90.0), 8.0)),
        64.0
    );
    assert_eq!(
        way_past(ShutGround::disc(Vec2::new(132.0, 80.0), 8.0)),
        64.0
    );
}

#[test]
fn what_lies_on_a_strip_leaves_the_wider_side() {
    let somebody = ShutGround::disc(Vec2::new(122.0, 60.0), 8.0);
    assert_eq!(somebody.widest_way_through(STRIP, Vec2::RIGHT), 34.0);
    assert_eq!(somebody.widest_way_through(STRIP, Vec2::DOWN), 12.0);
    // What reaches past an end takes only what lies on it, and what covers it leaves none.
    let past_an_end = ShutGround::rect(Rect::new(90.0, 30.0, 40.0, 60.0));
    assert_eq!(past_an_end.widest_way_through(STRIP, Vec2::RIGHT), 34.0);
    let over_it = ShutGround::rect(STRIP.grow(5.0));
    assert_eq!(over_it.widest_way_through(STRIP, Vec2::RIGHT), 0.0);
}

#[test]
fn several_leave_the_widest_gap_between_them() {
    let two = ShutGround::new(
        &[Disc::new(Vec2::new(152.0, 60.0), 4.0)],
        &[Rect::new(104.0, 40.0, 8.0, 10.0)],
    );
    assert_eq!(two.widest_way_through(STRIP, Vec2::RIGHT), 36.0);
    let over_each_other = ShutGround::new(
        &[],
        &[
            Rect::new(100.0, 40.0, 40.0, 8.0),
            Rect::new(108.0, 40.0, 8.0, 8.0),
        ],
    );
    assert_eq!(over_each_other.widest_way_through(STRIP, Vec2::RIGHT), 24.0);
}

#[test]
fn ground_moves_as_a_whole_and_keeps_its_size() {
    let ground = ShutGround::new(
        &[Disc::new(Vec2::new(10.0, 20.0), 6.0)],
        &[Rect::new(30.0, 40.0, 8.0, 4.0)],
    );
    let moved = ground.moved(Vec2::new(5.0, -3.0));
    assert_eq!(moved.as_discs(), [Disc::new(Vec2::new(15.0, 17.0), 6.0)]);
    assert_eq!(moved.bounds(0.0), Rect::new(9.0, 11.0, 34.0, 30.0));
    assert_eq!(moved.bounds(2.0), Rect::new(7.0, 9.0, 38.0, 34.0));
    assert_eq!(ground.moved(Vec2::ZERO).bounds(0.0), ground.bounds(0.0));
}

/// The box is where the ground ends less where it starts, in the 32 bits a place has, and not the size it was made with.
#[test]
fn a_box_is_measured_from_its_end_to_its_start() {
    let far_out = Rect::new(4000.3, 3000.0, 0.1, 10.0);
    let bounds = ShutGround::rect(far_out).bounds(0.0);
    assert_eq!(bounds.size, far_out.end() - far_out.position);
    assert_ne!(bounds.size, far_out.size);
}

#[test]
fn the_tiles_of_it_are_those_whose_middle_is_within_reach() {
    let ground = ShutGround::disc(Vec2::new(48.0, 48.0), 10.0);
    let tiles = |reach| ground.tiles_within(&TileGrid::even(), reach);
    assert_eq!(tiles(0.0), [Cell::new(1, 1)]);
    // The four beside it are 32 px off, the corners 45.
    let beside = [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)].map(|(x, y)| Cell::new(x, y));
    assert_eq!(tiles(22.0), beside);
    assert_eq!(tiles(21.0), [Cell::new(1, 1)]);
}
