//! **Which stretch is taped when**, and where a taper stands meanwhile. A stretch is taped once its taper has walked
//! past it, unless tape there would go up through somebody or shut the gap before everyone is out; one an officer has
//! still to step on stays owed while the taper walks on. So a taper never waits for a taper, and no wait can come round
//! in a cycle.
//!
//! Replaces the walking and taping at the edge in `src/resistance/park_cordon.gd`.

use crate::cordon::ParkCordon;
use crate::line::outside;
use crate::officer::{Job, Phase, SPEED};
use crate::plan::{HER_REACH, STRETCH_MIN, TAPER_SPACING, WALKER_REACH};
use crate::strung::Reach;
use crate::walks::length_of;
use base::{ShutLanes, Vec2, polygons};
use facts::{BodyOwner, EventId};
use ports::{AroundHer, EventPhase, LiveEvents};

/// How far short of the last gap a taper stops while it is open, in px of his walk.
const SHORT_OF_THE_GAP: f64 = 10.0;
/// How fast a taper who has waited beside the last gap comes up with his round again.
const COMES_ON_AT: f64 = SPEED * 1.5;

/// Where a person of the events is, `None` for one who is gone.
pub(crate) fn place_of(events: &dyn LiveEvents, id: EventId) -> Option<Vec2> {
    events
        .now(id)
        .filter(|now| now.phase != EventPhase::Gone)
        .map(|now| now.place)
}

impl ParkCordon {
    /// A taper at the edge: his pace round it is set so that his last stretch is taped at the deadline, never faster
    /// than `STRETCH_MIN` a stretch.
    pub(crate) fn reach_the_edge(&mut self, i: usize) {
        let officer = &mut self.officers[i];
        officer.phase = Phase::Taping;
        let Some(&first) = officer.stretches.first() else {
            return;
        };
        officer.top_speed =
            length_of(&Self::round_path(officer)) / (STRETCH_MIN * officer.stretches.len() as f64);
        let at = self.ends_of(self.officers[i].forward, first).0;
        self.plant(i, at, true);
        self.begin_stretch(i);
    }

    fn plant(&mut self, i: usize, at: Vec2, another: bool) {
        let officer = &mut self.officers[i];
        let hand = officer.figure.hand(officer.forward);
        if let Some(arm) = &mut officer.figure.arm {
            let hand = hand.expect("one with an arm has a hand");
            self.poles.plant(arm, hand, at, another);
        }
    }

    /// The walk along his next stretch, and his pace for the rest of the round: one quicker after he has waited, up to
    /// his top speed.
    fn begin_stretch(&mut self, i: usize) {
        self.pace(i);
        let officer = &mut self.officers[i];
        let leg = officer.legs[officer.next].clone();
        officer.set_path(leg);
    }

    fn pace(&mut self, i: usize) {
        let officer = &mut self.officers[i];
        let mut rest = vec![officer.at];
        rest.extend(officer.legs[officer.next..].iter().flatten().copied());
        let left = self.deadline - self.elapsed;
        let wanted = if left > 0.0 {
            length_of(&rest) / left
        } else {
            f64::INFINITY
        };
        officer.tape_speed = base::floats::minf(wanted, officer.top_speed);
    }

    /// A taper's step at the edge: what he owes is taped, then he goes on round at his pace, taping behind him.
    pub(crate) fn tape(&mut self, i: usize, delta: f64, around: &mut AroundHer<'_>) {
        if !self.tape_what_he_can(i, around) {
            self.officers[i].holding = true;
            return;
        }
        if self.officers[i].holding {
            self.officers[i].holding = false;
            self.pace(i);
        }
        let mut left = self.officers[i].tape_speed * delta;
        while self.officers[i].next < self.officers[i].stretches.len() {
            let read = self.read(around);
            let Some(unwalked) = self.officers[i].walk_path(left, &read, &mut self.notes) else {
                return;
            };
            left = unwalked;
            self.officers[i].next += 1;
            if self.officers[i].next < self.officers[i].stretches.len() {
                self.begin_stretch(i);
            }
            if !self.tape_what_he_can(i, around) {
                self.officers[i].holding = true;
                return;
            }
        }
    }

    /// Tapes what a taper owes, in his order. False at one that waits for somebody.
    fn tape_what_he_can(&mut self, i: usize, around: &mut AroundHer<'_>) -> bool {
        while self.officers[i].taped_upto < self.officers[i].next {
            let officer = &self.officers[i];
            let upto = officer.taped_upto;
            let s = officer.stretches[upto];
            let stretch = &self.line.stretches[s];
            if stretch.needed && !stretch.taped {
                if self.is_crossed(s, around) {
                    return false;
                }
                if self.still_stepped_on(s, around) {
                    return true;
                }
                self.tape_up(s, around);
            }
            if !self.waits_beside(i, s) {
                let end = self.ends_of(self.officers[i].forward, s).1;
                let another = upto + 1 < self.officers[i].stretches.len();
                self.plant(i, end, another);
            }
            self.officers[i].taped_upto += 1;
        }
        true
    }

    fn tape_up(&mut self, s: usize, around: &mut AroundHer<'_>) {
        let stretch = &mut self.line.stretches[s];
        stretch.taped = true;
        let number = u32::try_from(s).expect("a park's edge has few stretches");
        let ground = &mut *around.on.ground;
        let lanes = ground
            .lattice()
            .map(|lattice| ShutLanes::under(lattice, &stretch.tiles));
        ground.obstruct(BodyOwner::Cordon(number), &stretch.tiles, lanes.as_ref());
    }

    /// Whether tape on stretch `s` would stop somebody now.
    fn is_crossed(&self, s: usize, around: &AroundHer<'_>) -> bool {
        self.in_the_way(s, around)
            || (self.on_the_way_out(s) && self.still_to_come_out(&*around.events))
    }

    fn in_the_way(&self, s: usize, around: &AroundHer<'_>) -> bool {
        let stretch = &self.line.stretches[s];
        let is_on = |at: Vec2, reach: f64| {
            polygons::closest_on_segment(at, stretch.a, stretch.b).distance_to(at) < reach
        };
        is_on(around.her.place, HER_REACH)
            || self
                .walkers(&*around.events)
                .iter()
                .any(|&walker| is_on(walker, WALKER_REACH))
    }

    /// Whether it is the last gap, or its tiles take ground the way out crosses the edge on.
    fn on_the_way_out(&self, s: usize) -> bool {
        self.gap.contains(&s)
            || self.line.stretches[s]
                .tiles
                .iter()
                .any(|tile| self.exit_crossing.contains(tile))
    }

    /// Whether any officer still has to step on one of the stretch's tiles. The tile one stands on is not counted,
    /// except inside the park, where tape going up round him would shut him in.
    fn still_stepped_on(&self, s: usize, around: &AroundHer<'_>) -> bool {
        let read = self.read(around);
        let tiles = &self.line.stretches[s].tiles;
        self.officers
            .iter()
            .filter(|officer| officer.phase != Phase::Gone)
            .any(|officer| {
                let stands = read.world.world_to_tile(officer.at);
                let ahead = read.tiles_along(officer.at, &officer.path);
                let later = match (officer.job, officer.phase) {
                    (Job::Tape, Phase::Approach) => 0,
                    (Job::Tape, Phase::Taping) => officer.next + 1,
                    _ => officer.legs.len(),
                };
                tiles.iter().any(|tile| {
                    ahead.contains(tile)
                        || (*tile == stands && self.park.has_cell(stands))
                        || officer
                            .leg_tiles
                            .iter()
                            .skip(later)
                            .any(|leg| leg.contains(tile))
                })
            })
    }

    /// Where everyone walked out through the gap is, the persons still standing for their escort included.
    pub(crate) fn walkers(&self, events: &dyn LiveEvents) -> Vec<Vec2> {
        let mut found: Vec<Vec2> = self
            .leaving
            .iter()
            .filter_map(|&id| place_of(events, id))
            .collect();
        for officer in &self.officers {
            if officer.job != Job::Escort || officer.phase == Phase::Gone {
                continue;
            }
            found.push(officer.at);
            if let Some(id) = officer.person.filter(|id| !self.leaving.contains(id)) {
                found.extend(place_of(events, id));
            }
        }
        found.extend(self.people.iter().filter(|p| !p.gone).map(|p| p.at));
        found
    }

    /// Whether anyone being walked out has still to come out through the last gap.
    pub(crate) fn still_to_come_out(&self, events: &dyn LiveEvents) -> bool {
        let at_the_line = self.line.rect.grow(WALKER_REACH);
        self.officers
            .iter()
            .filter(|officer| officer.job == Job::Escort)
            .any(|officer| match officer.phase {
                Phase::Waiting | Phase::Approach => true,
                Phase::Escorting | Phase::Leaving => at_the_line.has_point(officer.at),
                Phase::Taping | Phase::Gone => false,
            })
            || self
                .leaving
                .iter()
                .filter_map(|&id| place_of(events, id))
                .any(|at| at_the_line.has_point(at))
            || self
                .people
                .iter()
                .any(|p| !p.gone && at_the_line.has_point(p.at))
    }

    /// Where a taper stands while the last gap is open: beside it, at the pole he put down last, so that whoever leaves
    /// walks out between the two of them.
    pub(crate) fn stand(&mut self, i: usize, delta: f64, around: &AroundHer<'_>) {
        let officer = &mut self.officers[i];
        officer.trail.round_is_at(officer.at);
        if officer.job != Job::Tape {
            return;
        }
        if officer.phase == Phase::Taping
            && !officer.trail.has_stopped()
            && self.is_at_the_gap(i, around)
        {
            self.officers[i].trail.stop();
        }
        if !self.officers[i].trail.has_stopped() {
            return;
        }
        let step = COMES_ON_AT * delta;
        if self.officers[i].phase == Phase::Leaving {
            let behind = self.behind(i);
            self.officers[i].trail.come_on(step, behind);
        } else if self.officers[i].taped_upto == self.officers[i].stretches.len() {
            self.officers[i].trail.come_on(step, SHORT_OF_THE_GAP);
        }
    }

    /// How far behind his round a taper leaves: one goes ahead, the other behind him, until the way ends.
    fn behind(&self, i: usize) -> f64 {
        let officer = &self.officers[i];
        if officer.forward || officer.path.is_empty() {
            return 0.0;
        }
        self.officers
            .iter()
            .find(|o| o.job == Job::Tape && o.forward && o.phase != Phase::Gone)
            .map_or(0.0, |other| other.trail.left() + TAPER_SPACING)
    }

    /// Whether a taper has come to the end of his walk before the gap, not on the park's own ground.
    fn is_at_the_gap(&self, i: usize, around: &AroundHer<'_>) -> bool {
        let officer = &self.officers[i];
        let world = self.read(around).world;
        if officer.stretches.is_empty() || self.park.has_cell(world.world_to_tile(officer.at)) {
            return false;
        }
        let last = officer.stretches.len() - 1;
        let before = if self.gap.contains(&officer.stretches[last]) {
            last.saturating_sub(1)
        } else {
            last
        };
        officer.next > before
            || (officer.next == before && officer.left_to_walk() <= SHORT_OF_THE_GAP)
    }

    /// Whether stretch `s` is a taper's piece of the last gap and he has stopped beside it: the pole at its end is put
    /// down once he has come on to it.
    fn waits_beside(&self, i: usize, s: usize) -> bool {
        let officer = &self.officers[i];
        officer.trail.has_stopped() && officer.stretches.last() == Some(&s) && self.gap.contains(&s)
    }

    /// What is seen of a taper beside the last gap: the tape on the ground across it while it is open, then the pole at
    /// its end.
    fn string_at_the_gap(&mut self, i: usize, s: usize, around: &AroundHer<'_>) {
        let (start, end) = self.ends_of(self.officers[i].forward, s);
        let stretch = &self.line.stretches[s];
        if stretch.taped {
            let beside = outside(end, stretch.outward);
            let officer = &mut self.officers[i];
            let left = officer.trail.stands_at().distance_to(beside);
            let place = officer.figure.stands_at;
            if let Some(hand) = officer.figure.hand(officer.forward)
                && let Some(arm) = &mut officer.figure.arm
            {
                self.poles
                    .come_toward(arm, hand, end, left, COMES_ON_AT, false);
                if left <= SHORT_OF_THE_GAP * 0.5
                    && let Some(hand) = officer.figure.hand(officer.forward)
                    && let Some(arm) = &mut officer.figure.arm
                {
                    self.poles.plant(arm, hand, end, false);
                }
            }
            officer.ribbons.pull(&self.poles, place, None, None);
            return;
        }
        if self.poles.at(end).is_some() {
            self.officers[i].ribbons.lay_across(&self.poles, start, end);
            return;
        }
        let other = (0..self.officers.len()).find(|&j| {
            let other = &self.officers[j];
            j != i
                && other.job == Job::Tape
                && other
                    .stretches
                    .last()
                    .is_some_and(|&last| self.waits_beside(j, last))
                && other.taped_upto + 1 == other.stretches.len()
        });
        let place = self.officers[i].figure.stands_at;
        if let Some(j) = other {
            let last = self.officers[j].stretches[self.officers[j].stretches.len() - 1];
            let to = self.ends_of(self.officers[j].forward, last).0;
            if self.officers[i].forward {
                self.officers[i].ribbons.lay_across(&self.poles, start, to);
            } else {
                self.officers[i]
                    .ribbons
                    .pull(&self.poles, place, None, None);
            }
            return;
        }
        let last = self.officers[i].stretches.len() - 1;
        let reach = self.reach_of(i, last, around);
        self.officers[i]
            .ribbons
            .pull(&self.poles, place, Some(reach), None);
    }

    fn reach_of(&self, i: usize, index: usize, around: &AroundHer<'_>) -> Reach {
        let officer = &self.officers[i];
        let s = officer.stretches[index];
        let (from, to) = self.ends_of(officer.forward, s);
        Reach {
            from,
            to,
            gets_tape: self.line.stretches[s].needed,
            is_crossed: self.is_crossed(s, around),
        }
    }

    /// What is seen of a taper's work this step: the next pole leaves his hand in time to stand as he comes by, unless
    /// somebody is in the way of its stretch, and the tape runs along behind him. **Nothing here decides anything.**
    pub(crate) fn string(&mut self, i: usize, around: &AroundHer<'_>) {
        let officer = &self.officers[i];
        if officer.job != Job::Tape || officer.phase == Phase::Gone {
            return;
        }
        if officer.phase == Phase::Approach
            && let Some(&first) = officer.stretches.first()
        {
            let start = self.ends_of(officer.forward, first).0;
            let left = officer.left_to_walk();
            let officer = &mut self.officers[i];
            let hand = officer.figure.hand(officer.forward);
            if let Some(arm) = &mut officer.figure.arm {
                let hand = hand.expect("one with an arm has a hand");
                self.poles.come_toward(arm, hand, start, left, SPEED, true);
            }
            return;
        }
        let k = officer.taped_upto;
        let count = officer.stretches.len();
        if count > 0 && k + 1 >= count && self.waits_beside(i, officer.stretches[count - 1]) {
            let last = officer.stretches[count - 1];
            self.string_at_the_gap(i, last, around);
            return;
        }
        // One who walks on owing a stretch, since somebody has still to step on it, has no tape in his hand.
        let in_hand = officer.phase == Phase::Taping && (k == officer.next || officer.holding);
        let place = officer.figure.stands_at;
        if !in_hand || k >= count {
            self.officers[i]
                .ribbons
                .pull(&self.poles, place, None, None);
            return;
        }
        let now = self.reach_of(i, k, around);
        let next = (k + 1 < count).then(|| self.reach_of(i, k + 1, around));
        let officer = &mut self.officers[i];
        if k == officer.next && !(now.gets_tape && now.is_crossed) {
            let (left, pace) = (officer.left_to_walk(), officer.tape_speed);
            let hand = officer.figure.hand(officer.forward);
            if let Some(arm) = &mut officer.figure.arm {
                let hand = hand.expect("one with an arm has a hand");
                self.poles
                    .come_toward(arm, hand, now.to, left, pace, next.is_some());
            }
        }
        officer.ribbons.pull(&self.poles, place, Some(now), next);
    }
}

#[cfg(test)]
mod tests;
