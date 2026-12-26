//! What makes a body a walker. Replaces `src/crowd/walker_strategy.gd`.

use super::curb_wait::WaitAtTheCurb;
use base::{Cell, StreetId};
use facts::GateId;

/// His answer to a hut in his way, drawn as he is set down.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum DoorAnswer {
    Held,
    Passes,
    TurnsBack,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum DoorState {
    Walking,
    Waiting,
    Inspection,
    Emerging,
}

/// Whether a precinct's whole way ahead is shut, and for where he stood and which way he went that was worked out.
#[derive(Clone, Copy, Debug, PartialEq)]
struct WayShut {
    at: Cell,
    runs_up: bool,
    direction: f64,
    is_shut: bool,
}

/// A walker: his answer at a hut and his place there, his sidestep, his yield, and the curb he comes to.
#[derive(Clone, Debug)]
pub struct Walker {
    answer: DoorAnswer,
    state: DoorState,
    hut: Option<GateId>,
    inspection_left: f64,
    refused: Option<GateId>,
    refused_street: Option<StreetId>,
    way_shut: Option<WayShut>,
    detour_left: f64,
    goes_round_a_body: bool,
    yields_by_hurrying: bool,
    yield_left: f64,
    curb: WaitAtTheCurb,
}
