//! What an authored scene fixes of the city it is played in. The part that reads the scenes' files fills it.

use base::{BlockPurpose, Cell, CellRect};
use facts::PrecinctSpan;

/// The choices of a scene. What is not named is drawn as in any city of the seed.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CityPins {
    /// The corridor of the main road.
    pub main_road: Option<i64>,
    /// Both precincts, in place of the drawn ones.
    pub precincts: Option<Vec<PrecinctSpan>>,
    /// What stands on certain lots.
    pub lots: Vec<PinnedLot>,
    /// Blocks whose holes are drawn from a stream of their own, each with its seed.
    pub layouts: Vec<(Cell, i64)>,
    /// Streets that are dead ends; the drawn ones fill up what is left of the drawn number.
    pub dead_ends: Option<Vec<PinnedDeadEnd>>,
    pub power_station: Option<PinnedStation>,
}

/// A lot whose purpose is fixed.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PinnedLot {
    /// The blocks it covers.
    pub blocks: CellRect,
    pub purpose: BlockPurpose,
}

/// A street that is a dead end.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PinnedDeadEnd {
    pub street: base::StreetId,
    /// Whether its wall stands at its first junction.
    pub at_a: bool,
}

/// Where the power station stands.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PinnedStation {
    /// The pair of blocks.
    pub blocks: CellRect,
    /// The one of them its front door is on.
    pub door_block: Cell,
}
