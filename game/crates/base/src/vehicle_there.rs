//! Replaces `src/vehicle_there.gd`.

use crate::floats::{maxf, minf};
use crate::{
    HerGround, Rect, Touched, Vec2, VehicleFootprint, VehicleTouch, tuning, vehicle_touch,
};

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
        let core = vehicle.core_extents(heading);
        let rounding = vehicle.rounding();
        Self {
            vehicle: *vehicle,
            at,
            heading,
            angle: heading.angle(),
            half: core + Vec2::new(rounding, rounding),
            core,
            rounding,
        }
    }

    /// How long its ground is from its middle to its bumper, and how wide from its line to its side.
    pub fn half_extents(&self) -> Vec2 {
        self.half
    }

    /// How far apart its ground and hers are, less than nothing where they overlap.
    pub fn gap(&self, her: &HerGround) -> f64 {
        let least = self.gap_to(
            self.local(her.middle(), self.at),
            tuning::PLAYER_BODY_RADIUS,
        );
        if !her.has_stroller() {
            return least;
        }
        let stroller = self.local(her.stroller(), self.at);
        minf(least, self.gap_to(stroller, her.stroller_radius()))
    }

    /// Which side of it she touches; its front or side where one part of her touches that and another its back.
    ///
    /// Where a caller has none of its own: `middle` is `her.middle()`, `stroller` is `her.stroller()`.
    pub fn side_touched(&self, her: &HerGround, middle: Vec2, stroller: Vec2) -> Touched {
        let side = self.side_against(self.local(middle, self.at), tuning::PLAYER_BODY_RADIUS);
        self.side_with(side, self.at, stroller, her)
    }

    /// **Where she walks to within `VehicleTouch::SEES_HER_COME`**, going on at `going`, past the vehicle
    /// standing here, place by place: it stops her as a wall does, and she slides along its back round its
    /// corner. Her place and her stroller's for each step, one after the other, the second `Vec2::INF` for
    /// none; nothing for somebody who stands.
    pub fn where_she_walks(&self, her: &HerGround, going: Vec2) -> Vec<Vec2> {
        let mut walked = Vec::new();
        if !VehicleTouch::moves(going.length()) {
            return walked;
        }
        let mut middle = her.middle();
        let mut stroller = her.stroller();
        let has_stroller = her.has_stroller();
        let way = going.length() * vehicle_touch::SEES_HER_COME;
        let comes_to_it = !self.is_out_of_reach(her, way, 0.0);
        let circles = if !comes_to_it {
            0
        } else if has_stroller {
            2
        } else {
            1
        };
        for _step in 0..vehicle_touch::WALKS_IN_STEPS {
            let mut to = middle
                + going * (vehicle_touch::SEES_HER_COME / vehicle_touch::WALKS_IN_STEPS as f64);
            if has_stroller {
                stroller += to - middle;
            }
            middle = to;
            for circle in 0..circles {
                let (place, radius) = if circle == 1 {
                    (stroller, her.stroller_radius())
                } else {
                    (middle, tuning::PLAYER_BODY_RADIUS)
                };
                let local = self.local(place, self.at);
                let into = self.gap_to(local, radius);
                if into < 0.0 {
                    to = middle - self.straight_out(local).rotated(self.angle) * into;
                    if has_stroller {
                        stroller += to - middle;
                    }
                    middle = to;
                }
            }
            walked.push(middle);
            walked.push(stroller);
        }
        walked
    }

    /// **Whether she is, and stays for `VehicleTouch::SEES_HER_COME` `going` as she does, clear of the band its
    /// sides sweep**, however far it drives straight on or back: all of her on one side of its line, now and
    /// then, and further from it than would touch (`CLEAR_BY`). Then no place of its way along this line meets
    /// her, nor does she walk into it. The side counts: one on either side of the band has walked through it.
    pub fn stays_clear_of_its_band(&self, her: &HerGround, going: Vec2) -> bool {
        let across = self.heading.orthogonal();
        let goes = going.dot(across) * vehicle_touch::SEES_HER_COME;
        let clear = self.half.y() + vehicle_touch::TOUCHES_WITHIN + CLEAR_BY;
        let middle = (her.middle() - self.at).dot(across);
        stays_beside(middle, goes, clear + tuning::PLAYER_BODY_RADIUS)
            && (!her.has_stroller()
                || stays_beside(
                    (her.stroller() - self.at).dot(across),
                    goes,
                    clear + her.stroller_radius(),
                ))
    }

    /// **How far it drives straight on before its front or side touches her**, or `INF` for never: nothing
    /// where it does already, never for somebody behind its rear end.
    ///
    /// Where a caller has none of its own: `middle` is `her.middle()`, `stroller` is `her.stroller()`.
    pub fn straight_on_until(&self, her: &HerGround, middle: Vec2, stroller: Vec2) -> f64 {
        let least = self.until_straight_on(middle, tuning::PLAYER_BODY_RADIUS);
        if !her.has_stroller() {
            return least;
        }
        minf(
            least,
            self.until_straight_on(stroller, her.stroller_radius()),
        )
    }

    /// Whether every part of her is behind its rear end `on` px further on, which driving on takes away from
    /// her.
    ///
    /// Where a caller has none of its own: `on` is `0.0`.
    pub fn is_past(&self, her: &HerGround, on: f64) -> bool {
        let at = self.at + self.heading * on;
        self.is_behind(self.local(her.middle(), at))
            && (!her.has_stroller() || self.is_behind(self.local(her.stroller(), at)))
    }

    /// The least seconds before some of her ground touches its front or its side with it standing `on` px
    /// further on, she going at `going` now, whatever she does (`HerGround::seconds_to_reach()`): nothing where
    /// some of it does already, and `INF` where she touches its back alone. All of its ground lies beyond the
    /// line through its nearest place to her, so she is over that line before she touches any of it.
    ///
    /// Where a caller has none of its own: `going` is `Vec2::ZERO`, `on` is `0.0`.
    pub fn seconds_until_touched(&self, her: &HerGround, going: Vec2, on: f64) -> f64 {
        let at = self.at + self.heading * on;
        let local = self.local(her.middle(), at);
        let nearest = local.clamp(-self.core, self.core);
        let to_it = at + nearest.rotated(self.angle) - her.middle();
        let way = to_it.length() - self.rounding - vehicle_touch::TOUCHES_WITHIN;
        if way <= her.reach() + CLEAR_BY {
            let side = self.side_against(local, tuning::PLAYER_BODY_RADIUS);
            if self.side_with(side, at, her.stroller(), her) == Touched::Back {
                return f64::INFINITY;
            }
        }
        her.seconds_to_reach(way, to_it.normalized(), going)
    }

    /// The same for the half of it in front of its middle alone, which is where it strikes: somebody behind it
    /// is not in front of it for touching its rear.
    ///
    /// Where a caller has none of its own: `going` is `Vec2::ZERO`, `on` is `0.0`.
    pub fn seconds_until_in_front(&self, her: &HerGround, going: Vec2, on: f64) -> f64 {
        let at = self.at + self.heading * on;
        let local = self.local(her.middle(), at);
        let nearest = local.clamp(Vec2::new(0.0, -self.core.y()), self.core);
        let to_it = at + nearest.rotated(self.angle) - her.middle();
        let way = to_it.length() - self.rounding - vehicle_touch::TOUCHES_WITHIN;
        her.seconds_to_reach(way, to_it.normalized(), going)
    }

    /// The px between its side's way and her ground, whichever way she turns her stroller: nothing where some
    /// turn of hers would touch what it drives over.
    pub fn clear_beside(&self, her: &HerGround) -> f64 {
        let off = (her.middle() - self.at)
            .dot(self.heading.orthogonal())
            .abs();
        maxf(
            0.0,
            off - self.half.y() - her.reach() - vehicle_touch::TOUCHES_WITHIN,
        )
    }

    /// Whether she is so far from it that no way of `way` px brings it within `within` px of her, whichever way
    /// it turns.
    pub fn is_out_of_reach(&self, her: &HerGround, way: f64, within: f64) -> bool {
        !her.is_within(way + self.vehicle.reach(), self.at, within)
    }

    /// **Between which two places of the next `length` px straight on its ground is over `ground`**, in px from
    /// here; the second is below the first where it never is (`NOWHERE`).
    pub fn over(&self, ground: Rect, length: f64) -> Vec2 {
        let along = self.heading.abs();
        let reaches = Vec2::new(
            along.x() * self.half.x() + along.y() * self.half.y(),
            along.y() * self.half.x() + along.x() * self.half.y(),
        );
        if length == 0.0 {
            let grown = Rect::at(ground.position - reaches, ground.size + reaches * 2.0);
            return if grown.has_point(self.at) {
                Vec2::ZERO
            } else {
                NOWHERE
            };
        }
        let mut enters = 0.0;
        let mut leaves = length;
        let spans = [
            (
                ground.position.x() - reaches.x(),
                ground.end().x() + reaches.x(),
                self.at.x(),
                self.heading.x(),
            ),
            (
                ground.position.y() - reaches.y(),
                ground.end().y() + reaches.y(),
                self.at.y(),
                self.heading.y(),
            ),
        ];
        for (low, high, at, heading) in spans {
            if heading.abs() < 0.001 {
                if at <= low || at >= high {
                    return NOWHERE;
                }
            } else {
                let one = (low - at) / heading;
                let other = (high - at) / heading;
                enters = maxf(enters, minf(one, other));
                leaves = minf(leaves, maxf(one, other));
            }
        }
        Vec2::new(enters, leaves)
    }

    /// `place` seen from its middle with that at `at`, along its heading and across it.
    fn local(&self, place: Vec2, at: Vec2) -> Vec2 {
        (place - at).rotated(-self.angle)
    }

    /// The side a part of her touches with the stroller's counted in: `side` is her body's.
    fn side_with(&self, side: Touched, at: Vec2, stroller: Vec2, her: &HerGround) -> Touched {
        if side == Touched::FrontOrSide || !her.has_stroller() {
            return side;
        }
        side.max(self.side_against(self.local(stroller, at), her.stroller_radius()))
    }

    fn side_against(&self, local: Vec2, radius: f64) -> Touched {
        if self.gap_to(local, radius) > vehicle_touch::TOUCHES_WITHIN {
            return Touched::None;
        }
        if self.is_behind(local) {
            Touched::Back
        } else {
            Touched::FrontOrSide
        }
    }

    /// [`Self::straight_on_until`] of one circle of hers.
    fn until_straight_on(&self, circle: Vec2, radius: f64) -> f64 {
        let local = self.local(circle, self.at);
        let reach = self.rounding + radius + vehicle_touch::TOUCHES_WITHIN;
        let beside = maxf(0.0, local.y().abs() - self.core.y());
        if beside > reach || self.is_behind(local) {
            return f64::INFINITY;
        }
        let round_of_it = (reach * reach - beside * beside).sqrt();
        if local.x() < -self.core.x() - round_of_it {
            f64::INFINITY
        } else {
            maxf(0.0, local.x() - self.core.x() - round_of_it)
        }
    }

    /// How far a circle of hers is from its ground, less than nothing where they overlap.
    fn gap_to(&self, local: Vec2, radius: f64) -> f64 {
        let beyond = local.abs() - self.core;
        let outside = beyond.max(Vec2::ZERO).length();
        let off = if outside > 0.0 {
            outside
        } else {
            minf(0.0, maxf(beyond.x(), beyond.y()))
        };
        off - self.rounding - radius
    }

    /// The way out of it from `local`, the shortest.
    fn straight_out(&self, local: Vec2) -> Vec2 {
        let away = local - local.clamp(-self.core, self.core);
        if away != Vec2::ZERO {
            return away.normalized();
        }
        let left = self.core - local.abs();
        if left.y() <= left.x() {
            Vec2::new(0.0, if local.y() >= 0.0 { 1.0 } else { -1.0 })
        } else {
            Vec2::new(if local.x() >= 0.0 { 1.0 } else { -1.0 }, 0.0)
        }
    }

    fn is_behind(&self, local: Vec2) -> bool {
        local.x() < -self.core.x() - self.rounding
    }
}

/// Whether what is `off` from a line and goes `goes` across it stays further than `clear` from it on one side.
fn stays_beside(off: f64, goes: f64, clear: f64) -> bool {
    minf(off, off + goes) > clear || maxf(off, off + goes) < -clear
}

#[cfg(test)]
mod tests;
