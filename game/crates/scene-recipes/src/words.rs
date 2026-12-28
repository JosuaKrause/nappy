//! The words a recipe's file may say, in the order the old game's refusals list them.

use facts::ClosureKind;
use rows::poster_art;

/// The tile types a stretch lists its tiles under. `building` is one of them and is refused there.
pub(crate) const TILE_TYPES: [&str; 13] = [
    "building",
    "sidewalk",
    "road",
    "crossing",
    "park",
    "square",
    "alley",
    "playground",
    "home",
    "forest",
    "quiet_square",
    "courtyard",
    "spoiled",
];
/// What a block may be, as a stretch's building and a saved block's arc name it.
pub(crate) const PURPOSES: [&str; 12] = [
    "park",
    "forest",
    "quiet_square",
    "courtyard",
    "residential",
    "commercial",
    "industrial",
    "civic",
    "requisitioned",
    "boarded_up",
    "burnt_out",
    "big_building",
];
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
pub(crate) const BLOCK_CAUSES: [&str; 4] = ["scheduled", "fire", "military", "taken"];
pub(crate) const MONUMENTS: [&str; 3] = ["none", "statue", "fountain"];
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

/// The word a recipe pins a street closure as. A park's fence closes no street and has none.
pub(crate) fn closure_word(word: &str) -> Option<ClosureKind> {
    match word {
        "roadworks" => Some(ClosureKind::Roadworks),
        "fallen_tree" => Some(ClosureKind::FallenTree),
        "crash" => Some(ClosureKind::Crash),
        "cordon" => Some(ClosureKind::Cordon),
        "rubble" => Some(ClosureKind::Rubble),
        "crane" => Some(ClosureKind::Crane),
        _ => None,
    }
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
