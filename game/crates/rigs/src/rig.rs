//! **`--route`'s walker**: goes to each named target in turn as the planner says, and answers what the street does on the
//! way. Replaces `src/dev/route_rig.gd`.
//!
//! It plans anew once the way ahead shuts, turns dangerous or its target has moved, and once she has stopped covering
//! ground: first by a new plan round what she is pressed against, then by standing still for a crowd to pass, then by trying
//! the eight compass points. A door that holds her is waited out and planned on from its far side. On calm ground she paces
//! until the baby sleeps. From a raised hand she runs. A target nobody finds, and one she keeps being caught on the way to,
//! is left out with a line in the log.

use crate::{Moment, Offer, Planner, Press, Seen, planner};
use base::{Cell, DayResult, OrderedMap, RunTrace, Vec2, run_trace, tuning, words};
use facts::{EventId, Tile, WorldMap as _};
use planner::CellSet;
use ports::{EventNow, EventPhase, SolidOf};

/// How far to each side of the calm point she paces, and how near an end counts as there.
const PACES: f64 = 10.0;
const PACE_ENDS_WITHIN: f64 = 3.0;
/// Seconds a target that is not there is waited for.
const LOOKS_FOR: f64 = 2.0;
/// Seconds between two looks at the way ahead, and how little of it covered between them is standing still.
const LOOKS_EVERY: f64 = 0.5;
const STANDS_WITHIN: f64 = 8.0;
/// Farther than this in one step she was put somewhere; farther than this a target has moved.
const A_TILE: f64 = tuning::TILE_SIZE as f64;
/// How often one door may hold her on the way to a target: over it and back.
const HOLDS_OF_A_DOOR: i64 = 2;
/// Seconds she lets a crowd pass.
const WAITS: f64 = 3.0;
/// How long each compass point is tried, how far off she has come free, and how often all eight are gone through.
const TRIES: f64 = 2.0;
const FREE_BEYOND: f64 = 48.0;
const ROUNDS: i64 = 3;
/// How often she may stand still on the way to one target before it is left out.
const STALLS: i64 = 3;
/// How far she runs from a raised hand.
const FLEES_WITHIN: f64 = 480.0;

/// Nothing yet, where a number of a place is asked for.
const NOWHERE: Vec2 = Vec2::INF;

/// How she gets free of what holds her.
#[derive(Clone, Debug)]
enum Stall {
    Waits(f64),
    Tries {
        order: Vec<Vec2>,
        at: usize,
        elapsed: f64,
        from: Vec2,
    },
}

/// The way to the target under way, and what was met on it.
#[derive(Clone, Debug)]
struct Leg {
    /// The places still ahead, nearest first; the last is the target itself.
    ways: Vec<Vec2>,
    to: Vec2,
    to_tile: Cell,
    began_at: Vec2,
    /// The ground round everything that has caught her on it.
    avoid: CellSet,
    /// How often each door has held her, by its tile.
    holds: OrderedMap<Cell, i64>,
    /// The task it goes to, over as soon as the run has that recorded.
    task: Option<i64>,
    since_looked: f64,
    /// Where she was at the last look, `INF` for none.
    looked_at: Vec2,
    /// How many looks in a row found her standing.
    stands_for: i64,
    stalls: i64,
    rounds: i64,
}

impl Default for Leg {
    fn default() -> Self {
        Self {
            ways: Vec::new(),
            to: NOWHERE,
            to_tile: Cell::ZERO,
            began_at: Vec2::ZERO,
            avoid: CellSet::default(),
            holds: OrderedMap::new(),
            task: None,
            since_looked: 0.0,
            looked_at: NOWHERE,
            stands_for: 0,
            stalls: 0,
            rounds: 0,
        }
    }
}

/// What she was pressed against when last found standing.
#[derive(Clone, Debug, Default)]
struct Caught {
    /// The way off it, zero where nothing solid touched her.
    away: Vec2,
    by: String,
    at: Cell,
}

/// The walk of one day to its targets.
#[derive(Clone, Debug)]
pub struct Rig {
    targets: Vec<String>,
    target: usize,
    day: i64,
    planner: Planner,
    held: Press,
    /// Seconds of this day, also where `--invincible` stands the day's own clock still.
    elapsed: f64,
    is_done: bool,
    /// Seconds the target has been looked for, while it is.
    looks_for: Option<f64>,
    /// The calm point she paces round and whether she goes to its right, while she settles the baby.
    settles: Option<(Vec2, bool)>,
    stall: Option<Stall>,
    leg: Leg,
    caught: Caught,
    /// Whether a door held her in the last step she walked.
    was_held: bool,
    was_at: Vec2,
    was_put: bool,
    /// The man whose raised hand she runs from.
    flees: Option<EventId>,
}

impl Rig {
    /// A walk to `targets`, the words of `--route` in turn.
    pub fn new(targets: Vec<String>) -> Self {
        Self {
            targets,
            target: 0,
            day: 0,
            planner: Planner::default(),
            held: Press::NONE,
            elapsed: 0.0,
            is_done: false,
            looks_for: None,
            settles: None,
            stall: None,
            leg: Leg::default(),
            caught: Caught::default(),
            was_held: false,
            was_at: NOWHERE,
            was_put: false,
            flees: None,
        }
    }

    /// The day has been planned: the targets begin anew.
    pub fn start_day(&mut self, day: i64, seen: &Seen<'_>) {
        let mut fresh = Self::new(std::mem::take(&mut self.targets));
        // A man she runs from is let go of by the first step that finds him no longer there.
        fresh.flees = self.flees;
        fresh.day = day;
        fresh.planner.start_day(seen);
        fresh.is_done = fresh.targets.is_empty();
        if !fresh.is_done {
            fresh.look_for_the_target();
        }
        *self = fresh;
    }

    /// What is held for her next step.
    pub fn press(&self) -> Press {
        self.held
    }

    /// Whether every target has been reached or left out, or the day is over: the run may end. Where the last target is left
    /// out on the way, [`Rig::press`] still holds a key, as the old rig's quitting game did.
    pub fn is_done(&self) -> bool {
        self.is_done
    }

    /// The places she still walks to, nearest first.
    pub fn ways(&self) -> &[Vec2] {
        &self.leg.ways
    }

    /// One step of a day that is under way: what is held changes, and `trace` is told what was decided, as `"route"`.
    pub fn step(&mut self, delta: f64, now: &Moment<'_>, trace: &mut RunTrace) {
        if self.is_done {
            return;
        }
        self.elapsed += delta;
        if now.is_invincible && self.elapsed > now.day_length {
            let length = words::fixed(now.day_length, 0);
            let (word, at) = (self.word().to_owned(), self.day_time());
            let said =
                format!("the day's {length}s ran out before reaching '{word}', {at} (day time)");
            self.end(trace, said);
            return;
        }
        let here = now.seen.her;
        self.was_put = self.was_at != NOWHERE && here.distance_to(self.was_at) > A_TILE;
        self.was_at = here;
        if self.looks_for.is_some() {
            self.look(delta, now, trace);
            return;
        }
        if self.settles.is_some() {
            self.settle(now, trace);
            return;
        }
        if self.runs_from_a_raised_hand(now, trace) {
            return;
        }
        if self.stall.is_some() && now.is_detained {
            // A door is a crossing, whatever she was at when it took her.
            self.stall = None;
            self.leg.rounds = 0;
        }
        match self.stall {
            Some(Stall::Waits(_)) => self.wait(delta, now, trace),
            Some(Stall::Tries { .. }) => self.try_to_come_free(delta, now, trace),
            None => self.follow(delta, now, trace),
        }
    }

    /// The day is over, won or lost.
    pub fn day_ended(&mut self, result: DayResult, trace: &mut RunTrace) {
        if self.is_done {
            return;
        }
        let (word, at) = (self.word(), self.day_time());
        let named = match result {
            DayResult::Won => {
                let said = format!("day won at {at} (day time), still walking to '{word}'");
                self.end(trace, said);
                return;
            }
            DayResult::LostCrying => "LOST_CRYING",
            DayResult::LostTimeout => "LOST_TIMEOUT",
            DayResult::LostHardFail => "LOST_HARD_FAIL",
        };
        let said = format!("day ended ({named}) before reaching '{word}', {at} (day time)");
        self.end(trace, said);
    }

    fn end(&mut self, trace: &mut RunTrace, said: String) {
        self.is_done = true;
        self.held = Press::NONE;
        self.say(trace, said);
    }

    /// The word of the target under way; the last one once all are through.
    fn word(&self) -> &str {
        let last = self.targets.len().saturating_sub(1);
        self.targets
            .get(self.target.min(last))
            .map_or("", String::as_str)
    }

    fn day_time(&self) -> String {
        format!("{}s", words::fixed(self.elapsed, 1))
    }

    fn say(&self, trace: &mut RunTrace, said: String) {
        trace.note("route", format!("day {}: {said}", self.day));
    }

    /// Holds what walks her along `heading` on the screen; whether she runs stays as it is.
    fn walk(&mut self, seen: &Seen<'_>, heading: Vec2) {
        self.held.axis = seen.city.ground_rule().travel().heading_of_seen(heading);
    }

    // The targets.

    fn look_for_the_target(&mut self) {
        self.looks_for = Some(0.0);
        self.held = Press::NONE;
    }

    fn look(&mut self, delta: f64, now: &Moment<'_>, trace: &mut RunTrace) {
        let word = self.word().to_owned();
        let target = self.planner.resolve(&now.seen, &word);
        if target != NOWHERE {
            self.looks_for = None;
            self.set_out(target, &now.seen, trace);
            return;
        }
        let looked = self.looks_for.unwrap_or(0.0) + delta;
        self.looks_for = Some(looked);
        if looked >= LOOKS_FOR {
            self.say(trace, format!("'{word}' unavailable, skipping"));
            self.next_target(trace);
        }
    }

    fn goes_to_a_task(&self) -> bool {
        matches!(self.word(), "mark" | "task")
    }

    fn set_out(&mut self, to: Vec2, seen: &Seen<'_>, trace: &mut RunTrace) {
        let offer = seen.tasks.and_then(|tasks| tasks.offer.as_ref());
        self.leg.avoid = CellSet::default();
        self.leg.holds = OrderedMap::new();
        self.caught.away = Vec2::ZERO;
        self.leg.task = offer
            .filter(|_| self.goes_to_a_task())
            .map(|Offer { index, .. }| *index);
        let from = self.planner.standing_tile(seen);
        let to_tile = seen.city.world_to_tile(to);
        let path = self.planner.plan(seen, from, to_tile, &CellSet::default());
        if path.is_empty() {
            self.say(trace, format!("no path to '{}', skipping", self.word()));
            self.next_target(trace);
            return;
        }
        let ways = self.ways_along(seen, &path, to);
        let Leg {
            avoid, holds, task, ..
        } = std::mem::take(&mut self.leg);
        self.leg = Leg {
            ways,
            to,
            to_tile,
            began_at: seen.her,
            avoid,
            holds,
            task,
            ..Leg::default()
        };
        self.stall = None;
    }

    /// The places of `path`, the last of them `to` itself: a contact or a calm point stands off its tile's middle.
    fn ways_along(&self, seen: &Seen<'_>, path: &[Cell], to: Vec2) -> Vec<Vec2> {
        let mut ways = self.planner.to_world(seen, path);
        if let Some(last) = ways.last_mut() {
            *last = to;
        }
        ways
    }

    fn next_target(&mut self, trace: &mut RunTrace) {
        self.target += 1;
        if self.target < self.targets.len() {
            self.look_for_the_target();
            return;
        }
        let said = format!("route done, {} (day time)", self.day_time());
        self.end(trace, said);
    }

    // The walk.

    fn follow(&mut self, delta: f64, now: &Moment<'_>, trace: &mut RunTrace) {
        // Once more for each place she has come to, with the clock of the looks ahead running on each time.
        loop {
            if self.leg.ways.is_empty() || self.is_the_task_done(&now.seen) {
                self.arrive(&now.seen, trace);
                return;
            }
            if self.is_at_a_door(now, trace) {
                return;
            }
            self.look_ahead(delta, now, trace);
            // One who has just begun to wait holds nothing, or it would be held through the whole wait.
            if self.looks_for.is_some() || self.stall.is_some() {
                return;
            }
            let Some(&next) = self.leg.ways.first() else {
                return;
            };
            let offset = next - now.seen.her;
            if offset.length() > planner::ARRIVE_RADIUS {
                self.walk(&now.seen, offset.normalized());
                return;
            }
            self.leg.ways.remove(0);
        }
    }

    fn is_the_task_done(&self, seen: &Seen<'_>) -> bool {
        self.leg.task.is_some_and(|task| {
            seen.tasks
                .is_some_and(|tasks| tasks.completed.contains(&task))
        })
    }

    fn arrive(&mut self, seen: &Seen<'_>, trace: &mut RunTrace) {
        self.held = Press::NONE;
        let gone = words::fixed(self.leg.began_at.distance_to(seen.her), 0);
        let said = format!(
            "reached '{}' at {} (day time), {gone}px walked",
            self.word(),
            self.day_time()
        );
        self.say(trace, said);
        if self.word().starts_with("calm") {
            self.settles = Some((self.leg.to, true));
        } else {
            self.next_target(trace);
        }
    }

    /// Whether a door holds her, or the plan from where it put her has ended the walk to this target. **The plan from
    /// before a door is of its other side**: walked on, it leads back through it.
    fn is_at_a_door(&mut self, now: &Moment<'_>, trace: &mut RunTrace) -> bool {
        if now.is_detained {
            if !self.was_held && self.is_held_too_often(now, trace) {
                return true;
            }
            self.was_held = true;
            self.held = Press::NONE;
            self.leg.looked_at = NOWHERE;
            self.leg.stands_for = 0;
            self.leg.since_looked = 0.0;
            return true;
        }
        if !self.was_held && !self.was_put {
            return false;
        }
        self.was_held = false;
        self.was_put = false;
        self.planner.latch_the_doors_round_her(&now.seen);
        self.plan_anew(&now.seen, trace);
        self.leg.ways.is_empty() || self.looks_for.is_some()
    }

    /// Counts a hold of the nearest door and leaves the target out where it is one too many: one door leading to another
    /// and back would go on for the whole day.
    fn is_held_too_often(&mut self, now: &Moment<'_>, trace: &mut RunTrace) -> bool {
        let seen = &now.seen;
        let mut door = Cell::new(-1, -1);
        let mut nearest = f64::INFINITY;
        for event in live(seen).filter(|event| event.row.detains_her()) {
            let distance = seen.her.distance_to(event.place);
            if distance < nearest {
                nearest = distance;
                door = seen.city.world_to_tile(event.place);
            }
        }
        let holds = self.leg.holds.get(&door).copied().unwrap_or(0) + 1;
        self.leg.holds.insert(door, holds);
        if holds <= HOLDS_OF_A_DOOR {
            return false;
        }
        self.was_held = false;
        self.caught.at = seen.city.world_to_tile(seen.her);
        self.caught.by = format!(
            "the door at {}, holding her {holds} times",
            run_trace::tile(door)
        );
        self.leave_it_out(trace);
        true
    }

    fn look_ahead(&mut self, delta: f64, now: &Moment<'_>, trace: &mut RunTrace) {
        self.leg.since_looked += delta;
        if self.leg.since_looked < LOOKS_EVERY {
            return;
        }
        self.leg.since_looked = 0.0;
        let seen = &now.seen;
        let was_at = std::mem::replace(&mut self.leg.looked_at, seen.her);
        if was_at != NOWHERE && seen.her.distance_to(was_at) < STANDS_WITHIN {
            self.leg.stands_for += 1;
            self.note_what_caught_her(now);
            match self.leg.stands_for {
                1 => self.plan_anew(seen, trace),
                2 if self.leg.stalls >= STALLS => self.leave_it_out(trace),
                2 => {
                    self.leg.stalls += 1;
                    self.stall = Some(Stall::Waits(0.0));
                    self.held = Press::NONE;
                }
                _ => {
                    self.stall = Some(Stall::Tries {
                        order: self
                            .planner
                            .unstick_order(seen, self.caught.away, FREE_BEYOND),
                        at: 0,
                        elapsed: 0.0,
                        from: seen.her,
                    });
                }
            }
            return;
        }
        self.leg.stands_for = 0;
        if !self.follows_a_moved_target(seen, trace) && self.is_the_way_shut(seen) {
            self.plan_anew(seen, trace);
        }
    }

    /// Whether a place ahead is on ground that has shut, or between here and the target on ground no plan would choose. What
    /// the plan chose to cross is no reason to plan again, or it would be every time.
    fn is_the_way_shut(&mut self, seen: &Seen<'_>) -> bool {
        let bodies = self.planner.body_clear_tiles(seen);
        let doors = self.planner.door_tiles(seen);
        let hazards = planner::hazard_circles(seen);
        let last = self.leg.ways.len() - 1;
        self.leg.ways.iter().enumerate().any(|(i, &point)| {
            let tile = seen.city.world_to_tile(point);
            let is_kept_off =
                || (bodies.has(&tile) || doors.has(&tile)) && !self.planner.crossed().has(&tile);
            !seen.city.is_open(tile)
                || seen.city.is_obstructed(tile)
                || (i > 0 && i < last && (is_kept_off() || planner::is_within_any(point, &hazards)))
        })
    }

    fn follows_a_moved_target(&mut self, seen: &Seen<'_>, trace: &mut RunTrace) -> bool {
        if !self.goes_to_a_task() {
            return false;
        }
        let word = self.word().to_owned();
        let to = self.planner.resolve(seen, &word);
        if to == NOWHERE || to.distance_to(self.leg.to) <= A_TILE {
            return false;
        }
        self.leg.to = to;
        self.leg.to_tile = seen.city.world_to_tile(to);
        let tile = run_trace::tile(self.leg.to_tile);
        self.say(trace, format!("'{word}' moved to {tile}, re-planning"));
        self.plan_anew(seen, trace);
        true
    }

    fn plan_anew(&mut self, seen: &Seen<'_>, trace: &mut RunTrace) {
        let from = self.planner.standing_tile(seen);
        let path = self
            .planner
            .plan(seen, from, self.leg.to_tile, &self.leg.avoid);
        if path.is_empty() {
            let said = format!(
                "'{}' no longer reachable from {}, skipping",
                self.word(),
                run_trace::tile(from)
            );
            self.say(trace, said);
            self.held = Press::NONE;
            self.next_target(trace);
            return;
        }
        self.leg.ways = self.ways_along(seen, &path, self.leg.to);
        let said = format!(
            "re-planned to '{}' ({}, {} waypoints)",
            self.word(),
            self.day_time(),
            self.leg.ways.len()
        );
        self.say(trace, said);
    }

    // What holds her.

    /// Reads what she is pressed against: the ground round it is kept off until the next target.
    fn note_what_caught_her(&mut self, now: &Moment<'_>) {
        let seen = &now.seen;
        let city = seen.city;
        self.caught.at = city.world_to_tile(seen.her);
        let mut by = String::new();
        let mut away = Vec2::ZERO;
        for contact in now.met {
            away += contact.normal;
            let event = match contact.of {
                SolidOf::Event(id) => seen.events.now(id),
                _ => None,
            };
            let ground = if let Some(event) = event {
                event.row.id().clone_into(&mut by);
                self.planner.ground_round_body(seen, event.id)
            } else {
                if by.is_empty() {
                    // Inside what she touches, since the point is on its surface.
                    let inside = city.world_to_tile(contact.at - contact.normal);
                    by = if city.today.is_closed(inside) {
                        "a closure"
                    } else {
                        run_trace::tile_type(city.tile_at(inside))
                    }
                    .to_owned();
                }
                self.planner.ground_round_point(seen, contact.at)
            };
            for tile in ground {
                self.leg.avoid.insert(tile);
            }
        }
        self.caught.away = away.normalized();
        if by.is_empty() {
            by = if now.is_detained {
                "a hold"
            } else {
                "nothing solid (the crowd)"
            }
            .to_owned();
        }
        self.caught.by = by;
    }

    fn leave_it_out(&mut self, trace: &mut RunTrace) {
        let said = format!(
            "'{}' stuck fast at {} against {}, skipping",
            self.word(),
            run_trace::tile(self.caught.at),
            self.caught.by
        );
        self.say(trace, said);
        self.held = Press::NONE;
        self.next_target(trace);
    }

    fn wait(&mut self, delta: f64, now: &Moment<'_>, trace: &mut RunTrace) {
        let Some(Stall::Waits(waited)) = &mut self.stall else {
            return;
        };
        *waited += delta;
        if *waited >= WAITS {
            self.stall = None;
            // From where she waited, so that a look that finds her there still is the third in a row.
            self.leg.looked_at = now.seen.her;
            self.plan_anew(&now.seen, trace);
        }
    }

    fn try_to_come_free(&mut self, delta: f64, now: &Moment<'_>, trace: &mut RunTrace) {
        let Some(Stall::Tries {
            order,
            at,
            elapsed,
            from,
        }) = &mut self.stall
        else {
            return;
        };
        let heading = order[*at];
        let is_free = now.seen.her.distance_to(*from) >= FREE_BEYOND;
        if !is_free {
            *elapsed += delta;
            if *elapsed >= TRIES {
                *elapsed = 0.0;
                *at += 1;
                if *at >= order.len() {
                    *at = 0;
                    self.leg.rounds += 1;
                }
            }
        }
        // The rounds only grow as one ends, and the third ends it all.
        let has_failed = !is_free && self.leg.rounds >= ROUNDS;
        self.walk(&now.seen, heading);
        if !is_free && !has_failed {
            return;
        }
        self.stall = None;
        self.held = Press::NONE;
        self.leg.stands_for = 0;
        self.leg.looked_at = NOWHERE;
        if has_failed {
            self.leave_it_out(trace);
        } else {
            self.leg.rounds = 0;
            self.plan_anew(&now.seen, trace);
        }
    }

    // On calm ground.

    /// She walks to and fro until the baby sleeps: the meter fills only while she walks.
    fn settle(&mut self, now: &Moment<'_>, trace: &mut RunTrace) {
        let Some((point, goes_right)) = self.settles else {
            return;
        };
        let at = self.day_time();
        if now.baby_sleeps {
            self.settles = None;
            self.held = Press::NONE;
            self.say(trace, format!("baby settled at 'calm', {at} (day time)"));
            self.next_target(trace);
            return;
        }
        if !Tile::is_calm(now.seen.city.tile_type_at_world(point)) {
            self.settles = None;
            let tile = run_trace::tile(self.leg.to_tile);
            let said = format!("the calm ground at {tile} is gone, looking again, {at} (day time)");
            self.say(trace, said);
            self.look_for_the_target();
            return;
        }
        let side = if goes_right { Vec2::RIGHT } else { Vec2::LEFT };
        let offset = point + side * PACES - now.seen.her;
        if offset.length() <= PACE_ENDS_WITHIN {
            self.settles = Some((point, !goes_right));
        } else {
            self.walk(&now.seen, offset.normalized());
        }
    }

    // From a raised hand.

    /// Whether this step goes to running from a man who has raised his hand at her, until he has given up or is far off.
    fn runs_from_a_raised_hand(&mut self, now: &Moment<'_>, trace: &mut RunTrace) -> bool {
        let seen = &now.seen;
        if self.flees.is_some_and(|man| !is_still_after_her(seen, man)) {
            self.flees = None;
            self.held = Press::NONE;
            if !self.leg.ways.is_empty() {
                self.plan_anew(seen, trace);
            }
            return false;
        }
        if self.flees.is_none() {
            let man = live(seen)
                .find(|event| event.is.warning_by_his_hand_alone && !event.is.after_a_passer_by);
            if let Some(man) = man {
                self.flees = Some(man.id);
                let tile = run_trace::tile(seen.city.world_to_tile(man.place));
                let at = self.day_time();
                self.say(trace, format!("runs from the raised hand at {tile} ({at})"));
            }
        }
        let Some(man) = self.flees.and_then(|man| seen.events.now(man)) else {
            return false;
        };
        let along = seen
            .city
            .map
            .street_runs_along(seen.city.world_to_tile(seen.her));
        self.walk(seen, heading_away_from(man.place, seen.her, along));
        self.held.runs = true;
        true
    }
}

/// The live events that are not over, in the order they came.
fn live<'a>(seen: &Seen<'a>) -> impl Iterator<Item = &'a EventNow> {
    let events = seen.events;
    events
        .ids()
        .iter()
        .filter_map(|&id| events.now(id))
        .filter(|event| event.phase != EventPhase::Gone)
}

fn is_still_after_her(seen: &Seen<'_>, man: EventId) -> bool {
    seen.events.now(man).is_some_and(|man| {
        man.phase < EventPhase::Leaving
            && !man.is.given_up
            && man.place.distance_to(seen.her) < FLEES_WITHIN
    })
}

/// The way she runs from a man at `from`, one of the four compass points: along the street she is on, which runs `along`, to
/// its end away from him. In a junction or an alley no street runs, and the axis she is farther from him on wins.
fn heading_away_from(from: Vec2, here: Vec2, along: Cell) -> Vec2 {
    let offset = here - from;
    let is_across = match along {
        Cell::RIGHT => true,
        Cell::DOWN => false,
        _ => offset.x().abs() >= offset.y().abs(),
    };
    match (is_across, offset.x() >= 0.0, offset.y() >= 0.0) {
        (true, true, _) => Vec2::RIGHT,
        (true, false, _) => Vec2::LEFT,
        (false, _, true) => Vec2::DOWN,
        (false, _, false) => Vec2::UP,
    }
}

#[cfg(test)]
mod tests;
