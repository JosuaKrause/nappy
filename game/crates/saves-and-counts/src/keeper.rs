//! Where the save lives and when it is written: the key, whether this run has a save at all, and the number each write
//! and deletion goes by.
//!
//! Replaces the storage half of `src/autoload/game_save.gd`.
//!
//! **The new game keeps a save of its own**, under its own key. The old game's files are named here only so that one can
//! be asked for and read ([`name_of_the_old_file`]); nothing in this crate or the shell writes, moves or deletes one.

use crate::save::Resumed;
use base::{BuildInfo, RunTrace};
use facts::RunState;
use ports::{Store, Told};
use rows::{DaySpec, RunConfig};

/// What stood under way when a save is written.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Walk {
    /// Between days: at a brief or a summary.
    Nothing,
    /// A day is being walked, so a game closed now loses it when opened again.
    Day,
    /// A section of the escape is being walked, which costs nothing and only marks the run's time as short.
    Section,
}

impl Walk {
    /// What a save written as the walk of `spec` begins says, `None` where no save is written then.
    pub fn of_the_walk_that_begins(spec: &DaySpec) -> Option<Self> {
        let _ = spec;
        todo!()
    }
}

/// The key of this build's own save: one for the release and one for the release candidate, which is served beside it
/// on the same site and keeps its own.
pub fn key_of(build: &BuildInfo) -> &'static str {
    let _ = build;
    todo!()
}

/// The file the old game of this channel kept its save in, to ask the shell for it.
pub fn name_of_the_old_file(build: &BuildInfo) -> &'static str {
    let _ = build;
    todo!()
}

/// The save of a run, one for as long as the page is open.
#[derive(Clone, Debug)]
pub struct GameSave {
    key: &'static str,
    uses_save: bool,
    last_operation: u32,
    waiting: Vec<(u32, bool)>,
}

impl GameSave {
    pub fn new(build: &BuildInfo) -> Self {
        let _ = build;
        todo!()
    }

    /// Takes the run's configuration, handed over at each boot. Without one nothing is read or written.
    pub fn configure(&mut self, config: &RunConfig) {
        let _ = config;
        todo!()
    }

    /// Reads this build's own save into `run`. `None` where there is none to resume.
    pub fn try_resume(&self, run: &mut RunState, store: &dyn Store) -> Option<Resumed> {
        let _ = (run, store);
        todo!()
    }

    /// Writes `run`. The number of the write, or `None` where nothing was meant to be written: a run with no save of
    /// its own, or one that has ended.
    pub fn write(
        &mut self,
        run: &RunState,
        walk: Walk,
        build_text: &str,
        store: &mut dyn Store,
        trace: &mut RunTrace,
        told: &mut Vec<Told>,
    ) -> Option<u32> {
        let _ = (run, walk, build_text, store, trace, told);
        todo!()
    }

    /// Deletes the save, at the end of a run and at a held restart. The number of the deletion, or `None` where there
    /// was nothing to delete or no save to delete for.
    pub fn clear(
        &mut self,
        store: &mut dyn Store,
        trace: &mut RunTrace,
        told: &mut Vec<Told>,
    ) -> Option<u32> {
        let _ = (store, trace, told);
        todo!()
    }

    /// What the browser said of a write or a deletion under `key`, in the order they were made. Another key's answer is
    /// not this save's and changes nothing.
    pub fn settle(
        &mut self,
        key: &str,
        is_deletion: bool,
        refused: Option<&str>,
        trace: &mut RunTrace,
        told: &mut Vec<Told>,
    ) {
        let _ = (key, is_deletion, refused, trace, told);
        todo!()
    }

    /// `run` written out as a save is and read straight back, touching no store: what a run sent back to its checkpoint
    /// is carried into its next boot by.
    pub fn load_in_memory(run: &mut RunState, build_text: &str) {
        let _ = (run, build_text);
        todo!()
    }
}
