//! Replaces `src/telemetry/frame_trace.gd` and `frame_trace_buffer.gd`: the raw intervals between presented pictures,
//! each with what was going on in it, kept apart from the run log.
//!
//! The columns of the old file that count the engine's own objects and nodes are left out: there are none here.

use base::{Json, OrderedMap};

const CAPACITY: usize = 36_000;
/// What is not sampled at the start of play, in microseconds.
const WARMUP: i64 = 5_000_000;

/// What was going on at one presented picture.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Sample {
    pub picture: i64,
    pub steps: i64,
    pub draw_calls: i64,
    pub live_events: i64,
    pub crowd_agents: i64,
    pub player_x_millipx: i64,
    pub player_y_millipx: i64,
    pub day: i64,
    pub readout_on: i64,
    pub graph_on: i64,
    pub telemetry_on: i64,
}

impl Sample {
    fn values(self) -> [i64; 11] {
        [
            self.picture,
            self.steps,
            self.draw_calls,
            self.live_events,
            self.crowd_agents,
            self.player_x_millipx,
            self.player_y_millipx,
            self.day,
            self.readout_on,
            self.graph_on,
            self.telemetry_on,
        ]
    }
}

const COLUMNS: [&str; 13] = [
    "post_draw_usec",
    "interval_usec",
    "process_frame",
    "physics_frame",
    "draw_calls",
    "live_events",
    "crowd_agents",
    "player_x_millipx",
    "player_y_millipx",
    "day",
    "readout_on",
    "graph_on",
    "telemetry_on",
];

/// The samples: the first [`CAPACITY`] are kept, so a full one never loses the hitch it has, and the rest are counted.
#[derive(Clone, Debug)]
pub struct Trace {
    capacity: usize,
    rows: Vec<[i64; 13]>,
    dropped: u64,
    previous: Option<i64>,
    started: Option<i64>,
}

impl Trace {
    pub fn new(capacity: usize) -> Self {
        let capacity = capacity.clamp(1, CAPACITY);
        Self {
            capacity,
            rows: Vec::with_capacity(capacity),
            dropped: 0,
            previous: None,
            started: None,
        }
    }

    /// A picture was presented at `now`, in microseconds. `is_playing` is false on a pause, the title and a day that
    /// is over: the interval breaks there, so that going on does not make a slow picture of the wait.
    pub fn presented(&mut self, now: i64, is_playing: bool, sample: Sample) {
        if !is_playing {
            self.previous = None;
            if self.rows.is_empty() {
                self.started = None;
            }
            return;
        }
        let started = *self.started.get_or_insert(now);
        if now - started < WARMUP {
            return;
        }
        if self.rows.len() == self.capacity {
            self.dropped += 1;
            return;
        }
        let mut row = [0; 13];
        row[0] = now;
        row[1] = self.previous.map_or(0, |previous| now - previous);
        row[2..].copy_from_slice(&sample.values());
        self.previous = Some(now);
        self.rows.push(row);
    }

    /// The file's text: the samples, and percentiles and budgets over the intervals that are some. `refresh_hz` is
    /// -1 where the display does not say it.
    pub fn report(&self, refresh_hz: f64, environment: &[(&str, Json)]) -> String {
        let mut intervals: Vec<i64> = self.rows.iter().map(|row| row[1]).collect();
        intervals.retain(|interval| *interval > 0);
        intervals.sort_unstable();
        let at = |fraction: f64| {
            let place = (intervals.len() as f64 * fraction).ceil() as usize;
            let us = intervals.get(place.saturating_sub(1)).copied();
            Json::Number(us.unwrap_or(0) as f64 / 1000.0)
        };
        let over = |budget: f64| {
            let many = intervals.iter().filter(|us| **us as f64 > budget).count();
            Json::Whole(many as i64)
        };
        let budget = |hz: f64| 1_000_000.0 / hz;
        let (refresh_budget, over_refresh) = if refresh_hz > 0.0 {
            (1000.0 / refresh_hz, over(budget(refresh_hz)))
        } else {
            (0.0, Json::Whole(0))
        };
        let mut summary = OrderedMap::new();
        for (name, value) in [
            ("intervals", Json::Whole(intervals.len() as i64)),
            ("p50_ms", at(0.5)),
            ("p95_ms", at(0.95)),
            ("p99_ms", at(0.99)),
            ("max_ms", at(1.0)),
            ("over_60hz_budget", over(budget(60.0))),
            ("over_30hz_budget", over(budget(30.0))),
            ("over_refresh_budget", over_refresh),
            ("refresh_budget_ms", Json::Number(refresh_budget)),
        ] {
            summary.insert(name.to_owned(), value);
        }
        let mut about = OrderedMap::new();
        for (name, value) in environment {
            about.insert((*name).to_owned(), value.clone());
        }
        let row = |row: &[i64; 13]| Json::List(row.iter().copied().map(Json::Whole).collect());
        let mut file = OrderedMap::new();
        for (name, value) in [
            ("schema_version", Json::Whole(2)),
            ("capacity", Json::Whole(self.capacity as i64)),
            ("retained", Json::Whole(self.rows.len() as i64)),
            ("dropped_after_capacity", Json::Whole(self.dropped as i64)),
            (
                "columns",
                Json::List(COLUMNS.map(|name| Json::Text(name.to_owned())).to_vec()),
            ),
            ("samples", Json::List(self.rows.iter().map(row).collect())),
            ("summary", Json::Record(summary)),
            ("environment", Json::Record(about)),
        ] {
            file.insert(name.to_owned(), value);
        }
        Json::Record(file).write("", true)
    }
}

#[cfg(test)]
mod tests;
