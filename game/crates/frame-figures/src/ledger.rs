//! Replaces `src/telemetry/frame_ledger.gd`, `frame_record.gd`, `frame_record_timing.gd` and the arithmetic of
//! `frame_recorder.gd`: every picture's time by system, for the last few minutes of play.
//!
//! **A picture runs from one call of the page to the next**, and its time is spent in [`Bucket`]s, one at a time: a
//! switch charges what passed since the last one to the bucket that was running. So the buckets of a closed picture
//! add up to its length exactly, what no named system claims staying in the rests. Every moment is handed in, in
//! microseconds.
//!
//! **A slow picture is one that ran into the next refresh**: longer than one and a half display budgets. One whose work
//! fitted inside one budget was held up outside it and is named so rather than after its largest small bucket.

mod report;

use base::{Bucket, DrawKind, FrameTiming, words};

/// About five minutes at 60 pictures a second.
pub const CAPACITY: usize = 18_000;

/// The buckets in the order the record writes them.
pub(crate) const BUCKETS: [Bucket; 14] = [
    Bucket::PhysicsRest,
    Bucket::ProcessRest,
    Bucket::Scenery,
    Bucket::Crowd,
    Bucket::Influence,
    Bucket::Events,
    Bucket::Cues,
    Bucket::Draw,
    Bucket::Render,
    Bucket::Wait,
    Bucket::PhysicsTail,
    Bucket::Rig,
    Bucket::Resistance,
    Bucket::UnitDraw,
];

/// The readout's short name of a bucket, so that three costs fit its width.
fn short_name(bucket: Bucket) -> &'static str {
    match bucket {
        Bucket::PhysicsRest => "phys",
        Bucket::ProcessRest => "proc",
        Bucket::Scenery => "scenery",
        Bucket::Crowd => "crowd",
        Bucket::Influence => "infl",
        Bucket::Events => "events",
        Bucket::Cues => "cues",
        Bucket::Draw => "draw",
        Bucket::Render => "render",
        Bucket::Wait => "wait",
        Bucket::PhysicsTail => "tail",
        Bucket::Rig => "rig",
        Bucket::Resistance => "resist",
        Bucket::UnitDraw => "udraw",
    }
}

/// What is counted in a picture beside its time, in the order the record's columns stand.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Counter {
    PhysicsSteps,
    /// Timed entry points: what the record's own cost grows with.
    TimerCalls,
    /// Pieces of the city laid out ahead of their turn.
    SceneryJobs,
    /// 1 for a picture that was drawn.
    Drawn,
    DrawCalls,
    CrowdAgents,
    LiveEvents,
    PlayerX,
    PlayerY,
    Day,
    /// The page's number of the picture.
    Picture,
    DrawsCrowd,
    DrawsEvents,
    DrawsHalos,
    DrawsScenery,
    DrawsBadges,
    DrawsPlayer,
    DrawsOther,
    /// 1 in a picture of day 1's opening shot.
    OpeningShot,
    /// The harbor's small pictures on the list.
    WaterPictures,
}

const COUNTERS: usize = 20;

const COUNTER_NAMES: [&str; COUNTERS] = [
    "physics_steps",
    "timer_calls",
    "jobs_scenery",
    "drawn",
    "draw_calls",
    "crowd_agents",
    "live_events",
    "player_x",
    "player_y",
    "day",
    "process_frame",
    "draws_crowd",
    "draws_events",
    "draws_halos",
    "draws_scenery",
    "draws_badges",
    "draws_player",
    "draws_other",
    "opening_shot",
    "water_pictures",
];

/// One picture of the record.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Row {
    pub start: i64,
    pub length: i64,
    pub slow: bool,
    pub spent: [i64; BUCKETS.len()],
    pub counters: [i64; COUNTERS],
}

impl Row {
    /// What the picture's work took: its length without its wait.
    pub fn work(&self) -> i64 {
        self.length - self.spent[Bucket::Wait as usize]
    }

    pub fn counter(&self, counter: Counter) -> i64 {
        self.counters[counter as usize]
    }

    /// The `n` largest costs, largest first, the wait never among them; level ones in the record's order.
    fn top_costs(&self, n: usize) -> Vec<(Bucket, i64)> {
        let mut costs: Vec<(Bucket, i64)> = BUCKETS
            .into_iter()
            .filter(|bucket| *bucket != Bucket::Wait)
            .map(|bucket| (bucket, self.spent[bucket as usize]))
            .collect();
        costs.sort_by_key(|(_, cost)| -cost);
        costs.truncate(n);
        costs
    }
}

/// The record.
#[derive(Clone, Debug)]
pub struct Ledger {
    capacity: usize,
    display_budget: i64,
    slow_after: i64,
    rows: Vec<Row>,
    /// Where the next row goes once the ring is full.
    next: usize,
    overwritten: u64,
    /// Slow pictures among every one ever kept.
    slow_pictures: u64,
    last_slow: Row,
    /// The open picture.
    open: Row,
    current: Bucket,
    since: i64,
    /// Whether a picture is open.
    is_open: bool,
    /// Whether the open picture is kept when it closes: a paused one, the title and a summary are timed and not kept.
    keep: bool,
    /// Whether the picture that closed last was kept, so that the newest row is its.
    just_kept: bool,
    /// The readout's line and the slow picture it was written for.
    line: (u64, String),
}

impl Ledger {
    /// A record of at most `rows` pictures on a display that refreshes every `display_budget` microseconds.
    pub fn new(rows: usize, display_budget: i64) -> Self {
        let capacity = rows.clamp(1, CAPACITY);
        Self {
            capacity,
            display_budget,
            slow_after: display_budget * 3 / 2,
            rows: Vec::with_capacity(capacity),
            next: 0,
            overwritten: 0,
            slow_pictures: 0,
            last_slow: Row::default(),
            open: Row::default(),
            current: Bucket::ProcessRest,
            since: 0,
            is_open: false,
            keep: false,
            just_kept: false,
            line: (0, String::new()),
        }
    }

    /// Charges the time since the last switch to the bucket that was running, starts `bucket`, and answers the one
    /// that was running.
    pub fn switch_to(&mut self, bucket: Bucket, now: i64) -> Bucket {
        self.open.spent[self.current as usize] += now - self.since;
        self.since = now;
        std::mem::replace(&mut self.current, bucket)
    }

    /// The page asks for a picture: the one before closes, and what follows is this one's.
    pub fn begin_picture(&mut self, now: i64) {
        self.just_kept = self.is_open && self.keep;
        if self.is_open {
            self.switch_to(self.current, now);
            if self.keep {
                self.keep_the_picture(now - self.open.start);
            }
        }
        self.open = Row {
            start: now,
            ..Row::default()
        };
        self.since = now;
        self.current = Bucket::ProcessRest;
        self.is_open = true;
        self.keep = false;
    }

    /// A step of the world begins.
    pub fn physics_step(&mut self, now: i64) {
        self.add(Counter::PhysicsSteps, 1);
        self.switch_to(Bucket::PhysicsRest, now);
    }

    /// The steps are done: what follows is the picture's own.
    pub fn steps_done(&mut self, now: i64) {
        self.switch_to(Bucket::ProcessRest, now);
    }

    /// The list of what is drawn is being made.
    pub fn draw(&mut self, now: i64) {
        self.switch_to(Bucket::Draw, now);
    }

    /// The list is being carried out on the card.
    pub fn render(&mut self, now: i64) {
        self.switch_to(Bucket::Render, now);
    }

    /// The picture is drawn: what follows is waiting.
    pub fn drawn(&mut self, now: i64) {
        self.switch_to(Bucket::Wait, now);
        self.set(Counter::Drawn, 1);
    }

    /// Keeps the open picture when it closes.
    pub fn keep_this_picture(&mut self, keep: bool) {
        self.keep = keep;
    }

    pub fn is_keeping(&self) -> bool {
        self.keep
    }

    pub fn add(&mut self, counter: Counter, amount: i64) {
        self.open.counters[counter as usize] += amount;
    }

    pub fn set(&mut self, counter: Counter, value: i64) {
        self.open.counters[counter as usize] = value;
    }

    /// Counts `many` things of a kind on the picture's list ([`paint::DrawList::counts`]).
    pub fn drew_many(&mut self, kind: DrawKind, many: usize) {
        let counter = match kind {
            DrawKind::Crowd => Counter::DrawsCrowd,
            DrawKind::Events => Counter::DrawsEvents,
            DrawKind::Halos => Counter::DrawsHalos,
            DrawKind::Scenery => Counter::DrawsScenery,
            DrawKind::Badges => Counter::DrawsBadges,
            DrawKind::Player => Counter::DrawsPlayer,
            DrawKind::Other => Counter::DrawsOther,
        };
        self.add(counter, many as i64);
    }

    fn keep_the_picture(&mut self, length: i64) {
        let row = Row {
            length,
            slow: length > self.slow_after,
            ..self.open
        };
        if row.slow {
            self.slow_pictures += 1;
            self.last_slow = row;
        }
        if self.rows.len() < self.capacity {
            self.rows.push(row);
        } else {
            self.rows[self.next] = row;
            self.overwritten += 1;
        }
        self.next = (self.next + 1) % self.capacity;
    }

    /// The kept pictures, oldest first.
    pub fn rows(&self) -> impl Iterator<Item = &Row> {
        let first = if self.rows.len() < self.capacity {
            0
        } else {
            self.next
        };
        self.rows[first..].iter().chain(&self.rows[..first])
    }

    pub fn count(&self) -> usize {
        self.rows.len()
    }

    /// What a slow picture is named after: its largest cost, or `outside_callbacks` when its work fitted inside one
    /// display budget.
    pub fn slow_cause(&self, row: &Row) -> &'static str {
        if row.work() < self.display_budget {
            return "outside_callbacks";
        }
        row.top_costs(1)[0].0.name()
    }

    /// The time of each bucket, in milliseconds, of the picture that closed as this one began, under the names the
    /// page's figures take ([`Bucket::name`]), so that what a picture costs by system stands in the file the page
    /// already saves. `None` where that picture was not kept (paused, the title, a summary), so that the root, asking
    /// once a picture, is never told one picture twice.
    pub fn last_by_system(&self) -> Option<impl Iterator<Item = (&'static str, f64)>> {
        if !self.just_kept {
            return None;
        }
        let newest = (self.next + self.capacity - 1) % self.capacity;
        let row = self.rows.get(newest)?;
        Some(
            BUCKETS
                .into_iter()
                .filter(|bucket| *bucket != Bucket::Wait)
                .map(move |bucket| (bucket.name(), row.spent[bucket as usize] as f64 / 1000.0)),
        )
    }

    /// The readout's line: the last slow picture's length and what its work took, then its three largest costs, or
    /// fewer where `fits` says they are too wide. Written once a slow picture.
    pub fn readout_line(&mut self, fits: &dyn Fn(&str) -> bool) -> &str {
        if self.slow_pictures == 0 {
            return "slow  none yet";
        }
        if self.line.0 != self.slow_pictures {
            let row = self.last_slow;
            let ms = |us: i64| words::fixed(us as f64 / 1000.0, 1);
            let head = format!("slow {}/{} ms", ms(row.length), ms(row.work()));
            let mut line = format!("{head}  outside callbacks");
            if self.slow_cause(&row) != "outside_callbacks" {
                for n in [3, 2, 1] {
                    let parts: Vec<String> = row
                        .top_costs(n)
                        .into_iter()
                        .map(|(bucket, cost)| format!("{} {}", short_name(bucket), ms(cost)))
                        .collect();
                    line = format!("{head}  {}", parts.join("  "));
                    if fits(&line) {
                        break;
                    }
                }
            }
            self.line = (self.slow_pictures, line);
        }
        &self.line.1
    }
}

/// The record while one part's call is timed: what that part, or the root round it, is handed as [`FrameTiming`].
/// Lent for one call. `clock` answers in milliseconds, as the page's does.
pub struct Timed<'a> {
    pub ledger: &'a mut Ledger,
    pub clock: &'a dyn Fn() -> f64,
}

/// The page's milliseconds as the record's microseconds.
pub(crate) fn microseconds(milliseconds: f64) -> i64 {
    (milliseconds * 1000.0).round() as i64
}

impl FrameTiming for Timed<'_> {
    fn is_on(&self) -> bool {
        true
    }

    fn enter(&mut self, bucket: Bucket) -> Bucket {
        self.ledger.add(Counter::TimerCalls, 1);
        self.ledger.switch_to(bucket, microseconds((self.clock)()))
    }

    fn leave(&mut self, previous: Bucket) {
        self.ledger
            .switch_to(previous, microseconds((self.clock)()));
    }

    fn drew(&mut self, kind: DrawKind) {
        self.ledger.drew_many(kind, 1);
    }
}

#[cfg(test)]
mod tests;
