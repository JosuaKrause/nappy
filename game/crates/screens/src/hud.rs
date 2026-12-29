//! The clock, the two meters, the day's task, the lessons and her words. Replaces `src/ui/hud.gd` and
//! `scenes/ui/hud.tscn`.
//!
//! The header and the baby's state are developer's lines and show in a developer's build only. Each line's clock
//! counts seconds of play: a second the game is stopped for is not one a line was read in.

use crate::hud_lines::{HudLines, Teach};
use crate::meter::MeterBar;
use crate::text::{Paper, Style, break_at_sentences, centered, help, line};
use crate::way::{Camera, HomeArrow};
use base::floats::{maxf, minf};
use base::ground_rule::GroundRule;
use base::{BabyState, Color, Vec2, palette, screen, tuning};
use facts::RunState;
use paint::DrawList;
use ports::{BabyNow, HerNow, ScreenFit, Told};
use rows::resistance_steps::{self, Step};
use rows::{DaySpec, EventDef, texts};

/// How long the first day's line stays, and a mark's words.
const TEACH_SECONDS: f64 = 7.0;
/// How long she stands, having walked today, before the pause is named.
const TEACH_PAUSE_AFTER: f64 = 3.0;
/// How long the run lesson stays past the chaser's warning.
const TEACH_RUN_SECONDS: f64 = 5.0;
const ANNOUNCEMENT_SECONDS: f64 = 7.0;
/// Below so many seconds left the clock turns red.
const URGENT_UNDER: f64 = 60.0;
/// How solid the dark line round each of the HUD's lines is.
const OUTLINE_SOLID: f64 = 0.9;

const CREAM: Color = Color::new(0.94, 0.9, 0.83);
const URGENT: Color = Color::hex(0xe5765f);
/// The two lines low in the picture: top, size, outline and the width the first wraps to.
const TEACH_TOP: f64 = 514.0;
const TEACH_SIZE: f64 = 38.0;
const TEACH_OUTLINE: f64 = 12.0;
const TEACH_WIDTH: f64 = 1040.0;
const THOUGHT_TOP: f64 = 598.0;
const THOUGHT_SIZE: f64 = 26.0;
const THOUGHT_OUTLINE: f64 = 8.0;
/// The column of meters: low on the left, or under the header where a thumb walks.
const METERS_LOW: (f64, f64) = (18.0, 584.0);
/// The teaching label grows upward from here once its lines are taller than its own 60 px.
const TEACH_FOOT: f64 = 574.0;
const METERS_HIGH: (f64, f64) = (18.0, 40.0);
const METER_WIDTH: f64 = 280.0;
const METER_HEIGHT: f64 = 33.0;
const METER_GAP: f64 = 6.0;
/// Where the clock, the pause button and the meters under a thumb's header end: above it the top of the picture is theirs.
pub(crate) const TOP_ENDS: f64 = METERS_HIGH.1 + 2.0 * METER_HEIGHT + METER_GAP;

static THRESHOLDS: [f64; 2] = [
    tuning::EXCITEMENT_CALM_THRESHOLD,
    tuning::EXCITEMENT_WAKE_THRESHOLD,
];

/// What the run's configuration decides about the HUD.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct HudSetup {
    pub is_debug: bool,
    pub is_invincible: bool,
    /// The control lessons were learned before this run: none is said.
    pub lessons_learned: bool,
}

/// What the HUD reads at each picture.
#[derive(Clone, Copy)]
pub struct HudNow<'a> {
    pub run: &'a RunState,
    pub baby: Option<&'a BabyNow>,
    pub her: Option<&'a HerNow>,
    pub ground: &'a GroundRule,
    /// The game is stopped: a screen is up, or a beat holds.
    pub is_stopped: bool,
    /// The day's clock and its whole length.
    pub time_left: f64,
    pub time_total: f64,
    /// Where home is while she carries a sleeping baby there, and where the day's task is.
    pub home: Option<Vec2>,
    pub task: Option<Vec2>,
    pub camera: Camera,
}

#[derive(Clone, Debug)]
pub struct Hud {
    setup: HudSetup,
    steps: Vec<Step>,
    sleepiness: MeterBar,
    excitement: MeterBar,
    lines: HudLines,
    hundredths: bool,
    day: i64,
    is_joystick: bool,
    contact_step: i64,
    announcement_for: f64,
    walked_today: bool,
    stood_for: f64,
    taught_pause: bool,
    taught_run: bool,
}

impl Hud {
    pub fn new(setup: HudSetup) -> Self {
        Self {
            setup,
            steps: resistance_steps::all(),
            sleepiness: MeterBar::new(
                texts::METER_SLEEPINESS,
                Color::hex(0x4a5f9e),
                Color::hex(0x8fb4d9),
                &[],
            ),
            excitement: MeterBar::new(
                texts::METER_EXCITEMENT,
                Color::hex(0xd9a648),
                Color::hex(0xcf4436),
                &THRESHOLDS,
            ),
            lines: HudLines::default(),
            hundredths: false,
            day: 1,
            is_joystick: false,
            contact_step: 0,
            announcement_for: 0.0,
            walked_today: false,
            stood_for: 0.0,
            taught_pause: setup.lessons_learned,
            taught_run: setup.lessons_learned,
        }
    }

    /// The day or section about to be walked.
    pub fn use_the_day(&mut self, spec: &DaySpec, is_joystick: bool) {
        self.lines.begin_day();
        self.hundredths = spec.counts_in_hundredths();
        self.day = spec.day_number();
        self.is_joystick = is_joystick;
        self.walked_today = false;
        self.stood_for = 0.0;
        if self.day == 1 {
            self.say_the_walking_lesson(is_joystick);
        }
        // A lost day has taught nothing: the day of the run lesson teaches it again.
        if self.day == tuning::RUN_TAUGHT_DAY && !self.setup.lessons_learned {
            self.taught_run = false;
        }
        self.contact_step = 0;
    }

    /// Takes what a step told; `row` gives the row an event's warning is about.
    pub fn hear(&mut self, told: &Told, run: &RunState, row: &dyn Fn(&str) -> Option<EventDef>) {
        match told {
            Told::ResistanceContactAvailable(step) => self.contact_step = i64::from(*step),
            Told::ResistanceStepCompleted(step) => {
                let step = resistance_steps::by_index(i64::from(*step), &self.steps);
                if let Some(step) = step.filter(|step| step.is_pickup && !step.brief.is_empty()) {
                    self.lines
                        .say(step.brief.to_owned(), TEACH_SECONDS, Teach::Plain);
                }
                self.contact_step = 0;
            }
            Told::CityWentQuiet => self.announcement_for = ANNOUNCEMENT_SECONDS,
            Told::EventTelegraphed(_, name) => {
                let due = !self.taught_run && run.header().day() == tuning::RUN_TAUGHT_DAY;
                if let Some(row) = row(name).filter(|row| due && row.pursues()) {
                    self.taught_run = true;
                    let phrase = run_phrase(self.is_joystick);
                    let mut letters = phrase.chars();
                    let phrase = letters.next().map_or_else(String::new, |first| {
                        first.to_uppercase().chain(letters).collect()
                    });
                    let seconds = row.telegraphs_for() + TEACH_RUN_SECONDS;
                    self.lines.say(phrase, seconds, Teach::Run);
                }
            }
            Told::ControlsChosen { joystick, .. } => {
                self.is_joystick = *joystick;
                if run.header().day() == 1 {
                    self.say_the_walking_lesson(*joystick);
                }
            }
            Told::ThoughtPutUp(thought) => self.lines.the_thought_stands(thought),
            Told::ThoughtTakenDown => self.lines.the_thought_is_down(),
            Told::ThoughtLeaving { seconds } => self.lines.the_cloud_is_leaving(*seconds),
            _ => {}
        }
    }

    /// The escape's section's own words.
    pub fn say_once(&mut self, line: &str) {
        self.lines.say(line.to_owned(), TEACH_SECONDS, Teach::Plain);
    }

    fn say_the_walking_lesson(&mut self, is_joystick: bool) {
        if self.setup.lessons_learned {
            return;
        }
        let line = texts::WALKING_LESSON.replacen("%s", run_phrase(is_joystick), 1);
        self.lines.say(line, TEACH_SECONDS, Teach::Plain);
    }

    /// One picture, `delta` seconds after the last.
    pub fn step(&mut self, delta: f64, now: &HudNow) {
        let played = if now.is_stopped { 0.0 } else { delta };
        self.teach_the_pause(delta, now);
        self.lines.step(played);
        if let Some(baby) = now.baby {
            self.sleepiness.show_value(baby.sleepiness);
            self.excitement.show_value(baby.excitement);
        }
        if self.announcement_for > 0.0 {
            self.announcement_for = maxf(0.0, self.announcement_for - played);
        }
    }

    /// The pause is named the first time she stops of her own accord: not before she has walked today, not while
    /// something holds her or a screen is up, not over another line, and once a run.
    fn teach_the_pause(&mut self, delta: f64, now: &HudNow) {
        let (false, Some(her)) = (self.taught_pause, now.her) else {
            return;
        };
        if now.ground.travel().length(her.velocity) >= tuning::IDLE_SPEED_THRESHOLD {
            self.walked_today = true;
            self.stood_for = 0.0;
            return;
        }
        if her.hold.detained_for > 0.0 || now.is_stopped {
            self.stood_for = 0.0;
            return;
        }
        if !self.walked_today || !self.lines.is_free() {
            return;
        }
        self.stood_for += delta;
        if self.stood_for < TEACH_PAUSE_AFTER {
            return;
        }
        self.taught_pause = true;
        let line = texts::PAUSE_LESSON.replacen("%s", texts::PAUSE_TOKEN, 1);
        self.lines.say(line, TEACH_SECONDS, Teach::Plain);
    }

    fn header(&self, run: &RunState) -> String {
        if !self.setup.is_debug {
            return String::new();
        }
        let mut header = format!(
            "day {} / {}      act {}      nerves {}",
            run.header().day(),
            tuning::RUN_LENGTH_DAYS,
            run.current_act(),
            texts::nerve_stars(run.header().nerves()),
        );
        if self.setup.is_invincible {
            header.push_str("      INVINCIBLE");
        }
        header
    }

    /// The task's line: the mark's own words for it, silent until the first mark has been touched.
    fn task_line(&self, run: &RunState) -> String {
        let step = (self.contact_step > 0 && !run.resistance().completed_steps().is_empty())
            .then(|| resistance_steps::by_index(self.contact_step, &self.steps))
            .flatten();
        let task = step.map(|step| {
            let named = if step.header.is_empty() {
                step.title
            } else {
                step.header
            };
            texts::TASK_LINE.replacen("%s", &named.to_lowercase(), 1)
        });
        if !self.setup.is_debug {
            return task.unwrap_or_default();
        }
        if !run.has_joined_resistance() && self.contact_step == 0 {
            return String::new();
        }
        let done = run.resistance().progress();
        let stars = |count: i64| usize::try_from(count).unwrap_or(0);
        let mut line = format!(
            "resistance {}{}",
            "*".repeat(stars(done)),
            ".".repeat(stars(tuning::RESISTANCE_GOAL - done)),
        );
        if let Some(task) = task {
            line.push_str("   ");
            line.push_str(&task);
        }
        line
    }

    fn state_line(&self, baby: Option<&BabyNow>) -> String {
        let Some(baby) = baby else {
            return String::new();
        };
        if self.announcement_for > 0.0 {
            return texts::CITY_WENT_QUIET.to_owned();
        }
        if !self.setup.is_debug {
            return String::new();
        }
        let mut state = match baby.state {
            BabyState::Awake => "awake",
            BabyState::Asleep => "asleep - go home",
            BabyState::Crying => "crying - day lost",
        }
        .to_owned();
        if !baby.stall.is_empty() {
            state.push_str(&format!("   (not settling: {})", baby.stall));
        }
        state
    }

    /// The whole HUD. `fit` says whether a thumb walks and whether the picture is turned.
    pub fn draw(&self, now: &HudNow, fit: ScreenFit, paper: &Paper, list: &mut DrawList) {
        // The arrows first, under every line, as the scene has them.
        if let Some(home) = now.home {
            let arrow = HomeArrow::new(palette::HOME_ARROW, texts::ARROW_HOME);
            arrow.draw(home, now.her, now.camera, paper, list);
        }
        if let Some(task) = now.task {
            let arrow = HomeArrow::new(palette::TASK_ARROW, texts::ARROW_TASK);
            arrow.draw(task, now.her, now.camera, paper, list);
        }
        let teaching = self.lines.teaching_line();
        if !teaching.is_empty() {
            let alpha = self.lines.teaching_alpha();
            let style = Style::plain(TEACH_SIZE, CREAM)
                .outlined(TEACH_OUTLINE, OUTLINE_SOLID)
                .faded(alpha);
            let broken = break_at_sentences(paper, teaching, TEACH_SIZE, TEACH_WIDTH);
            let lines = broken.split('\n').count() as f64;
            let top = minf(
                TEACH_TOP,
                TEACH_FOOT - lines * crate::text::line_height(TEACH_SIZE),
            );
            help(
                list,
                paper,
                &broken,
                screen::DESIGN_SIZE.x() / 2.0,
                top,
                style,
            );
        }
        let words = self.lines.words_line();
        if !words.is_empty() {
            let alpha = self.lines.words_alpha();
            let style = Style::plain(THOUGHT_SIZE, CREAM)
                .outlined(THOUGHT_OUTLINE, OUTLINE_SOLID)
                .faded(alpha);
            let middle = screen::DESIGN_SIZE.x() / 2.0;
            help(list, paper, &words, middle, THOUGHT_TOP, style);
        }
        let white = |alpha| Color::WHITE.faded_to(alpha);
        let header = Style::plain(13.0, white(0.85)).outlined(5.0, OUTLINE_SOLID);
        let said = self.header(now.run);
        if !said.is_empty() {
            line(list, &said, 18.0, 14.0, header);
        }
        let clock = if self.hundredths {
            RunState::format_clock_hundredths(now.time_left)
        } else {
            RunState::format_clock_seconds(now.time_left)
        };
        let urgent = now.time_left < URGENT_UNDER && now.time_total > 0.0;
        // The last minute tints the whole label, its white letters to red.
        let color = if urgent { URGENT } else { Color::WHITE };
        let style = Style::plain(22.0, color.faded_to(0.9)).outlined(5.0, OUTLINE_SOLID);
        centered(
            list,
            paper,
            &clock,
            screen::DESIGN_SIZE.x() / 2.0,
            14.0,
            style,
        );
        let (left, mut top) = if fit.has_touch {
            METERS_HIGH
        } else {
            METERS_LOW
        };
        for meter in [&self.sleepiness, &self.excitement] {
            meter.draw(Vec2::new(left, top), METER_WIDTH, paper, list);
            top += METER_HEIGHT + METER_GAP;
        }
        let task = Style::plain(12.0, Color::with_alpha(0.85, 0.86, 0.78, 0.85))
            .outlined(5.0, OUTLINE_SOLID);
        let said = self.task_line(now.run);
        if !said.is_empty() {
            line(list, &said, left, top, task);
        }
        top += crate::text::line_height(12.0) + METER_GAP;
        let state = Style::plain(12.0, white(0.8)).outlined(5.0, OUTLINE_SOLID);
        let said = self.state_line(now.baby);
        if !said.is_empty() {
            line(list, &said, left, top, state);
        }
    }
}

/// How the lessons put running: the joystick has a button for it, tapping has none.
pub(crate) fn run_phrase(is_joystick: bool) -> &'static str {
    if is_joystick {
        texts::RUN_JOYSTICK
    } else {
        texts::RUN_TAP
    }
}

#[cfg(test)]
mod tests;
