//! What the browser keeps for the next visit.

use ports::Store;
use std::collections::BTreeMap;

/// A place that keeps texts by name and may refuse to: the browser's `localStorage`, or a test's.
pub trait Kept {
    /// `None` for nothing there, `Err` with the browser's reason where it does not let us look.
    fn get(&self, name: &str) -> Result<Option<String>, String>;
    /// `Err` where it is full or not allowed.
    fn set(&mut self, name: &str, text: &str) -> Result<(), String>;
    fn remove(&mut self, name: &str) -> Result<(), String>;
}

/// What became of one write or deletion.
#[derive(Clone, Debug, PartialEq)]
pub struct Settled {
    pub key: String,
    pub is_deletion: bool,
    /// Why the browser did not keep it, `None` where it did.
    pub refused: Option<String>,
}

/// What stands before every name the page keeps something under. The old game's page lives at the same address and
/// neither may meet the other's. **A trial of the new game keeps everything under names of its own**, which the released
/// game never reads, so that a run tried out never stands in front of the run a player really reached.
pub(crate) fn names_begin_with(is_a_trial: bool) -> &'static str {
    if is_a_trial {
        "nappy-rust-trial/"
    } else {
        "nappy-game/"
    }
}

/// The store the game writes its save and its settings to. **A browser that refuses costs no play**: what was written is
/// there until the page is closed, and whoever wrote it hears that it was not kept ([`KeptStore::take_settled`]).
#[derive(Clone, Debug)]
pub struct KeptStore<K> {
    place: K,
    /// What stands before every name in `place`.
    before: &'static str,
    /// What the browser refused to take, `None` for a name that should be gone.
    not_kept: BTreeMap<String, Option<String>>,
    settled: Vec<Settled>,
}

impl<K: Kept> KeptStore<K> {
    pub fn new(place: K, is_a_trial: bool) -> Self {
        Self {
            place,
            before: names_begin_with(is_a_trial),
            not_kept: BTreeMap::new(),
            settled: Vec::new(),
        }
    }

    /// What was written and deleted since the last call, in that order, and whether the browser kept it: the root tells the
    /// game so ([`ports::Told::SaveSettled`]).
    pub fn take_settled(&mut self) -> Vec<Settled> {
        std::mem::take(&mut self.settled)
    }

    fn settle(&mut self, key: &str, text: Option<&str>, answer: Result<(), String>) {
        match &answer {
            Ok(()) => self.not_kept.remove(key),
            Err(_) => self
                .not_kept
                .insert(key.to_owned(), text.map(str::to_owned)),
        };
        self.settled.push(Settled {
            key: key.to_owned(),
            is_deletion: text.is_none(),
            refused: answer.err(),
        });
    }
}

impl<K: Kept> Store for KeptStore<K> {
    fn read(&self, key: &str) -> Option<String> {
        if let Some(text) = self.not_kept.get(key) {
            return text.clone();
        }
        // A browser that does not let us look has nothing for us.
        let name = format!("{}{key}", self.before);
        self.place.get(&name).ok().flatten()
    }

    fn write(&mut self, key: &str, text: &str) {
        let answer = self.place.set(&format!("{}{key}", self.before), text);
        self.settle(key, Some(text), answer);
    }

    fn delete(&mut self, key: &str) {
        let answer = self.place.remove(&format!("{}{key}", self.before));
        self.settle(key, None, answer);
    }
}

#[cfg(test)]
mod tests;
