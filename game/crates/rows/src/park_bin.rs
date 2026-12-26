//! **The trash can of a park**, which is the streets': its picture with little in it, its shadow, and the
//! ground its foot covers. Data: it names pictures and loads none.
//!
//! Replaces `src/city/park_bin.gd`.

use base::{Rect, Vec2};

pub const PICTURE: &str = "illustrated/street-fixtures/bin_empty";

pub const SHADOW: &str = "illustrated/long-shadows/bin";

/// The page its picture is baked on, the street's fixtures'.
pub const ATLAS: &str = "street_kit";

/// The middle of its foot on its picture and on its shadow, in px from the top left corner.
pub const GROUND: Vec2 = Vec2::new(11.0, 26.0);

pub const SHADOW_GROUND: Vec2 = Vec2::new(24.0, 5.0);

/// The ground its foot covers, from that point.
pub const FOOT: Rect = Rect::new(-7.5, -5.0, 15.0, 10.0);

const CANVAS: Vec2 = Vec2::new(22.0, 33.0);

/// What it is drawn over, from its ground point.
pub fn drawn() -> Rect {
    Rect::at(-GROUND, CANVAS)
}
