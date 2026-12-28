//! Where the save lives and when it is written: the key, whether this run has a save at all, and the number each write
//! and deletion goes by.
//!
//! **The new game keeps a save of its own**, under its own key. The old game's files are named here only so that one can
//! be asked for and read ([`name_of_the_old_file`]); nothing in this crate or the shell writes, moves or deletes one.
//! Once the new game has taken the old one's place, the old game's save is taken up by a page that has none of its own
//! **and in which no run has ended**: whatever ends a run, or throws it away, leaves a mark beside the save
//! ([`GameSave::clear()`]), and from then on the old file is not asked for again. It is nobody's to delete, so without
//! the mark an ended run would come back out of it at the next visit.
//!
//! **A write is not a save until the browser has kept it.** Each write and deletion is told as begun
//! ([`Told::SaveWritten`], [`Told::SaveDeleted`]) with a number of its own, and again when the store says whether it
//! was kept ([`GameSave::settle()`]). The number says which change an answer belongs to, and a later change always has
//! a larger one.
//!
//! **When the root asks**, in this order:
//!
//! 1. Once a page, [`GameSave::new()`].
//! 2. Each boot, [`GameSave::configure()`] before anything reads or writes.
//! 3. A boot that carries a run in memory, the one after a run was sent back to its checkpoint, calls
//!    [`GameSave::load_in_memory()`] on it, reads no file and tells no `RunBegun`. Every other boot first asks
//!    [`GameSave::old_file_to_ask_for()`], and where that names a file it has the shell fetch it and waits for the
//!    answer. It then calls [`GameSave::try_resume()`]; where that finds nothing, the old game's text is read with
//!    [`crate::read()`]; where that finds nothing either and no section of the escape is on the run, the root starts a
//!    fresh run. It then tells `RunBegun`, resumed or not.
//! 4. Where a day was under way, [`crate::take_up()`]. If its news holds `RunNews::RunEnded`, [`GameSave::clear()`].
//!    Otherwise, where [`crate::TakenUp::writes_the_dawn`], [`GameSave::write()`] with [`Walk::Nothing`] once the day is
//!    built. The save symbol listens before this, since the charge can delete the save.
//! 5. The title is handed `new_game: resumed.is_none()` and `mode_decided: resumed.is_some()`.
//! 6. As a walk begins, `write` with [`Walk::of_the_walk_that_begins()`]. A fresh run writes nothing before that.
//! 7. At a section's brief, with that section already set on the run, `write` with [`Walk::Nothing`].
//! 8. After a day or a section that did not end the run, `write` with [`Walk::Nothing`]; a run sent back to its
//!    checkpoint is written here, already standing at that dawn.
//! 9. On the hand-over to the escape, **first set the run's escape section to the building** and only then `write` with
//!    [`Walk::Nothing`]. The other way round, a game closed on day 14's summary comes back to day 14 and not to the
//!    escape.
//! 10. Whenever the news holds `RunNews::RunEnded`, won or lost, and at a held restart, [`GameSave::clear()`].
//! 11. Each answer of the store goes to [`GameSave::settle()`].
//!
//! Replaces the storage half of `src/autoload/game_save.gd`.

use crate::save::{Resumed, Walk, file_text, read};
use base::{BuildInfo, Ending, RunTrace};
use facts::RunState;
use ports::{Store, Told};
use rows::RunConfig;

/// The key of this build's own save: one for the release and one for the release candidate, which is served beside it
/// on the same site and keeps its own, so that a try of a newer build never overwrites the day reached on the release.
pub fn key_of(build: &BuildInfo) -> &'static str {
    if build.is_the_release_candidate() {
        "save-rc"
    } else {
        "save"
    }
}

/// The file the old game of this channel kept its save in, to ask the shell for it.
pub fn name_of_the_old_file(build: &BuildInfo) -> &'static str {
    if build.is_the_release_candidate() {
        "save-rc.json"
    } else {
        "save.json"
    }
}

/// Whether this run may read or write the save: not without a window, not on a debug build with any flag or
/// `--no-save`, and not after a flag of the release-safe bundle in the page's address, so that trying a day out never
/// costs the day a player reached.
fn uses_save(config: &RunConfig) -> bool {
    if config.is_headless() || config.used_a_web_debug_flag() {
        return false;
    }
    !config.is_debug_build() || (!config.refuses_saving() && config.dev_flag_words().is_empty())
}

/// A write or a deletion the browser has not answered for.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct Waiting {
    operation: u32,
    deleting: bool,
}

/// The name of the mark that a run has ended in this page, one for each channel as the save is.
fn ended_mark_of(build: &BuildInfo) -> &'static str {
    if build.is_the_release_candidate() {
        "save-rc-ended"
    } else {
        "save-ended"
    }
}

/// The save of a run, one for as long as the page is open. Until it is configured it reads and writes nothing.
#[derive(Clone, Debug)]
pub struct GameSave {
    key: &'static str,
    ended_mark: &'static str,
    /// The old game's file a page takes up, `None` as long as its save is left alone.
    old_file: Option<&'static str>,
    uses_save: bool,
    last_operation: u32,
    waiting: Vec<Waiting>,
}

impl GameSave {
    /// `has_taken_over` is [`crate::THE_NEW_GAME_HAS_TAKEN_OVER`]: before the switch the new game keeps its own save
    /// beside the old one, which is neither offered nor read into a run.
    pub fn new(build: &BuildInfo, has_taken_over: bool) -> Self {
        Self {
            key: key_of(build),
            ended_mark: ended_mark_of(build),
            old_file: has_taken_over.then(|| name_of_the_old_file(build)),
            uses_save: false,
            last_operation: 0,
            waiting: Vec::new(),
        }
    }

    /// Takes the run's configuration, handed over at each boot.
    pub fn configure(&mut self, config: &RunConfig) {
        self.uses_save = uses_save(config);
    }

    /// Reads this build's own save into `run`. `None` where there is none to resume.
    pub fn try_resume(&self, run: &mut RunState, store: &dyn Store) -> Option<Resumed> {
        if !self.uses_save {
            return None;
        }
        read(run, &store.read(self.key)?)
    }

    /// The old game's file to ask the shell for before a run begins, `None` where there is none to take up: before the
    /// switch, on a run that has no save, where this page has a save of its own, and once a run has ended in it.
    pub fn old_file_to_ask_for(&self, store: &dyn Store) -> Option<&'static str> {
        let has_its_own =
            || store.read(self.key).is_some() || store.read(self.ended_mark).is_some();
        self.old_file.filter(|_| self.uses_save && !has_its_own())
    }

    /// Writes `run`. The number of the write, or `None` where nothing was meant to be written: a run with no save of
    /// its own, or one that has ended, which leaves no save.
    pub fn write(
        &mut self,
        run: &RunState,
        under_way: Walk,
        build_text: &str,
        store: &mut dyn Store,
        trace: &mut RunTrace,
        told: &mut Vec<Told>,
    ) -> Option<u32> {
        if !self.uses_save || run.header().ending() != Ending::None {
            return None;
        }
        store.write(self.key, &file_text(run, under_way, build_text));
        let state = match under_way {
            Walk::Day => "day under way",
            Walk::Section => "section under way",
            Walk::Nothing => "between days",
        };
        trace.note("save", format!("wrote the save ({state})"));
        let operation = self.begin(false);
        told.push(Told::SaveWritten(operation));
        Some(operation)
    }

    /// Deletes the save, at the end of a run and at a held restart. The number of the deletion, or `None` where there
    /// was nothing to delete or this run has no save.
    pub fn clear(
        &mut self,
        store: &mut dyn Store,
        trace: &mut RunTrace,
        told: &mut Vec<Told>,
    ) -> Option<u32> {
        if !self.uses_save {
            return None;
        }
        let operation = store.read(self.key).is_some().then(|| {
            store.delete(self.key);
            trace.note("save", "deleted the save".to_owned());
            let operation = self.begin(true);
            told.push(Told::SaveDeleted(operation));
            operation
        });
        // After the deletion, which makes room, and also where there was nothing to delete: a run taken up from the old
        // game can end before it is ever written.
        self.leave_the_ended_mark(store);
        operation
    }

    /// What the browser said of a write or a deletion under `key`, `refused` with its reason where it did not keep it.
    /// The answers of one kind come in the order the changes were made. An answer for another key, or for a change that
    /// is not waiting, changes nothing.
    pub fn settle(
        &mut self,
        key: &str,
        is_deletion: bool,
        refused: Option<&str>,
        trace: &mut RunTrace,
        told: &mut Vec<Told>,
    ) {
        if key != self.key {
            return;
        }
        let Some(at) = self
            .waiting
            .iter()
            .position(|waiting| waiting.deleting == is_deletion)
        else {
            return;
        };
        let operation = self.waiting.remove(at).operation;
        let kept = refused.is_none();
        let line = match (is_deletion, refused) {
            (false, None) => "the browser kept the save".to_owned(),
            (false, Some(reason)) => format!("the browser did not keep the save ({reason})"),
            (true, None) => "the browser dropped the deleted save".to_owned(),
            (true, Some(reason)) => {
                format!("the browser did not drop the deleted save ({reason})")
            }
        };
        trace.note("save", line);
        told.push(if is_deletion {
            Told::SaveDeletionSettled { operation, kept }
        } else {
            Told::SaveSettled { operation, kept }
        });
    }

    /// `run` written out as a save is and read straight back the way a save is, touching no store: what a run sent back
    /// to its checkpoint is carried into its next boot by, so that nothing after the checkpoint is remembered, with a
    /// save or without one.
    pub fn load_in_memory(run: &mut RunState, build_text: &str) {
        let text = file_text(run, Walk::Nothing, build_text);
        read(run, &text);
    }

    /// Only a page that takes up the old save has a use for the mark.
    fn leave_the_ended_mark(&self, store: &mut dyn Store) {
        if self.old_file.is_some() && store.read(self.ended_mark).is_none() {
            store.write(self.ended_mark, "yes");
        }
    }

    fn begin(&mut self, deleting: bool) -> u32 {
        self.last_operation += 1;
        self.waiting.push(Waiting {
            operation: self.last_operation,
            deleting,
        });
        self.last_operation
    }
}

#[cfg(test)]
mod tests;
