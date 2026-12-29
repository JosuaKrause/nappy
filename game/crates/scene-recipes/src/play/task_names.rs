//! What a scene calls its task while it plays: `mark`, `task` and `rider`. Replaces `_bind_task_names()` of
//! `src/dev/scene_recipe_runtime.gd`.
//!
//! **Asked anew on every tick**, since the task stands nowhere until she reads the mark: that touch places it, and an
//! observation finds it however late she comes.

use base::Vec2;
use facts::EventId;

/// What is on offer as a tick leaves it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) struct Offered {
    pub at: Vec2,
    pub is_a_mark: bool,
    /// False once she has touched it.
    pub is_open: bool,
    /// What it rides on.
    pub rider: Option<EventId>,
}

/// A mark or a task that has a name.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) struct Thing {
    pub at: Vec2,
    pub is_open: bool,
}

/// See the module.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(super) struct TaskNames {
    mark: Option<Thing>,
    task: Option<Thing>,
    rider: Option<EventId>,
    was_placed: bool,
}

/// Whether the scene can go on with what was found.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Goes {
    On,
    /// She has read the mark and its task has nowhere to go: the scene has nothing left to show.
    Nowhere,
}

impl TaskNames {
    /// Names what is there on this tick: the mark she has read, at its place, and what is on offer.
    ///
    /// **A task that is gone is one of two things, told apart by whether it was ever there.** One that never was, was
    /// refused, and the scene fails; one that was is over as a played day's is (the neighbor is home, what it rode on has
    /// finished), and `task` names nothing from then on.
    pub fn name(&mut self, read_mark: Option<Vec2>, offered: Option<Offered>) -> Goes {
        let on_offer = |offered: Offered| Thing {
            at: offered.at,
            is_open: offered.is_open,
        };
        if let Some(at) = read_mark {
            self.mark = Some(Thing { at, is_open: false });
        } else if let Some(mark) = offered.filter(|offered| offered.is_a_mark) {
            self.mark = Some(on_offer(mark));
            return Goes::On;
        }
        let task = offered.filter(|offered| !offered.is_a_mark);
        if let Some(task) = task.filter(|_| !self.was_placed) {
            // The one it was placed on: a task that several things answer keeps the first.
            self.rider = task.rider;
            self.was_placed = true;
        }
        self.task = task.map(on_offer);
        if self.was_placed {
            Goes::On
        } else {
            Goes::Nowhere
        }
    }

    pub fn mark(&self) -> Option<Thing> {
        self.mark
    }

    pub fn task(&self) -> Option<Thing> {
        self.task
    }

    pub fn rider(&self) -> Option<EventId> {
        self.rider
    }
}

#[cfg(test)]
mod tests;
