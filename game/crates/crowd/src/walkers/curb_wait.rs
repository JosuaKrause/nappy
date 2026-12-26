//! Somebody on foot at a curb: whether he waits, where he stands, when he sets out. Replaces
//! `src/crowd/wait_at_the_curb.gd`.

use super::curb_ground::CurbGrounds;
use ports::{Curb, CurbPlace, WalkerId};
use std::rc::Rc;

/// What a walker knows of the curb he comes to. His place there and his being on the road are kept by `ports::CurbLines`
/// and `ports::Traffic` under his number, so every way out gives both back.
#[derive(Clone, Debug)]
pub struct WaitAtTheCurb {
    who: WalkerId,
    grounds: Rc<CurbGrounds>,
    /// He stands for a red light; how far beside the line of his file he stands; and which of six steps he looks on.
    heeds: bool,
    apart: f64,
    looks: u32,
    /// The road before him, and since when he has waited for it with the light his, `None` before he has.
    road: Option<i64>,
    runs_up: bool,
    has_waited: Option<f64>,
    is_a_road: bool,
    asked_at: Option<(i64, i64, i64, bool)>,
    asks_in: u32,
    is_at_it: bool,
    curb: Option<Curb>,
    place: Option<CurbPlace>,
    stands: bool,
    has_set_out: bool,
    steers: bool,
    has_settled: bool,
    turns: bool,
    line: f64,
    keeps_line: bool,
    aside_at: f64,
    aside_left: f64,
    goes: f64,
}
