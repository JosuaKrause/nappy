//! The record as the file the player downloads. Replaces `FrameLedger.report()` and the notes `frame_recorder.gd`
//! writes beside it.

use super::{BUCKETS, COUNTER_NAMES, Counter, Ledger, Row};
use base::work_budgets::{BUDGET_USEC, WORK_AHEAD_BUDGET_USEC};
use base::{Bucket, Json, OrderedMap};

fn record(entries: impl IntoIterator<Item = (String, Json)>) -> Json {
    let mut map = OrderedMap::new();
    for (name, value) in entries {
        map.insert(name, value);
    }
    Json::Record(map)
}

fn named(entries: Vec<(&str, Json)>) -> impl Iterator<Item = (String, Json)> {
    entries
        .into_iter()
        .map(|(name, value)| (name.to_owned(), value))
}

fn number(value: f64) -> Json {
    Json::Number(value)
}

fn whole(value: usize) -> Json {
    Json::Whole(value as i64)
}

fn percentile(sorted: &[i64], fraction: f64) -> f64 {
    let at = (sorted.len() as f64 * fraction).ceil() as usize;
    sorted
        .get(at.saturating_sub(1))
        .map_or(0.0, |us| *us as f64 / 1000.0)
}

/// The mean of each bucket over `rows`, in milliseconds.
fn means(rows: &[&Row]) -> Json {
    record(BUCKETS.into_iter().map(|bucket| {
        let spent: i64 = rows.iter().map(|row| row.spent[bucket as usize]).sum();
        let mean = spent as f64 / 1000.0 / rows.len().max(1) as f64;
        (bucket.name().to_owned(), number(mean))
    }))
}

impl Ledger {
    /// Which of `rows` had which largest cost, the causes in the order they were first met.
    fn causes(&self, rows: &[&Row]) -> Json {
        let mut counted: OrderedMap<String, i64> = OrderedMap::new();
        for row in rows {
            let cause = self.slow_cause(row).to_owned();
            let before = counted.get(&cause).copied().unwrap_or(0);
            counted.insert(cause, before + 1);
        }
        record(
            counted
                .iter()
                .map(|(cause, many)| (cause.clone(), Json::Whole(*many))),
        )
    }

    fn columns() -> Vec<String> {
        let mut names = vec!["start_usec".to_owned(), "frame_usec".to_owned()];
        names.push("slow".to_owned());
        names.extend(BUCKETS.map(|bucket| format!("{}_usec", bucket.name())));
        names.extend(COUNTER_NAMES.map(str::to_owned));
        names
    }

    fn summary(&self) -> Json {
        let kept: Vec<&Row> = self.rows().collect();
        let sorted = |length: &dyn Fn(&Row) -> i64| {
            let mut all: Vec<i64> = kept.iter().map(|row| length(row)).collect();
            all.sort_unstable();
            all
        };
        let lengths = sorted(&|row| row.length);
        let without = sorted(&|row| row.length - row.spent[Bucket::Rig as usize]);
        let over = |all: &[i64]| whole(all.iter().filter(|us| **us > self.display_budget).count());
        let most = |all: &[i64]| number(all.last().map_or(0.0, |us| *us as f64 / 1000.0));
        let slow: Vec<&Row> = kept.iter().copied().filter(|row| row.slow).collect();
        let (with, clear): (Vec<&Row>, Vec<&Row>) = slow
            .iter()
            .partition(|row| row.counter(Counter::SceneryJobs) > 0);
        let draws = |row: &&Row| row.spent[Bucket::UnitDraw as usize];
        let unit_over = kept
            .iter()
            .filter(|row| draws(row) > WORK_AHEAD_BUDGET_USEC)
            .count();
        let unit_most = kept.iter().map(draws).max().unwrap_or(0);
        record(named(vec![
            ("frames", whole(kept.len())),
            ("slow_frames", whole(slow.len())),
            (
                "display_budget_ms",
                number(self.display_budget as f64 / 1000.0),
            ),
            ("slow_after_ms", number(self.slow_after as f64 / 1000.0)),
            ("frame_p50_ms", number(percentile(&lengths, 0.5))),
            ("frame_p95_ms", number(percentile(&lengths, 0.95))),
            ("frame_p99_ms", number(percentile(&lengths, 0.99))),
            ("frame_max_ms", most(&lengths)),
            ("frames_over_budget", over(&lengths)),
            (
                "frame_without_rig_p50_ms",
                number(percentile(&without, 0.5)),
            ),
            (
                "frame_without_rig_p95_ms",
                number(percentile(&without, 0.95)),
            ),
            (
                "frame_without_rig_p99_ms",
                number(percentile(&without, 0.99)),
            ),
            ("frame_without_rig_max_ms", most(&without)),
            ("frames_over_budget_without_rig", over(&without)),
            ("mean_ms_per_frame", means(&kept)),
            ("mean_ms_per_slow_frame", means(&slow)),
            ("largest_cost_in_slow_frames", self.causes(&slow)),
            ("unit_draw_frames_over_budget", whole(unit_over)),
            ("unit_draw_max_ms", number(unit_most as f64 / 1000.0)),
            ("slow_frames_with_scenery_jobs", whole(with.len())),
            ("mean_ms_per_slow_frame_with_scenery_jobs", means(&with)),
            (
                "largest_cost_in_slow_frames_with_scenery_jobs",
                self.causes(&with),
            ),
            ("slow_frames_without_scenery_jobs", whole(clear.len())),
            ("mean_ms_per_slow_frame_without_scenery_jobs", means(&clear)),
            (
                "largest_cost_in_slow_frames_without_scenery_jobs",
                self.causes(&clear),
            ),
        ]))
    }

    /// The whole record as the file's text. `environment` is what the caller says of the build, the run and the
    /// window; the record adds its own budgets to it and nothing of the machine.
    pub fn report(&self, environment: &[(&str, Json)]) -> String {
        let rows = self.rows().map(|row| {
            let head = [row.start, row.length, i64::from(row.slow)];
            let all = head.into_iter().chain(row.spent).chain(row.counters);
            Json::List(all.map(Json::Whole).collect())
        });
        let mut about = vec![
            ("display_budget_usec", Json::Whole(self.display_budget)),
            ("scenery_budget_usec", Json::Whole(BUDGET_USEC)),
            ("unit_draw_budget_usec", Json::Whole(WORK_AHEAD_BUDGET_USEC)),
        ];
        about.extend(environment.iter().cloned());
        let columns = Self::columns().into_iter().map(Json::Text).collect();
        record(named(vec![
            ("schema", Json::Text("nappy-frame-record".to_owned())),
            ("schema_version", Json::Whole(3)),
            ("capacity", whole(self.capacity)),
            ("retained", whole(self.count())),
            ("overwritten", Json::Whole(self.overwritten as i64)),
            ("slow_frames_ever", Json::Whole(self.slow_pictures as i64)),
            ("columns", Json::List(columns)),
            ("rows", Json::List(rows.collect())),
            ("summary", self.summary()),
            ("environment", record(named(about))),
        ]))
        .write("", true)
    }
}
