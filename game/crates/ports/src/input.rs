//! What comes in from the keys, the fingers and the mouse, as the shell tells it and every part that listens reads it.

use base::Vec2;

/// Who points: a finger by the browser's number for it, or the mouse with its left button.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Pointer {
    Finger(i32),
    Mouse,
}

/// A key by its place on the keyboard and not by what is printed on it, so that the four round W are four round Z too.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Key {
    Up,
    Down,
    Left,
    Right,
    /// Either of the two.
    Shift,
    Escape,
    /// Either of the two.
    Enter,
    Space,
    /// A letter, large, or a digit of the row above them.
    Sign(char),
    /// F1 to F12.
    Function(u8),
}

/// One thing that came in, in the order it came. The shell hands the list of a picture over before the picture's steps.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum ScreenInput {
    /// A finger or the left button goes down here. **Every place is in px of the box the game is laid out in, as it is
    /// presented** ([`crate::ScreenFit::to_presented`]): 1280 by 720, and 720 by 1280 while the layout is turned.
    Down(Pointer, Vec2),
    /// It moved here and is still down.
    Moved(Pointer, Vec2),
    /// The mouse moved here with no button down, which lights the button it rests on. A finger tells nothing of the
    /// sort.
    Hovered(Vec2),
    /// It is up again; one the browser took away for a gesture of its own is told so too.
    Up(Pointer, Vec2),
    Key {
        key: Key,
        is_down: bool,
        /// The keyboard says it again since it is still held.
        is_repeat: bool,
        /// Shift, Control, Alt or the system's key was down with it, itself included.
        has_modifier: bool,
    },
    /// The page lost the keyboard, since somebody went to another window: no key that is held will tell when it is let go,
    /// and the game is paused.
    KeysLost,
    /// The page is not seen any more, and no picture is drawn until it is.
    Hidden,
    /// It has the keyboard again or is seen again; a browser tells both.
    CameBack,
}
