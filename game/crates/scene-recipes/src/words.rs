//! The words a recipe's file may say, in the order the old game's refusals list them.

use base::{BlockCause, BlockPurpose, TileType};
use facts::{ClosureKind, Monument};
use rows::poster_art;

/// The kind of tile a stretch or a saved city writes as `word`. `building` is one of them and is refused in a stretch.
pub(crate) fn tile_type(word: &str) -> Option<TileType> {
    let kind = match word {
        "building" => TileType::Building,
        "sidewalk" => TileType::Sidewalk,
        "road" => TileType::Road,
        "crossing" => TileType::Crossing,
        "park" => TileType::Park,
        "square" => TileType::Square,
        "alley" => TileType::Alley,
        "playground" => TileType::Playground,
        "home" => TileType::Home,
        "forest" => TileType::Forest,
        "quiet_square" => TileType::QuietSquare,
        "courtyard" => TileType::Courtyard,
        "spoiled" => TileType::Spoiled,
        _ => return None,
    };
    Some(kind)
}

/// What a block may be, as a stretch's building, a pinned lot and a saved block's arc name it.
pub(crate) fn purpose(word: &str) -> Option<BlockPurpose> {
    let purpose = match word {
        "park" => BlockPurpose::Park,
        "forest" => BlockPurpose::Forest,
        "quiet_square" => BlockPurpose::QuietSquare,
        "courtyard" => BlockPurpose::Courtyard,
        "residential" => BlockPurpose::Residential,
        "commercial" => BlockPurpose::Commercial,
        "industrial" => BlockPurpose::Industrial,
        "civic" => BlockPurpose::Civic,
        "requisitioned" => BlockPurpose::Requisitioned,
        "boarded_up" => BlockPurpose::BoardedUp,
        "burnt_out" => BlockPurpose::BurntOut,
        "big_building" => BlockPurpose::BigBuilding,
        _ => return None,
    };
    Some(purpose)
}

/// What a saved block waits for before it takes a step of its arc.
pub(crate) fn cause(word: &str) -> Option<BlockCause> {
    let cause = match word {
        "scheduled" => BlockCause::Scheduled,
        "fire" => BlockCause::Fire,
        "military" => BlockCause::Military,
        "taken" => BlockCause::Taken,
        _ => return None,
    };
    Some(cause)
}

/// What stands at the middle of a saved quiet square.
pub(crate) fn monument(word: &str) -> Option<Monument> {
    let monument = match word {
        "none" => Monument::None,
        "statue" => Monument::Statue,
        "fountain" => Monument::Fountain,
        _ => return None,
    };
    Some(monument)
}

/// The purposes a lot may be pinned to start as.
pub(crate) const STARTING_PURPOSES: [&str; 8] = [
    "residential",
    "civic",
    "commercial",
    "industrial",
    "park",
    "forest",
    "quiet_square",
    "courtyard",
];
pub(crate) const OPEN_PURPOSES: [&str; 4] = ["park", "forest", "quiet_square", "courtyard"];
pub(crate) const CONDITIONS: [&str; 3] = ["lived_in", "boarded", "burnt"];
/// The things a stretch places. The street tree is listed under `trees` instead.
pub(crate) const PROPS: [&str; 6] = ["tree", "bollard", "sack", "sack_pile", "statue", "fountain"];
/// The litter a stretch places, by the picture's own name.
pub(crate) const LITTER: [&str; 10] = [
    "newspaper",
    "papers",
    "cup",
    "can",
    "bottle",
    "bag",
    "pizza_box",
    "apple",
    "drift_across",
    "drift_up",
];
/// The things a recipe may stand on a roof.
pub(crate) const ROOF_FIXTURES: [&str; 12] = [
    "VENT",
    "HVAC_A",
    "HVAC_B",
    "DUCT_STRAIGHT",
    "DUCT_CORNER",
    "SKYLIGHT_A",
    "SKYLIGHT_B",
    "VENT_STACK",
    "WATER_TANK",
    "SERVICE_BULKHEAD",
    "EXHAUST_FAN",
    "PIPE_MANIFOLD",
];

/// The word a recipe pins each street closure as. A park's fence closes no street and has none.
const CLOSURE_WORDS: [(&str, ClosureKind); 6] = [
    ("roadworks", ClosureKind::Roadworks),
    ("fallen_tree", ClosureKind::FallenTree),
    ("crash", ClosureKind::Crash),
    ("cordon", ClosureKind::Cordon),
    ("rubble", ClosureKind::Rubble),
    ("crane", ClosureKind::Crane),
];

pub(crate) fn closure_word(word: &str) -> Option<ClosureKind> {
    let found = CLOSURE_WORDS.iter().find(|(known, _)| *known == word);
    found.map(|(_, kind)| *kind)
}

pub(crate) fn word_of_closure(kind: ClosureKind) -> &'static str {
    let found = CLOSURE_WORDS.iter().find(|(_, known)| *known == kind);
    found.map_or("", |(word, _)| word)
}

/// The poster a recipe names, in either case, and the day its kind comes to the walls. The day is
/// `the-event-manager`'s own to say (`PosterWalls`), which no contract holds yet.
pub(crate) fn poster(word: &str) -> Option<(poster_art::Kind, i64)> {
    use poster_art::Kind;
    match word.to_uppercase().as_str() {
        "LEADER" => Some((Kind::Leader, 4)),
        "RULES" => Some((Kind::Rules, 4)),
        "CURFEW" => Some((Kind::Curfew, 6)),
        "UNIFORM" => Some((Kind::Uniform, 8)),
        "WANTED" => Some((Kind::Wanted, 12)),
        _ => None,
    }
}

#[cfg(test)]
mod tests;
