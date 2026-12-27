//! The day's placement rules, each a value handed what it reads. A rule refuses or it does not: none bends, and none names
//! an event. Replaces `src/events/model/street_rule.gd`; the rules stand in files of their own below.

mod ground_alone;
mod in_view;
mod notice_and_walk;
mod pacing_opening;
mod route_ground;
mod shared_ground;
mod sidewalks;
mod the_lines;

pub(crate) use ground_alone::{
    DoorClearance, FixtureGround, KeptRoad, MainRoadOpen, ParkGround, QuietGround, UnusedCalm,
};
pub(crate) use in_view::NobodyHidden;
pub(crate) use notice_and_walk::{OneNotice, WalkOpen};
pub(crate) use pacing_opening::PacingOpening;
pub(crate) use route_ground::{RouteGround, is_ground_off_the_street};
pub(crate) use shared_ground::SharedGround;
pub(crate) use sidewalks::{OneSidewalkOpen, RouteSidewalk};
pub(crate) use the_lines::{RouteLine, WayAcross};

use crate::line_ground::LineGround;
use crate::reads::{Among, Read};
use base::Cell;
use facts::CityNow;

/// One question to a rule.
pub(crate) struct Asked<'a> {
    pub(crate) city: CityNow<'a>,
    pub(crate) candidate: &'a Read,
    /// The tile the candidate was built on.
    pub(crate) tile: Cell,
    pub(crate) among: &'a Among,
    /// The free ground round her routes' boxes, which two rules ask.
    pub(crate) lines: &'a mut LineGround,
}

/// One rule of the street.
pub(crate) trait Rule {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool;
    /// Whether the answer turns on the plans it is asked among. What a rule refuses that reads none stays refused among any
    /// others.
    fn reads_the_plans(&self) -> bool {
        true
    }
}
