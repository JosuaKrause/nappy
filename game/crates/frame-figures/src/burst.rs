//! Replaces `src/telemetry/burst_recorder.gd` and `telemetry_shots.gd`: one bounded sequence of pictures a person asks
//! for, and what the run log's single pictures are allowed and called.
//!
//! **It takes no picture itself**: it names the next one when one is due, and the caller hands the name to the page
//! ([`ports::Page::keep_the_picture`]). One sequence at a time; every name is used once, by a number that no new day
//! resets.

use base::{Cell, Json, OrderedMap, RunTrace};

const TARGET_FPS: usize = 12;
/// In seconds. With the rate it is the most frames a sequence has, 36: the one after those would be due at the end.
const DURATION: f64 = 3.0;

struct Running {
    folder: String,
    context: String,
    started: i64,
    frames: Vec<(String, f64)>,
}

/// The sequences of a run.
#[derive(Default)]
pub struct Bursts {
    serial: u32,
    running: Option<Running>,
}

impl Bursts {
    pub fn is_active(&self) -> bool {
        self.running.is_some()
    }

    /// Starts a sequence at `now`, in microseconds. Refused while another runs and where nothing is drawn; each
    /// outcome is a line of the log.
    pub fn start(&mut self, now: i64, can_draw: bool, context: &str, trace: &mut RunTrace) -> bool {
        let refused = if self.running.is_some() {
            Some("burst refused: another burst is active")
        } else if !can_draw {
            Some("burst refused: no drawable viewport")
        } else {
            None
        };
        if let Some(why) = refused {
            trace.note("shot", why.to_owned());
            return false;
        }
        self.serial += 1;
        let folder = format!("burst-{now}-{:03}", self.serial);
        trace.note("shot", format!("burst started: {context} | asked/{folder}"));
        self.running = Some(Running {
            folder,
            context: context.to_owned(),
            started: now,
            frames: Vec::new(),
        });
        true
    }

    /// A picture was drawn at `now`: the name to keep it under, where one is due. A sequence past its time or its
    /// frames ends here, and its manifest is handed back in the second place.
    pub fn picture(
        &mut self,
        now: i64,
        trace: &mut RunTrace,
    ) -> (Option<String>, Option<Manifest>) {
        let Some(running) = &mut self.running else {
            return (None, None);
        };
        let elapsed = (now - running.started) as f64 / 1_000_000.0;
        if elapsed >= DURATION {
            return (None, self.finish(now, "duration", trace));
        }
        if elapsed < running.frames.len() as f64 / TARGET_FPS as f64 {
            return (None, None);
        }
        let file = format!("frame-{:04}.png", running.frames.len() + 1);
        let name = format!("asked/{}/{file}", running.folder);
        running.frames.push((file, elapsed));
        (Some(name), None)
    }

    /// Ends the running sequence, if one runs, for `reason`: a day or a run that ends calls this.
    pub fn cancel(&mut self, now: i64, reason: &str, trace: &mut RunTrace) -> Option<Manifest> {
        self.finish(now, reason, trace)
    }

    fn finish(&mut self, now: i64, reason: &str, trace: &mut RunTrace) -> Option<Manifest> {
        let running = self.running.take()?;
        let count = running.frames.len();
        let by_itself = reason == "duration" && count > 0;
        let ending = if !by_itself && count == 0 && reason == "duration" {
            "no frames captured before deadline"
        } else {
            reason
        };
        let status = if by_itself { "complete" } else { "cancelled" };
        trace.note("shot", format!("burst {status}: {count} frames | {ending}"));
        let text = |words: &str| Json::Text(words.to_owned());
        let record = |entries: Vec<(&str, Json)>| {
            let mut map = OrderedMap::new();
            for (name, value) in entries {
                map.insert(name.to_owned(), value);
            }
            Json::Record(map)
        };
        let frames = running.frames.into_iter().map(|(file, elapsed)| {
            record(vec![
                ("file", Json::Text(file)),
                ("elapsed_seconds", Json::Number(elapsed)),
            ])
        });
        let json = record(vec![
            ("schema_version", Json::Whole(1)),
            ("frames", Json::List(frames.collect())),
            (
                "duration_seconds",
                Json::Number((now - running.started) as f64 / 1_000_000.0),
            ),
            ("target_fps", Json::Whole(TARGET_FPS as i64)),
            ("context", text(&running.context)),
            ("status", text(status)),
            ("reason", text(ending)),
        ]);
        Some(Manifest {
            name: format!("asked/{}/burst.json", running.folder),
            text: json.write("\t", true),
        })
    }
}

/// The file that says what a sequence's frames are, which `tools/clip.py` reads.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Manifest {
    pub name: String,
    pub text: String,
}

/// The line of context a picture cannot carry, as the capture keys hand it on: the tile she is on (the first one
/// outside a city), her meters' levels where there is a baby, and which screen is up (`playing` for none).
pub fn capture_context(tile: Cell, meters: Option<(f64, f64)>, screen: &str) -> String {
    let meters = meters.map_or_else(
        || "no baby yet".to_owned(),
        |(excitement, sleepiness)| {
            let (excitement, sleepiness) = (excitement.round(), sleepiness.round());
            format!("exc {excitement}, sleep {sleepiness}")
        },
    );
    let screen = if screen.is_empty() { "playing" } else { screen };
    format!("({},{}) | {meters} | {screen}", tile.x, tile.y)
}

/// The most shots one day may produce, and the least seconds between two of them.
const PER_DAY: u32 = 6;
const SPACING: f64 = 3.0;

/// The allowance and the names of the run log's single pictures.
#[derive(Clone, Debug)]
pub struct Shots {
    taken_today: u32,
    last_at: f64,
    serial: u32,
}

impl Default for Shots {
    fn default() -> Self {
        Self {
            taken_today: 0,
            last_at: f64::NEG_INFINITY,
            serial: 0,
        }
    }
}

impl Shots {
    /// Whether a shot may be taken by itself at `clock`, in seconds on the open section's clock.
    pub fn allows(&self, clock: f64) -> bool {
        self.taken_today < PER_DAY && clock - self.last_at >= SPACING
    }

    pub fn take(&mut self, clock: f64) {
        self.taken_today += 1;
        self.last_at = clock;
    }

    /// One a person asked for: no allowance or spacing holds it back, and it counts.
    pub fn take_asked(&mut self) {
        self.taken_today += 1;
    }

    /// A new day, or a section tried again.
    pub fn restart_schedule(&mut self) {
        self.taken_today = 0;
        self.last_at = f64::NEG_INFINITY;
    }

    /// A new run.
    pub fn restart_names(&mut self) {
        self.serial = 0;
    }

    /// The next picture's name, by one count for the run: two are never called the same.
    pub fn next_name(&mut self, kind: &str, attempt_suffix: &str) -> String {
        self.serial += 1;
        format!("{:03}{attempt_suffix}-{kind}.png", self.serial)
    }
}

#[cfg(test)]
mod tests;
