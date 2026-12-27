//! What a car does to the line somebody walks over a road on: when it comes over it, whether it can stand before it, and
//! when it is past. Replaces `src/crowd/car_over_a_line.gd`. The walkers' gap and the car's courtesy are reckoned from this
//! one answer, so that never both go or both stand.

use super::on_the_street::{CarOnTheStreet, TheStreets, coordinate};
use super::turn::CarTurn;
use base::floats::{maxf, minf};
use base::{Vec2, VehicleFootprint};
use ports::WalkOver;

/// The room somebody has beside a car's strip, and that it leaves short of his line.
const BESIDE: f64 = 10.0;
pub const ROOM: f64 = 14.0;
/// How far a car that turns swings out over its strip.
const SWINGS_OUT: f64 = 6.0;
const HAIR: f64 = 2.0;
/// px of an arc from one place that is asked to the next.
const EVERY: f64 = 6.0;

/// What [`CarOverALine::look`] found of one car and one line.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CarOverALine {
    /// px to the line from the car's middle, along its way, and where across the walker's way it comes over it.
    pub distance: f64,
    pub across: f64,
    /// Half of the strip the car takes, and half its own length.
    pub half_strip: f64,
    pub half_long: f64,
    /// px until its tail is past the line.
    pub until_past: f64,
    pub swings_away: bool,
}

impl CarOverALine {
    /// `None` for a car that does not come over the line at all.
    pub fn look(car: &CarOnTheStreet, over: &WalkOver, streets: &TheStreets) -> Option<Self> {
        let (now, turn) = (&car.now, car.turn.as_ref());
        let up = over.road_runs_up;
        let road = i64::from(over.road);
        let is_on_the_road = now.street_runs_up == up && now.corridor == road;
        if turn.is_none() && !is_on_the_road {
            return None;
        }
        let its = &streets.car;
        let mut found = Self {
            distance: f64::INFINITY,
            across: 0.0,
            half_strip: its.half_width(up) + BESIDE,
            half_long: its.half_length(up),
            until_past: 0.0,
            swings_away: false,
        };
        if let Some(turn) = turn
            && turn.is_about_face()
            && turn.exit().corridor == road
            && turn.exit().runs_up == up
            && let Some(round) = found.turns_round_over_it(car, over, turn)
        {
            return Some(round);
        }
        // On the road it is on, straight up to its turn: one that turns round comes over the line there first, and again
        // after it.
        if is_on_the_road {
            found.distance = (over.line - car.along()) * now.direction;
            found.across = coordinate(now.place, !up);
            if found.distance > -found.half_long - ROOM {
                if !now.is_in_the_arc {
                    if turn.is_none() {
                        return Some(found);
                    }
                    if found.distance <= now.run_up + found.half_long {
                        found.half_strip += SWINGS_OUT;
                        return Some(found);
                    }
                } else if found.distance <= found.half_long {
                    // It swings away from that road, and its tail is over his line still.
                    found.half_strip = reach_across(its, now.heading, up);
                    found.swings_away = true;
                    return Some(found);
                }
            }
        }
        let turn = turn.filter(|turn| turn.exit().runs_up == up && turn.exit().corridor == road)?;
        let lands = turn.lands_at();
        let exit = turn.exit().direction;
        let mut from = coordinate(lands, up);
        if let Some(junction) = turn.junction() {
            if junction != over.junction {
                return None;
            }
            let index = if up { junction.y } else { junction.x };
            let crossing = streets.lattice.cross_streets(up);
            from = crossing.middle_px(i64::from(index));
        }
        if (over.line - from) * exit <= 0.0 {
            return None;
        }
        let on = if now.is_in_the_arc { 0.0 } else { now.run_up };
        found.distance = on + found.until_it_touches(its, turn, over.line, lands) + found.half_long;
        found.across = coordinate(lands, !up);
        found.half_strip += SWINGS_OUT;
        if now.is_in_the_arc {
            // On its arc it takes the ground it swings over too.
            let stands = coordinate(now.place, !up);
            let reach = reach_across(its, now.heading, up);
            let low = minf(found.across - found.half_strip, stands - reach);
            let high = maxf(found.across + found.half_strip, stands + reach);
            found.across = (low + high) * 0.5;
            found.half_strip = (high - low) * 0.5;
        }
        Some(found)
    }
    /// px of the rest of its arc and of the lane after it until its front is at `line`.
    fn until_it_touches(
        &self,
        its: &VehicleFootprint,
        turn: &CarTurn,
        line: f64,
        lands: Vec2,
    ) -> f64 {
        let (up, exit) = (turn.exit().runs_up, turn.exit().direction);
        let (from, length) = (turn.travelled(), turn.length());
        let mut on = from;
        while on < length {
            let heading = turn.heading_at(on);
            let seen = its.half_extents(heading);
            let ahead = seen.x() * coordinate(heading, up).abs()
                + seen.y() * coordinate(heading, !up).abs();
            if (line - coordinate(turn.point_at(on), up)) * exit < ahead {
                return if on > from { on - from } else { -HAIR };
            }
            on += EVERY;
        }
        length - from + (line - coordinate(lands, up)) * exit - self.half_long
    }
    /// A car that turns back on this road takes the line twice, and all of the ground between its two lanes.
    fn turns_round_over_it(
        mut self,
        car: &CarOnTheStreet,
        over: &WalkOver,
        turn: &CarTurn,
    ) -> Option<Self> {
        let up = over.road_runs_up;
        let now = &car.now;
        let goes = now.direction;
        let length = turn.length();
        let furthest = turn.point_at(length * 0.5);
        let lands = turn.lands_at();
        if (over.line - turn.entry_along()) * goes < 0.0
            || (over.line - coordinate(furthest, up)) * goes > self.half_long
        {
            return None;
        }
        self.distance = (over.line - coordinate(now.place, up)) * goes;
        if now.is_in_the_arc {
            self.distance = maxf(0.0, self.distance);
        }
        let run_up = if now.is_in_the_arc { 0.0 } else { now.run_up };
        self.until_past = length - turn.travelled() + run_up - self.distance;
        let begins = coordinate(turn.point_at(0.0), !up);
        let ends = coordinate(lands, !up);
        self.across = (begins + ends) * 0.5;
        self.half_strip += (begins - ends).abs() * 0.5;
        Some(self)
    }
    /// px it has before it stands short of the line; and until it is clear of it.
    pub fn room(&self) -> f64 {
        self.distance - self.half_long - ROOM
    }
    pub fn clears(&self) -> f64 {
        self.distance + self.until_past + self.half_long + ROOM
    }
    pub fn is_on_it(&self) -> bool {
        self.distance < self.half_long
    }
    /// Half of what its own body takes of the strip.
    pub fn half_body(&self) -> f64 {
        self.half_strip - BESIDE + HAIR
    }
}

fn reach_across(its: &VehicleFootprint, heading: Vec2, up: bool) -> f64 {
    let seen = its.half_extents(heading);
    seen.x() * coordinate(heading, !up).abs() + seen.y() * coordinate(heading, up).abs() + BESIDE
}

/// How far ahead of him `across` is, along his way over the road.
pub fn ahead_to(over: &WalkOver, across: f64) -> f64 {
    let (at, goes) = if over.road_runs_up {
        (over.place.x(), over.going.x())
    } else {
        (over.place.y(), over.going.y())
    };
    (across - at) * goes
}

#[cfg(test)]
mod tests;
