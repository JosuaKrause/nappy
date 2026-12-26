//! How far apart the day's events are kept, and what a row is put down for.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/model/event_scheduler.gd`, `src/events/model/dawn_phases/dawn_masts.gd`, `src/events/model/dawn_phases/dawn_draw.gd`, `src/events/simulation/event_director.gd`.

use crate::EventDef;
use crate::event_def::SpawnMode;
use base::floats::{maxf, roundi};
use base::{BlockerRole, TileType, Vec2, tuning};

/// The net points of a walk through a row's middle from which on it is a wall and no friction.
pub const WALL_WORTH_OF_COST: f64 = tuning::METER_MAX * 0.36;

/// And nothing of any kind lands inside this of anything else, which is about two tiles: close enough that a
/// café and a shouting man can share a corner, far enough that neither is drawn inside the other.
pub const EVENT_SPACING_ANY: f64 = 64.0;

/// Two events of the same kind never land closer than this. A block is 320px across and 384 up, so this is most
/// of one: "not on the same stretch of pavement" — the objection was never to seeing a second dog walker, it is
/// to seeing it thirty pixels from the first, which reads as a duplicate rather than as a second incident.
pub const EVENT_SPACING_SAME: f64 = 256.0;

/// How far from the tile she is put down on a row of this kind may not be offered ground — the wider of the two
/// things she can arrive *inside* of: a body, and a lethal field.
///
/// **A body is her body plus its body.** The room on top of it is not a margin of taste: a body that stands
/// still is moved across its sidewalk from the tile the scheduler chose to where the row stands on one
/// (`EventDef::stands_off_its_tile_by()`, `SidewalkStance`), so the exclusion has to cover where it *ends up*
/// rather than where it is rolled. **It is never under half a block's tile**, the room a row that is not moved
/// is given too: one that walks has come nearer than its tile by the time she sees it.
///
/// **A lethal field is its whole `outer radius`**, which is a different and much wider question. *(2026-09-19:
/// "I still spawn with flashing !!! in the city.")* The doubled exclamation mark over her head means *this will
/// end your day*, and `WarningBoard::warn_about_the_ground_she_is_on()` raises it for any lethal row still
/// telegraphing — or still waiting to notice her — whose **outer** radius covers her (the man an unmarked van
/// lets out, whom no placement puts down, is the one exception while his hand is up), because that radius is
/// exactly what the fairness contract promises her time to walk out of. A row placed inside it has therefore
/// already spent her notice before she has taken a step, which is the same defect as a body on her spawn read
/// one field wider: on the seed the player walked, an `abduction` van stood 143px away with a 250px field.
///
/// So the ground she is put down on is not ground a lethal row is ever offered either. Refused here rather than
/// cleared up afterwards, for the reason `street_ground()` gives: a pass that placed a van on her and a later
/// one that moved it would leave the guarantee resting on the repair. The room on top is carried for a lethal
/// row too, since it is moved the same way.
///
/// A row with neither a body nor a lethal field needs none of this: nothing about it can be stood inside, and
/// nothing about it raises the mark.
pub fn clearance_around_her(def: &EventDef) -> f64 {
    let mut reach = 0.0;
    if def.obstructs_within() > 0.0 {
        reach = body_reach_round_a_point(def) + tuning::PLAYER_BODY_RADIUS;
    }
    if def.ends_the_day() {
        reach = maxf(reach, def.heard_within());
    }
    if reach <= 0.0 {
        return 0.0;
    }
    reach + maxf(tuning::TILE_SIZE as f64 * 0.5, def.stands_off_its_tile_by())
}

/// What the day is placing a row **for**, which is the only thing that makes *wall* and *friction* mean
/// anything. See `docs/CITY.md`, "The words for it".
///
/// Three of the four answers come straight off the design: lethal and expensive rows are the **walls** that
/// bound the corridor, benign rows are **friction** on the route, and a one-shot is a **set piece** placed so
/// that she actually meets it. The fourth is the interesting one.
///
/// **`NONE` is not a leftover bin, it is the honest answer for anything the day did not site against the
/// corridor at all.** An `AHEAD_OF_PLAYER` row is the case that proves it: `cat_dash` is sited by
/// `EventDirector` in front of wherever she turns out to be walking, and the scheduler never chooses a tile for
/// it. Calling it a wall would put a mark on the telemetry map claiming a placement that nothing made — which
/// is the exact failure the picture exists to catch, arriving through the legend. `TOWARD_PLAYER` is sited by
/// the same director for the same reason and gets the same answer. `spawn_mode_on(day)` is what this asks
/// rather than `spawn_mode` alone, since a row like `charging_dog` answers `NONE` on `tuning::RUN_TAUGHT_DAY` —
/// a director moment, exactly like the cat — and `WALL` every day after, once it is
/// `EventDef::spawn_mode_on()`'s `MAP` placement and the scheduler has chosen it a tile like any other lethal
/// row.
///
/// **A wall is not only the lethal rows.** The ground off the routes *ranges from very costly to deadly*, so an
/// expensive row is a wall too and `WALL_WORTH_OF_COST` is where the line falls. Cheap rows stay friction and
/// stay on the corridor, which is what keeps the routes worth walking rather than merely survivable.
///
/// It is stated over `walk_through_cost()` — the same integral `tests/test_danger.gd` orders the caret by —
/// rather than over a new field, because *how expensive a row is* is a question the catalogue already answers,
/// and a second answer to it is how two tables of one fact drift apart.
///
/// **And a wall is also what cannot be walked past.** *(PLAYTEST-77: "a wall is also when you physically cannot
/// walk through".)* Cost and passability are different questions and the cheap answer to the second one is not
/// the first: a market stall costs 8.5 points to walk through, well under `WALL_WORTH_OF_COST`, and denies 58px
/// of a sidewalk of 72px or 80px, which leaves 22px at the most where she needs 28, so there is no line past it
/// on the sidewalk it stands on at any price. `_takes_a_whole_sidewalk` is that reading, taken from the row's
/// own numbers exactly as the cost one is. What it buys is the placement: friction is aimed at the route, and a
/// row aimed at the route she is meant to walk has to be one she can get past there.
///
/// **`EventDef::Role::Scenery` is checked before the cost is, and it answers `NONE` rather than a fifth role.**
/// *"Flocks are basically free already — don't count it as block, just count is scenery."* `pigeon_flock`'s
/// 42-over-168px field crosses `WALL_WORTH_OF_COST` on the plain reading, so without the exemption it would be
/// a wall pulled off every route the way any other expensive row is — which is exactly the placement the player
/// overturned. `NONE` already means "placed for a reason that is not about the corridor at all," which is the
/// flock's own case: it is still sited on a tile like everything else, just never weighted toward or away from
/// one.
///
/// Where a caller has none of its own: `day` is `0`.
pub fn role_for(def: &EventDef, day: i64) -> BlockerRole {
    if def.spawn_mode_on(day) != SpawnMode::Map || def.is_ambient() || def.is_scenery() {
        return BlockerRole::None;
    }
    if def.is_a_one_shot() {
        return BlockerRole::SetPiece;
    }
    if def.ends_the_day()
        || def.walk_through_cost() >= WALL_WORTH_OF_COST
        || takes_a_whole_sidewalk(def)
    {
        return BlockerRole::Wall;
    }
    BlockerRole::Friction
}

/// **Whether a row's own numbers leave no way past it along a sidewalk it may stand on** — the passability
/// reading of a wall, beside the cost one. *(PLAYTEST-77: "how is market stall a friction? you can't walk
/// through it"; "a wall is also when you physically cannot walk through".)*
///
/// A sidewalk is two lanes of tile, and a row stands in one of them, so the only line past it is the other lane
/// — one tile across, which `EventPlan::denies()` reads as free while the row's reach is under it. What the
/// reach is, is the whole point: **the body plus the ground it charges for** (`EventDef::line_reach()`), not
/// the body alone. A café whose tables are 24px across but which bills anybody within 56px of them is a café
/// nobody walks past on that sidewalk for free, and *free* is what the guarantee is about.
///
/// **It is asked of the def and nothing else**, because a role is decided before a tile is chosen — so the
/// question is *a* sidewalk rather than *this* sidewalk, and a row that may stand on one is judged on the
/// narrowest ground it may be rolled onto. A row the placement rolls onto a square or a park instead is still
/// the same row with the same field, and being a wall costs it nothing there: the role only ever decides which
/// ground it is offered.
///
/// **And a body leaves no line where she fits past it on neither side** (`EventDef::shuts_its_sidewalk()`,
/// `SidewalkStance`: no strip of `SidewalkStance::HER_WIDTH` beside it as it stands), whatever it charges.
/// *(PLAYTEST-94, 2026-09-19: "I still get hard walls on the side of the sidewalk that is on the path -- how
/// can this be so hard to do correctly?")* The two can disagree: `delivery_van` is silent and its 22px body
/// stays under the far lane's distance, so the cost clause reads it as friction, and there is nowhere beside it
/// for her to stand. Read off the body and the lane the row wants rather than off an id, so the next row this
/// narrow is caught without anybody adding it to a list.
///
/// The five rows outside the line reading entirely — a pursuer, a door, a city-wide row, scenery, a mobile row
/// that does not pace — are outside this too, by asking `EventDef::has_a_line_to_avoid()` rather than repeating
/// the list.
pub fn leaves_no_line_along_a_sidewalk(def: &EventDef) -> bool {
    def.stands_on(TileType::Sidewalk)
        && def.has_a_line_to_avoid()
        && (def.reaches_the_far_lane() || def.shuts_its_sidewalk())
}

/// The scar id a mast she silenced leaves at its foot. No catalogue row answers it, so `DawnScars` places
/// nothing for it; this phase is its only reader at dawn.
pub const SILENCED_MAST: &str = "silenced_mast";

/// The id of a mast queued for day 11's task at `foot` (`EventManager::queue_a_mast()`), the same every day it
/// is planned again from its scar, and never a `MastSites` site's own id.
pub fn added_mast_id(foot: Vec2) -> String {
    format!("added-{}-{}", roundi(foot.x()), roundi(foot.y()))
}

/// **Whether a drawn row's route stays on its location's run** (`RuledLocationGround`'s
/// `keeps_routes_on_the_run`, `Location::run()`): a route that would leave its street's run is cut at the far
/// edge of the boxes at its ends (inbox #1460 in silky-lemur), and this is the one setting that holds it. The
/// rows a unit draws that move are a pacing beat (the man shouting and the chatting mother, a block's length
/// from their tile, which from a tile near a street's end runs through the box and on past it, and is cut) and
/// the alley mouse; the long routes, the dog walker's, the patrol's and the convoy's, are the director's, which
/// sends those rows ahead of her (`EventDef::is_sent_ahead()`) and draws none of them by a unit. It holds on a
/// walk whose units draw as she comes near them; a walk drawn whole keeps its routes uncut.
pub const ROUTES_STAY_ON_THE_RUN: bool = true;

/// How long she has to have been **walking** before a place the day left to her walk is sited. Far enough in
/// that a heading means something — a player who steps out of the door and turns round twice has not chosen a
/// direction for the day yet — and past `LESSON_DELAY` with room to spare, so day 3's run lesson is over before
/// the fire is put anywhere.
pub const ON_HER_WAY_AFTER: f64 = 18.0;

/// How often the walk is looked at, in seconds of walking — one cadence for both halves of the question,
/// because both are asked of the same walk and neither is worth a frame's answer.
///
/// A refusal is ordinary — there is no tile of the row's own ground on the branch ahead of her, or the one
/// there is stands in a door's clear ground or breaks another of the day's rules — and the answer is to ask
/// again a street later rather than to place it somewhere illegal. A placement already made is asked on the
/// same beat whether the walk has left it behind, which is a walk of the route tree rather than a dot product
/// and does not belong in a physics frame: a refused attempt scans her branch and judges a candidate on the
/// tiles of up to `WalkSiting::LOCATIONS_A_LOOK` locations, and doing that sixty times a second while she walks
/// into a corner is the one hitch on the beat of the day she is meant to be watching.
pub const ON_HER_WAY_LOOK: f64 = 1.0;

/// How far a body reaches from the point it is asked round.
fn body_reach_round_a_point(def: &EventDef) -> f64 {
    if def.body().stands_on_its_ground() {
        def.solid_reach()
    } else {
        def.obstructs_within()
    }
}

/// Whether nobody walks past it on its own sidewalk. One who paces a beat leaves the sidewalk again.
fn takes_a_whole_sidewalk(def: &EventDef) -> bool {
    !def.paces_a_beat() && leaves_no_line_along_a_sidewalk(def)
}
