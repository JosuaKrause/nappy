//! The pictures of the trash that lies in the streets.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/trash_kit.gd`.

use base::{Rect, Vec2, tuning};

/// The page the pictures are on.
pub const ATLAS_GROUP: &str = "garbage";

/// Where the ground point lies on one sack's or heap's picture and on its shadow, and the ground it covers from
/// there.
struct Standing {
    picture_point: Vec2,
    shadow_point: Vec2,
    covers: Rect,
}

/// The row of `thing`: the sacks and heaps that are stood, and no other thing is asked for.
fn standing(thing: &str) -> Standing {
    let (picture_point, shadow_point, covers) = match thing {
        "sack_a" => (
            Vec2::new(10.0, 23.0),
            Vec2::new(16.0, 6.0),
            Rect::new(-8.0, -5.0, 16.0, 9.0),
        ),
        "sack_b" => (
            Vec2::new(12.0, 16.0),
            Vec2::new(13.0, 7.0),
            Rect::new(-9.0, -6.0, 17.0, 12.0),
        ),
        "sack_torn" => (
            Vec2::new(11.0, 22.0),
            Vec2::new(14.0, 8.0),
            Rect::new(-8.0, -7.0, 16.0, 16.0),
        ),
        "sacks_two" => (
            Vec2::new(17.0, 24.0),
            Vec2::new(23.0, 6.0),
            Rect::new(-14.0, -5.0, 29.0, 12.0),
        ),
        "heap_small_across" => (
            Vec2::new(24.0, 27.0),
            Vec2::new(29.0, 8.0),
            Rect::new(-21.0, -7.0, 44.0, 17.0),
        ),
        "heap_small_up" => (
            Vec2::new(19.0, 31.0),
            Vec2::new(24.0, 15.0),
            Rect::new(-16.0, -14.0, 27.0, 29.0),
        ),
        "heap_boards_across" => (
            Vec2::new(25.0, 27.0),
            Vec2::new(32.0, 8.0),
            Rect::new(-22.0, -7.0, 44.0, 17.0),
        ),
        "heap_boards_up" => (
            Vec2::new(22.0, 31.0),
            Vec2::new(24.0, 15.0),
            Rect::new(-16.0, -15.0, 26.0, 22.0),
        ),
        "heap_large_across" => (
            Vec2::new(38.0, 38.0),
            Vec2::new(47.0, 10.0),
            Rect::new(-36.0, -10.0, 82.0, 26.0),
        ),
        "heap_large_up" => (
            Vec2::new(19.0, 43.0),
            Vec2::new(29.0, 24.0),
            Rect::new(-16.0, -23.0, 31.0, 52.0),
        ),
        _ => unreachable!("only a sack or a heap is stood"),
    };
    Standing {
        picture_point,
        shadow_point,
        covers,
    }
}

/// Whether garbage lies and stands in the city on `day`: from the day it begins to fall apart.
pub fn is_out_on(day: i64) -> bool {
    tuning::degradation_for(day) > 0.0
}

/// The region of the picture `thing`, a sack, a heap or a piece of litter.
pub fn picture(thing: &str) -> String {
    format!("illustrated/garbage/{thing}")
}

/// The region of the long shadow of the sack or heap `thing`.
pub fn shadow(thing: &str) -> String {
    format!("illustrated/garbage/{thing}_shadow")
}

/// Where the ground point lies on the picture of the sack or heap `thing`, in px from its top left corner.
pub fn ground_point(thing: &str) -> Vec2 {
    standing(thing).picture_point
}

/// The same on its shadow.
pub fn shadow_ground_point(thing: &str) -> Vec2 {
    standing(thing).shadow_point
}

/// The ground the sack or heap `thing` covers, from its ground point.
pub fn covers(thing: &str) -> Rect {
    standing(thing).covers
}

#[cfg(test)]
mod tests;
