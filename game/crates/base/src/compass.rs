//! A way in a word, as the run log writes it.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/simulation/checkpoint_controller.gd`.

use crate::Vec2;

/// The same question asked of a free heading rather than of a street's own axis: whichever of the two she is
/// mostly going, named the same way. Most headings are diagonal — a press sets an arbitrary unit vector — so
/// the dominant component is the only honest one-word answer.
pub fn heading_name(heading: Vec2) -> String {
    let name = if heading.x().abs() > heading.y().abs() {
        if heading.x() > 0.0 { "east" } else { "west" }
    } else if heading.y() > 0.0 {
        "south"
    } else {
        "north"
    };
    name.to_string()
}

#[cfg(test)]
mod tests;
