//! Ground a body shuts, as discs and rectangles.
//!
//! Replaces `src/events/model/shut_ground.gd`.

use crate::below::*;

/// The ground a planned body keeps her off, as the day's rules read it: how far a point is from it. A plan answers
/// its own (`EventPlan.shut_ground()`), and every rule that reads a body asks this value, so none keeps a reading
/// of its own.
#[derive(Clone, Debug, PartialEq)]
pub struct ShutGround {
    discs: Vec<Disc>,
    rects: Vec<Rect>,
}

impl ShutGround {
    pub fn new(discs: &[Disc], rects: &[Rect]) -> Self {
        todo!()
    }

    /// Ground that keeps her off nothing.
    pub fn nothing() -> Self {
        todo!()
    }

    /// One disc of `radius` round `at`; nothing for a radius of 0.
    pub fn disc(at: Vec2, radius: f64) -> Self {
        todo!()
    }

    /// Several, each `Vector3(x, y, radius)`.
    pub fn discs(all: &[Disc]) -> Self {
        todo!()
    }

    pub fn rect(ground: Rect) -> Self {
        todo!()
    }

    pub fn is_empty(&self) -> bool {
        todo!()
    }

    /// The discs it is made of, each `Vector3(x, y, radius)`: what a siting reads off the region's wall and doors,
    /// which are no parked vehicles.
    pub fn as_discs(&self) -> &[Disc] {
        todo!()
    }

    /// Whether `point` is at most `reach` from it: on it for a reach of 0, and where she cannot stand for her own
    /// radius.
    pub fn is_within(&self, point: Vec2, reach: f64) -> bool {
        todo!()
    }

    /// Whether any of it lies on `other`: false where the two only touch.
    pub fn overlaps(&self, other: &ShutGround) -> bool {
        todo!()
    }

    /// The widest stretch of `strip`, read along `axis`, that none of it lies on, in px: how wide a way is left to
    /// somebody who comes through the strip across that axis. The whole of it where nothing lies there.
    pub fn widest_way_through(&self, strip: Rect, axis: Vec2) -> f64 {
        todo!()
    }

    /// The box round everything within `reach` of it; no area where there is none.
    /// The old default of `reach`: `0.0`.
    pub fn bounds(&self, reach: f64) -> Rect {
        todo!()
    }

    /// Every tile of `grid` whose middle is within `reach` of it, by row and then by column.
    /// The old default of `reach`: `0.0`.
    pub fn tiles_within(&self, grid: &TileGrid, reach: f64) -> Vec<Cell> {
        todo!()
    }

    /// The same ground `by` further on.
    pub fn moved(&self, by: Vec2) -> Self {
        todo!()
    }
}
