//! What of a run is there again after the page is closed: its save, the sign that says whether the browser kept it, and the
//! page's counts, which live as long. **One for as long as the page is open**, over every new start of the city.
//!
//! The play says what is owed and when ([`Due`]), since it alone sees the step a day begins or ends in; what is written,
//! read and deleted, and in what order, is here. Replaces what `src/main.gd` did with `GameSave`, `SaveIndicator` and
//! `VisitCounter`.

use crate::run_of;
use base::{BuildInfo, Ending, RunTrace};
use facts::{RunNews, RunState};
use paint::DrawList;
use ports::{Page, Store, Told};
use rows::RunConfig;
use saves_and_counts::{
    Counted, GameSave, Gate, OldRun, Resumed, StoreFault, TakenUp, VisitCounter, Walk, take_up,
    take_up_after_a_fault,
};
use screens::{Paper, SaveSign};
use shell::{OldFile, Settled};

/// One change of the save that is owed, in the order they come up.
#[derive(Debug)]
pub enum Due {
    /// The run as it stood at that moment: the step it came up in goes on after it.
    Write(Walk, Box<RunState>),
    /// The run has ended, and leaves no save.
    Clear,
}

/// Where a change is carried out and said: the browser's store and the page.
pub(crate) type Outside<'a> = (&'a mut dyn Store, &'a mut dyn Page);

pub(crate) struct KeptRun {
    save: GameSave,
    sign: SaveSign,
    counter: VisitCounter,
    /// The line in a save that names the build, for a person to read.
    build: String,
    /// What the save noted for the log since it was asked last.
    notes: RunTrace,
}

/// What the run told, as the game's listeners hear it. The numbers are a day, a nerve count and a step of the resistance.
pub(crate) fn told_of(news: RunNews) -> Told {
    let day = |day: i64| u32::try_from(day).unwrap_or(0);
    match news {
        RunNews::NervesChanged(nerves) => Told::NervesChanged(nerves as i32),
        RunNews::ResistanceProgressChanged(progress) => Told::ResistanceProgress(progress as i32),
        RunNews::WentBackToACheckpoint { to_day, lost_on } => Told::WentBackToACheckpoint {
            day: day(to_day),
            lost_day: day(lost_on),
        },
        RunNews::ResistanceStepCompleted(step) => Told::ResistanceStepCompleted(day(step)),
        RunNews::ResistanceStepFailed(step) => Told::ResistanceStepFailed(day(step)),
        RunNews::RunEnded(ending) => Told::RunEnded(ending),
    }
}

/// What a count is handed of the run, `walk_day` for the day walked and 0 before there is one.
pub(crate) fn counted(run: &RunState, walk_day: i64) -> Counted {
    Counted {
        run_day: run.day(),
        hard: run.in_hard_mode(),
        walk_day,
    }
}

impl KeptRun {
    /// `gate` says whether this page may count at all. Whether it goes on with a run of the old game's is the build's to
    /// say, by where it is published.
    pub fn new(build: &BuildInfo, build_text: String, config: &RunConfig, gate: Gate) -> Self {
        let mut save = GameSave::new(build);
        save.configure(config);
        Self {
            save,
            sign: SaveSign::default(),
            counter: VisitCounter::new(gate),
            build: build_text,
            notes: RunTrace::new(),
        }
    }

    /// The old game's file that has to be here before the run can begin, `None` where this page has none to take up.
    pub fn old_file_to_ask_for(&self, store: &dyn Store) -> Option<&'static str> {
        self.save.old_file_to_ask_for(store)
    }

    /// The run a page or a restart begins with: the one that was saved, else the one in `old_save`, what became of the old
    /// game's file where it was asked for, either at the cost of the day it was closed in, else a fresh one. The second is
    /// what became of a saved one, `None` for a run that is new. `has_broken` where a fault of ours stopped the page before
    /// this start.
    pub fn begin(
        &mut self,
        (seed, config): (i64, &RunConfig),
        has_broken: bool,
        old_save: Option<&OldFile>,
        (store, page): Outside<'_>,
    ) -> (RunState, Option<TakenUp>) {
        let mut run = RunState::new();
        if self.save.is_broken(store) {
            let trace = &mut self.notes;
            trace.note("save", "the save cannot be read".to_owned());
            self.counter.hear_a_fault(StoreFault::SaveIsBroken, page);
        }
        let saved = self.save.try_resume(&mut run, store);
        let resumed =
            saved.or_else(|| self.go_on_with_the_old_run(&mut run, old_save?, (store, page)));
        if resumed.is_none() {
            run = run_of(seed, config);
        }
        let begun = Told::RunBegun {
            day: u32::try_from(run.day()).unwrap_or(0),
            resumed: resumed.is_some(),
        };
        self.hear(&[begun], counted(&run, 0), page);
        let Some(resumed) = resumed else {
            return (run, None);
        };
        let mut news = Vec::new();
        let trace = &mut self.notes;
        let taken_up = if has_broken {
            take_up_after_a_fault(&mut run, resumed)
        } else {
            take_up(&mut run, resumed, &mut news, trace)
        };
        let has_ended = run.header().ending() != Ending::None;
        let told: Vec<Told> = news.into_iter().map(told_of).collect();
        self.hear(&told, counted(&run, 0), page);
        if has_ended {
            self.carry_out(vec![Due::Clear], (store, page));
        }
        (run, Some(taken_up))
    }

    /// The run in the old game's file, where it is the one that goes on here. Every other answer is a line of the log, and
    /// one that is a fault is counted.
    fn go_on_with_the_old_run(
        &mut self,
        run: &mut RunState,
        old_save: &OldFile,
        (store, page): Outside<'_>,
    ) -> Option<Resumed> {
        let text = match old_save {
            OldFile::There(text) => Some(text.as_str()),
            OldFile::NotThere => None,
            OldFile::DidNotCome(why) => {
                let line = format!("the old game's save did not come ({why})");
                self.notes.note("save", line);
                let fault = StoreFault::OldSaveDidNotCome;
                self.counter.hear_a_fault(fault, page);
                return None;
            }
        };
        let (line, resumed) = match self.save.try_the_old_run(run, text, store) {
            OldRun::GoesOn(resumed) => {
                let day = run.day();
                let line = format!("the old game's run goes on here, on day {day}");
                (line, Some(resumed))
            }
            OldRun::NotOurs => ("no run of the old game's goes on here".to_owned(), None),
            OldRun::OfAnotherFormat => {
                let line = "the old game's save is of another format, and stays there";
                (line.to_owned(), None)
            }
            OldRun::Broken => {
                self.counter
                    .hear_a_fault(StoreFault::OldSaveIsBroken, page);
                ("the old game's save cannot be read".to_owned(), None)
            }
        };
        self.notes.note("save", line);
        resumed
    }

    /// The run as its next city takes it over at a checkpoint: what a save would give back, and nothing after it.
    pub fn carry_over(&self, run: &mut RunState) {
        GameSave::load_in_memory(run, &self.build);
    }

    /// The run is thrown away for another one. One that had ended is no restart, and has no save any more.
    pub fn throw_away(&mut self, run: &RunState, (store, page): Outside<'_>) {
        if run.header().ending() == Ending::None {
            let day = u32::try_from(run.day()).unwrap_or(0);
            self.hear(&[Told::RunRestarted { day }], counted(run, 0), page);
        }
        self.carry_out(vec![Due::Clear], (store, page));
    }

    pub fn carry_out(&mut self, dues: Vec<Due>, (store, page): Outside<'_>) {
        for due in dues {
            let mut told = Vec::new();
            let trace = &mut self.notes;
            match due {
                Due::Write(walk, run) => {
                    let build = &self.build;
                    self.save.write(&run, walk, build, store, trace, &mut told);
                }
                Due::Clear => {
                    self.save.clear(store, trace, &mut told);
                }
            }
            self.said(&told, page);
        }
    }

    /// What the browser said of the changes since the last picture.
    pub fn settle(&mut self, settled: &[Settled], page: &mut dyn Page) {
        for one in settled {
            let mut told = Vec::new();
            let trace = &mut self.notes;
            let refused = one.refused.as_deref();
            self.save
                .settle(&one.key, one.is_deletion, refused, trace, &mut told);
            self.said(&told, page);
        }
    }

    /// What a change of the save told. No count is named by the day or the run for one of these.
    fn said(&mut self, told: &[Told], page: &mut dyn Page) {
        self.hear(told, Counted::default(), page);
    }

    /// What the save noted since this was asked last, for the log.
    pub fn notes(&mut self) -> &mut RunTrace {
        &mut self.notes
    }

    /// Every line the game told, in its order: for the sign and for the counts.
    pub fn hear(&mut self, told: &[Told], at: Counted, page: &mut dyn Page) {
        for told in told {
            self.sign.hear(told);
            self.counter.hear(told, at, page);
        }
    }

    /// A picture later. The sign's time goes on while a city is made, too.
    pub fn step(&mut self, delta: f64) {
        self.sign.step(delta);
    }

    /// Over every screen, so it is written on a list that is in its order already.
    pub fn draw(&self, paper: &Paper<'_>, list: &mut DrawList) {
        self.sign.draw(paper, list);
    }
}

#[cfg(test)]
mod tests;
