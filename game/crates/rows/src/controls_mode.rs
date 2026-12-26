//! Which way of steering by touch she has chosen.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/ui/controls_mode.gd`.

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Mode {
    Joystick,
    Tap,
}
