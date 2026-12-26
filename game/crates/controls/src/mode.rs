//! Which way of steering a word names. Replaces `src/ui/controls_mode.gd`.
//!
//! The word comes from `--controls` or the page's `?controls=`, and the title's own buttons decide over it wherever the
//! title is shown. Neither way of steering belongs to a device: a mouse can have the joystick and a phone the tap.

use rows::controls_mode::Mode;

/// Which half of the screen steers with the joystick; the other one runs. It says nothing in [`Mode::Tap`].
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Side {
    #[default]
    Left,
    Right,
}

/// The word [`from_word`] and [`side_from_word`] read back as these two: how the title's answer is kept for a day that
/// opens without one.
pub fn word_for(mode: Mode, side: Side) -> &'static str {
    match (mode, side) {
        (Mode::Tap, _) => "tap",
        (Mode::Joystick, Side::Right) => "joystick-right",
        (Mode::Joystick, Side::Left) => "joystick-left",
    }
}

/// The tap for every word that names no joystick, the empty one too.
pub fn from_word(word: &str) -> Mode {
    match word {
        "joystick" | "joystick-left" | "joystick-right" => Mode::Joystick,
        _ => Mode::Tap,
    }
}

/// The left for every word but `joystick-right`.
pub fn side_from_word(word: &str) -> Side {
    if word == "joystick-right" {
        Side::Right
    } else {
        Side::Left
    }
}

#[cfg(test)]
mod tests;
