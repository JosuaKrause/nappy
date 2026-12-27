//! Walk through the hut: she comes to a checkpoint hut she may walk through.
//!
//! Replaces `src/player/hints/walk_through_hut_watcher.gd`.

use crate::{
    Around, HintKind,
    frame::HintFrame,
    pictures::{Subject, badge},
    seen::is_a_door_on_her_way,
    watcher::{Ask, Watcher},
};
use facts::EventId;
use ports::EventNow;
use rows::event_def;

/// **The door is held to what every thought about a thing is**: she sees the whole of it, ahead of her, on her way.
/// Obsolete once nothing of its door is in her view or the door has held her. A door's bodies in view when the
/// bubble goes up are all met; a door that has held her asks nothing.
#[derive(Debug, Default)]
pub(crate) struct WalkThroughHut {
    /// The doors' bodies met this walk.
    met: Vec<EventId>,
    subject: Option<event_def::Look>,
    called: &'static str,
    candidate: Option<EventId>,
    standing: Option<EventId>,
}

fn has_chatted(door: &EventNow) -> bool {
    door.guard.is_some_and(|guard| guard.has_chatted)
}

impl WalkThroughHut {
    /// The door on her way the bubble is about: an unmet one with a picture that has not held her.
    fn door_to_show<'a>(&self, around: &Around<'a>, frame: &HintFrame) -> Option<&'a EventNow> {
        around.doors_in_sight().find(|door| {
            !badge(door.row.picture(), around.force).is_empty()
                && !self.met.contains(&door.id)
                && !has_chatted(door)
                && is_a_door_on_her_way(around, door, frame)
        })
    }

    fn is_done_with_the_standing(&self, around: &Around<'_>) -> bool {
        self.standing
            .and_then(|id| around.event(id))
            .is_none_or(|door| has_chatted(door) || !around.is_in_sight(door.id))
    }
}

impl Watcher for WalkThroughHut {
    fn kind(&self) -> HintKind {
        HintKind::WalkThroughHut
    }

    fn begin_walk(&mut self, ask: &mut Ask<'_, '_>) {
        ask.things.begin_walk();
        self.met.clear();
        self.candidate = None;
        self.standing = None;
        self.subject = None;
        self.called = "";
    }

    fn subject(&self) -> Option<Subject> {
        self.subject.map(Subject::Badge)
    }

    fn called(&self) -> &'static str {
        self.called
    }

    fn thing(&self, ask: &Ask<'_, '_>) -> Option<EventId> {
        self.standing.filter(|id| ask.around.event(*id).is_some())
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let door = self.door_to_show(ask.around, frame);
        self.candidate = door.map(|door| door.id);
        let Some(door) = door else {
            return false;
        };
        self.subject = Some(door.row.picture());
        self.called = door.row.thought().called_as();
        true
    }

    fn is_obsolete(&mut self, ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        self.is_done_with_the_standing(ask.around)
    }

    fn comes_back(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        !self.is_done_with_the_standing(ask.around)
            && self
                .standing
                .and_then(|id| ask.around.event(id))
                .is_some_and(|door| is_a_door_on_her_way(ask.around, door, frame))
    }

    fn shown(&mut self, ask: &mut Ask<'_, '_>) {
        self.standing = self.candidate;
        for door in ask.around.doors_in_sight() {
            if !self.met.contains(&door.id) {
                self.met.push(door.id);
            }
        }
    }
}

#[cfg(test)]
mod tests;
