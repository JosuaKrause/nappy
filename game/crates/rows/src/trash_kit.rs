//! The pictures of the trash that lies in the streets.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/trash_kit.gd`.

use base::{Rect, Vec2};

/// The page the pictures are on.
pub const ATLAS_GROUP: &str = "garbage";

/// Whether garbage lies and stands in the city on `day`: from the day it begins to fall apart.
pub fn is_out_on(day: i64) -> bool {
    todo!()
}

/// The region of the picture `thing`, a sack, a heap or a piece of litter.
pub fn picture(thing: &'static str) -> String {
    todo!()
}

/// The region of the long shadow of the sack or heap `thing`.
pub fn shadow(thing: &'static str) -> String {
    todo!()
}

/// Where the ground point lies on the picture of the sack or heap `thing`, in px from its top left corner.
pub fn ground_point(thing: &'static str) -> Vec2 {
    todo!()
}

/// The same on its shadow.
pub fn shadow_ground_point(thing: &'static str) -> Vec2 {
    todo!()
}

/// The ground the sack or heap `thing` covers, from its ground point.
pub fn covers(thing: &'static str) -> Rect {
    todo!()
}
