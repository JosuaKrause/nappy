//! Carries over `tests/test_sixteen_direction.gd`: which of sixteen ways stands for a heading, and what holds it at a
//! boundary. That the even ways carry the names of the eight's pictures is the shadows'.

use super::*;
use crate::eight_direction;
use crate::whole::posmod;

fn at(degrees: f64) -> Vec2 {
    Vec2::from_angle(deg_to_rad(degrees))
}

#[test]
fn each_way_is_the_nearest_to_its_own_heading() {
    for way in 0..16 {
        for off in [-11.0, 0.0, 11.0] {
            let degrees = way as f64 * SECTOR_DEGREES + off;
            assert_eq!(nearest(at(degrees)), way, "{degrees}");
        }
    }
    assert_eq!(WAYS.len(), 16);
}

#[test]
fn the_eight_ways_are_every_second_one() {
    for sector in 0..8 {
        assert_eq!(nearest(eight_direction::way(sector)), 2 * sector);
    }
}

/// On any boundary, the wrap past east among them, a heading that swings by 4 degrees to either side shows one picture
/// however often it goes to and fro.
#[test]
fn a_heading_that_trembles_at_a_boundary_keeps_its_picture() {
    for way in 0..16 {
        let boundary = way as f64 * SECTOR_DEGREES + SECTOR_DEGREES * 0.5;
        for start in [way, posmod(way + 1, 16)] {
            let mut shown = start;
            for turn in 0..40 {
                let swing = if turn % 2 == 0 { 4.0 } else { -4.0 };
                shown = update(shown, at(boundary + swing));
                assert_eq!(shown, start, "at {boundary} degrees");
            }
        }
    }
}

#[test]
fn a_heading_that_stays_past_the_hold_is_followed() {
    for way in 0..16 {
        let middle = way as f64 * SECTOR_DEGREES;
        assert_eq!(update(way, at(middle + 17.0)), posmod(way + 1, 16));
        assert_eq!(update(way, at(middle - 17.0)), posmod(way - 1, 16));
        assert_eq!(update(way, at(middle + 180.0)), posmod(way + 8, 16));
    }
}

#[test]
fn a_facing_holds_five_degrees_past_its_sector() {
    assert_eq!(nearest(at(12.0)), 1);
    assert_eq!(update(0, at(16.0)), 0);
    assert_eq!(update(0, at(17.0)), 1);
    assert_eq!(nearest(at(-22.5)), 15);
}
