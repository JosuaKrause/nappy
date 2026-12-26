//! Replaces `src/vehicle_there.gd`.

use crate::{HerGround, Rect, Touched, Vec2, VehicleFootprint};

/// What `over()` answers for a stretch that never is.
pub const NOWHERE: Vec2 = Vec2::new(0.0, -1.0);

/// How much further off than touching she has to be to count as clear of it without a closer look, in px: her
/// place after ten steps is ten sums, each rounded as a place in the city is, so she can be a hundredth of a px
/// from where one sum has her.
pub const CLEAR_BY: f64 = 0.05;

/// **A vehicle at a place, facing a heading, and her**: which part of it she is against, how soon she could be
/// against it, where she walks past it, how far it drives straight on before it is against her, and when it is
/// past. What a way is asked by, stretch by stretch (`DrivenWay::Piece::there()`), and `VehicleTouch::there()`
/// for whoever asks of one place.
///
/// **Its ground as seen, its half and its angle are worked out as it is made**, and nothing of her is kept, so
/// the same one is asked of her again and again. It knows neither the stretch it is on nor the way: what a
/// stretch is asked further along takes `on`, the px further along the heading, and its ground is the same
/// there.
///
/// Only the ground counts, hers whole (`HerGround`), so somebody a vehicle's picture hides, as a house does,
/// does not touch it. **The back is the rear end alone**: a part of her is at the back while its middle is
/// behind the vehicle's rear end, and beside the vehicle anywhere further forward, level with a rear wheel
/// included.
///
/// `local` in here is a place seen from its middle, along its heading and across it.
///
/// What is asked of her where she walks to takes her place and her stroller's, two of `where_she_walks()`'s;
/// they are where she is unless told.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct VehicleThere {
    vehicle: VehicleFootprint,
    at: Vec2,
    heading: Vec2,
    angle: f64,
    /// Its ground from its middle to its front and its side, and the part of it inside its rounding.
    half: Vec2,
    core: Vec2,
    rounding: f64,
}

impl VehicleThere {
    pub fn new(vehicle: &VehicleFootprint, at: Vec2, heading: Vec2) -> Self {
        todo!()
    }

    /// How long its ground is from its middle to its bumper, and how wide from its line to its side.
    pub fn half_extents(&self) -> Vec2 {
        todo!()
    }

    /// How far apart its ground and hers are, less than nothing where they overlap.
    pub fn gap(&self, her: &HerGround) -> f64 {
        todo!()
    }

    /// Which side of it she touches; its front or side where one part of her touches that and another its back.
    ///
    /// Where a caller has none of its own: `middle` is `her.middle()`, `stroller` is `her.stroller()`.
    pub fn side_touched(&self, her: &HerGround, middle: Vec2, stroller: Vec2) -> Touched {
        todo!()
    }

    /// **Where she walks to within `VehicleTouch::SEES_HER_COME`**, going on at `going`, past the vehicle
    /// standing here, place by place: it stops her as a wall does, and she slides along its back round its
    /// corner. Her place and her stroller's for each step, one after the other, the second `Vec2::INF` for
    /// none; nothing for somebody who stands.
    pub fn where_she_walks(&self, her: &HerGround, going: Vec2) -> Vec<Vec2> {
        todo!()
    }

    /// **Whether she is, and stays for `VehicleTouch::SEES_HER_COME` `going` as she does, clear of the band its
    /// sides sweep**, however far it drives straight on or back: all of her on one side of its line, now and
    /// then, and further from it than would touch (`CLEAR_BY`). Then no place of its way along this line meets
    /// her, nor does she walk into it. The side counts: one on either side of the band has walked through it.
    pub fn stays_clear_of_its_band(&self, her: &HerGround, going: Vec2) -> bool {
        todo!()
    }

    /// **How far it drives straight on before its front or side touches her**, or `INF` for never: nothing
    /// where it does already, never for somebody behind its rear end.
    ///
    /// Where a caller has none of its own: `middle` is `her.middle()`, `stroller` is `her.stroller()`.
    pub fn straight_on_until(&self, her: &HerGround, middle: Vec2, stroller: Vec2) -> f64 {
        todo!()
    }

    /// Whether every part of her is behind its rear end `on` px further on, which driving on takes away from
    /// her.
    ///
    /// Where a caller has none of its own: `on` is `0.0`.
    pub fn is_past(&self, her: &HerGround, on: f64) -> bool {
        todo!()
    }

    /// The least seconds before some of her ground touches its front or its side with it standing `on` px
    /// further on, she going at `going` now, whatever she does (`HerGround::seconds_to_reach()`): nothing where
    /// some of it does already, and `INF` where she touches its back alone. All of its ground lies beyond the
    /// line through its nearest place to her, so she is over that line before she touches any of it.
    ///
    /// Where a caller has none of its own: `going` is `Vec2::ZERO`, `on` is `0.0`.
    pub fn seconds_until_touched(&self, her: &HerGround, going: Vec2, on: f64) -> f64 {
        todo!()
    }

    /// The same for the half of it in front of its middle alone, which is where it strikes: somebody behind it
    /// is not in front of it for touching its rear.
    ///
    /// Where a caller has none of its own: `going` is `Vec2::ZERO`, `on` is `0.0`.
    pub fn seconds_until_in_front(&self, her: &HerGround, going: Vec2, on: f64) -> f64 {
        todo!()
    }

    /// The px between its side's way and her ground, whichever way she turns her stroller: nothing where some
    /// turn of hers would touch what it drives over.
    pub fn clear_beside(&self, her: &HerGround) -> f64 {
        todo!()
    }

    /// Whether she is so far from it that no way of `way` px brings it within `within` px of her, whichever way
    /// it turns.
    pub fn is_out_of_reach(&self, her: &HerGround, way: f64, within: f64) -> bool {
        todo!()
    }

    /// **Between which two places of the next `length` px straight on its ground is over `ground`**, in px from
    /// here; the second is below the first where it never is (`NOWHERE`).
    pub fn over(&self, ground: Rect, length: f64) -> Vec2 {
        todo!()
    }
}
