//! Replaces `src/her_ground.gd`.

use crate::{Disc, Vec2};

/// How fast she turns with her stroller, in radians a second.
pub const TURNS_AT: f64 = 12.0;

/// How often `seconds_to_reach()` halves the time it looks in, which is no longer than she takes for her
/// stroller's length: to about two thousandths of a second.
pub const HALVINGS: i64 = 6;

/// **The ground she stands on**: her body's circle and, with a stroller, the stroller's in front of it. What a
/// vehicle's ground is measured against (`VehicleTouch`, `VehicleThere`), so that whoever asks counts the same
/// of her.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HerGround {
    at: Vec2,
    pram_at: Vec2,
    pram_radius: f64,
    /// Worked out as it is made, since a question asks for them at every place it looks at: whether she has a
    /// stroller, how far its middle is from hers, which way she faces with it, and how far she reaches
    /// (`reach()`).
    has_pram: bool,
    /// Starts as `0.0`.
    pram_off: f64,
    /// Starts as `Vec2::ZERO`.
    faces: Vec2,
    /// Starts as `tuning::PLAYER_BODY_RADIUS`.
    reach: f64,
}

impl HerGround {
    /// Her ground with no stroller: one circle, as before the escape has given it back.
    pub fn new(at: Vec2) -> Self {
        todo!()
    }

    /// Her ground at `at` with the stroller's circle of `pram_radius` px round `pram_at`.
    pub fn with_stroller(at: Vec2, pram_at: Vec2, pram_radius: f64) -> Self {
        todo!()
    }

    /// The circles of it, for who goes through them as a list, each its middle and its radius as `Vector3(x, y,
    /// radius)`.
    pub fn circles(&self) -> Vec<Disc> {
        todo!()
    }

    /// Where her own middle is.
    pub fn middle(&self) -> Vec2 {
        todo!()
    }

    /// Whether her stroller stands in front of her.
    pub fn has_stroller(&self) -> bool {
        todo!()
    }

    /// Where its middle is, `Vec2::INF` for none.
    pub fn stroller(&self) -> Vec2 {
        todo!()
    }

    pub fn stroller_radius(&self) -> f64 {
        todo!()
    }

    /// How far from her middle her ground reaches in the direction she faces, her stroller's front: as far as
    /// any part of it can be turned.
    pub fn reach(&self) -> f64 {
        todo!()
    }

    /// Whether some of her ground is within `px` px of `of`, and `beyond` more.
    pub fn is_within(&self, px: f64, of: Vec2, beyond: f64) -> bool {
        todo!()
    }

    /// All the ground she can cover where she stands, however she turns her stroller.
    pub fn turned_every_way(&self) -> Self {
        todo!()
    }

    /// The same ground with her at `at`, facing as she does.
    pub fn moved_to(&self, at: Vec2) -> Self {
        todo!()
    }

    /// **The least seconds before any of her ground is `way` px from where her middle is now, toward
    /// `toward`**, whatever she does: she starts from the `going` she has, speeds up to a run
    /// (`tuning::RUN_SPEED`) as quickly as she turns that way from it (`tuning::quickness()`, which is most as
    /// she begins to turn, so a step aside is counted no slower than it is) and turns her stroller there as she
    /// goes (`TURNS_AT`). Nothing where some of it is that far already. So somebody who faces the way her
    /// stroller would touch in is there sooner than somebody who stands along it.
    ///
    /// Where a caller has none of its own: `going` is `Vec2::ZERO`.
    pub fn seconds_to_reach(&self, way: f64, toward: Vec2, going: Vec2) -> f64 {
        todo!()
    }
}
