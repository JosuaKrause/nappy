//! What each kind of ground is: what a tile type may be walked on, and the kinds of tile inside the building of the escape.
//!
//! Replaces `src/city/tile.gd`, `src/interior/interior_tile.gd`.

use crate::below::*;

/// Per-tile-type behaviour. The single place that answers "what does this ground do".
#[derive(Clone, Debug, PartialEq)]
pub struct Tile {}

impl Tile {
    pub fn is_walkable(kind: TileType) -> bool {
        kind != TileType::Building
    }

    /// Calm ground: sleepiness grows on it.
    pub fn is_calm(kind: TileType) -> bool {
        matches!(
            kind,
            TileType::Park
                | TileType::Playground
                | TileType::Forest
                | TileType::QuietSquare
                | TileType::Courtyard
        )
    }

    /// Alleys apply a constant excitement trickle.
    pub fn is_alley(kind: TileType) -> bool {
        kind == TileType::Alley
    }

    /// Road surface, which is what traffic events path along.
    pub fn is_road(kind: TileType) -> bool {
        matches!(kind, TileType::Road | TileType::Crossing)
    }

    /// Street ground: sidewalk, road or crossing.
    pub fn is_street(kind: TileType) -> bool {
        Self::is_road(kind) || kind == TileType::Sidewalk
    }

    /// The type whose number is `byte`, as a map keeps it for each tile; none for a number no type has. The number of a
    /// type is `kind as u8`, the old enum's.
    pub fn from_byte(byte: u8) -> Option<TileType> {
        Self::EVERY.get(usize::from(byte)).copied()
    }

    /// Every type, by its number.
    pub const EVERY: [TileType; 13] = [
        TileType::Building,
        TileType::Sidewalk,
        TileType::Road,
        TileType::Crossing,
        TileType::Park,
        TileType::Square,
        TileType::Alley,
        TileType::Playground,
        TileType::Home,
        TileType::Forest,
        TileType::QuietSquare,
        TileType::Courtyard,
        TileType::Spoiled,
    ];

    /// 1 at the number of each type that may be walked, 0 at the others: `WorldMap::walkable_lut()` of a city.
    pub const WALKABLE: [u8; 13] = [0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
}

/// The kinds of tile inside the building of the escape.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum InteriorTileKind {
    /// No floor and no wall: absent from a map's own floor and wall tiles.
    None,
    /// Against the north wall.
    HallwayFloorEdgeN,
    /// The south edge; its own picture implies the apartment doors below the view.
    HallwayFloorEdgeS,
    /// The mechanical floor a `DOOR` tile's own threshold stands on.
    StairwellFloor,
    /// The basement entry's own stair: one level walkable cell seen from the front. No slope, so a sideways press
    /// on it is a sideways step — see `flight_direction()`.
    StairDown,
    /// `t`: the reviewed upper stair-side role, walkable toward east.
    StairTopE,
    /// `m`: the reviewed lower stair-side role, walkable toward east.
    StairMiddleE,
    /// `T`: the mirrored upper role, walkable toward west.
    StairTopW,
    /// `M`: the mirrored lower role, walkable toward west.
    StairMiddleW,
    /// `c`: the east continuation triangle. Drawn, but not walkable.
    StairCornerE,
    /// `C`: its west mirror. Drawn, but not walkable.
    StairCornerW,
    /// `b`: the 16px-deep top-edge side block. Drawn, but not walkable.
    StairBlock,
    /// The basement's three stretches and the jogs between them: see `InteriorMap._build_basement()`.
    BasementFloor,
    /// Elevation, along a stretch's north edge. Never a floor tile.
    Wall,
    /// Elevation, a wall column with a window. Never a floor tile.
    Window,
    /// Elevation, a wall sconce. Never a floor tile.
    WallLamp,
    /// Elevation, the dead lift. Never a floor tile.
    LiftDoor,
    /// Elevation, the lobby's own barricaded main entrance.
    EntranceDoor,
    /// Walkable. The threshold between two maps — a hallway's end and its stairwell's landing, a stairwell's lowest
    /// landing and the lobby, or the lobby and the basement. One generic kind rather than one per pair, since every
    /// instance is the same picture and the same behavior: see `InteriorMapPlan.Door`.
    Door,
    /// The basement's own way out. Walkable, and ends the scene rather than leading to another map.
    EmergencyExit,
}

/// The ground and elevation kinds an interior map is built from, and which of them a walker may stand on. Kept
/// apart from `GameEnums.TileType`, which is the outdoor city's own vocabulary — a stairwell landing and a park
/// tile share nothing worth a common name, and `CityMap`'s guarantees (route redundancy, the doorstep exemption)
/// have no meaning inside a building with one way through it.
#[derive(Clone, Debug, PartialEq)]
pub struct InteriorTile {}

impl InteriorTile {
    pub fn is_walkable(kind: InteriorTileKind) -> bool {
        match kind {
            InteriorTileKind::HallwayFloorEdgeN
            | InteriorTileKind::HallwayFloorEdgeS
            | InteriorTileKind::StairwellFloor
            | InteriorTileKind::StairDown
            | InteriorTileKind::StairTopE
            | InteriorTileKind::StairMiddleE
            | InteriorTileKind::StairTopW
            | InteriorTileKind::StairMiddleW
            | InteriorTileKind::BasementFloor
            | InteriorTileKind::Door
            | InteriorTileKind::EmergencyExit => true,
            InteriorTileKind::None
            | InteriorTileKind::StairCornerE
            | InteriorTileKind::StairCornerW
            | InteriorTileKind::StairBlock
            | InteriorTileKind::Wall
            | InteriorTileKind::Window
            | InteriorTileKind::WallLamp
            | InteriorTileKind::LiftDoor
            | InteriorTileKind::EntranceDoor => false,
        }
    }

    /// `+1` if `kind` is a flight surface descending toward east, `-1` toward west, `0` for every other kind. The
    /// main shafts use both reviewed walkable roles in each direction; the basement's own entry stair answers `0`,
    /// because it is a level cell seen from the front rather than a diagonal tread and a sideways press on it has
    /// no slope to be redirected along.
    pub fn flight_direction(kind: InteriorTileKind) -> i64 {
        match kind {
            InteriorTileKind::StairTopE | InteriorTileKind::StairMiddleE => 1,
            InteriorTileKind::StairTopW | InteriorTileKind::StairMiddleW => -1,
            InteriorTileKind::None
            | InteriorTileKind::HallwayFloorEdgeN
            | InteriorTileKind::HallwayFloorEdgeS
            | InteriorTileKind::StairwellFloor
            | InteriorTileKind::StairDown
            | InteriorTileKind::StairCornerE
            | InteriorTileKind::StairCornerW
            | InteriorTileKind::StairBlock
            | InteriorTileKind::BasementFloor
            | InteriorTileKind::Wall
            | InteriorTileKind::Window
            | InteriorTileKind::WallLamp
            | InteriorTileKind::LiftDoor
            | InteriorTileKind::EntranceDoor
            | InteriorTileKind::Door
            | InteriorTileKind::EmergencyExit => 0,
        }
    }
}

#[cfg(test)]
mod tests;
