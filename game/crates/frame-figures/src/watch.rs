//! Replaces `src/telemetry/frame_watch.gd` and `frame_cost.gd`: what the pictures cost, once a second, in the run log
//! and in the readout.
//!
//! **The worst picture of the second is on the line, not an average**: a hitch hides in a mean. The figures are handed
//! in with each picture, since no part reads a clock or knows the card.

use base::{Cell, RunTrace, run_trace};

/// What one picture cost.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Pictured {
    /// Since the picture before.
    pub seconds: f64,
    /// What the longest of this picture's steps took, not their sum: the old `physics` figure is the worst single
    /// step of a second. And what the rest of its work took.
    pub longest_step_ms: f64,
    pub work_ms: f64,
    /// Calls to the card, lines on the list, triangles drawn.
    pub draws: i64,
    pub objects: i64,
    pub primitives: i64,
}

/// What the second before cost, as the log and the readout both say it.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Costs {
    /// Pictures a second.
    pub fps: i64,
    pub draws: i64,
    pub objects: i64,
    pub primitives: i64,
    /// The longest work of one picture beside its steps, and the longest single step.
    pub process_ms: f64,
    pub physics_ms: f64,
}

/// The running second.
#[derive(Clone, Debug, Default)]
pub struct FrameWatch {
    since: f64,
    worst: f64,
    pictures: i64,
    step_worst: f64,
    work_worst: f64,
    costs: Costs,
    /// The mean of the pictures already seen this second, and the worst one past twice it.
    sum: f64,
    seen: u32,
    spike: Option<(f64, f64, String)>,
    /// Her tile and the live events of the picture before, so that a spike says what changed.
    tile: Cell,
    events: usize,
}

/// How long one line covers, in seconds.
const INTERVAL: f64 = 1.0;

impl FrameWatch {
    /// What the last whole second cost.
    pub fn costs(&self) -> Costs {
        self.costs
    }

    /// One picture. `scene` answers her tile and the live events and is given only where spikes are watched for;
    /// `trace` takes the lines.
    pub fn picture(
        &mut self,
        picture: Pictured,
        scene: Option<&dyn Fn() -> (Cell, usize)>,
        trace: &mut RunTrace,
    ) {
        self.worst = self.worst.max(picture.seconds);
        if let Some(scene) = scene {
            let (tile, events) = scene();
            self.watch_for_a_spike(picture.seconds, tile, events);
        }
        self.pictures += 1;
        self.step_worst = self.step_worst.max(picture.longest_step_ms);
        self.work_worst = self.work_worst.max(picture.work_ms);
        self.since += picture.seconds;
        if self.since < INTERVAL {
            return;
        }
        self.costs = Costs {
            fps: self.pictures,
            draws: picture.draws,
            objects: picture.objects,
            primitives: picture.primitives,
            process_ms: self.work_worst,
            physics_ms: self.step_worst,
        };
        if let Some((delta, mean, what)) = self.spike.take() {
            let text = format!(
                "{:.1}ms, mean {:.1}ms — {what}",
                delta * 1000.0,
                mean * 1000.0
            );
            trace.note("spike", text);
        }
        trace.note("frame", self.line());
        self.close_the_second();
    }

    fn line(&self) -> String {
        let costs = self.costs;
        format!(
            "fps {}, worst frame {:.1}ms, draws {}, objects {}, primitives {}, process {:.2}ms, physics {:.2}ms",
            costs.fps,
            self.worst * 1000.0,
            costs.draws,
            costs.objects,
            costs.primitives,
            costs.process_ms,
            costs.physics_ms
        )
    }

    /// Everything put back for a new day, a rewound one too. What the last second cost stays on the readout.
    pub fn restart(&mut self) {
        self.close_the_second();
    }

    fn close_the_second(&mut self) {
        self.since = 0.0;
        self.worst = 0.0;
        self.pictures = 0;
        self.step_worst = 0.0;
        self.work_worst = 0.0;
        self.sum = 0.0;
        self.seen = 0;
        self.spike = None;
    }

    /// Against the mean of the pictures before this one, so that a long one does not raise its own bar; the first of a
    /// second is never one, and only the worst of a second is kept.
    fn watch_for_a_spike(&mut self, delta: f64, tile: Cell, events: usize) {
        if self.seen > 0 {
            let mean = self.sum / f64::from(self.seen);
            let worst = self.spike.as_ref().map_or(0.0, |spike| spike.0);
            if delta > 2.0 * mean && delta > worst {
                let mut changes = Vec::new();
                if tile != self.tile {
                    changes.push(format!("her tile changed to {}", run_trace::tile(tile)));
                }
                if events != self.events {
                    changes.push(format!("live events {} -> {events}", self.events));
                }
                let what = if changes.is_empty() {
                    "nothing else changed that frame".to_owned()
                } else {
                    changes.join(", ")
                };
                self.spike = Some((delta, mean, what));
            }
        }
        self.sum += delta;
        self.seen += 1;
        self.tile = tile;
        self.events = events;
    }
}

#[cfg(test)]
mod tests;
