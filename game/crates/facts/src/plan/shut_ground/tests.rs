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
