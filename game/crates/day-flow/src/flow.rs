//! The run's way through its screens: which screen stands in front of the walk, and what that screen's continue leads
//! to. The flow shows nothing and builds nothing. An authored scene is one day, so every continue plays it again.
//! Replaces `src/run/run_flow.gd` and, of `src/run/authored_scene.gd`, the one answer the flow asks of a scene: that
//! there is one.

use crate::day::Day;
use facts::DayEnd;
use ports::Told;
use rows::{DaySpec, day_spec::Section};

/// The screen in front of the walk, or that there is none. Its number is what a screen's continue carries
/// ([`ports::ScreenAsk::Continue`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Mode {
    /// The boot is building the run; no screen is up yet.
    Booting,
    /// The title, over a day already built.
    Title,
    /// A brief over a day or section already built.
    Brief,
    Walking,
    DayOver,
    /// A lost day that spent a normal run's last nerve.
    BackToCheckpoint,
    /// Day 14 won with every task done.
    IntoEscape,
    SectionLost,
    /// The summary of the day or section that ended the run.
    RunOver,
    Ending,
    /// The escape's last screen.
    Epilogue,
    /// A reload is on its way; nothing more happens on this boot.
    Reloading,
}

impl Mode {
    pub const fn number(self) -> u32 {
        match self {
            Self::Booting => 0,
            Self::Title => 1,
            Self::Brief => 2,
            Self::Walking => 3,
            Self::DayOver => 4,
            Self::BackToCheckpoint => 5,
            Self::IntoEscape => 6,
            Self::SectionLost => 7,
            Self::RunOver => 8,
            Self::Ending => 9,
            Self::Epilogue => 10,
            Self::Reloading => 11,
        }
    }
}

/// What a continue leads to, for the root to carry out.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Step {
    /// No screen is up for the continue to answer.
    Nothing,
    /// Dismiss the brief and hand her the day already built.
    Engage,
    /// Start the next attempt and save it as under way.
    NextDay,
    /// Carry the run into a fresh boot at its checkpoint.
    CarryToCheckpoint,
    /// Start the section again and raise its brief.
    RetrySection,
    ShowEnding,
    /// Throw the run away and go back to the title.
    RestartRun,
    /// Reload: into the escape's building, or an authored scene played again.
    ReloadScene,
    /// A lost section of an authored scene: the scene retries it itself.
    RetryAuthored,
    ShowOutcome,
}

/// How this boot came to the run it plays.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Opening {
    #[default]
    Fresh,
    Resumed,
    CarriedFromCheckpoint,
    /// Handed over by a won day 14.
    EscapeHandedOver,
    /// Picked up from a save closed inside a section.
    EscapeResumed,
    /// From `--start-escape`, with no run behind it.
    EscapeByFlag,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct RunFlow {
    mode: Mode,
    opening: Opening,
    plays_a_scene: bool,
}

impl RunFlow {
    pub fn new(plays_a_scene: bool) -> Self {
        Self {
            mode: Mode::Booting,
            opening: Opening::Fresh,
            plays_a_scene,
        }
    }

    pub fn set_opening(&mut self, opening: Opening) {
        self.opening = opening;
    }

    pub fn opening(&self) -> Opening {
        self.opening
    }

    pub fn mode(&self) -> Mode {
        self.mode
    }

    pub fn plays_an_authored_scene(&self) -> bool {
        self.plays_a_scene
    }

    /// Whether a won last day hands the run over to the escape.
    pub fn escape_follows(&self) -> bool {
        !self.plays_a_scene
    }

    /// Whether a run stands behind the escape this boot plays; the flag's walk settles nothing when she gets out.
    pub fn escape_from_a_run(&self) -> bool {
        matches!(
            self.opening,
            Opening::EscapeHandedOver | Opening::EscapeResumed
        )
    }

    /// Whether a section's brief or the epilogue is up, over which Escape opens no pause.
    pub fn escape_screen_waits(&self, spec: &DaySpec) -> bool {
        spec.section_kind() != Section::None && matches!(self.mode, Mode::Brief | Mode::Epilogue)
    }

    /// Whether Escape opens the pause over `day` and the screen that stands: not over the title, a section's brief,
    /// the epilogue or the ending a load came to before any walk; else as the day's moment says.
    pub fn takes_a_pause(&self, day: &Day) -> bool {
        match self.mode {
            Mode::Booting | Mode::Title | Mode::Reloading => false,
            // A run whose last nerve the load itself spent: its ending is a loss's, and its day never began.
            Mode::Ending if day.is_running() => false,
            _ => !self.escape_screen_waits(day.spec()) && day.takes_a_pause(),
        }
    }

    pub fn open_title(&mut self) {
        self.mode = Mode::Title;
    }

    pub fn open_brief(&mut self, told: &mut Vec<Told>) {
        self.mode = Mode::Brief;
        told.push(Told::BriefOpened);
    }

    pub fn engage(&mut self) {
        self.mode = Mode::Walking;
    }

    pub fn show_ending(&mut self) {
        self.mode = Mode::Ending;
    }

    /// An ordinary day has ended, as it was settled.
    pub fn day_ended(&mut self, end: &DayEnd) {
        self.mode = if end.continues_into_the_escape() {
            Mode::IntoEscape
        } else if end.sends_the_run_back() {
            Mode::BackToCheckpoint
        } else if end.ends_the_run() {
            Mode::RunOver
        } else {
            Mode::DayOver
        };
    }

    /// A section of the escape was lost, `run_over` whether that ended the run.
    pub fn section_lost(&mut self, run_over: bool) -> Step {
        if self.plays_a_scene {
            return Step::RetryAuthored;
        }
        self.mode = if run_over {
            Mode::RunOver
        } else {
            Mode::SectionLost
        };
        Step::ShowOutcome
    }

    /// She got out of the city.
    pub fn escape_won(&mut self) {
        self.mode = Mode::Epilogue;
    }

    pub fn reload(&mut self) {
        self.mode = Mode::Reloading;
    }

    /// The continue of the screen raised in the mode numbered `raised_in`. One from a screen the run has left, or with
    /// no screen up, leads nowhere.
    pub fn continued(&mut self, raised_in: u32) -> Step {
        if raised_in != self.mode.number() {
            return Step::Nothing;
        }
        let step = self.step();
        match step {
            Step::Engage | Step::NextDay => self.mode = Mode::Walking,
            Step::RetrySection => self.mode = Mode::Brief,
            Step::ShowEnding => self.mode = Mode::Ending,
            Step::CarryToCheckpoint | Step::RestartRun | Step::ReloadScene => {
                self.mode = Mode::Reloading;
            }
            Step::Nothing | Step::RetryAuthored | Step::ShowOutcome => {}
        }
        step
    }

    fn step(&self) -> Step {
        let in_a_run = |step| {
            if self.plays_a_scene {
                Step::ReloadScene
            } else {
                step
            }
        };
        match self.mode {
            Mode::Booting | Mode::Title | Mode::Walking | Mode::Reloading => Step::Nothing,
            Mode::Brief => in_a_run(Step::Engage),
            Mode::DayOver => in_a_run(Step::NextDay),
            Mode::BackToCheckpoint => in_a_run(Step::CarryToCheckpoint),
            Mode::IntoEscape => Step::ReloadScene,
            Mode::SectionLost => in_a_run(Step::RetrySection),
            Mode::RunOver => in_a_run(Step::ShowEnding),
            Mode::Ending | Mode::Epilogue => in_a_run(Step::RestartRun),
        }
    }
}

#[cfg(test)]
mod tests;
