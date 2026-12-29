//! The names of the events' pictures, by the way each is seen from.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/simulation/views/event_pictures.gd`.

use crate::event_def::{self, Look};
use crate::vehicle_kit::EIGHT_WAYS;
use crate::{
    PictureSizes, SidewalkFilling, StreetLoop, VehicleKit, barrier_kit, car_crash, look_boxes,
    sidewalk_filling, sidewalk_people, site_crew, street_loop,
};
use base::floats::{maxf, rad_to_deg, roundi};
use base::{OrderedMap, Rect, Vec2, angles, rolling_wheels};
use std::sync::LazyLock;

const YELLER: &str = "illustrated/shouter/rant_south-east_5";

const DOG_WALKER: &str = "illustrated/dog-walker/walk_south-east_8";

const BUSKER: &str = "events/busker";

const RUBBLE: &str = "events/rubble";

const LOOSE_DOG: &str = "illustrated/loose-dog/badge";

const LEAF_BLOWER: &str = "illustrated/sweeper/stand_east_10";

const ROBBER_RUNNING_AWAY: &str = "illustrated/robber/flee_east_3";

const CHARGING_DOG: &str = "illustrated/charging-dog/badge";

const CHATTING_MOTHER_WALKING: &str = "events/chatting_mother_walking";

const POSTER_CREW: &str = "events/poster_crew";

const POSTER_CREW_SQUARE: &str = "events/poster_crew_square";

const ROBBER_AT_HER: &str = "illustrated/robber/lunge_south-east";

const FALLEN_TREE: &str = "events/fallen_tree";

const EXPLOSION: &str = "events/explosion";

const MASKED_MAN_AT_HER: &str = "illustrated/guard/lunge_south";

const STEAM: &str = "illustrated/escape-basement/steam_0";

const RAT: &str = "illustrated/escape-basement/rat_run_east_0";

const NEIGHBOR: &str = "events/neighbor_front";

const DOOR_GUARD_AT_HER: &str = "illustrated/guard/lunge_east";

const SENT_ROBBER_AT_HER: &str = "illustrated/robber/lunge_east";

const SENT_GUARD_AT_HER: &str = "illustrated/guard/lunge_north";

const POLICEMAN_AT_HER: &str = "illustrated/policeman/lunge_east";

const GUARDSMAN_AT_HER: &str = "illustrated/guard/lunge_south-east";

const FALLEN_TREE_VERTICAL: &str = "events/fallen_tree_vertical";

pub const CAT_CROUCHED: &str = "events/cat_crouched";

pub const CAT_RUNNING: &str = "events/cat_running";

/// The `"side"` entry of `MOUSE_BY_VIEW` below, east-facing per `facings.csv` — see
/// `EventCatalogue::_alley_mouse()`. Also `icon_for()`'s own badge silhouette.
pub const MOUSE: &str = "events/mouse";

/// The dash's own second frame, and the `"side"` entry of `MOUSE_BY_VIEW_B` — its tail curls a little
/// differently rather than crossing legs it has no room to draw at this scale, read off
/// `EventLook::gait_is_stepping()` the same way every other family's own `_b` table is.
pub const MOUSE_B: &str = "events/mouse_b";

pub const PROTESTER: &str = "events/protester";

/// The eight pointing poses, one per 45° bearing sector — see `protester_texture()`. Ordered clockwise from
/// north to match `run_trace::compass()`'s own bearing convention.
pub const PROTESTER_POINT_N: &str = "events/protester_point_n";

pub const PROTESTER_POINT_NE: &str = "events/protester_point_ne";

pub const PROTESTER_POINT_E: &str = "events/protester_point_e";

pub const PROTESTER_POINT_SE: &str = "events/protester_point_se";

pub const PROTESTER_POINT_S: &str = "events/protester_point_s";

pub const PROTESTER_POINT_SW: &str = "events/protester_point_sw";

pub const PROTESTER_POINT_W: &str = "events/protester_point_w";

pub const PROTESTER_POINT_NW: &str = "events/protester_point_nw";

pub const GUNMAN: &str = "events/gunman";

/// The unsuffixed source is every family's own side view — see `docs/GRAPHICS.md`'s side-facing convention,
/// `docs/evidence/svg-vehicles-2026-09-10/facings.csv`. The four-way suffixed sets below it are each family's
/// front, back and two diagonals, bound through `EventLook::_draw_eight_view()`. Each family's unbound
/// `_end.svg` stays on disk (see `docs/GRAPHICS.md`, the events table).
pub const UNMARKED_VAN: &str = "events/unmarked_van";

pub const UNMARKED_VAN_FRONT: &str = "events/unmarked_van_front";

pub const UNMARKED_VAN_BACK: &str = "events/unmarked_van_back";

pub const UNMARKED_VAN_FRONT_DIAGONAL: &str = "events/unmarked_van_front_diagonal";

pub const UNMARKED_VAN_BACK_DIAGONAL: &str = "events/unmarked_van_back_diagonal";

pub const ARMY_TRUCK: &str = "events/army_truck";

pub const ARMY_TRUCK_FRONT: &str = "events/army_truck_front";

pub const ARMY_TRUCK_BACK: &str = "events/army_truck_back";

pub const ARMY_TRUCK_FRONT_DIAGONAL: &str = "events/army_truck_front_diagonal";

pub const ARMY_TRUCK_BACK_DIAGONAL: &str = "events/army_truck_back_diagonal";

pub const FLAME: &str = "events/flame";

/// The disc under a guard of a roadblock where his long shadow cannot be drawn (`--polygon-shadows`): as
/// person-sized as `alley_robbery`'s own `GroundShape::point(9.0)`, and not `def.ground_shape()`, which is the
/// band's.
pub const GUARD_SHADOW_RADIUS: f64 = 9.0;

pub const BARRICADE_PILE: &str = "events/barricade_pile";

pub const CYCLIST: &str = "events/cyclist";

pub const PIGEON: &str = "events/pigeon";

pub const PIGEON_DOWN: &str = "events/pigeon_down";

/// The food cart: its side, laid on an east-west street, and its end, laid on a north-south one, so its long
/// side lies along the kerb either way (`FigureLook`). The side view is its badge.
pub const FOOD_CART: &str = "events/food_cart";

pub const FOOD_CART_END: &str = "events/food_cart_end";

/// ---------------------------------------------------------- eight-view families --- Every family below shares
/// the crowd walker's own convention (`docs/GRAPHICS.md`, "the crowd walkers"; `WalkerFigure::VIEW_BY_SECTOR`):
/// N back, NE/NW back_diagonal, E/W side, SE/SW front_diagonal, S front, the three west sectors mirroring their
/// east-authored partner about the feet anchor (`EightDirection::is_mirrored()`). `EIGHT_VIEW_BY_SECTOR` is a
/// table of its own — an event and a walker have no common base to hang one array on — and
/// `EventLook::select_view()` below is `WalkerLook::picture()`'s own shape applied generally: one held sector
/// per instance, since only one `Look` is ever live on a given instance.
pub const EIGHT_VIEW_BY_SECTOR: &[&str] = &[
    "side",
    "front_diagonal",
    "front",
    "front_diagonal",
    "side",
    "back_diagonal",
    "back",
    "back_diagonal",
];

/// The neighbor, the passer-by's own body in work clothes (`docs/GRAPHICS.md`, the neighbor): the same five
/// views and the same feet-passing frames.
pub const NEIGHBOR_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/neighbor_front"),
    ("back", "events/neighbor_back"),
    ("side", "events/neighbor_side"),
    ("front_diagonal", "events/neighbor_front_diagonal"),
    ("back_diagonal", "events/neighbor_back_diagonal"),
];

/// His feet passing, the rule every second frame of a figure on two legs follows: cardinal and side views lift
/// the coat and head one pixel and cross the legs and shoes, the two diagonals leave everything but the legs
/// untouched. See `EventLook::gait_is_stepping()`.
pub const NEIGHBOR_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/neighbor_front_b"),
    ("back", "events/neighbor_back_b"),
    ("side", "events/neighbor_side_b"),
    ("front_diagonal", "events/neighbor_front_diagonal_b"),
    ("back_diagonal", "events/neighbor_back_diagonal_b"),
];

pub const BUSKER_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/busker_front"),
    ("back", "events/busker_back"),
    ("side", "events/busker_side"),
    ("front_diagonal", "events/busker_front_diagonal"),
    ("back_diagonal", "events/busker_back_diagonal"),
];

/// The strumming hand raised — read by `FigureLook::_draw_busker()` off `EventLook::idle_is_stepping()`'s own
/// timer rather than `EventLook::gait_is_stepping()`'s distance, since he never moves. Everything but the
/// hand/arm draped over the guitar is byte-identical to frame a.
pub const BUSKER_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/busker_front_b"),
    ("back", "events/busker_back_b"),
    ("side", "events/busker_side_b"),
    ("front_diagonal", "events/busker_front_diagonal_b"),
    ("back_diagonal", "events/busker_back_diagonal_b"),
];

pub const POSTER_CREW_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/poster_crew_front"),
    ("back", "events/poster_crew_back"),
    ("side", "events/poster_crew_side"),
    ("front_diagonal", "events/poster_crew_front_diagonal"),
    ("back_diagonal", "events/poster_crew_back_diagonal"),
];

/// The pasting frame: the back view — the crew facing the wall it pastes, which is how every crew on her way
/// stands — with the brush raised to the wall, alternated with frame a on the idle timer
/// (`POSTER_CREW_PASTE_PERIOD`) so the crew is seen pasting. The other four views have no second frame and name
/// frame a's own picture.
pub const POSTER_CREW_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/poster_crew_front"),
    ("back", "events/poster_crew_back_b"),
    ("side", "events/poster_crew_side"),
    ("front_diagonal", "events/poster_crew_front_diagonal"),
    ("back_diagonal", "events/poster_crew_back_diagonal"),
];

/// The square crew's five views. A 44x44 canvas where the sidewalk crew's is 30x44: the worker is that family's
/// own figure, unmoved on the anchor, and the extra width is the advertising column he stands at. The column is
/// a cylinder, so it is the same picture in all five and only the worker turns.
pub const POSTER_CREW_SQUARE_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/poster_crew_square_front"),
    ("back", "events/poster_crew_square_back"),
    ("side", "events/poster_crew_square_side"),
    ("front_diagonal", "events/poster_crew_square_front_diagonal"),
    ("back_diagonal", "events/poster_crew_square_back_diagonal"),
];

pub const PROTESTER_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/protester_front"),
    ("back", "events/protester_back"),
    ("side", "events/protester_side"),
    ("front_diagonal", "events/protester_front_diagonal"),
    ("back_diagonal", "events/protester_back_diagonal"),
];

/// The plain rank's own stride — see `NEIGHBOR_BY_VIEW_B` for the rule. The eight `protester_point_*` poses
/// stay single; `RankLook::_draw_protest()` only reaches this table when `protester_texture()` answers its own
/// `PROTESTER` sentinel.
pub const PROTESTER_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/protester_front_b"),
    ("back", "events/protester_back_b"),
    ("side", "events/protester_side_b"),
    ("front_diagonal", "events/protester_front_diagonal_b"),
    ("back_diagonal", "events/protester_back_diagonal_b"),
];

pub const CHATTING_MOTHER_WALKING_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/chatting_mother_walking_front"),
    ("back", "events/chatting_mother_walking_back"),
    ("side", "events/chatting_mother_walking_side"),
    (
        "front_diagonal",
        "events/chatting_mother_walking_front_diagonal",
    ),
    (
        "back_diagonal",
        "events/chatting_mother_walking_back_diagonal",
    ),
];

/// The pacing walk's own stride — see `NEIGHBOR_BY_VIEW_B`. The talking posture stays single: she is frozen for
/// the whole of a conversation, `is_chatting()`'s own meaning.
pub const CHATTING_MOTHER_WALKING_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/chatting_mother_walking_front_b"),
    ("back", "events/chatting_mother_walking_back_b"),
    ("side", "events/chatting_mother_walking_side_b"),
    (
        "front_diagonal",
        "events/chatting_mother_walking_front_diagonal_b",
    ),
    (
        "back_diagonal",
        "events/chatting_mother_walking_back_diagonal_b",
    ),
];

pub const CHATTING_MOTHER_TALKING_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/chatting_mother_talking_front"),
    ("back", "events/chatting_mother_talking_back"),
    ("side", "events/chatting_mother_talking_side"),
    (
        "front_diagonal",
        "events/chatting_mother_talking_front_diagonal",
    ),
    (
        "back_diagonal",
        "events/chatting_mother_talking_back_diagonal",
    ),
];

/// The animal/rider families below reuse the existing unsuffixed constant as `"side"` rather than preloading a
/// second copy of the same picture: `docs/evidence/svg-vehicles-2026-09-10/ facings.csv` marks every one of
/// them "existing canonical source" rather than a new drawing, and `docs/GRAPHICS.md` says to replace a preload
/// only where the suffixed source is a different picture from the one already live. `mouse` joins them below.
pub const MOUSE_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/mouse_front"),
    ("back", "events/mouse_back"),
    ("side", MOUSE),
    ("front_diagonal", "events/mouse_front_diagonal"),
    ("back_diagonal", "events/mouse_back_diagonal"),
];

/// The dash's own second frame — its tail curls a little differently rather than crossing legs it has no room
/// to draw at this scale, unlike `CAT_RUNNING_BY_VIEW_B`'s quadrupeds — alternated by
/// `EventLook::gait_is_stepping()` the same way every other family's own `_b` table is.
pub const MOUSE_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/mouse_front_b"),
    ("back", "events/mouse_back_b"),
    ("side", MOUSE_B),
    ("front_diagonal", "events/mouse_front_diagonal_b"),
    ("back_diagonal", "events/mouse_back_diagonal_b"),
];

pub const CAT_CROUCHED_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/cat_crouched_front"),
    ("back", "events/cat_crouched_back"),
    ("side", CAT_CROUCHED),
    ("front_diagonal", "events/cat_crouched_front_diagonal"),
    ("back_diagonal", "events/cat_crouched_back_diagonal"),
];

pub const CAT_RUNNING_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/cat_running_front"),
    ("back", "events/cat_running_back"),
    ("side", CAT_RUNNING),
    ("front_diagonal", "events/cat_running_front_diagonal"),
    ("back_diagonal", "events/cat_running_back_diagonal"),
];

/// The dash's own stride. Unlike the humanoid families (`NEIGHBOR_BY_VIEW_B`), a quadruped's low silhouette has
/// no coat or head to lift, so every view here only shifts the leg marks — the distance-driven bob
/// (`EventLook::current_bob()`) still supplies the vertical motion cue. The crouched posture stays single: it
/// is the telegraph, held still.
pub const CAT_RUNNING_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/cat_running_front_b"),
    ("back", "events/cat_running_back_b"),
    ("side", "events/cat_running_b"),
    ("front_diagonal", "events/cat_running_front_diagonal_b"),
    ("back_diagonal", "events/cat_running_back_diagonal_b"),
];

pub const CYCLIST_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/cyclist_front"),
    ("back", "events/cyclist_back"),
    ("side", CYCLIST),
    ("front_diagonal", "events/cyclist_front_diagonal"),
    ("back_diagonal", "events/cyclist_back_diagonal"),
];

/// The pedal's own two positions — rider and bike are one picture, so one phase swaps both without anything
/// here needing to know they are drawn together.
pub const CYCLIST_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/cyclist_front_b"),
    ("back", "events/cyclist_back_b"),
    ("side", "events/cyclist_b"),
    ("front_diagonal", "events/cyclist_front_diagonal_b"),
    ("back_diagonal", "events/cyclist_back_diagonal_b"),
];

/// The pelican that about one cyclist in four hundred is instead (inbox #437 in minty-hedgehog), drawn from SVG
/// only: the same bike, path for path, on the same canvases, so it shares the cyclist's registration, wheel
/// contact and pedal frames and only the rider differs. Drawn when `be_drawn_as_the_pelican()` is told; see
/// `EventSpawner::rolls_a_pelican()` for who decides that and when.
pub const PELICAN_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/pelican_cyclist_front"),
    ("back", "events/pelican_cyclist_back"),
    ("side", "events/pelican_cyclist"),
    ("front_diagonal", "events/pelican_cyclist_front_diagonal"),
    ("back_diagonal", "events/pelican_cyclist_back_diagonal"),
];

/// See `CYCLIST_BY_VIEW_B`: the pelican's own two pedal positions.
pub const PELICAN_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/pelican_cyclist_front_b"),
    ("back", "events/pelican_cyclist_back_b"),
    ("side", "events/pelican_cyclist_b"),
    ("front_diagonal", "events/pelican_cyclist_front_diagonal_b"),
    ("back_diagonal", "events/pelican_cyclist_back_diagonal_b"),
];

pub const PIGEON_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/pigeon_front"),
    ("back", "events/pigeon_back"),
    ("side", PIGEON),
    ("front_diagonal", "events/pigeon_front_diagonal"),
    ("back_diagonal", "events/pigeon_back_diagonal"),
];

pub const PIGEON_DOWN_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/pigeon_down_front"),
    ("back", "events/pigeon_down_back"),
    ("side", PIGEON_DOWN),
    ("front_diagonal", "events/pigeon_down_front_diagonal"),
    ("back_diagonal", "events/pigeon_down_back_diagonal"),
];

/// A squirrel up on its haunches, tail curled up behind, east-facing like every family with a front: foraging
/// and alert alike (`FlockLook::_draw_squirrels()`). Also `icon_for()`'s badge silhouette.
pub const SQUIRREL_SITTING: &str = "events/squirrel_sitting";

pub const SQUIRREL_SITTING_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/squirrel_sitting_front"),
    ("back", "events/squirrel_sitting_back"),
    ("side", SQUIRREL_SITTING),
    ("front_diagonal", "events/squirrel_sitting_front_diagonal"),
    ("back_diagonal", "events/squirrel_sitting_back_diagonal"),
];

/// A squirrel mid-bound, stretched out, tail streaming: the first of its two running frames, the second
/// (`SQUIRREL_RUNNING_BY_VIEW_B`) the same body gathered, swapped by the ground covered.
pub const SQUIRREL_RUNNING_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/squirrel_running_front"),
    ("back", "events/squirrel_running_back"),
    ("side", "events/squirrel_running"),
    ("front_diagonal", "events/squirrel_running_front_diagonal"),
    ("back_diagonal", "events/squirrel_running_back_diagonal"),
];

/// See `SQUIRREL_RUNNING_BY_VIEW`.
pub const SQUIRREL_RUNNING_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/squirrel_running_front_b"),
    ("back", "events/squirrel_running_back_b"),
    ("side", "events/squirrel_running_b"),
    ("front_diagonal", "events/squirrel_running_front_diagonal_b"),
    ("back_diagonal", "events/squirrel_running_back_diagonal_b"),
];

/// A schoolchild running, satchel bouncing on the back, east-facing like every family with a front: the pack's
/// first child (dark hair, a navy coat, a yellow satchel), drawn on its even slots
/// (`FigureLook::_draw_schoolchildren()`). Also `icon_for()`'s badge silhouette. The `_B` table is the same
/// child on the other foot, the two swapped by the ground the pack covers.
pub const SCHOOLCHILD_A: &str = "events/schoolchild_a";

pub const SCHOOLCHILD_A_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/schoolchild_a_front"),
    ("back", "events/schoolchild_a_back"),
    ("side", SCHOOLCHILD_A),
    ("front_diagonal", "events/schoolchild_a_front_diagonal"),
    ("back_diagonal", "events/schoolchild_a_back_diagonal"),
];

/// See `SCHOOLCHILD_A_BY_VIEW`.
pub const SCHOOLCHILD_A_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/schoolchild_a_front_b"),
    ("back", "events/schoolchild_a_back_b"),
    ("side", "events/schoolchild_a_b"),
    ("front_diagonal", "events/schoolchild_a_front_diagonal_b"),
    ("back_diagonal", "events/schoolchild_a_back_diagonal_b"),
];

/// The pack's second child (ginger hair in a ponytail, a green coat, grey shorts, a red satchel), drawn on its
/// odd slots, on the same canvas and anchor as the first.
pub const SCHOOLCHILD_B_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/schoolchild_b_front"),
    ("back", "events/schoolchild_b_back"),
    ("side", "events/schoolchild_b"),
    ("front_diagonal", "events/schoolchild_b_front_diagonal"),
    ("back_diagonal", "events/schoolchild_b_back_diagonal"),
];

/// See `SCHOOLCHILD_B_BY_VIEW`.
pub const SCHOOLCHILD_B_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/schoolchild_b_front_b"),
    ("back", "events/schoolchild_b_back_b"),
    ("side", "events/schoolchild_b_b"),
    ("front_diagonal", "events/schoolchild_b_front_diagonal_b"),
    ("back_diagonal", "events/schoolchild_b_back_diagonal_b"),
];

/// The vehicle-scale families below share the same five-view shape as every family above, but not all of them
/// share its mirror convention: `docs/evidence/svg-vehicles-2026-09-10/README.md` — "the existing delivery van,
/// unmarked van, riot van, army truck and moving van side pictures visibly place the cab at the left" — so
/// their single `"side"` picture is authored facing **west**, backwards from every side picture above.
/// `EventLook::_draw_eight_view()`'s own `side_faces_west` parameter is the one bit that reads, per family,
/// from `facings.csv`'s `mirror_x` column rather than being assumed; every front, back and diagonal view is
/// unaffected; each is its own picture for its own compass point regardless of which way the side view faces.
pub const UNMARKED_VAN_BY_VIEW: &[(&str, &str)] = &[
    ("front", UNMARKED_VAN_FRONT),
    ("back", UNMARKED_VAN_BACK),
    ("side", UNMARKED_VAN),
    ("front_diagonal", UNMARKED_VAN_FRONT_DIAGONAL),
    ("back_diagonal", UNMARKED_VAN_BACK_DIAGONAL),
];

pub const ARMY_TRUCK_BY_VIEW: &[(&str, &str)] = &[
    ("front", ARMY_TRUCK_FRONT),
    ("back", ARMY_TRUCK_BACK),
    ("side", ARMY_TRUCK),
    ("front_diagonal", ARMY_TRUCK_FRONT_DIAGONAL),
    ("back_diagonal", ARMY_TRUCK_BACK_DIAGONAL),
];

/// **The vehicles that move roll on wheels that stay on the ground** (PLAYTEST-56). Each of these looks' five
/// views is drawn as its ordinary picture — the body — and a wheels picture on the same canvas and anchor,
/// which `EventLook::_draw_eight_view()` draws back down by `EventLook::current_bob()` so the lift
/// `EventLook::draw()` gives the whole drawing reaches the body alone. The parked delivery and ice-cream vans
/// never move, so their pictures keep their wheels and sit still.
pub const UNMARKED_VAN_WHEELS_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/unmarked_van_front_wheels"),
    ("back", "events/unmarked_van_back_wheels"),
    ("side", "events/unmarked_van_wheels"),
    (
        "front_diagonal",
        "events/unmarked_van_front_diagonal_wheels",
    ),
    ("back_diagonal", "events/unmarked_van_back_diagonal_wheels"),
];

pub const ARMY_TRUCK_WHEELS_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/army_truck_front_wheels"),
    ("back", "events/army_truck_back_wheels"),
    ("side", "events/army_truck_wheels"),
    ("front_diagonal", "events/army_truck_front_diagonal_wheels"),
    ("back_diagonal", "events/army_truck_back_diagonal_wheels"),
];

pub const WHEELS_BY_LOOK: &[(event_def::Look, &[(&str, &str)])] = &[
    (event_def::Look::UnmarkedVan, UNMARKED_VAN_WHEELS_BY_VIEW),
    (event_def::Look::ArmyTruck, ARMY_TRUCK_WHEELS_BY_VIEW),
];

/// The wheels pictures drawn under their body rather than over it: the end views of the 34x50 trucks and vans,
/// whose tyres stand out along both flanks and whose body was always drawn over their inner edge. Every other
/// wheels picture is drawn over its body, the order each tyre had when it was part of the one picture — so a
/// vehicle at rest is the same pixels either way.
pub const WHEELS_BEHIND_THE_BODY: &[&str] = &[
    "events/unmarked_van_front_wheels",
    "events/unmarked_van_back_wheels",
    "events/army_truck_front_wheels",
    "events/army_truck_back_wheels",
];

/// **The passer-by a man holds** (`art/events/held_passer_by_*`), on an 18x38 canvas, feet at the
/// bottom-centre: the walker's coat in a `body` layer in its tintable white and greys, which is drawn
/// multiplied by the taken walker's coat (`EventInstance::held_coat()`) as a walker's is, and an untinted
/// `trim` layer above it. Pulled off balance and backward, so each file is named for the way the pair travels
/// and shows the passer-by facing against it; the `_B` tables are the frame with the feet scrabbling,
/// alternated with the first by the ground the man covers (`HeldPasserByLook`).
pub const HELD_PASSER_BY_BODY_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/held_passer_by_front_body"),
    ("back", "events/held_passer_by_back_body"),
    ("side", "events/held_passer_by_side_body"),
    (
        "front_diagonal",
        "events/held_passer_by_front_diagonal_body",
    ),
    ("back_diagonal", "events/held_passer_by_back_diagonal_body"),
];

pub const HELD_PASSER_BY_BODY_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/held_passer_by_front_body_b"),
    ("back", "events/held_passer_by_back_body_b"),
    ("side", "events/held_passer_by_side_body_b"),
    (
        "front_diagonal",
        "events/held_passer_by_front_diagonal_body_b",
    ),
    (
        "back_diagonal",
        "events/held_passer_by_back_diagonal_body_b",
    ),
];

pub const HELD_PASSER_BY_TRIM_BY_VIEW: &[(&str, &str)] = &[
    ("front", "events/held_passer_by_front_trim"),
    ("back", "events/held_passer_by_back_trim"),
    ("side", "events/held_passer_by_side_trim"),
    (
        "front_diagonal",
        "events/held_passer_by_front_diagonal_trim",
    ),
    ("back_diagonal", "events/held_passer_by_back_diagonal_trim"),
];

pub const HELD_PASSER_BY_TRIM_BY_VIEW_B: &[(&str, &str)] = &[
    ("front", "events/held_passer_by_front_trim_b"),
    ("back", "events/held_passer_by_back_trim_b"),
    ("side", "events/held_passer_by_side_trim_b"),
    (
        "front_diagonal",
        "events/held_passer_by_front_diagonal_trim_b",
    ),
    (
        "back_diagonal",
        "events/held_passer_by_back_diagonal_trim_b",
    ),
];

/// The radius of the shadow under a held passer-by: a crowd walker's own, a 7px point.
pub const HELD_SHADOW_RADIUS: f64 = 7.0;

/// The mast — a pole and horns standing on a street — and the two overlays `FigureLook::_draw_mast()` puts
/// above it, never its own colour, so a lamp and a set of arcs can be tinted per state rather than baked into a
/// second picture. `MAST_LAMP` sits at the horn housing; `SOUND_PULSE` is `art/events/sound_pulse.svg`, whose
/// own comment names the anchor `MAST_PULSE_AT` reads from.
pub const MAST: &str = "events/mast";

pub const MAST_LAMP: &str = "events/mast_lamp";

pub const SOUND_PULSE: &str = "events/sound_pulse";

/// `mast.svg`'s own horn housing, read off the source — where the lamp sits and where the arcs rise from, both
/// measured from the mast's own bottom-centre ground point.
pub const MAST_LAMP_AT: Vec2 = Vec2::new(0.0, -44.0);

pub const MAST_PULSE_AT: Vec2 = Vec2::new(0.0, -48.0);

/// The finale's crater, the mark an off-screen explosion leaves on the street. One of the three prepared sizes;
/// the row obstructs at exactly half this picture's width, so the hole and the ground she cannot walk on are
/// the same circle — see `EventCatalogue::_impact_crater()`.
pub const IMPACT_CRATER: &str = "props/impact_crater_2x2";

/// Its centre, which is also its ground point: the picture is a hole in the road rather than a thing standing
/// on it, so it is registered on its middle and not on its base. The source's own comment names the same point
/// — *"Ground anchor is the canvas centre (32,32)"* — on a 64×64 canvas, and
/// `EventCatalogue::_impact_crater()`'s own 32px body is half of the same width.
pub const CRATER_ANCHOR: Vec2 = Vec2::new(32.0, 32.0);

/// The crater an explosion leaves in the road, a lane wide (`EventCatalogue::_lane_crater()`): the same hole
/// drawn a tile across, so its 16px body is half of its width.
pub const LANE_CRATER: &str = "props/impact_crater_1x1";

/// Its centre and ground point, as `CRATER_ANCHOR` is the 2x2's: the source's own comment names it, *"Ground
/// anchor is the canvas centre (16,16)"*, on a 32×32 canvas.
pub const LANE_CRATER_ANCHOR: Vec2 = Vec2::new(16.0, 16.0);

/// The bob a moving event rides on: a stride's worth of lift, once per stride's worth of ground. Sized against
/// a walking pace rather than a running one — 34px is roughly a step.
pub const BOB_PER_PX: f64 = std::f64::consts::PI / 34.0;

pub const BOB_HEIGHT: f64 = 2.5;

/// A strum's own tempo. See `EventLook::idle_is_stepping()`.
pub const BUSKER_STRUM_PERIOD: f64 = 0.5;

/// A brush stroke's, for a poster crew pasting. See `POSTER_CREW_BY_VIEW_B`.
pub const POSTER_CREW_PASTE_PERIOD: f64 = 0.8;

/// How far above the entity the mark floats, and how big it is at full strength.
pub const MARK_HEIGHT: f64 = 44.0;

pub const MARK_WIDTH: f64 = 15.0;

pub const MARK_FLASHES_PER_SECOND: f64 = 3.0;

/// The one baked page everything in this file draws from.
pub const ATLAS_GROUP: &str = "events";

/// The pages of the vehicles that stand and may come on any day (`VehicleKit`), held as long as the two above;
/// the raid's van has its page on its own day alone (`ResistanceHappenings::pages_of()`). The street's kit is
/// the fence round street works'.
pub const VEHICLE_PAGES: &[&str] = &[
    "vehicle_delivery_and_moving",
    "vehicle_ice_cream_truck",
    "vehicle_repair_van",
    "vehicle_backing_truck",
    "vehicle_burnt_out_cars",
    "vehicle_police_car",
    "vehicle_fire_truck",
    sidewalk_filling::PAGE,
    site_crew::PAGE,
    barrier_kit::PAGE,
    car_crash::PAGE,
    sidewalk_people::PAGE,
    "burst_water_main_across",
    "burst_water_main_up",
    "burst_water_main_paved_across",
    "burst_water_main_paved_up",
    "burst_water_main_still",
    street_loop::FALLS_PAGE,
    "street_kit",
];

/// The eight pointing poses, in the bearing order `protester_texture()` indexes into: north first, then
/// clockwise. Kept beside the poses themselves rather than built in the function, so the table is one thing to
/// read rather than eight `match` arms.
pub const POINTING_POSES: &[&str] = &[
    PROTESTER_POINT_N,
    PROTESTER_POINT_NE,
    PROTESTER_POINT_E,
    PROTESTER_POINT_SE,
    PROTESTER_POINT_S,
    PROTESTER_POINT_SW,
    PROTESTER_POINT_W,
    PROTESTER_POINT_NW,
];

/// Whether `look` is a vehicle that rolls: its body rides `WheelBob::lift()` over wheels of their own that stay
/// on the ground (`EventLook::current_bob()`), and those of one rendered from a model turn (`RollingWheels`).
pub fn rolls_on_its_wheels(look: event_def::Look) -> bool {
    VehicleKit::driving_as(look).is_some() || WHEELS_BY_LOOK.iter().any(|(rolls, _)| *rolls == look)
}

/// **The pictures of `look`'s silhouette, back to front, as the badge lays them**: `icon_for()`'s body, then
/// the wheels of a vehicle that rolls over it, an empty one left out. Empty for a look with no silhouette. What
/// the screen-edge badge (`DangerEdge`) draws where the thing has no pictogram, and what a thought shows of a thing with
/// no street sign.
///
/// Where a caller has none of its own: `force` is `barrier_kit::Force::Police`.
pub fn silhouette_of(look: event_def::Look, force: barrier_kit::Force) -> Vec<String> {
    [icon_for(look, force), icon_wheels_for(look)]
        .into_iter()
        .filter(|name| !name.is_empty())
        .collect()
}

/// Which texture the one "whole scene" seal picture (`FALLEN_TREE`) draws, given whether the street it stands
/// on rotates the spread onto local Y (`EventInstance::runs_vertically()`).
///
/// **A separate directional asset, not a runtime rotation of the one texture.** The spread axis remap only
/// relabels which texture dimension is "along" the obstruction; it never turns pixels. `wide_scene_texture`
/// therefore supplies an authored composition for each street axis, so barriers remain upright. Repeatable
/// segments are close enough to square for the dimension swap itself. `EventDef::look()` and
/// `EventInstance::runs_vertically()` together pick the texture, with no field on the def.
///
/// Nothing in the scene moves.
pub fn wide_scene_texture(look: event_def::Look, vertical: bool) -> String {
    if look != Look::FallenTree {
        ""
    } else if vertical {
        FALLEN_TREE_VERTICAL
    } else {
        FALLEN_TREE
    }
    .to_owned()
}

/// The largest rectangle `EventLook::mark_rect()` can ever be, in a row's own space: the doubled caret at full
/// swell, outline included — what `footprint_of()` keeps off screen for a row that can be marked.
pub fn largest_mark_rect() -> Rect {
    let top = -(MARK_HEIGHT + 10.0) - MARK_WIDTH * 0.8 - MARK_WIDTH * 0.85 - 1.0;
    let bottom = -(MARK_HEIGHT + 10.0) + MARK_WIDTH * 0.5 + 1.0;
    Rect::new(
        -MARK_WIDTH - 1.0,
        top,
        (MARK_WIDTH + 1.0) * 2.0,
        bottom - top,
    )
}

/// A picture's own size, answered from the region table with nothing acquired and no texture loaded — what the
/// layout arithmetic around a spread, a café rank, a protest rank or a badge needs, as a `Vec2` like a
/// texture's `get_size()`.
pub fn native_size(sizes: &PictureSizes, picture: &str) -> Vec2 {
    sizes
        .picture(picture)
        .map_or(Vec2::ZERO, |size| size.native.to_vec2())
}

/// Where the held passer-by's feet stand from the man's when the view `view` is drawn `mirrored` (a west sector
/// mirrors its east-authored partner about the man's feet, so the x of the offset turns).
pub fn held_feet(view: &str, mirrored: bool) -> Vec2 {
    let at = held_at(view);
    Vec2::new(if mirrored { -at.x() } else { at.x() }, at.y())
}

/// Every picture drawn by hand that a row with this look can draw, as repository paths. A figure in it that is
/// drawn from a model has its own (`modelled()`), and what a look draws from a model by itself (`SteamLook`,
/// `RatLook`) stands in that look's box.
///
/// Read straight off `EventLook::draw_body()`'s own arms: if a branch there can reach a picture, it is here. A
/// look whose arm draws nothing in the street (`BURNT_SHELL`) lists its badge silhouette instead. Not read by
/// the live draw path, which has the path already in hand — this is the one place "everything a look can draw"
/// is enumerable, which is what a completeness check against `assets/atlases/membership.json` wants
/// (`tests/test_atlas_events.gd`).
pub fn family_sources(look: event_def::Look) -> Vec<String> {
    let mut found = Vec::new();
    if let Some(vehicle) = VehicleKit::driving_as(look) {
        found.extend(driving_pictures(vehicle));
    }
    for standing in VehicleKit::standing_as(look) {
        found.extend(standing.standing_pictures());
    }
    if let Some(filling) = SidewalkFilling::drawn_as(look) {
        found.extend(filling.pictures());
        for one in filling.people() {
            found.extend(one.pictures());
        }
    }
    for picture in barrier_kit::drawn_as(look) {
        found.push(picture.picture());
    }
    if look == Look::CarAccident {
        for runs_up in [false, true] {
            found.extend(car_crash::on(runs_up).pictures());
        }
    }
    found.extend(StreetLoop::pictures_of(look));
    found.extend(own_pictures(look).into_iter().map(str::to_owned));
    found.sort();
    found.dedup();
    found
}

/// How many empty rows each view of the car family `look` belongs to leaves below what it draws, by view: a
/// vehicle's rendered from a model (`ModelledVehicle::canvas_margins()`), or the unmarked van's. None for any
/// other look, whose pictures stand on their canvas's bottom row.
pub fn canvas_margins(look: event_def::Look) -> &'static OrderedMap<&'static str, f64> {
    static UNMARKED_VAN: LazyLock<OrderedMap<&'static str, f64>> =
        LazyLock::new(|| UNMARKED_VAN_CANVAS_BOTTOM_MARGIN.iter().copied().collect());
    static NONE: LazyLock<OrderedMap<&'static str, f64>> = LazyLock::new(OrderedMap::new);
    if let Some(vehicle) = VehicleKit::driving_as(look) {
        return vehicle.canvas_margins();
    }
    if look == Look::UnmarkedVan {
        return &UNMARKED_VAN;
    }
    &NONE
}

/// Whether `look` is a body whose picture is anchored over it by `EventLook::body_anchor()`: the patrol car's,
/// the fire engine's and the unmarked van's, the looks of a car that drives (`EventDef::drives()`).
pub fn is_anchored_over_its_body(look: event_def::Look) -> bool {
    matches!(look, Look::PoliceCar | Look::FireEngine | Look::UnmarkedVan)
}

/// **Whether what a look trails (`LookSpec::trailing()`) is strung out behind it along whichever way it
/// heads**: the schoolchildren's pack, whose children stand back along the ground their leader ran
/// (`FigureLook::_draw_schoolchildren()`), and the policeman chasing the robber, who runs back along the ground
/// the robber ran (`FigureLook::_draw_street_chase()`), so what follows can lie any way round the one it
/// follows and everything the row can put on the screen grows by the reach on every side
/// (`EventFootprints::footprint_of()`). Not the loose dog's leash, which lies in a box of its own
/// (`drawn_round_its_feet()`). The picture table's own fact, as the two above are, since the look the picture
/// picks is what draws it.
pub fn trails_along_its_heading(look: event_def::Look) -> bool {
    matches!(look, Look::Schoolchildren | Look::StreetChase)
}

/// Whether `look` draws something along the ground its event covered, and so keeps that ground (`EventTrail`):
/// those who are strung out along it, and the loose dog's leash.
pub fn lies_where_it_ran(look: event_def::Look) -> bool {
    trails_along_its_heading(look) || look == Look::LooseDog
}

/// The plain rank, or whichever of the eight `protester_point_*` poses points closest to `objective` from
/// `from`. `Vec2::INF` is "nothing to point at" — a chalk-mark step or no step at all — and draws the plain
/// `PROTESTER`: a chalk mark is findable without pointing, and the other tasks need it
/// (M65-a-protester-points-at-the-objective).
///
/// The bearing is `run_trace::compass()`'s own arithmetic — clockwise from north (`-y`), through east (`+x`) at
/// 90° — rounded to the nearest of the eight 45° sectors the poses were drawn for.
pub fn protester_texture(from: Vec2, objective: Vec2) -> String {
    if objective == Vec2::INF {
        return PROTESTER.to_owned();
    }
    let toward = objective - from;
    if toward.length_squared() < 0.0001 {
        return PROTESTER.to_owned();
    }
    let bearing = rad_to_deg(angles::atan2(toward.x(), -toward.y()));
    let sector = roundi(bearing / 45.0).rem_euclid(8);
    POINTING_POSES[sector as usize].to_owned()
}

/// Whether a gate sited with `along_axis` bars a road running north-south, and so draws the boom whose arm
/// spans east-west. `along_axis` is the street's own along-axis, which `RegionPlanner::_along_axis` sets to
/// `DOWN` for a north-south street and `RIGHT` for an east-west one.
pub fn gate_runs_north_south(along_axis: Vec2) -> bool {
    along_axis.y().abs() > along_axis.x().abs()
}

/// The size a figure rendered from a model is taken to be where he stands, a roadblock's man at his post among them.
pub const MODELLED_FIGURE_STANDS_AS: Vec2 = Vec2::new(34.0, 44.0);

/// The size a warning robber's picture is taken to be: his arms up, on the canvas he stands on.
pub(crate) const ROBBER_WARNS_AS: Vec2 = Vec2::new(26.0, 44.0);

/// The size a guard's is, his hand up.
pub(crate) const GUARD_WARNS_AS: Vec2 = Vec2::new(26.0, 44.0);

/// The size a guard's at his post is.
pub(crate) const GUARD_STANDS_POSTED_AS: Vec2 = Vec2::new(22.0, 44.0);

/// The size the charging dog's is as it warns.
pub(crate) const CHARGING_DOG_WARNS_AS: Vec2 = Vec2::new(40.0, 28.0);

/// The size the charging dog's is as it comes at her from out of her sight.
const CHARGING_DOG_ARRIVES_AS: Vec2 = Vec2::new(40.0, 28.0);

/// The size what is drawn as a look is taken to be where it stands, which is not its badge's: a figure rendered from a
/// model, a barrier's guard, a booth, a boom, a blow of steam and a rat. A look that is not here is as big as its
/// badge ([`stands_as`]).
const STANDS_AS: &[(&[Look], Vec2)] = &[
    (
        &[
            Look::PolicemanGivingChase,
            Look::Robber,
            Look::RobberGivingChase,
            Look::StreetChase,
        ],
        MODELLED_FIGURE_STANDS_AS,
    ),
    (
        &[
            Look::MaskedPursuer,
            Look::DoorGuard,
            Look::VanGuardGivingChase,
            Look::GuardsmanGivingChase,
        ],
        Vec2::new(36.0, 44.0),
    ),
    (&[Look::Yeller], Vec2::new(26.0, 44.0)),
    (&[Look::LeafBlower], Vec2::new(34.0, 42.0)),
    (
        &[Look::Roadblock, Look::ClosingRoadblock],
        Vec2::new(22.0, 30.0),
    ),
    (&[Look::CheckpointHut], Vec2::new(56.0, 56.0)),
    (&[Look::CheckpointGate], Vec2::new(92.0, 62.0)),
    (&[Look::DogWalker], Vec2::new(18.0, 42.0)),
    (&[Look::LooseDog], Vec2::new(26.0, 20.0)),
    (&[Look::ChargingDog], Vec2::new(40.0, 22.0)),
    (&[Look::Steam], Vec2::new(32.0, 48.0)),
    (&[Look::Rat], Vec2::new(24.0, 14.0)),
];

/// Where the feet of a passer-by held by a man stand from the man's own, by the view the man is drawn in.
const HELD_AT_BY_VIEW: &[(&str, Vec2)] = &[
    ("front", Vec2::new(-10.0, -6.6)),
    ("back", Vec2::new(0.0, 12.0)),
    ("side", Vec2::new(-12.0, 0.0)),
    ("front_diagonal", Vec2::new(-8.5, -8.5)),
    ("back_diagonal", Vec2::new(-8.5, 8.5)),
];

/// How many rows of the unmarked van's canvas stay empty below its wheels, by view.
const UNMARKED_VAN_CANVAS_BOTTOM_MARGIN: &[(&str, f64)] = &[
    ("front", 5.0),
    ("back", 5.0),
    ("side", 0.0),
    ("front_diagonal", 4.0),
    ("back_diagonal", 4.0),
];

/// The picture a table has for `view`; every table has the five views.
fn seen(table: &[(&'static str, &'static str)], view: &str) -> &'static str {
    table
        .iter()
        .find(|(named, _)| *named == view)
        .expect("a table has every view")
        .1
}

/// Where a held passer-by stands from the man who holds them, for `view`.
fn held_at(view: &str) -> Vec2 {
    HELD_AT_BY_VIEW
        .iter()
        .find(|(named, _)| *named == view)
        .expect("a man is drawn in one of the five views")
        .1
}

/// The one picture `look` is known by, drawn small in a badge; empty for a look with none.
pub(crate) fn icon_for(look: Look, force: barrier_kit::Force) -> String {
    if let Some(vehicle) = VehicleKit::driving_as(look) {
        return vehicle.body(EIGHT_WAYS[0]);
    }
    if let Some(standing) = VehicleKit::standing_as(look).next() {
        return standing.icon();
    }
    if let Some(filling) = SidewalkFilling::drawn_as(look) {
        return filling.icon();
    }
    let kit = barrier_kit::icon(look, force);
    if !kit.is_empty() {
        return kit;
    }
    if let Some(street_loop) = StreetLoop::drawn_as(look) {
        return street_loop.icon().to_owned();
    }
    match look {
        Look::CarAccident => return car_crash::on(true).picture(),
        Look::Cat => CAT_RUNNING,
        Look::Mouse => MOUSE,
        Look::Yeller => YELLER,
        Look::DogWalker => DOG_WALKER,
        Look::Busker => BUSKER,
        Look::BurningBuilding => FLAME,
        Look::BurntShell => RUBBLE,
        Look::LooseDog => LOOSE_DOG,
        Look::LeafBlower => LEAF_BLOWER,
        Look::Birds => PIGEON,
        Look::Cyclist => CYCLIST,
        Look::ChargingDog => CHARGING_DOG,
        Look::ChattingMother => CHATTING_MOTHER_WALKING,
        Look::PosterCrew => POSTER_CREW,
        Look::PosterCrewSquare => POSTER_CREW_SQUARE,
        Look::UnmarkedVan => UNMARKED_VAN,
        Look::Robber => ROBBER_AT_HER,
        Look::ArmyTruck => ARMY_TRUCK,
        Look::Barricade => BARRICADE_PILE,
        Look::Protest => PROTESTER,
        Look::Firefight => GUNMAN,
        Look::FallenTree => FALLEN_TREE,
        Look::ImpactCrater => IMPACT_CRATER,
        Look::MaskedPursuer => MASKED_MAN_AT_HER,
        Look::Steam => STEAM,
        Look::LoudspeakerMast => MAST,
        Look::Neighbor => NEIGHBOR,
        Look::DoorGuard => DOOR_GUARD_AT_HER,
        Look::RobberGivingChase => SENT_ROBBER_AT_HER,
        Look::VanGuardGivingChase => SENT_GUARD_AT_HER,
        Look::PolicemanGivingChase => POLICEMAN_AT_HER,
        Look::GuardsmanGivingChase => GUARDSMAN_AT_HER,
        Look::Explosion => EXPLOSION,
        Look::LaneCrater => LANE_CRATER,
        Look::Squirrels => SQUIRREL_SITTING,
        Look::Schoolchildren => SCHOOLCHILD_A,
        Look::StreetChase => ROBBER_RUNNING_AWAY,
        Look::FoodCart => FOOD_CART,
        Look::Rat => RAT,
        Look::None
        | Look::Cafe
        | Look::DeliveryVan
        | Look::Roadworks
        | Look::FireEngine
        | Look::Stall
        | Look::IceCreamVan
        | Look::Lorry
        | Look::PoliceCar
        | Look::Roadblock
        | Look::RiotVan
        | Look::Skip
        | Look::Scaffolding
        | Look::BurstMain
        | Look::CollapsedFrontage
        | Look::MovingVan
        | Look::BurntOutCar
        | Look::WorksFence
        | Look::CheckpointHut
        | Look::CheckpointGate
        | Look::ClosingRoadblock
        | Look::RepairVan => "",
    }
    .to_owned()
}

/// The wheels laid over the badge's picture of a vehicle that rolls; empty for any other look.
fn icon_wheels_for(look: Look) -> String {
    if let Some(vehicle) = VehicleKit::driving_as(look) {
        return vehicle.wheels(EIGHT_WAYS[0], 0.0);
    }
    WHEELS_BY_LOOK
        .iter()
        .find(|(rolls, _)| *rolls == look)
        .map_or("", |(_, by_view)| seen(by_view, "side"))
        .to_owned()
}

/// Whether `look`'s picture is a hole in the road, laid on its middle, and does not stand on its base.
pub(crate) fn is_registered_on_its_middle(look: Look) -> bool {
    matches!(look, Look::ImpactCrater | Look::LaneCrater)
}

/// The size a figure of `look` is taken to be as it comes at her from out of her sight, for the one whose coming has
/// a size of its own.
pub(crate) fn arrives_as(look: Look) -> Option<Vec2> {
    (look == Look::ChargingDog).then_some(CHARGING_DOG_ARRIVES_AS)
}

/// The box about its feet of a look that is laid there in parts and not on one canvas; empty for any other. `trails`
/// is how far behind it what it trails reaches.
pub(crate) fn drawn_round_its_feet(sizes: &PictureSizes, look: Look, trails: f64) -> Rect {
    if look == Look::LeafBlower {
        look_boxes::leaf_blower_look_box(sizes)
    } else if look == Look::DogWalker {
        look_boxes::dog_walker_look_box(sizes)
    } else if look == Look::LooseDog {
        look_boxes::loose_dog_look_box(trails)
    } else if look == Look::Steam {
        look_boxes::STEAM_LOOK_BOX
    } else if look == Look::Rat {
        look_boxes::BOX
    } else {
        Rect::default()
    }
}

/// How big what is drawn as `look` is taken to be where it stands: its size in [`STANDS_AS`], or its badge's.
pub(crate) fn stands_as(sizes: &PictureSizes, look: Look) -> Vec2 {
    if let Some((_, size)) = STANDS_AS.iter().find(|(looks, _)| looks.contains(&look)) {
        return *size;
    }
    native_size(sizes, &icon_for(look, barrier_kit::Force::Police))
}

/// The box about a man's feet that a passer-by he holds is drawn in, whichever way he goes, held no nearer than
/// `reach`.
pub(crate) fn held_passer_by_box(sizes: &PictureSizes, reach: f64) -> Rect {
    let mut covers = Rect::default();
    for &(view, at) in HELD_AT_BY_VIEW {
        let size = native_size(sizes, seen(HELD_PASSER_BY_BODY_BY_VIEW, view));
        let canvas = Rect::new(-size.x() * 0.5, -size.y(), size.x(), size.y());
        let most = maxf(reach, maxf(at.x().abs(), at.y().abs()));
        covers = if covers.has_area() {
            covers.merge(canvas.grow(most))
        } else {
            canvas.grow(most)
        };
    }
    covers
}

/// Every picture a driving vehicle is drawn with: for each way its body, its wheels at each step they turn, the people
/// seen in it and the lamps it shows.
fn driving_pictures(vehicle: &VehicleKit) -> Vec<String> {
    let mut all = Vec::new();
    for way in EIGHT_WAYS {
        all.push(vehicle.body(way));
        for step in 0..rolling_wheels::PICTURES {
            all.push(vehicle.wheels(way, step as f64 * rolling_wheels::STEP));
        }
        for person in vehicle.people(way) {
            all.push(person.picture().to_owned());
        }
        for named in vehicle.lamps() {
            if vehicle.shows_lamp(way, named) {
                all.push(vehicle.lamp(way, named));
            }
        }
    }
    all
}

/// The pictures `look` is drawn with that no kit holds; none for one rendered from a model or drawn by a kit alone.
fn own_pictures(look: Look) -> Vec<&'static str> {
    let mut views: &[&[(&str, &'static str)]] = &[];
    let mut pictures: Vec<&'static str> = Vec::new();
    match look {
        Look::Cat => {
            views = &[
                CAT_CROUCHED_BY_VIEW,
                CAT_RUNNING_BY_VIEW,
                CAT_RUNNING_BY_VIEW_B,
            ]
        }
        Look::Mouse => views = &[MOUSE_BY_VIEW, MOUSE_BY_VIEW_B],
        Look::Neighbor => views = &[NEIGHBOR_BY_VIEW, NEIGHBOR_BY_VIEW_B],
        Look::Busker => views = &[BUSKER_BY_VIEW, BUSKER_BY_VIEW_B],
        Look::BurningBuilding => pictures.extend([FLAME]),
        Look::BurntShell => pictures.extend([RUBBLE]),
        Look::Birds => views = &[PIGEON_BY_VIEW, PIGEON_DOWN_BY_VIEW],
        Look::Squirrels => {
            views = &[
                SQUIRREL_SITTING_BY_VIEW,
                SQUIRREL_RUNNING_BY_VIEW,
                SQUIRREL_RUNNING_BY_VIEW_B,
            ]
        }
        Look::Schoolchildren => {
            views = &[
                SCHOOLCHILD_A_BY_VIEW,
                SCHOOLCHILD_A_BY_VIEW_B,
                SCHOOLCHILD_B_BY_VIEW,
                SCHOOLCHILD_B_BY_VIEW_B,
            ]
        }
        Look::Cyclist => {
            views = &[
                CYCLIST_BY_VIEW,
                CYCLIST_BY_VIEW_B,
                PELICAN_BY_VIEW,
                PELICAN_BY_VIEW_B,
            ]
        }
        Look::ChattingMother => {
            views = &[
                CHATTING_MOTHER_WALKING_BY_VIEW,
                CHATTING_MOTHER_WALKING_BY_VIEW_B,
                CHATTING_MOTHER_TALKING_BY_VIEW,
            ]
        }
        Look::PosterCrew => views = &[POSTER_CREW_BY_VIEW, POSTER_CREW_BY_VIEW_B],
        Look::PosterCrewSquare => views = &[POSTER_CREW_SQUARE_BY_VIEW],
        Look::UnmarkedVan => views = &[UNMARKED_VAN_BY_VIEW, UNMARKED_VAN_WHEELS_BY_VIEW],
        Look::ArmyTruck => views = &[ARMY_TRUCK_BY_VIEW, ARMY_TRUCK_WHEELS_BY_VIEW],
        Look::Barricade => pictures.extend([BARRICADE_PILE]),
        Look::Protest => {
            views = &[PROTESTER_BY_VIEW, PROTESTER_BY_VIEW_B];
            pictures.push(PROTESTER);
            pictures.extend(POINTING_POSES);
        }
        Look::Firefight => pictures.extend([GUNMAN]),
        Look::FallenTree => pictures.extend([FALLEN_TREE, FALLEN_TREE_VERTICAL]),
        Look::FoodCart => pictures.extend([FOOD_CART, FOOD_CART_END]),
        Look::ImpactCrater => pictures.extend([IMPACT_CRATER]),
        Look::LaneCrater => pictures.extend([LANE_CRATER]),
        Look::PolicemanGivingChase | Look::GuardsmanGivingChase => {
            views = &[
                HELD_PASSER_BY_BODY_BY_VIEW,
                HELD_PASSER_BY_BODY_BY_VIEW_B,
                HELD_PASSER_BY_TRIM_BY_VIEW,
                HELD_PASSER_BY_TRIM_BY_VIEW_B,
            ]
        }
        Look::LoudspeakerMast => pictures.extend([MAST, MAST_LAMP, SOUND_PULSE]),
        Look::None
        | Look::Yeller
        | Look::DogWalker
        | Look::Cafe
        | Look::DeliveryVan
        | Look::Roadworks
        | Look::FireEngine
        | Look::LooseDog
        | Look::Stall
        | Look::LeafBlower
        | Look::IceCreamVan
        | Look::Lorry
        | Look::ChargingDog
        | Look::PoliceCar
        | Look::Roadblock
        | Look::Robber
        | Look::RiotVan
        | Look::CarAccident
        | Look::Skip
        | Look::Scaffolding
        | Look::BurstMain
        | Look::CollapsedFrontage
        | Look::MovingVan
        | Look::BurntOutCar
        | Look::WorksFence
        | Look::CheckpointHut
        | Look::CheckpointGate
        | Look::MaskedPursuer
        | Look::Steam
        | Look::DoorGuard
        | Look::RobberGivingChase
        | Look::VanGuardGivingChase
        | Look::Explosion
        | Look::ClosingRoadblock
        | Look::StreetChase
        | Look::RepairVan
        | Look::Rat => {}
    }
    for table in views {
        pictures.extend(table.iter().map(|(_, picture)| *picture));
    }
    pictures
}

#[cfg(test)]
mod tests;
