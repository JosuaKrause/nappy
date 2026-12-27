//! What a ground source is on the ground: the floor its tile is paved with, and how its own picture is laid into the
//! tile's rectangle.
//!
//! A tile of a block is 32 by 32 px and a street's tile is wider or deeper across its street, so each kind says what
//! it does with the room: a floor repeats by its place in the city and is cut at the rectangle; an edge (the sea
//! wall) is 32 px across, flush with the side its line is on; an open edge (the fence) has its floor laid under all
//! of it; a mark (a tile of grass with its own clumps) is one tile's picture, unscaled on the middle of the
//! rectangle over its floor. Nothing is stretched.
//!
//! Replaces `src/city/ground_pieces.gd`.

use base::Cell;
use rows::ground_tiles as tiles;

/// What a source is laid as, with the side of its tile an edge's line is on, as the unit step outward.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Kind {
    Floor,
    Edge(Cell),
    OpenEdge(Cell),
    Mark,
}

/// How a source is laid, and the floor it is or lies on.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct Row {
    pub(crate) kind: Kind,
    pub(crate) floor: i64,
}

/// The row of `source`; none for a number the ground does not lay (the water, and whatever is no ground at all).
pub(crate) fn row_of(source: i64) -> Option<Row> {
    let floor = |floor| Row {
        kind: Kind::Floor,
        floor,
    };
    let edge = |kind, floor| Row { kind, floor };
    Some(match source {
        tiles::ROAD | tiles::ROAD_CRACKED_HAIRLINE_A..=tiles::ROAD_CRACKED_BROKEN_B => {
            floor(tiles::ROAD)
        }
        tiles::SIDEWALK
        | tiles::SIDEWALK_KERB_N..=tiles::SIDEWALK_KERB_W
        | tiles::SIDEWALK_KERB_MAIN_N..=tiles::SIDEWALK_KERB_MAIN_W
        | tiles::SIDEWALK_CRACKED_HAIRLINE_A..=tiles::SIDEWALK_CRACKED_BROKEN_B
        | tiles::STOOP => floor(tiles::SIDEWALK),
        // A route curb's tinted twin lies as the curb it tints.
        _ if tiles::ROUTE_KERB_TWIN
            .iter()
            .any(|&(_, twin)| twin == source) =>
        {
            floor(tiles::SIDEWALK)
        }
        tiles::ALLEY | tiles::ALLEY_CRACKED_HAIRLINE_A..=tiles::ALLEY_CRACKED_BROKEN_B => {
            floor(tiles::ALLEY)
        }
        tiles::PRECINCT
        | tiles::PLAZA
        | tiles::QUIET_SQUARE
        | tiles::COURTYARD
        | tiles::PLAY_POURED
        | tiles::PLAY_TILES
        | tiles::SPOILED
        | tiles::MOUNTAIN
        | tiles::MOUNTAIN_FOOT => floor(source),
        // The sea wall's foot is where the water begins, and north of its coping is the promenade; the fence's rail
        // keeps its place across its column, with the country's grass beside it.
        tiles::BULKHEAD => edge(Kind::Edge(Cell::DOWN), tiles::PRECINCT),
        tiles::FENCE | tiles::FENCE_EAST => edge(Kind::OpenEdge(Cell::LEFT), tiles::GRASS),
        // Each tile of grass has clumps of its own, whole inside their tile, over the plain grass that is its
        // source's first variant: laid by its place in the world, a clump would be cut in two wherever a tile starts
        // off the 32 px.
        tiles::GRASS | tiles::FOREST => Row {
            kind: Kind::Mark,
            floor: source,
        },
        _ => return None,
    })
}

#[cfg(test)]
mod tests;
