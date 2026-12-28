//! **Who is walked out, and how the officers go.** The people of the events standing in the park get an escort each, the
//! first two; the rest are sent off at once. The park's own people get up one by one and walk out. All of them by one
//! way: from inside the last gap, through it and along the ground outside to where she cannot see.
//!
//! Replaces the way out, the escorts, the park's people and the close in `src/resistance/park_cordon.gd`, and what of
//! `park_leaver.gd` goes on from step to step.

use crate::cordon::ParkCordon;
use crate::line::OFFICER_OUTSIDE;
use crate::officer::{Job, Officer, Phase, SPEED};
use crate::plan::{TAPER_SPACING, WALKER_REACH};
use crate::taping::place_of;
use crate::walks::{Read, length_from};
use base::{Cell, TileType, Vec2, eight_direction, tuning, words};
use facts::EventId;
use ports::{AroundHer, CordonLeaverSeen, EventPhase, EventWord, ParkFolk, ParkPersonSeen, Told};
use std::collections::{BTreeMap, VecDeque};

/// How many officers come to walk the people of the events out; the rest are sent off at once.
const ESCORTS: usize = 2;
/// How fast the park's people walk out.
const LEAVE_SPEED: f64 = 50.0;
/// How long after the one before each of the park's own people gets up.
const STAGGER: f64 = 0.5;
/// How near an escort comes to the person before sending them off.
const ESCORT_REACH: f64 = 20.0;
/// How far behind the person an escort walks once they are leaving.
const ESCORT_BEHIND: f64 = 16.0;
/// How far in from the last gap those who leave aim before crossing it.
const GAP_INSIDE: f64 = tuning::TILE_SIZE as f64 * 0.75;
/// How far from where his way was laid the person may have gone before an escort lays it again.
const REAIM: f64 = tuning::TILE_SIZE as f64 * 0.5;
/// The most tiles a search for the way out of her sight visits.
const SEARCH_LIMIT: usize = 6000;

/// One of the park's own people, at rest until their turn and then walking.
#[derive(Clone, Debug)]
pub(crate) struct Leaver {
    pub(crate) person: u32,
    pub(crate) at: Vec2,
    /// The roll a grown-up's walk is picked by: the hash of where they sat.
    pub(crate) dress: i64,
    pub(crate) path: Vec<Vec2>,
    pub(crate) wait: f64,
    /// What their picture is made from, once they are up.
    pub(crate) up: Option<ParkPersonSeen>,
    pub(crate) gone: bool,
}

impl Leaver {
    /// What is seen of one who is up and not gone.
    pub fn seen(&self) -> Option<CordonLeaverSeen> {
        let who = self.up.clone().filter(|_| !self.gone)?;
        Some(CordonLeaverSeen {
            who,
            dress: self.dress,
        })
    }
}

impl ParkCordon {
    /// The way out through the last gap.
    pub(crate) fn way_out_through_the_gap(&self, read: &Read<'_>, her: Vec2) -> Vec<Vec2> {
        let outward = self.line.stretches[self.gap[0]].outward;
        let mut points = vec![
            self.last_gap - outward.to_vec2() * GAP_INSIDE,
            self.last_gap + outward.to_vec2() * OFFICER_OUTSIDE,
        ];
        let start = self.crossing_tile(read, self.last_gap) + outward;
        points.extend(self.route_away(read, start, her));
        points
    }

    /// Tile centers from `start` to the nearest tile out of her sight, the straight runs between corners dropped; by
    /// sidewalk where it gets there and across the road where not.
    fn route_away(&self, read: &Read<'_>, start: Cell, her: Vec2) -> Vec<Vec2> {
        let mut found = self.search_away(read, start, her, false);
        if found.is_empty() {
            found = self.search_away(read, start, her, true);
        }
        if found.is_empty() {
            return vec![read.world.tile_to_world(start)];
        }
        (0..found.len())
            .filter(|&i| {
                i == 0 || i == found.len() - 1 || found[i] - found[i - 1] != found[i + 1] - found[i]
            })
            .map(|i| read.world.tile_to_world(found[i]))
            .collect()
    }

    fn search_away(&self, read: &Read<'_>, start: Cell, her: Vec2, roads: bool) -> Vec<Cell> {
        let mut came_from = BTreeMap::from([((start.x, start.y), start)]);
        let mut queue = VecDeque::from([start]);
        let mut visited = 0;
        while let Some(tile) = queue.pop_front().filter(|_| visited < SEARCH_LIMIT) {
            visited += 1;
            let center = read.world.tile_to_world(tile);
            if center.distance_to(her) >= tuning::OUT_OF_SIGHT && !read.seen(center) {
                let mut route = vec![tile];
                let mut at = tile;
                while at != start {
                    at = came_from[&(at.x, at.y)];
                    route.push(at);
                }
                route.reverse();
                return route;
            }
            for step in [Cell::UP, Cell::RIGHT, Cell::DOWN, Cell::LEFT] {
                let next = tile + step;
                if came_from.contains_key(&(next.x, next.y)) || !self.may_walk(read, next, roads) {
                    continue;
                }
                came_from.insert((next.x, next.y), tile);
                queue.push_back(next);
            }
        }
        Vec::new()
    }

    fn may_walk(&self, read: &Read<'_>, tile: Cell, roads: bool) -> bool {
        read.open_to_him(tile)
            && !self.park.has_cell(tile)
            && !self.blocked.has(&tile)
            && (roads || read.city.tile_at(tile) != TileType::Road)
    }

    /// The way out from `from`: all of it from inside the park, or from its point nearest `from` for someone outside,
    /// who is not walked back in. Someone standing on the ground the way crosses the edge on goes straight out.
    fn way_out_from(&self, read: &Read<'_>, from: Vec2) -> Vec<Vec2> {
        let tile = read.world.world_to_tile(from);
        if !self.exit.is_empty() && self.exit_crossing.contains(&tile) && self.park.has_cell(tile) {
            return self.exit[1..].to_vec();
        }
        if self.line.rect.grow(WALKER_REACH).has_point(from) || self.exit.is_empty() {
            return self.exit.clone();
        }
        let (mut nearest, mut start) = (f64::INFINITY, 0);
        for (i, point) in self.exit.iter().enumerate() {
            if point.distance_to(from) < nearest {
                nearest = point.distance_to(from);
                start = i;
            }
        }
        self.exit[start..].to_vec()
    }

    /// An escort to each person standing in the park, up to `ESCORTS`, coming in along the way out from its far end;
    /// what the day planned there that has not streamed in is taken out of it.
    pub(crate) fn send_escorts(&mut self, around: &mut AroundHer<'_>) {
        self.take_away_the_unseen(around);
        let mut sent = 0;
        let ids: Vec<EventId> = around.events.ids().to_vec();
        for id in ids {
            let Some(now) = around.events.now(id) else {
                continue;
            };
            if now.phase == EventPhase::Gone
                || !self.area.has_point(now.place)
                || now.row.is_ambient()
                || now.row.was_sent_at_her()
                || now.row.drives()
            {
                continue;
            }
            if now.phase == EventPhase::Leaving || sent >= ESCORTS {
                self.send_off(id, around);
                continue;
            }
            let Some(&far_end) = self.exit.last() else {
                continue;
            };
            let mut escort = Officer::new(Job::Escort, far_end, true);
            escort.wait = sent as f64 * TAPER_SPACING / SPEED;
            escort.person = Some(id);
            let way_in: Vec<Vec2> = self.exit.iter().rev().copied().collect();
            escort.path = self.read(around).lay(far_end, &way_in, escort.avoid, true);
            self.take_on(escort, around);
            sent += 1;
        }
        if sent > 0 || !self.leaving.is_empty() {
            self.notes.push(format!(
                "{sent} officers come to walk the park's people out, {} more sent off on their own, through the last gap",
                self.leaving.len()
            ));
        }
    }

    fn take_away_the_unseen(&mut self, around: &mut AroundHer<'_>) {
        self.draw_the_ground_over(around);
        for id in around.on.plans.ids().to_vec() {
            let plan = around.on.plans.plan(id);
            let today = around.on.plans.today(id);
            if today.is_spent()
                || !plan.is_placed()
                || around.events.of_plan(id).is_some()
                || !self.area.has_point(plan.placed_at())
                || plan.is_ambient()
            {
                continue;
            }
            around.on.plans.today_mut(id).spend();
            around.on.ground.release(facts::BodyOwner::Plan(id));
        }
    }

    /// The playground's plans in the park, and no other, are spent as the cordon closes, what is live of them taken away.
    fn take_away_within(&mut self, around: &mut AroundHer<'_>) {
        self.draw_the_ground_over(around);
        for id in around.on.plans.ids().to_vec() {
            let plan = around.on.plans.plan(id);
            if around.on.plans.today(id).is_spent()
                || !plan.is_placed()
                || plan.row().id() != "playground"
                || !self.area.has_point(plan.placed_at())
            {
                continue;
            }
            match around.events.of_plan(id) {
                Some(live) => {
                    around
                        .events
                        .tell(&mut around.on, Some(around.her), live, EventWord::TakeAway);
                }
                None => {
                    around.on.plans.today_mut(id).spend();
                    around.on.ground.release(facts::BodyOwner::Plan(id));
                }
            }
        }
    }

    /// Sends one person of the events off on foot down the way out, or takes them away where they cannot leave.
    fn send_off(&mut self, id: EventId, around: &mut AroundHer<'_>) {
        let Some(now) = around
            .events
            .now(id)
            .filter(|n| n.phase != EventPhase::Gone)
        else {
            return;
        };
        if self.leaving.contains(&id) {
            return;
        }
        let speed = (now.row.departure_speed() <= 0.0).then_some(LEAVE_SPEED);
        let place = now.place;
        let way = self.way_out_from(&self.read(around), place);
        let word = EventWord::LeaveAlong {
            way,
            speed,
            keep_off: self.park,
        };
        around
            .events
            .tell(&mut around.on, Some(around.her), id, word);
        if around
            .events
            .now(id)
            .is_none_or(|n| n.phase != EventPhase::Leaving)
        {
            around
                .events
                .tell(&mut around.on, Some(around.her), id, EventWord::TakeAway);
            return;
        }
        self.leaving.push(id);
    }

    /// The park's own people walk out too: whoever she could see gets up in turn, nearest the gap first; whoever she
    /// could not is gone at once.
    pub(crate) fn send_the_park_people_out(
        &mut self,
        around: &mut AroundHer<'_>,
        folk: &mut dyn ParkFolk,
    ) {
        let mut figures = folk.people_on(self.park);
        let gap_at = self.last_gap;
        base::sort::sort_custom(&mut figures, |a, b| {
            a.1.distance_squared_to(gap_at) < b.1.distance_squared_to(gap_at)
        });
        let read = self.read(around);
        let mut walking = 0;
        for &(person, at) in &figures {
            if !read.seen(at) {
                folk.take(person);
                continue;
            }
            let wait = folk.gets_up_in(person, walking as f64 * STAGGER);
            let path = read.lay(
                at,
                &self.way_out_from(&read, at),
                crate::walks::no_ground(),
                true,
            );
            self.people.push(Leaver {
                person,
                at,
                dress: base::hash::hash_vec2(at),
                path,
                wait,
                up: None,
                gone: false,
            });
            walking += 1;
        }
        if !figures.is_empty() {
            self.notes.push(format!(
                "{walking} of the park's people get up and walk out through the last gap, {} out of her sight are gone",
                figures.len() - walking
            ));
        }
    }

    /// One of the park's people's step: waiting for their turn, then walking down the way out, and gone once she could
    /// not see them.
    pub(crate) fn walk_out(
        &mut self,
        i: usize,
        delta: f64,
        around: &mut AroundHer<'_>,
        folk: &mut dyn ParkFolk,
    ) {
        let read = self.read(around);
        let person = &mut self.people[i];
        if person.gone {
            return;
        }
        if person.up.is_none() {
            if !read.seen(person.at) {
                folk.take(person.person);
                person.gone = true;
                return;
            }
            person.wait -= delta;
            if person.wait > 0.0 {
                return;
            }
            person.up = folk.take(person.person);
        }
        let from = person.at;
        let mut step = LEAVE_SPEED * delta;
        let mut reached = 0;
        while step > 0.0 && reached < person.path.len() {
            let next = person.path[reached];
            let left = person.at.distance_to(next);
            if left <= step {
                person.at = next;
                step -= left;
                reached += 1;
            } else {
                person.at += (next - person.at) / left * step;
                step = 0.0;
            }
        }
        person.path.drain(..reached);
        let at = person.at;
        if let Some(seen) = &mut person.up {
            seen.place_before = from;
            seen.place = at;
            let moved = from.distance_to(at);
            if moved > 0.01 {
                let sector = eight_direction::update(
                    eight_direction::nearest(seen.facing),
                    (at - from).normalized(),
                    0.0,
                );
                seen.facing = eight_direction::way(sector);
                seen.clock += moved;
                seen.doing = "walks";
            } else {
                seen.doing = "stands";
            }
        }
        if !read.seen(at) {
            person.gone = true;
        }
    }

    /// An escort on his way in, along the way out from its far end and through the gap, then up to his person, whom he
    /// sends off once he reaches them.
    pub(crate) fn approach_the_person(&mut self, i: usize, delta: f64, around: &mut AroundHer<'_>) {
        let Some(id) = self.officers[i].person else {
            return;
        };
        let Some(now) = around
            .events
            .now(id)
            .filter(|n| n.phase != EventPhase::Gone)
        else {
            self.leave(i, around);
            return;
        };
        // Someone who set off on their own is turned onto the way out at once.
        let already = now.phase == EventPhase::Leaving && !self.leaving.contains(&id);
        let mut there = now.place;
        let read = self.read(around);
        if !already {
            let officer = &mut self.officers[i];
            if officer.aim != Vec2::INF && officer.aim.distance_to(there) > REAIM {
                officer.aim = there;
                let way = read.way_up_to(officer.at, there);
                officer.set_path(way);
            }
            let left = officer.walk_path(SPEED * delta, &read, &mut self.notes);
            if officer.path.is_empty() && officer.aim == Vec2::INF {
                // Through the gap: on up to them with what is left of the step.
                officer.aim = there;
                let way = read.way_up_to(officer.at, there);
                officer.set_path(way);
                if let Some(left) = left.filter(|&left| left > 0.0) {
                    officer.walk_path(left, &read, &mut self.notes);
                }
            }
        }
        there = place_of(&*around.events, id).unwrap_or(there);
        let officer = &self.officers[i];
        let beside = officer.aim != Vec2::INF && officer.path.is_empty();
        if already || beside || officer.at.distance_to(there) <= ESCORT_REACH {
            self.send_off(id, around);
            self.officers[i].phase = Phase::Escorting;
            let read = self.read(around);
            let officer = &mut self.officers[i];
            let at = officer.at;
            let way = self.way_out_from(&read, at);
            let officer = &mut self.officers[i];
            let way = read.lay(at, &way, officer.avoid, true);
            officer.set_path(way);
        }
    }

    /// Walks out behind the person he sent off, never nearer them along the way than `ESCORT_BEHIND`; once they are gone
    /// he walks on and is gone once out of her sight.
    pub(crate) fn escort(&mut self, i: usize, delta: f64, around: &mut AroundHer<'_>) {
        let now = self.officers[i]
            .person
            .and_then(|id| around.events.now(id))
            .filter(|n| n.phase != EventPhase::Gone);
        let Some(now) = now else {
            self.officers[i].phase = Phase::Leaving;
            self.maybe_gone(i, around);
            return;
        };
        let theirs = length_from(now.place, &now.way_left);
        let officer = &mut self.officers[i];
        let room = officer.left_to_walk() - theirs - ESCORT_BEHIND;
        if room > 0.0 {
            let read = self.read(around);
            let step = base::floats::minf(SPEED * delta, room);
            self.officers[i].walk_path(step, &read, &mut self.notes);
        }
    }

    /// An escort whose person has gone before he reached them goes back down the way out.
    fn leave(&mut self, i: usize, around: &mut AroundHer<'_>) {
        self.officers[i].phase = Phase::Leaving;
        let read = self.read(around);
        let at = self.officers[i].at;
        let way = self.way_out_from(&read, at);
        let officer = &mut self.officers[i];
        let way = read.lay(at, &way, officer.avoid, true);
        officer.set_path(way);
    }

    /// An officer on his way is gone once none of him could be seen.
    pub(crate) fn maybe_gone(&mut self, i: usize, around: &mut AroundHer<'_>) {
        let officer = &self.officers[i];
        let read = self.read(around);
        if officer.phase == Phase::Gone
            || read.seen(officer.at)
            || read.seen(officer.trail.stands_at())
        {
            return;
        }
        self.officers[i].phase = Phase::Gone;
        self.let_go(i, around);
    }

    /// The last gap is taped: she is shut in if she is inside the line. Every taper walks off.
    pub(crate) fn close(&mut self, around: &mut AroundHer<'_>) {
        self.closed_at = Some(self.elapsed);
        let her = around.her.place;
        let trapped = self.line.rect.has_point(her);
        self.take_away_within(around);
        for i in 0..self.officers.len() {
            if self.officers[i].job != Job::Tape {
                continue;
            }
            let read = self.read(around);
            let from = read.world.world_to_tile(self.officers[i].at);
            let way = if self.park.has_cell(from) {
                Vec::new()
            } else {
                self.route_away(&read, from, her)
            };
            let officer = &mut self.officers[i];
            officer.phase = Phase::Leaving;
            officer.set_path(way);
        }
        if trapped {
            self.notes.push(format!(
                "the last gap of the park's cordon is taped {:.1}s after the swing, with her inside: she is shut in",
                self.elapsed
            ));
            around
                .on
                .told
                .push(Told::HardFail(crate::cordon::TRAPPED.to_string()));
        } else {
            self.notes.push(format!(
                "the park at block {} is cordoned off {:.1}s after the swing, with her outside",
                words::cell(self.block.unwrap_or_default()),
                self.elapsed
            ));
        }
    }
}

#[cfg(test)]
mod tests;
