//! **The four kinds of ground a unit of the day's locations is** (`PlacementUnit`): a street (its sidewalks and
//! its carriageway), a junction box, an alley, a park or a square. What the declared table is keyed by beside
//! the view and the act (`PlacementDensity`), what a unit's bag is made by beside its view
//! (`UnitFills::bag_for()`, `of()`), since a unit draws from one bag and a street's sidewalks and sections draw
//! from it together, and what a catalogue row may weigh itself on (`EventDraft::weighed_on()`). A value and
//! nothing else.
//!
//! Not `Location::Kind`, the five kinds of location: a street's sidewalk and section locations are one ground
//! here.
//!
//! Replaces `src/events/data/placement_ground.gd`.

use base::TileType;

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    Street,
    Junction,
    Alley,
    Open,
}

/// **Whether ground of `kind` has tiles of `kind` for a row to stand on**: a street its sidewalk and its
/// carriageway, a junction box those and its crossings, an alley its alley, a park or a square its own. What
/// gives a row a marble in that ground's bags (`EventDef::weight_on()`).
pub fn holds(kind: Kind, tile: TileType) -> bool {
    match kind {
        Kind::Street => matches!(tile, TileType::Sidewalk | TileType::Road),
        Kind::Junction => matches!(
            tile,
            TileType::Sidewalk | TileType::Road | TileType::Crossing
        ),
        Kind::Alley => tile == TileType::Alley,
        Kind::Open => matches!(tile, TileType::Park | TileType::Square),
    }
}
