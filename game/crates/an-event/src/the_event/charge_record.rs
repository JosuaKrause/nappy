//! A charge as it is counted: its warning, its start, and the one way it ended.
//!
//! Replaces `src/events/simulation/charge_record.gd`.

use ports::Told;

/// **A charge that began ends in exactly one way**: caught, cut short, shaken off or outlasted.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct ChargeRecord {
    warned: bool,
    began: bool,
    ended: bool,
}

impl ChargeRecord {
    pub fn has_begun(&self) -> bool {
        self.began
    }
    /// The next warning is told again: the task's takes the place of one that was up.
    pub fn take_back_its_warning(&mut self) {
        self.warned = false;
    }
    /// What it was as it left the world, told by nobody.
    pub fn was(&mut self, warned: bool, began: bool) {
        self.warned = warned;
        self.began = began;
    }
    pub fn count_as_over(&mut self) {
        (self.warned, self.began, self.ended) = (true, true, true);
    }
    pub fn warn(&mut self, name: &'static str, told: &mut Vec<Told>) {
        if !self.warned {
            self.warned = true;
            told.push(Told::PursuitWarned(name));
        }
    }
    pub fn begin(&mut self, name: &'static str, told: &mut Vec<Told>) {
        if !self.began {
            self.began = true;
            told.push(Told::PursuitBegan(name));
        }
    }
    /// It is over, as `how` says; nothing for one that never began or is over already.
    pub fn end(&mut self, how: Told, told: &mut Vec<Told>) {
        if self.began && !self.ended {
            self.ended = true;
            told.push(how);
        }
    }
}

#[cfg(test)]
mod tests;
