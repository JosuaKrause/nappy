//! Replaces the text of `src/dev/debug_readout.gd` (with `FrameCost.readout_lines()` and
//! `FrameRecorder.view_lines()`) and the label of `src/dev/debug_mode_note.gd`: the developer's column of lines at the
//! right of the screen.
//!
//! **Its text is made a few times a second and not every picture**: thirty lines laid anew each picture would be a
//! cost in every record a phone sends.

use crate::{Costs, Switches};
use base::{Cell, Color, DayPhase, TileType, Vec2, run_trace, words};
use facts::{CityNow, WorldMap};
use paint::{DrawList, Drawn, Layer, Shape};
use ports::LiveEvents;
use rows::RunConfig;

/// How often the text is made anew, in seconds.
const INTERVAL: f64 = 0.25;

/// The upper left corner of the column and of the graph under it, in the px of the screen's design.
const AT: Vec2 = Vec2::new(960.0, 14.0);
pub const GRAPH_AT: Vec2 = Vec2::new(960.0, 660.0);
/// The color of the column's letters, and of the graph's ordinary bars and lines.
pub const READOUT_TEXT: Color = Color::with_alpha(1.0, 1.0, 1.0, 0.7);
const SIZE: f64 = 12.0;
/// From the top of one line to the top of the next: a line of this size and what the old theme puts between two.
const PITCH: f64 = 20.0;
/// The note's corner, mirrored from the column's, and its letters.
const NOTE_AT: Vec2 = Vec2::new(14.0, 14.0);
const NOTE_SIZE: f64 = 14.0;
const NOTE_TEXT: Color = Color::with_alpha(1.0, 1.0, 1.0, 0.85);

/// The ground she stands on.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Ground {
    City {
        tile: Cell,
        kind: TileType,
        calm: bool,
        alley: bool,
    },
    Building {
        tile: Cell,
    },
}

impl Ground {
    /// Her ground in the city, as today's ground has it.
    pub fn of_city(city: CityNow<'_>, at: Vec2) -> Self {
        let tile = city.world_to_tile(at);
        Self::City {
            tile,
            kind: city.tile_at(tile),
            calm: city.is_calm_zone(at),
            alley: city.is_alley(at),
        }
    }
}

/// What is out: the city's live events against the day's plans, what is still owed ahead of her and the crowd; in the
/// escape's building its live events alone.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Abroad {
    City {
        live: usize,
        planned: usize,
        owed: i64,
        crowd: usize,
    },
    Building {
        live: usize,
    },
}

/// The page's window: its size in the page's px and how many device px a page px is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Window {
    pub width: i64,
    pub height: i64,
    pub ratio: f64,
}

/// What the column says at one moment.
#[derive(Clone, Copy)]
pub struct ReadoutNow<'a> {
    pub seed: i64,
    /// The run's day, or the escape section's own number.
    pub day: i64,
    /// The day's title, empty for none.
    pub title: &'a str,
    pub phase: DayPhase,
    pub seconds_left: f64,
    pub ground: Ground,
    pub her_place: Vec2,
    /// Her speed in px a second over the ground, and how much faster than a walk it is.
    pub speed: f64,
    pub run_excess: f64,
    pub abroad: Abroad,
    pub events: &'a dyn LiveEvents,
    pub costs: Costs,
    /// `None` where the page does not say it.
    pub window: Option<Window>,
    /// The px the picture is drawn with.
    pub drawn: (i64, i64),
    /// The frame record's line, where one is kept.
    pub record: Option<&'a str>,
    /// What came into the baby's meter and went out of it in the last step, a second.
    pub incoming: f64,
    pub decay: f64,
}

/// The column.
pub struct Readout {
    build: String,
    skip: Vec<String>,
    settings: Vec<String>,
    wait: f64,
}

impl Readout {
    /// `build` is what the build calls itself; the run's skipped work and its own settings stand under the seed, so
    /// that a picture says what it measured.
    pub fn new(config: &RunConfig, build: &str) -> Self {
        let mut settings = Vec::new();
        if !config.settings_refusal().is_empty() {
            settings.push("settings refused, the game's own used:".to_owned());
            settings.push(config.settings_refusal().to_owned());
        }
        // One setting a line: the column is a few words wide.
        let set = config.settings_in_words();
        settings.extend(set.iter().map(|setting| format!("set  {setting}")));
        Self {
            build: build.to_owned(),
            skip: config.skip_words().to_vec(),
            settings,
            wait: 0.0,
        }
    }

    /// Whether a picture `delta` seconds after the one before makes the text anew: the first after the column is
    /// switched on, then every [`INTERVAL`], counted in the pictures' own time. Behind the title nothing is counted.
    pub fn is_due(&mut self, delta: f64, switches: &Switches) -> bool {
        if switches.is_in_the_title() {
            return false;
        }
        if !switches.writes_the_readout() {
            self.wait = 0.0;
            return false;
        }
        self.wait -= delta;
        if self.wait > 0.0 {
            return false;
        }
        self.wait = INTERVAL;
        true
    }

    /// The column's text, a line to each row.
    pub fn text(&self, now: &ReadoutNow<'_>) -> String {
        let title = match now.title {
            "" => String::new(),
            title => format!("   {}", title.to_lowercase()),
        };
        let mut lines = vec![
            format!("build {}", self.build),
            format!("seed  {}   day {}{title}", now.seed, now.day),
        ];
        if !self.skip.is_empty() {
            lines.push(format!("skip  {}", self.skip.join(", ")));
        }
        lines.extend(self.settings.iter().cloned());
        let phase = match now.phase {
            DayPhase::Walking => "walking",
            DayPhase::Returning => "returning",
            DayPhase::Over => "over",
        };
        lines.push(format!(
            "phase {phase}  {}s left",
            words::fixed(now.seconds_left, 0)
        ));
        match now.ground {
            Ground::City {
                tile,
                kind,
                calm,
                alley,
            } => {
                let yes = |is: bool| if is { "yes" } else { "no" };
                let kind = run_trace::tile_type(kind);
                lines.push(format!("tile  {}, {}  ({kind})", tile.x, tile.y));
                lines.push(format!("calm  {}    alley  {}", yes(calm), yes(alley)));
            }
            Ground::Building { tile } => {
                lines.push(format!("tile  {}, {}  (building)", tile.x, tile.y));
            }
        }
        let wide = |value: f64, decimals: usize| format!("{:>6}", words::fixed(value, decimals));
        lines.push(String::new());
        lines.push(format!("speed       {}", wide(now.speed, 1)));
        lines.push(format!("run excess  {}", wide(now.run_excess, 2)));
        lines.push(String::new());
        match now.abroad {
            Abroad::City {
                live,
                planned,
                owed,
                crowd,
            } => {
                lines.push(format!("events      {live:>6} live of {planned}"));
                lines.push(format!("ahead owed  {owed:>6}"));
                lines.push(format!("crowd       {crowd:>6}"));
            }
            Abroad::Building { live } => lines.push(format!("events      {live:>6} live")),
        }
        lines.push(format!(
            "nearest     {}",
            nearest(now.events, now.her_place)
        ));
        lines.push(String::new());
        let costs = now.costs;
        let worst = |ms: f64| format!("{:>5}", words::fixed(ms, 1));
        lines.push(format!("fps         {:>6}", costs.fps));
        lines.push(format!("draws       {:>6}", costs.draws));
        lines.push(format!("objects     {:>6}", costs.objects));
        lines.push(format!("primitives  {:>6}", costs.primitives));
        lines.push(format!("process     worst {} ms", worst(costs.process_ms)));
        lines.push(format!("physics     worst {} ms", worst(costs.physics_ms)));
        let window = now.window.map_or_else(
            || "unknown".to_owned(),
            |window| {
                let ratio = (window.ratio / 0.01 + 0.5).floor() * 0.01;
                let ratio = words::fixed(ratio, 2);
                format!("{}x{} @{ratio}", window.width, window.height)
            },
        );
        lines.push(format!("window      {window}"));
        lines.push(format!("drawn       {}x{}", now.drawn.0, now.drawn.1));
        lines.extend(now.record.map(str::to_owned));
        lines.push(String::new());
        lines.push(format!("incoming    {} /s", wide(now.incoming, 2)));
        lines.push(format!("decay       {} /s", wide(now.decay, 2)));
        lines.push(format!(
            "net         {} /s",
            wide(now.incoming - now.decay, 2)
        ));
        lines.push(String::new());
        lines.push("arrows/WASD walk".to_owned());
        lines.push("shift       run".to_owned());
        lines.push("esc         pause  (r restart, q quit)".to_owned());
        lines.join("\n")
    }
}

/// The closest live event and what it is doing: the line that says whether a warning ended when it should have.
fn nearest(events: &dyn LiveEvents, her: Vec2) -> String {
    let mut found = None;
    let mut best = f64::INFINITY;
    for now in events.ids().iter().filter_map(|id| events.now(*id)) {
        let distance = now.place.distance_to(her);
        if distance < best {
            best = distance;
            found = Some(now);
        }
    }
    let Some(now) = found else {
        return "none".to_owned();
    };
    let warning = if now.is.telegraphing {
        "telegraph"
    } else {
        "active"
    };
    // How loud it is now, of its own most, times its row's most.
    let share = events.seen(now.id).map_or(0.0, |seen| seen.intensity);
    format!(
        "{} {warning} age={}/{} {}px i={}",
        now.row.id(),
        words::fixed(now.age, 1),
        words::fixed(now.row.telegraphs_for(), 1),
        words::fixed(best, 0),
        words::fixed(share * now.row.peak(), 1),
    )
}

/// How far the old engine's font reaches over its base line at this size.
fn ascent(size: f64) -> f64 {
    (size * 2189.0 / 2048.0).ceil()
}

/// A line of the column or the note, its upper left corner at `at`, under the old outline of 5 px of black: the
/// painter lays an outline as wide as a quarter of that and at its alpha times the letters'.
fn line(list: &mut DrawList, words: &str, at: Vec2, size: f64, color: Color) {
    if words.is_empty() {
        return;
    }
    let outline = Color::BLACK.faded_to(0.9 / f64::from(color.a));
    let what = Shape::Text {
        words: words.to_owned(),
        at: at + Vec2::new(0.0, ascent(size)),
        size,
        outline: Some((5.0 / 4.0, outline)),
    };
    list.add(Drawn::new(Layer::Screen, 0.0, what).tinted(color));
}

/// Draws the column's text on the screen.
pub fn draw_readout(text: &str, list: &mut DrawList) {
    let mut at = AT;
    for words in text.split('\n') {
        line(list, words, at, SIZE, READOUT_TEXT);
        at += Vec2::new(0.0, PITCH);
    }
}

/// Draws the fixed note of a page asked for its readout ([`Switches::mode_note`]), above all else.
pub fn draw_mode_note(note: &str, list: &mut DrawList) {
    line(list, note, NOTE_AT, NOTE_SIZE, NOTE_TEXT);
}

#[cfg(test)]
mod tests;
