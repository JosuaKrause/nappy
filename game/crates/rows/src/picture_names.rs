//! Names of pictures and of the sheets they are on, and the few sizes that go with them, which more than one part asks for.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/player/hints/thought_bubble.gd`, `src/ui/help_text.gd`, `src/interior/building_rooms.gd`, `src/city/fixture_sprite.gd`, `src/city/park_figure.gd`, `src/resistance/carried_poles.gd`, `src/routes/closure_marker.gd`, `src/routes/park_fence_marker.gd`, `src/city/prop.gd`, `src/city/city.gd`, `src/city/poster_walls.gd`, `src/resistance/contact_point.gd`, `src/telemetry/telemetry_map.gd`, `src/player/hints/back_to_route_watcher.gd`, `src/player/hints/walk_through_hut_watcher.gd`, `src/events/model/way_confirmation.gd`,
//! `src/city/graffiti_places.gd`, `src/events/simulation/event_instance.gd`, `src/player/pushing_figure.gd`.

use base::{Color, Rect, her_numbers, sixteen_direction, tuning};

/// What the cyclist is called in the log on the days the pelican rides in his place.
pub const PELICAN_NAME: &str = "pelican";

/// From her origin to the frame's bottom-centre anchor, the trailing dot's foot.
pub const FOOT_HEIGHT: f64 = 50.0;

/// The cloud's rectangle in world px from her origin: the frame (66x46) standing on its anchor, the foot
/// `FOOT_HEIGHT` above her. What a screen that keeps clear of the bubble keeps clear of.
pub const CLOUD: Rect = Rect::new(-33.0, -FOOT_HEIGHT - 46.0, 66.0, 46.0);

/// The control group `TouchControls` joins, so a line can ask which scheme is in force without any screen
/// having to be handed the mode: the title screen chooses it at runtime, after the screens exist.
pub const CONTROLS_GROUP: &str = "touch_controls";

/// The atlas group of every picture here, held while the building stands (`InteriorScene`).
pub const GROUP: &str = "escape_rooms";

/// The color something wears to show its own under `light`, the color the building lays over everything.
pub fn own_light(light: Color) -> Color {
    Color::new(
        1.0 / f64::from(light.r),
        1.0 / f64::from(light.g),
        1.0 / f64::from(light.b),
    )
}

/// The atlas group its pictures are baked in.
pub const FIXTURE_SPRITE_GROUP: &str = "street_kit";

/// The crowd's page, which the figure's pictures are baked on, held while it is in the tree, as every drawing
/// node holds the page it draws from.
pub const CROWD_ATLAS: &str = "crowd";

/// The atlas page of the pictures, held on the day of the park alone (`ResistanceHappenings::pages_of()`).
pub const ATLAS_GROUP: &str = "cordon_men";

/// Out at his side, with nothing in the hand and with a pole.
pub const EMPTY: i64 = 0;

pub const HOLDING: i64 = 6;

/// Every picture below is a region name on the `street_kit` atlas group — `_enter_tree()`/ `_exit_tree()`
/// acquire and release it on `_atlas`, so `_atlas.region()` only ever runs while it is held. **`FENCE_ACROSS`'s
/// own native width is read elsewhere through `AtlasTable::native_size()`** — the city's panel pitch, which is
/// measured before any marker exists.
pub const FENCE_ACROSS: &str = "closures/barrier_across";

pub const MOUNTED_SIGN: &str = "closures/park_sign";

/// **The radius of the footing of a quiet square's statue or fountain**, in px round the point the prop stands
/// at, the square's centre: the base's own ground circle in both pictures (a basin's rim, a statue's lower
/// step), and the circle her body is stopped by *(minty-hedgehog 11: "fountain and statue should block at their
/// footing")*. Above 22.6px, the distance from the centre to the middle of each of the four tiles round it, so
/// the body covers the very tiles the map records as solid (`CityGenerator::MONUMENT_FOOTING_TILES`,
/// `GroundShape::tiles_under()`).
pub const MONUMENT_FOOTING_RADIUS: f64 = 26.0;

/// `run.attempt_spend().scars()` id for the sealed street door, recorded at the doorstep by
/// `ResistanceHappenings::_maybe_raid()` once the raid actually arrives. No `since_day` comparison is needed
/// the way `DawnMasts::SILENCED_MAST` reads one: `_spawn_home()` and `start_day()`'s `_sync_home_door()` both
/// run after `RunCalendar::begin_day()`'s dawn photograph, so the scar's mere presence already answers "sealed
/// as of this dawn" for every day after the one it was added on, and the moment it happens on its own day is
/// `CityFronts::seal_home_door()`'s, called live.
pub const SEALED_DOOR_SCAR: &str = "sealed_door";

/// How long her heading has to press into a postered wall before the sheet tears — long enough that brushing
/// past does not tear, short enough that a push made by accident does, which is how the gimmick is found (it is
/// taught nowhere). Only the first sheet of a push waits this long; see `_push_to_tear()`. Taste, open to
/// overturn.
pub const PRESS_TO_TEAR: f64 = 0.4;

/// How near the wall her feet have to be for a heading into it to be a push rather than a walk toward it.
/// Facing the wall, the pram's own body stops her `PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS` (22px) from
/// the face; a few pixels past that, so a push is a push whatever her facing has turned to by the time she
/// arrives.
pub const PRESS_REACH: f64 = tuning::PLAYER_BODY_RADIUS + her_numbers::PRAM_BODY_RADIUS + 4.0;

/// The two prepared pictures a pickup draws from (`docs/GRAPHICS.md`): a paper boat, and the same boat with the
/// line she adds under it.
pub const MARK: &str = "props/chalk_mark";

/// The dog a walker walks, as a thought about the pair shows it: the part that is the lesson, not the walker, who
/// makes no noise.
pub const WALKED_DOG: &str = "illustrated/walked-dog/badge";

pub const CORRIDOR_MARK: Color = Color::hex(0xb366ff);

/// The case (`about()`) of a bubble that went up on a street that is shut.
pub const SHUT_WAY: &str = "shut_way";

/// What she calls a district door (`called()`): a checkpoint hut, which she walks through. The door's row says
/// so (`ThoughtSpec::called()` on `checkpoint_hut`; `EventDef::validate()` refuses a door that does not), and
/// `HintWords` says its line.
pub const HUT: &str = "hut";

/// Every how many tiles of the way the units round it are drawn: every tile of the way is then within half this
/// of one drawn round.
pub const STEP: i64 = 8;

/// The most pixels a sign is shifted along the wall either way, a whole number, so tags do not sit in line: a
/// sign stands on the bare wall between two parts, which leaves it no more.
pub const MOST_SHIFT: i64 = 2;

/// `logged_name()` for a row id and a pelican choice that may not have an instance yet — a warning still up
/// (`PendingWarning::logged_name()`).
pub fn named_for_the_log(id: &str, pelican: bool) -> String {
    if pelican { PELICAN_NAME } else { id }.to_owned()
}

/// The region of the stroller facing `sector` with its wheels as they start.
pub fn stroller_region(sector: i64) -> String {
    let way = usize::try_from(sector).expect("a sector is counted from 0");
    format!("illustrated/stroller/{}", sixteen_direction::WAYS[way])
}
