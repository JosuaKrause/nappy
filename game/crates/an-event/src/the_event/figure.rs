//! How the figures of an event are turned, and how each holds himself while he stands.
//!
//! Replaces what `src/events/simulation/views/event_look.gd` and the looks of pursuers, roadblocks and huts keep from one
//! picture to the next. A look keeps nothing here, so what goes on by the event's own clock is the event's.

use base::hash::{Hashed, hash_list};
use base::{Vec2, eight_direction};
use ports::{Carried, EventNow, EventPhase, EventSeen, StandingMotion};
use rows::event_boxes;
use rows::event_def::Look;

/// Which of the figures an event draws himself: the one who chases, or the guard of a hut.
const HIMSELF: i64 = 0;

#[derive(Clone, Debug, Default)]
pub(super) struct Figure {
    way: i64,
    /// A number the place gives him, by which he shifts about unlike the next.
    number: f64,
    /// The motion of each who has stood so far, with the side of his post.
    motions: Vec<(i64, StandingMotion)>,
    /// What its looks draw by that goes on from step to step.
    carried: Carried,
}

impl Figure {
    /// He is put down at `place`, turned so, with no turn before to hold.
    pub fn face(&mut self, heading: Vec2) {
        self.way = eight_direction::nearest(heading);
    }
    /// Whoever has begun to stand keeps the number of the place where he did.
    pub fn stand_at(&mut self, place: Vec2) {
        let mixed = (place.x() as i64)
            .wrapping_mul(73_856_093)
            .wrapping_add((place.y() as i64).wrapping_mul(19_349_663))
            .wrapping_add(101 * 2_971_215_073);
        self.number = (mixed.wrapping_abs() % 4096) as f64 / 4096.0;
    }

    /// One step further, from what is seen of the event; the posts of a barrier are in it already.
    pub fn go_on(&mut self, now: &EventNow, seen: &mut EventSeen) {
        self.way = eight_direction::update(self.way, heading(now, seen), 0.0);
        seen.way = u8::try_from(self.way).unwrap_or(0);
        self.carried.idle_offset = self.number;
        self.carried.go_on(seen, now.is.facing_her_shut_off);
        seen.carried.clone_from(&self.carried);
        seen.stands.clear();
        let posts = seen.posts.as_ref();
        let somebody_set_off = posts.is_some_and(|posts| posts.chaser_side != 0);
        let is_a_figure_himself = if now.guard.is_some_and(|guard| guard.detains_again) {
            true
        } else {
            now.is.pursuing && !now.is.driving && (posts.is_none() || somebody_set_off)
        };
        let clock = seen.clock;
        if is_a_figure_himself {
            let is_a_guard = now.guard.is_some_and(|guard| guard.detains_again);
            let stands = if is_a_guard {
                now.guard
                    .is_some_and(|guard| !guard.is_warning && !guard.is_chatting)
            } else {
                stands_still(now, seen)
            };
            let looks_about = is_a_guard || (posts.is_none() && now.is.waiting);
            let his = self.motion_of(HIMSELF);
            his.follow(stands, clock);
            his.keep_the_head_still(!looks_about);
            seen.stands.push(his.now());
        }
        for at in 0..posts_of(seen) {
            let side = seen.posts.as_ref().map_or(0, |posts| posts.posted[at]);
            let his = self.motion_of(i64::from(side));
            his.follow(true, clock);
            his.keep_the_head_still(somebody_set_off);
            seen.stands.push(his.now());
        }
    }

    fn motion_of(&mut self, which: i64) -> &mut StandingMotion {
        let at = match self.motions.iter().position(|(side, _)| *side == which) {
            Some(at) => at,
            None => {
                let seed = hash_list(&[Hashed::Float(self.number), Hashed::Whole(which)]);
                self.motions.push((which, StandingMotion::of(seed)));
                self.motions.len() - 1
            }
        };
        &mut self.motions[at].1
    }
}

fn posts_of(seen: &EventSeen) -> usize {
    seen.posts.as_ref().map_or(0, |posts| posts.posted.len())
}

/// The way he is drawn: to her while he waits in an alley and sees her, out from the barrier while he guards it.
fn heading(now: &EventNow, seen: &EventSeen) -> Vec2 {
    if seen
        .posts
        .as_ref()
        .is_some_and(|posts| posts.chaser_side == 0)
    {
        return event_boxes::guard_post_heading(seen.axis.y() != 0.0, 1);
    }
    seen.looks_at_her
        .filter(|_| now.row.look().picture() == Look::Robber && now.is.waiting)
        .unwrap_or(seen.facing)
}

/// What a pursuer does with his feet on the ground and nothing in his hands: he waits, stands with her, or has not moved.
fn stands_still(now: &EventNow, seen: &EventSeen) -> bool {
    let is_busy = now.is.holding_somebody || now.is.telegraphing || now.is.at_her;
    !is_busy
        && (now.is.waiting
            || (now.is.stopping_her && seen.phase != EventPhase::Leaving)
            || !seen.is_walking)
}

#[cfg(test)]
mod tests;
