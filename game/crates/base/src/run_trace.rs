//! Replaces `src/run_trace.gd`: the lines the generation and the day's plan leave for the run log, and the words they
//! say a place in.

use crate::floats::{rad_to_deg, roundi};
use crate::{BlockPurpose, Cell, TileType, Vec2, angles};

/// What is told to the run log while a city or a day is made: a list the maker fills and its caller hands on.
///
/// Whoever makes something is handed one and only adds to it, so a day comes out the same whether or not anybody reads
/// the lines. The caller that has no log drops it.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct RunTrace {
    notes: Vec<TraceNote>,
}

/// One line: its kind, the word the log puts first, and what it says.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct TraceNote {
    pub kind: &'static str,
    pub text: String,
}

impl RunTrace {
    pub fn new() -> Self {
        Self::default()
    }

    /// Adds a line.
    pub fn note(&mut self, kind: &'static str, text: String) {
        self.notes.push(TraceNote { kind, text });
    }

    /// The lines so far, in the order they were told, taken out.
    pub fn take(&mut self) -> Vec<TraceNote> {
        std::mem::take(&mut self.notes)
    }
}

/// A tile, a block or a junction as the log writes it: `(3,-9)`, with no space.
pub fn tile(at: Cell) -> String {
    format!("({},{})", at.x, at.y)
}

/// A way in whole degrees clockwise from up the screen (`90°` is right), or `nowhere` for one that is too short to be
/// one (its length squared under 0.0001).
pub fn compass(way: Vec2) -> String {
    if way.length_squared() < 0.0001 {
        return "nowhere".to_string();
    }
    let turned = rad_to_deg(angles::atan2(way.x(), -way.y()));
    let mut degrees = roundi(turned) % 360;
    if degrees < 0 {
        degrees += 360;
    }
    format!("{degrees}°")
}

/// A block's purpose as the log writes it: the old enum's name in small letters, `quiet_square`.
pub fn purpose(which: BlockPurpose) -> &'static str {
    match which {
        BlockPurpose::Park => "park",
        BlockPurpose::Forest => "forest",
        BlockPurpose::QuietSquare => "quiet_square",
        BlockPurpose::Courtyard => "courtyard",
        BlockPurpose::Residential => "residential",
        BlockPurpose::Commercial => "commercial",
        BlockPurpose::Industrial => "industrial",
        BlockPurpose::Civic => "civic",
        BlockPurpose::Requisitioned => "requisitioned",
        BlockPurpose::BoardedUp => "boarded_up",
        BlockPurpose::BurntOut => "burnt_out",
        BlockPurpose::BigBuilding => "big_building",
    }
}

/// A tile's kind as the log writes it, the same way.
pub fn tile_type(which: TileType) -> &'static str {
    match which {
        TileType::Building => "building",
        TileType::Sidewalk => "sidewalk",
        TileType::Road => "road",
        TileType::Crossing => "crossing",
        TileType::Park => "park",
        TileType::Square => "square",
        TileType::Alley => "alley",
        TileType::Playground => "playground",
        TileType::Home => "home",
        TileType::Forest => "forest",
        TileType::QuietSquare => "quiet_square",
        TileType::Courtyard => "courtyard",
        TileType::Spoiled => "spoiled",
    }
}

#[cfg(test)]
mod tests;
