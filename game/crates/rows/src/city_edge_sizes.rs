//! How far the mountain, the tunnel and the bridge at the city's edge reach.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/city_edge.gd`, `src/city/ground_paving.gd`.

use base::tuning;

/// How many tiles of road run under the portal before the dark has swallowed them. **The picture of the dark
/// and this number describe the same hole**, so one moves with the other. `City::_border_source` carries the
/// carriageway exactly this far out of the map.
pub const TUNNEL_DEPTH_TILES: i64 = 2;

/// That depth in px: how far north of the map's edge the dark is whole.
pub const DARK_FROM_PX: f64 = TUNNEL_DEPTH_TILES as f64 * (tuning::TILE_SIZE as f64);

/// How far the bridge deck is driven and walked south of the map, in px: a car on the spine stays on it
/// (`CarStrategy::BRIDGE_RUN`) for as long as any view could show it.
pub const BRIDGE_DECK_PX: f64 = 1280.0;

/// How far north of the map's edge the front and the mountain over the arch lie over the traffic, in px: the
/// room a car has to be put in and taken away unseen (`CarStrategy`).
pub const ROOF_PX: f64 = 384.0;

/// How high the picture of the mountainside is, its foot at the map's north edge, and half of the width it
/// comes round in, counted from the tunnel's middle: the tunnel's front has the same mountain round it
/// (`CityEdge`).
pub const MOUNTAIN_HIGH_PX: f64 = 384.0;
