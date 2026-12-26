//! Replaces `src/events/data/sidewalk_stance.gd`.

use crate::EventDef;
use base::{StreetSection, tuning};

/// How wide she is, and so the narrowest strip she fits through.
pub const HER_WIDTH: f64 = 2.0 * tuning::PLAYER_BODY_RADIUS;

/// The widest strip that shuts her out, in whole px: what the backing truck leaves at its nose.
pub const BEHIND_PX: f64 = HER_WIDTH - 1.0;

/// What a parked vehicle leaves free in front of it, down the screen, on a street running across: of the upper
/// sidewalk toward the curb, and of the lower one toward the houses, whose roof reaches over their edge of it.
/// A vehicle of any depth keeps the strip, and not a distance from the middle; the moving van's middle is then
/// 12 px below its sidewalk's on the upper one and 6 px on the lower one, where the player placed it (inbox
/// #2554 in fluffy-koala).
pub const CLEAR_OF_THE_CURB_PX: f64 = 6.5;

pub const CLEAR_OF_THE_ROOF_PX: f64 = 12.5;

/// **Where a body stands across its sidewalk and what it leaves free on either side**: the one function of the
/// row, the street and the side of it, so the place a body stands (`BodyStance`), whether the row is a wall
/// (`EventScheduler::role_for()`), the room kept round her where she is put down
/// (`EventScheduler::clearance_around_her()`), the row's own check on load (`EventDef::validate()`) and the
/// lanes the crowd's walkers keep off beside a body (`lanes_she_cannot_pass()`) cannot disagree.
///
/// **A parked vehicle** (`EventDef::Pavement::Parked`):
///
/// - **on a street running up the screen** the middle of the body is on the middle of its sidewalk;
/// - **on one running across** it stands low on its sidewalk, `CLEAR_OF_THE_CURB_PX` free in front of it on the
///   upper one and `CLEAR_OF_THE_ROOF_PX` on the lower one (inbox #2554 in fluffy-koala), and the rest behind
///   it, up the screen, which its drawn body hides and its solid one takes (`hidden_behind()`);
/// - **never into a house behind it**: where that strip does not fit in front, none lies behind, and a body
///   deeper than its sidewalk is centered on it.
///
/// **What backs into a building** (`AGAINST_THE_BUILDING`) stands on the middle of the tile along the houses,
/// and no further back than leaves `BEHIND_PX` at its nose, so on a wide sidewalk less of it is in the wall.
/// **A row that leaves her a lane on purpose** (`EventDef::leaves_a_lane()`: the food cart at the curb, the
/// poster crew at the wall) stands on the middle of the tile it wants, and any other body that stands still
/// (`ANY`) on the middle of its sidewalk.
///
/// Numbers alone, in px from the street's low edge (west or north): which ground is a sidewalk today is the
/// map's answer.
#[derive(Clone, Debug)]
pub struct SidewalkStance {
    middle: f64,
    free_low: f64,
    free_high: f64,
    /// The strip up the screen from a parked vehicle on a street running across, which its drawn body hides and
    /// its solid one takes (`hidden_behind()`). Starts as `0.0`.
    hidden_behind: f64,
    moved: f64,
    lanes_shut: Vec<i64>,
}

impl SidewalkStance {
    /// Where a caller has none of its own: `is_solid_behind` is `false`.
    pub fn new(
        middle: f64,
        half: f64,
        low_edge: f64,
        street: &StreetSection,
        tile_middle: f64,
        is_solid_behind: bool,
    ) -> Self {
        todo!()
    }

    /// How a body of `row` placed on the sidewalk tile at `offset` across `street` stands.
    pub fn of(row: &EventDef, street: &StreetSection, offset: i64) -> Self {
        todo!()
    }

    /// **How a body of `row` whose middle stands `middle` px into `street` stands across the sidewalk of the
    /// tile at `offset`**, wherever across it that is: what a body already stood on its street leaves
    /// (`BodyStance::lanes_beside_it_she_cannot_pass()`), read with the numbers `of()` reads where it puts one.
    pub fn standing_at(row: &EventDef, street: &StreetSection, offset: i64, middle: f64) -> Self {
        todo!()
    }

    /// **Every way a body of `row` may stand on a sidewalk of its streets**: on both directions of street and
    /// both sidewalks, from each tile across them the row may be placed on.
    pub fn every_one_of(row: &EventDef) -> Vec<SidewalkStance> {
        todo!()
    }

    /// **Why a body of `row` may not stand on a sidewalk as it would**, in words, or `""` where it may: what
    /// `EventDef::validate()` refuses a row on as it loads, on both kinds of street and both sidewalks. A body
    /// she cannot walk through either says it leaves her a lane (`EventDef::leaves_a_lane()`) and leaves one
    /// she fits through, or shuts the sidewalk. **A person is asked less**: one stands in the middle of his
    /// sidewalk and may leave her a strip on either side where his noise is what shuts it
    /// (`EventDef::reaches_the_far_lane()`, the man with the leaf blower).
    pub fn refusal_of(row: &EventDef) -> String {
        todo!()
    }

    /// Where the middle of the body is, in px from the street's low edge.
    pub fn middle_px(&self) -> f64 {
        self.middle
    }

    /// How much is free between the body and the low edge of its sidewalk, the one up the screen or to the
    /// left, in px; under zero where the body reaches past it.
    pub fn free_low(&self) -> f64 {
        self.free_low
    }

    /// The same toward the high edge, down the screen or to the right.
    pub fn free_high(&self) -> f64 {
        self.free_high
    }

    /// The wider of the two strips the body leaves, in px.
    pub fn widest_free(&self) -> f64 {
        todo!()
    }

    /// Whether she fits past the body on neither side.
    pub fn shuts_the_sidewalk(&self) -> bool {
        todo!()
    }

    /// **The lanes of its sidewalk whose line lies in a strip it leaves free that is narrower than she is**, as
    /// offsets across the street: lanes the crowd's walkers keep off beside it, so that they turn round where
    /// she has to. A lane whose line the body covers is not among them, since that is the body's own ground
    /// (`GroundShape::tiles_under()`). On a street running across, a parked vehicle's solid body takes all that
    /// is up the screen of it (`hidden_behind()`), and the lane in that strip is shut: the one along the houses
    /// on the upper sidewalk, the one at the curb on the lower. A body that leaves a lane she fits through
    /// (`EventDef::leaves_a_lane()`) shuts none.
    pub fn lanes_she_cannot_pass(&self) -> Vec<i64> {
        self.lanes_shut.clone()
    }

    /// **How far up the screen its solid body reaches past its footprint**: on a street running across, all a
    /// parked vehicle leaves behind it, to the wall on the upper sidewalk and to the curb on the lower one,
    /// since its drawn body hides that strip and nobody is to squeeze through where nothing shows a way. 0 for
    /// every other body.
    pub fn hidden_behind(&self) -> f64 {
        self.hidden_behind
    }

    /// How far the body stands from the middle of the tile it was placed on, in px.
    pub fn moved_px(&self) -> f64 {
        self.moved
    }
}
