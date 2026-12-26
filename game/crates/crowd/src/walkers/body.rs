//! A body of the crowd, on foot or a car: its lane, its look ahead, its held step, its placements and its plan. Replaces
//! `src/crowd/lane_mover.gd` and what of `crowd_agent.gd` is no picture.

use super::lane_plan::LanePlan;
use crate::keeper::Excitement;
use crate::kind::LaneKind;
use base::{Cell, Color, Random, Rect, StreetLattice, Vec2, tuning};
use facts::MoveId;
use ports::{CrowdId, CrowdSeen, LaneBodyNow, LaneNow};

/// How far a body looks ahead, in tiles and in px: the widest street and a tile of the block beyond it, so that a look from
/// anywhere in a junction reaches the street behind it.
pub fn tiles_looked_ahead(lattice: &StreetLattice) -> u32 {
    u32::try_from(lattice.widest_street() + 1).expect("a street has a width")
}
pub fn looks_ahead(lattice: &StreetLattice) -> f64 {
    lattice.up().width_px().max(lattice.across().width_px()) + tuning::TILE_SIZE as f64
}

/// A lane that is nowhere, to be filled.
pub fn nowhere() -> LaneNow {
    LaneNow {
        place: Vec2::ZERO,
        heading: Vec2::RIGHT,
        runs_up: false,
        corridor: 0,
        lane: 0,
        direction: 1.0,
        center: 0.0,
        off_its_line: 0.0,
        speed: 60.0,
        cruise: 60.0,
        junction: None,
        turn: None,
        run_up: 0.0,
        has_just_turned_in: false,
        lookahead: 0.0,
        lookahead_tiles: 0,
        blocked_in: None,
        gap_ahead: f64::INFINITY,
        leader_speed: 0.0,
        junction_hold: f64::INFINITY,
        gate_hold: f64::INFINITY,
        hut_ahead: None,
    }
}

/// The body with its kind, which is lent the core and never this.
pub struct Body {
    core: Core,
    kind: Box<dyn LaneKind>,
}

/// All of a body but its kind: `ports::LaneBody`.
#[derive(Clone, Debug)]
struct Core {
    id: CrowdId,
    its_move: MoveId,
    draws: Random,
    lane: LaneNow,
    now: LaneBodyNow,
    seen: CrowdSeen,
    /// The color it was given, before what its dress makes of it.
    coat: Color,
    nose: f64,
    reach: f64,
    /// The tile it asked its map about last and that tile's ground, so that a place still in it is one look at a box.
    tile: Cell,
    tile_ground: Rect,
    /// The junction box ahead, its near edge, and from where to where along the lane and which way that holds.
    next_box: NextBox,
    /// What its look ahead was worked out for, `None` where it has to look anew.
    looked: Option<Looked>,
    is_held_by_a_body: bool,
    /// The junction it turned in, for as long as some of it is still inside.
    turned_in: Option<Cell>,
    /// What it still owes its last turning round, in seconds.
    turn_back_hold: f64,
    plan: LanePlan,
    asks_to_turn_round: bool,
    asks_to_be_set_down_anew: bool,
    /// No picture has shown it since its last step in one.
    is_unseen: bool,
    is_touched: bool,
    excitement: Excitement,
}

#[derive(Clone, Copy, Debug, PartialEq)]
struct NextBox {
    index: i64,
    near_edge: f64,
    from: f64,
    to: f64,
    direction: f64,
}

/// The tile, the way and the bodies of today a look was taken for.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Looked {
    at: Cell,
    runs_up: bool,
    direction: f64,
    bodies: i64,
}
