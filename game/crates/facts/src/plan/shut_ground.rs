//! Ground a body shuts, as discs and rectangles.
//!
//! Replaces `src/events/model/shut_ground.gd`.

use base::floats::maxf;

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
        Self {
            discs: discs.to_vec(),
            rects: rects.to_vec(),
        }
    }

    /// Ground that keeps her off nothing.
    pub fn nothing() -> Self {
        Self::new(&[], &[])
    }

    /// One disc of `radius` round `at`; nothing for a radius of 0.
    pub fn disc(at: Vec2, radius: f64) -> Self {
        if radius > 0.0 {
            Self::new(&[Disc::new(at, radius)], &[])
        } else {
            Self::nothing()
        }
    }

    /// Several, each `Vector3(x, y, radius)`.
    pub fn discs(all: &[Disc]) -> Self {
        Self::new(all, &[])
    }

    pub fn rect(ground: Rect) -> Self {
        Self::new(&[], &[ground])
    }

    pub fn is_empty(&self) -> bool {
        self.discs.is_empty() && self.rects.is_empty()
    }

    /// The discs it is made of, each `Vector3(x, y, radius)`: what a siting reads off the region's wall and doors,
    /// which are no parked vehicles.
    pub fn as_discs(&self) -> &[Disc] {
        &self.discs
    }

    /// Whether `point` is at most `reach` from it: on it for a reach of 0, and where she cannot stand for her own
    /// radius.
    pub fn is_within(&self, point: Vec2, reach: f64) -> bool {
        self.discs
            .iter()
            .any(|one| point.distance_to(one.middle) <= one.radius() + reach)
            || self.rects.iter().any(|ground| {
                point.distance_to(point.clamp(ground.position, ground.end())) <= reach
            })
    }

    /// Whether any of it lies on `other`: false where the two only touch.
    pub fn overlaps(&self, other: &ShutGround) -> bool {
        self.rects.iter().any(|ground| other.reaches_into(*ground))
            || other.rects.iter().any(|ground| self.reaches_into(*ground))
            || self.discs.iter().any(|one| {
                other.discs.iter().any(|theirs| {
                    one.middle.distance_to(theirs.middle) < one.radius() + theirs.radius()
                })
            })
    }

    /// The widest stretch of `strip`, read along `axis`, that none of it lies on, in px: how wide a way is left to
    /// somebody who comes through the strip across that axis. The whole of it where nothing lies there.
    pub fn widest_way_through(&self, strip: Rect, axis: Vec2) -> f64 {
        // What is taken of the axis, each from where to where. A place holds 32 bits, and so did the old pair.
        let mut taken: Vec<Vec2> = Vec::new();
        for ground in &self.rects {
            if ground.intersects(strip) {
                taken.push(Vec2::new(axis.dot(ground.position), axis.dot(ground.end())));
            }
        }
        for one in &self.discs {
            if disc_reaches_into(one, strip) {
                let middle = axis.dot(one.middle);
                let radius = one.radius();
                taken.push(Vec2::new(middle - radius, middle + radius));
            }
        }
        // Two that compare equal are the same pair, so their order says nothing.
        taken.sort_by(|a, b| a.x.total_cmp(&b.x).then(a.y.total_cmp(&b.y)));
        let mut free_from = axis.dot(strip.position);
        let mut widest = 0.0;
        for stretch in taken {
            widest = maxf(widest, stretch.x() - free_from);
            free_from = maxf(free_from, stretch.y());
        }
        maxf(widest, axis.dot(strip.end()) - free_from)
    }

    /// The box round everything within `reach` of it; no area where there is none.
    /// The old default of `reach`: `0.0`.
    pub fn bounds(&self, reach: f64) -> Rect {
        let discs = self.discs.iter().map(|one| {
            Rect {
                position: one.middle,
                size: Vec2::ZERO,
            }
            .grow(one.radius())
        });
        let all: Vec<Rect> = self.rects.iter().copied().chain(discs).collect();
        let Some(first) = all.first() else {
            return Rect::default();
        };
        // The first is merged with itself too, as the old loop does: its size comes out as its end less its start, which
        // in 32 bits need not be the size it was made with.
        all.iter()
            .fold(*first, |round_it, ground| round_it.merge(*ground))
            .grow(reach)
    }

    /// Every tile of `grid` whose middle is within `reach` of it, by row and then by column.
    /// The old default of `reach`: `0.0`.
    pub fn tiles_within(&self, grid: &TileGrid, reach: f64) -> Vec<Cell> {
        if self.is_empty() {
            return Vec::new();
        }
        let round_it = self.bounds(reach);
        let from = grid.tile_at(round_it.position);
        let to = grid.tile_at(round_it.end());
        let mut found = Vec::new();
        for y in from.y..=to.y {
            for x in from.x..=to.x {
                let tile = Cell::new(x, y);
                if self.is_within(grid.middle_of(tile), reach) {
                    found.push(tile);
                }
            }
        }
        found
    }

    /// The same ground `by` further on.
    pub fn moved(&self, by: Vec2) -> Self {
        if by == Vec2::ZERO {
            return self.clone();
        }
        Self {
            discs: self
                .discs
                .iter()
                .map(|one| Disc {
                    middle: one.middle + by,
                    radius: one.radius,
                })
                .collect(),
            rects: self
                .rects
                .iter()
                .map(|ground| Rect {
                    position: ground.position + by,
                    size: ground.size,
                })
                .collect(),
        }
    }

    /// Whether any of it lies on the rectangle `ground`: false where the two only touch.
    fn reaches_into(&self, ground: Rect) -> bool {
        self.rects.iter().any(|mine| mine.intersects(ground))
            || self.discs.iter().any(|one| disc_reaches_into(one, ground))
    }
}

/// Whether `one` lies on `ground`: false where the two only touch.
fn disc_reaches_into(one: &Disc, ground: Rect) -> bool {
    one.middle
        .distance_to(one.middle.clamp(ground.position, ground.end()))
        < one.radius()
}

#[cfg(test)]
mod tests;
