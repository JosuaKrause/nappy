//! The number of a street between two crossings, and of one of its two sidewalks.

use crate::Cell;

/// One street between two crossings, by the crossing at its end of least coordinate and the way it runs.
///
/// The old game's key is `Vector3i(x, y, 0 or 1)`, 0 for one that runs across the screen; the order here is that
/// key's own, so a sorted list and a `BTreeMap` of streets run as they do there.
///
/// Written into a name that seeds a draw it is the old key's text, `(3, 5, 1)`: `words::street()`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct StreetId {
    /// The crossing at its left or its upper end.
    pub junction: Cell,
    /// Whether it runs up the screen.
    pub runs_up: bool,
}

/// One sidewalk of one street: its street, and the offset in tiles of its lane against the curb, as
/// `StreetSection::curb_lanes()` counts them. The old game's `Vector4i`, in the same order.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct SideId {
    pub street: StreetId,
    pub curb_lane: i32,
}
