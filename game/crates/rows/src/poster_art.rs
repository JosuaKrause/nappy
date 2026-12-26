//! The posters: which kinds there are and where one hangs on its wall.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/poster_art.gd`.

use crate::city_kit;
use base::Vec2;

/// The four kinds of poster, in the order the run brings them to the walls. `WANTED` draws the one-X copy, or
/// the two-X copy once the neighbor has been taken — see `part_for()`. The copy is a picture, not a kind:
/// `PosterState` holds `WANTED` either way, so a wall pasted before day 10 shows the neighbor crossed out once
/// the raid has happened, which is what a wanted notice is.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    Leader,
    Rules,
    Curfew,
    Uniform,
    Wanted,
}

/// Where a pair of sheets stands on its cell when a newer one was pasted over an older one with an offset
/// (`PosterState`'s `under`): the older one shifted `-side` and up, the newer one `+side`. Eight pixels apart
/// across, two up and down, which shows more than a sliver of the older sheet, so it reads as pasted over
/// rather than as a drawing glitch (PLAYTEST-123, statement 31). Stated for `side` +1; `Building` multiplies
/// the x by the cell's own side.
pub const UNDER_OFFSET: Vec2 = Vec2::new(-4.0, -2.0);

pub const OVER_OFFSET: Vec2 = Vec2::new(4.0, 0.0);

/// How many ways a sheet is torn.
pub const TEARS: i64 = city_kit::TEARS;

/// The tear of a sheet that is whole: the old `PosterState.INTACT`.
pub const INTACT: i64 = -1;

/// The sheet each kind is drawn as, in the order of [`Kind`].
const SHEETS: &[city_kit::Sheet] = &[
    city_kit::Sheet::Leader,
    city_kit::Sheet::Rules,
    city_kit::Sheet::Curfew,
    city_kit::Sheet::Uniform,
    city_kit::Sheet::Wanted,
];

/// The sheet of `kind` as `PosterState` holds it: whole for a `tear` of [`INTACT`], or torn the `tear`th way. The wanted notice has both
/// faces crossed out once the neighbor was taken.
pub fn part_for(kind: i64, tear: i64, neighbor_taken: bool) -> city_kit::Part {
    let sheet = if kind == Kind::Wanted as i64 && neighbor_taken {
        city_kit::Sheet::WantedCrossed
    } else {
        SHEETS[usize::try_from(kind).expect("a wall holds one of the five kinds")]
    };
    if tear == INTACT {
        city_kit::sheet(sheet)
    } else {
        city_kit::torn_sheet(sheet, tear)
    }
}
