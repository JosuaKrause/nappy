//! Replaces `src/city/wall_fall.gd`.

use base::{CellRect, Rect, Vec2};

/// Half the length of the gap a west or an east wall leaves in its roof's edge, and of the heap under it.
pub const HALF_A_GAP: f64 = 58.0;

/// How far the middle of a heap stays from the crossings at the ends of its street, in px.
const FROM_A_CROSSING: f64 = 80.0;

/// The names of the heaps among the things that shut a street, by the wall and then by the color of its bricks
/// (`base::palette::color_of_brick()`).
const HEAPS: [[&str; 6]; 4] = [
    [
        "fallen_front_north_0",
        "fallen_front_north_1",
        "fallen_front_north_2",
        "fallen_front_north_3",
        "fallen_front_north_4",
        "fallen_front_north_5",
    ],
    [
        "fallen_front_south_0",
        "fallen_front_south_1",
        "fallen_front_south_2",
        "fallen_front_south_3",
        "fallen_front_south_4",
        "fallen_front_south_5",
    ],
    [
        "fallen_front_west_0",
        "fallen_front_west_1",
        "fallen_front_west_2",
        "fallen_front_west_3",
        "fallen_front_west_4",
        "fallen_front_west_5",
    ],
    [
        "fallen_front_east_0",
        "fallen_front_east_1",
        "fallen_front_east_2",
        "fallen_front_east_3",
        "fallen_front_east_4",
        "fallen_front_east_5",
    ],
];

/// The wall that fell. `North` lies in the street above its house, `South` in the one below, `West` and `East`
/// in the ones beside it. The walls of a street are tried in the order of their numbers.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Wall {
    North = 0,
    South = 1,
    West = 2,
    East = 3,
}

impl Wall {
    pub const ALL: [Self; 4] = [Self::North, Self::South, Self::West, Self::East];

    /// The word its pictures have for the wall that fell.
    pub fn word(self) -> &'static str {
        match self {
            Self::North => "north",
            Self::South => "south",
            Self::West => "west",
            Self::East => "east",
        }
    }
}

/// **A wall of a house that can fall into the street before it**: which house, which of its walls, and where.
/// Its heap lies on the ground right under the gap the wall leaves, from wall to wall of the street (inbox #2800
/// in brisk-alpaca), in the color of that house's bricks.
///
/// **Which side of the house it is decides both pictures** (`docs/VISUALS.md`, "A fallen house front"): a west
/// or an east wall leaves its gap in the roof's side edge, drawn as much farther up the screen than the heap as
/// the house is high; a south wall is the front itself, which stands open floor by floor over the heap at its
/// foot; a north wall's gap is in the roof's far edge.
///
/// The houses say which there are, and what shuts a street with one asks `facts::FallPlaces`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct WallFall {
    lot: CellRect,
    side: Wall,
    middle: Vec2,
    floors: i64,
    bricks: i64,
}

impl WallFall {
    /// The `wall` of the house on `lot`, its heap's middle at `heap`, the middle of its street. The house has
    /// `floors` floors and walls of the color `bricks` (`base::palette::color_of_brick()`).
    pub fn new(lot: CellRect, wall: Wall, heap: Vec2, floors: i64, bricks: i64) -> Self {
        Self {
            lot,
            side: wall,
            middle: heap,
            floors,
            bricks,
        }
    }

    /// The lot of the house, in tiles.
    pub fn lot_of_the_house(&self) -> CellRect {
        self.lot
    }

    pub fn side(&self) -> Wall {
        self.side
    }

    /// Where the heap's middle lies: the middle of the street across, and under the gap along it.
    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    pub fn floors(&self) -> i64 {
        self.floors
    }

    pub fn bricks(&self) -> i64 {
        self.bricks
    }

    /// What its heap is called among the things that shut a street (`StreetLoop::of()`).
    pub fn heap(&self) -> &'static str {
        heap_of(self.side, self.bricks)
    }
}

/// What the heap of a fallen `wall` in the color `bricks_of_it` is called among the things that shut a street.
pub fn heap_of(wall: Wall, bricks_of_it: i64) -> &'static str {
    usize::try_from(bricks_of_it)
        .ok()
        .and_then(|bricks| HEAPS[wall as usize].get(bricks))
        .expect("bricks have one of the palette's colors")
}

/// The ground of `street`, a world rect, on which the middle of a heap may lie: clear of the crossings at its
/// ends, which are above and below it where it `runs_up`.
pub fn ground_for_a_heap(street: Rect, runs_up: bool) -> Rect {
    if runs_up {
        street.grow_individual(0.0, -FROM_A_CROSSING, 0.0, -FROM_A_CROSSING)
    } else {
        street.grow_individual(-FROM_A_CROSSING, 0.0, -FROM_A_CROSSING, 0.0)
    }
}

#[cfg(test)]
mod tests;
