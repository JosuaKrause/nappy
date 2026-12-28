//! **The one that answers for every warning this part puts up.** Two of its things warn of what comes: whoever is sent
//! after her for a task, and day 13's column of trucks, which is a happening. Both can be up at once, and both are
//! [`ports::WarnedBy::Resistance`], since whoever asks knows this part and not what it is made of. So neither of the two
//! answers for itself: this does, by the way a warning comes.

use super::ResistanceTasks;
use crate::ResistanceHappenings;
use ports::{AroundHer, Comes, ComesBy, Owed, OwnsWarnings, Warned, WarningId};

/// Lent by the root to the events' manager for the warnings' part of its step.
pub struct ResistanceWarnings<'a> {
    pub tasks: &'a mut ResistanceTasks,
    pub happenings: &'a mut ResistanceHappenings,
}

/// The column is the one thing of this part that comes down a lane.
fn is_the_columns(warning: &Warned) -> bool {
    matches!(warning.way, ComesBy::ItsLane { .. })
}

impl OwnsWarnings for ResistanceWarnings<'_> {
    fn comes(&mut self, warning: &Warned, id: WarningId, around: &mut AroundHer<'_>) -> Comes {
        if is_the_columns(warning) {
            return ResistanceHappenings::column_comes(warning, around);
        }
        let Some(chance) = &mut self.tasks.chance else {
            return Comes::Never;
        };
        self.tasks.pursuers.comes(warning, id, chance, around)
    }

    /// Only whoever is sent after her is ever owed on the board: the column asks for its lane again itself.
    fn search_again(&mut self, owed: Owed, around: &mut AroundHer<'_>) {
        if let Some(chance) = &mut self.tasks.chance {
            self.tasks.pursuers.search_again(&owed, chance, around);
        }
    }

    fn was_withdrawn(&mut self, warning: &Warned, id: WarningId, around: &mut AroundHer<'_>) {
        if is_the_columns(warning) {
            self.happenings.owe_the_column_again();
        } else {
            self.tasks.pursuers.was_withdrawn(id, around);
        }
    }
}

#[cfg(test)]
mod tests;
