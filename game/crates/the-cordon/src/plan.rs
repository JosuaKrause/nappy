//! The plan of the round, made once at the first step: the last gap, which way round each taper works to it from the
//! side opposite, where they come from out of sight, who is walked out, and when the gap is to close.
//!
//! Replaces the gap, the setting out and the timing of `src/resistance/park_cordon.gd`.

use crate::cordon::ParkCordon;
use crate::line::{into, outside};
use crate::officer::{Job, Officer, SPEED};
use crate::walks::{OUTSIDE_SEARCH, Read, length_of};
use base::floats::{ceili, fposmod, maxf};
use base::{Cell, Vec2, tuning, words};
use ports::{AroundHer, DaysPlans, ParkFolk};

/// The last gap closes at the soonest this long after the touch.
pub(crate) const CLOSING_SECONDS: f64 = 12.0;
/// The fastest the cordon is taped: a stretch in no less than this.
pub(crate) const STRETCH_MIN: f64 = 0.3;
/// How long, beyond the walk to the gap, the first officer is in her view before the gap closes.
const WARNING: f64 = 2.0;
/// How far apart the two tapers walk in.
pub(crate) const TAPER_SPACING: f64 = 18.0;
/// The steps a search for an out-of-sight place along a sidewalk takes at most each way.
const SEARCH_STEPS: i32 = 80;
const SEARCH_STEP: f64 = tuning::TILE_SIZE as f64 * 0.5;
/// The step along a planned walk at which an officer is asked whether he is in view.
const SIGHT_STEP: f64 = 4.0;
/// How far her shape reaches from her middle, and so how near a stretch's line she may be before its officer waits:
/// the pram's circle out along her facing, half the tape's depth and a margin.
pub(crate) const HER_REACH: f64 =
    tuning::PLAYER_BODY_RADIUS + base::her_numbers::PRAM_BODY_RADIUS + TAPE_DEPTH * 0.5 + 2.0;
/// The same for one of the park's people or an officer walking them out.
pub(crate) const WALKER_REACH: f64 = tuning::PLAYER_BODY_RADIUS + TAPE_DEPTH * 0.5 + 2.0;
/// How deep a taped stretch's body is, across the line.
pub(crate) const TAPE_DEPTH: f64 = 8.0;

impl ParkCordon {
    /// The point a step on from `at` going `outward`: the size of the first tile beyond the park on that side.
    fn a_tile_out(&self, read: &Read<'_>, at: Vec2, outward: Cell) -> Vec2 {
        at + outward.to_vec2() * read.world.grid().size_beyond(self.park, outward)
    }

    /// The edge tile the way out crosses the line on at a gap's point.
    pub(crate) fn crossing_tile(&self, read: &Read<'_>, point: Vec2) -> Cell {
        into(self.park, read.world.world_to_tile(point))
    }

    /// Whether `point` stands clear of everything the day put down that bounds or bites.
    fn clear_of_the_day(&self, plans: &dyn DaysPlans, point: Vec2) -> bool {
        plans.ids().iter().all(|&id| {
            let plan = plans.plan(id);
            let reach = plan.clearance(HER_REACH);
            reach <= 0.0
                || plans.today(id).is_spent()
                || !plan.is_placed()
                || self.area.has_point(plan.placed_at())
                || point.distance_to(plans.today(id).where_it_stands_now(plan)) >= reach
        })
    }

    /// **Which stretch the last gap is**, checked before it is accepted: of those whose outside ground reaches home with
    /// the park's ground shut, the way out's own tile included, and whose outside stands clear of every body and field,
    /// the nearest her. Where none qualifies, one that reaches home before one that only stands clear.
    fn choose_the_gap(&mut self, around: &AroundHer<'_>, her: Vec2) -> usize {
        let read = self.read(around);
        let plans: &dyn DaysPlans = &*around.on.plans;
        let mut kept = std::mem::take(&mut self.kept);
        let field = kept.outside(read.city, self.park, &self.blocked);
        let reaches_beyond =
            |tile: Cell| read.world.in_bounds(tile) && read.city.map.reaches(field, tile);
        let (mut best, mut best_rank, mut best_distance) = (None, 3, f64::INFINITY);
        for k in self.line.candidates_nearest_first(her) {
            let point = self.line.gap_point(k);
            let outward = self.line.stretches[k].outward;
            let mut reaches = reaches_beyond(self.crossing_tile(&read, point) + outward);
            let mut clear = true;
            for s in self.line.gap_of(k) {
                let stretch = &self.line.stretches[s];
                reaches = reaches
                    && stretch
                        .tiles
                        .iter()
                        .any(|&tile| reaches_beyond(tile + stretch.outward));
                let middle = (stretch.a + stretch.b) * 0.5;
                clear = clear
                    && self
                        .clear_of_the_day(plans, self.a_tile_out(&read, middle, stretch.outward));
            }
            let rank = i32::from(!reaches) * 2 + i32::from(!clear);
            let distance = her.distance_to(point);
            if rank < best_rank || (rank == best_rank && distance < best_distance) {
                (best, best_rank, best_distance) = (Some(k), rank, distance);
            }
            // Nearest first, so no candidate after the first that reaches home and stands clear ranks better.
            if rank == 0 {
                break;
            }
        }
        if let Some(best) = best {
            let other_calm_reached = read.city.reaches_calm_outside(field, self.park);
            if best_rank > 0 {
                self.notes.push(format!(
                    "no stretch of the park's edge opens onto ground that reaches home clear of the day's events: the \
                     last gap is the best of them (reaches home: {}, clear of bodies and fields: {})",
                    best_rank < 2,
                    best_rank % 2 == 0
                ));
            }
            if !other_calm_reached {
                self.notes.push(
                    "with the park cordoned off, no other calm ground is reached from home"
                        .to_string(),
                );
            }
            self.kept = kept;
            return best;
        }
        self.kept = kept;
        0
    }

    /// Where an officer comes from: out from `door` across the sidewalk by a tile, then along it, the nearer of the two
    /// ways, to the first place none of him would be seen and he may stand. The place, the way from the sidewalk point
    /// to it, and that point.
    fn spawn_out_of_sight(&self, read: &Read<'_>, door: Vec2, outward: Cell) -> (Vec2, Vec2, Vec2) {
        let kerb = self.a_tile_out(read, door, outward);
        let along = Vec2::new(f64::from(outward.y.abs()), f64::from(outward.x.abs()));
        let (mut best, mut best_steps, mut best_way) = (Vec2::INF, SEARCH_STEPS + 1, along);
        for way in [along, -along] {
            for step in 1..=SEARCH_STEPS {
                let at = kerb + way * SEARCH_STEP * f64::from(step);
                if !read.stands(read.world.world_to_tile(at), self.park) || read.seen(at) {
                    continue;
                }
                if step < best_steps {
                    (best, best_steps, best_way) = (at, step, way);
                }
                break;
            }
        }
        if best == Vec2::INF {
            best = kerb + along * SEARCH_STEP * f64::from(SEARCH_STEPS);
        }
        (best, best_way, kerb)
    }

    /// The first step: the gap, the two tapers placed out of sight, the way out, the escorts and the park's people, and
    /// when the gap is to close.
    pub(crate) fn set_out(&mut self, around: &mut AroundHer<'_>, folk: &mut dyn ParkFolk) {
        let her = around.her.place;
        let perimeter = self.line.perimeter();
        let meeting = self.choose_the_gap(around, her);
        self.gap = self.line.gap_of(meeting);
        self.last_gap = self.line.gap_point(meeting);
        let opposite = fposmod(self.line.along(self.last_gap) + perimeter * 0.5, perimeter);
        let arrival = self.line.boundary_at(opposite);
        let count = self.line.stretches.len();
        let mut clockwise = (meeting + count - arrival) % count;
        if clockwise == 0 {
            clockwise = count / 2;
        }
        let start = &self.line.stretches[arrival];
        let (outward, door) = (start.outward, outside(start.a, start.outward));
        let (spawn_at, away, kerb) = self.spawn_out_of_sight(&self.read(around), door, outward);
        for forward in [true, false] {
            let mut officer = Officer::new(Job::Tape, spawn_at, forward);
            officer.stretches = if forward {
                (0..clockwise).map(|i| (arrival + i) % count).collect()
            } else {
                (0..count - clockwise)
                    .map(|i| (arrival + 2 * count - 1 - i) % count)
                    .collect()
            };
            officer.avoid = self.park;
            let read = self.read(around);
            let behind = spawn_at + away * TAPER_SPACING;
            if !forward && read.stands(read.world.world_to_tile(behind), self.park) {
                officer.at = behind;
            }
            officer.path = read.lay(officer.at, &[kerb, door], self.park, true);
            self.lay_the_round(&mut officer, &read);
            self.take_on(officer, around);
        }
        let read = self.read(around);
        self.exit = self.way_out_through_the_gap(&read, her);
        let across = self.exit.len().min(2);
        self.exit_crossing = read.tiles_along(self.exit[0], &self.exit[1..across]);
        self.send_escorts(around);
        self.send_the_park_people_out(around, folk);
        self.time_the_close(&self.read(around).clone(), her);
        self.notes.push(format!(
            "the police set out to cordon the park at block {}: {} stretches, the last gap at {}, closing {:.1}s after \
             the swing",
            words::cell(self.block.unwrap_or_default()),
            self.line.needed_count(),
            words::vec2(self.last_gap),
            self.deadline
        ));
    }

    /// Where a taper reaches the edge: the end of his walk in.
    fn edge_reached_at(officer: &Officer) -> Vec2 {
        *officer.path.last().unwrap_or(&officer.at)
    }

    /// A taper's walk round the edge, one leg a stretch: beside each of them out from the line, and round the outside of
    /// every corner between two, each leg laid round the day's bodies off the park.
    fn lay_the_round(&self, officer: &mut Officer, read: &Read<'_>) {
        let mut legs: Vec<Vec<Vec2>> = Vec::new();
        let mut at = Self::edge_reached_at(officer);
        // Where the straight walk stands, which the corners are measured from.
        let mut beside = at;
        for &s in &officer.stretches {
            let stretch = &self.line.stretches[s];
            let (from, to) = self.ends_of(officer.forward, s);
            let mut straight = Vec::new();
            let start = outside(from, stretch.outward);
            if beside.distance_to(start) > 1.0 {
                // Round the corner by its outside, out from it by both sides' offsets at once.
                straight.push(beside + (start - from));
                straight.push(start);
            }
            beside = outside(to, stretch.outward);
            straight.push(beside);
            let leg = read.lay(at, &straight, self.park, true);
            at = *leg.last().expect("a leg has a point");
            legs.push(leg);
        }
        // The round ends off the park, so he is outside the tape when the gap closes.
        if self.park.has_cell(read.world.world_to_tile(at))
            && let Some(last) = legs.last_mut()
        {
            let out = read.standing_point(at, self.park, OUTSIDE_SEARCH);
            last.extend(read.lay(at, &[out], self.park.grow(-1), true));
        }
        let mut at = Self::edge_reached_at(officer);
        for leg in &legs {
            officer.leg_tiles.push(read.tiles_along(at, leg));
            at = *leg.last().expect("a leg has a point");
        }
        officer.legs = legs;
    }

    /// Where a taper's walk along stretch `s` begins and ends.
    pub(crate) fn ends_of(&self, forward: bool, s: usize) -> (Vec2, Vec2) {
        let stretch = &self.line.stretches[s];
        if forward {
            (stretch.a, stretch.b)
        } else {
            (stretch.b, stretch.a)
        }
    }

    /// A taper's whole walk round the edge, from where he reaches it.
    pub(crate) fn round_path(officer: &Officer) -> Vec<Vec2> {
        let mut points = vec![Self::edge_reached_at(officer)];
        points.extend(officer.legs.iter().flatten().copied());
        points
    }

    /// The distance along `points` at which an officer standing there would first be seen.
    fn first_seen_along(read: &Read<'_>, points: &[Vec2]) -> Option<f64> {
        let mut walked = 0.0;
        for leg in points.windows(2) {
            let length = leg[0].distance_to(leg[1]);
            let steps = ceili(length / SIGHT_STEP).max(1);
            for j in 0..=steps {
                if read.seen(leg[0].lerp(leg[1], j as f64 / steps as f64)) {
                    return Some(walked + length * j as f64 / steps as f64);
                }
            }
            walked += length;
        }
        (points.len() == 1 && read.seen(points[0])).then_some(0.0)
    }

    /// **When the last gap closes**: after `CLOSING_SECONDS`, or later where the first officer would come into her view
    /// of where she stood too late for her to walk to the gap with `WARNING` to spare, and never faster than
    /// `STRETCH_MIN` a stretch.
    fn time_the_close(&mut self, read: &Read<'_>, her: Vec2) {
        let wanted = her.distance_to(self.last_gap) / tuning::WALK_SPEED + WARNING;
        let mut soonest = f64::INFINITY;
        let mut paced = CLOSING_SECONDS;
        for officer in self.officers.iter().filter(|o| o.job == Job::Tape) {
            let mut walk_in = vec![officer.at];
            walk_in.extend(officer.path.iter().copied());
            let t_edge = length_of(&walk_in) / SPEED;
            paced = maxf(paced, t_edge + STRETCH_MIN * officer.stretches.len() as f64);
            if let Some(seen) = Self::first_seen_along(read, &walk_in) {
                soonest = base::floats::minf(soonest, seen / SPEED + wanted);
                continue;
            }
            let round = Self::round_path(officer);
            let length = length_of(&round);
            match Self::first_seen_along(read, &round) {
                Some(seen) if length > 0.0 && seen < length => {
                    let share = seen / length;
                    soonest = base::floats::minf(soonest, t_edge + wanted / (1.0 - share));
                }
                _ => {}
            }
        }
        self.deadline = paced;
        if soonest == f64::INFINITY {
            self.notes.push(
                "no officer of the park's cordon comes into her view from where she stood: it closes on the plain clock"
                    .to_string(),
            );
            return;
        }
        self.deadline = maxf(self.deadline, soonest);
    }
}

#[cfg(test)]
mod tests;
