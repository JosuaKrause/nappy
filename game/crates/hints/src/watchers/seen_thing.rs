//! A thought about a thing to avoid she has just seen on her own side.
//!
//! Replaces `src/player/hints/seen_thing_watcher.gd`.

use crate::{
    HintKind,
    far_sidewalk::{HerPlace, her_place},
    frame::HintFrame,
    pictures::Subject,
    seen::{SeenThing, is_behind, is_in_sight, is_still_to_cross_for},
    watcher::{Ask, Watcher},
    way::Way,
};
use base::Vec2;
use facts::EventId;
use rows::seen_case;
use std::{borrow::Cow, rc::Rc};

/// The most shows a thing's own row gets in a run.
const ONCE_A_RUN: i64 = 1;

/// **It asks for the nearest thing ahead that no thought has spoken for, and the thought goes up the first time it
/// is asked.** Counted under the hint and the thing's row, once a run. **A thing to cross for names its way**: the
/// street's way across, a way back where the far sidewalk lies behind the way she walks.
#[derive(Debug)]
pub(crate) struct SeenThingWatcher {
    candidate: Option<Rc<SeenThing>>,
    standing: Option<Rc<SeenThing>>,
    /// Her place and her heading on the step it last asked: the heading picks the arrow's drawing.
    asked_from: Vec2,
    heading: Vec2,
    /// Whether the standing thing's arrow has come off as untrue: it stays off until the next show.
    came_off: bool,
}

impl Default for SeenThingWatcher {
    fn default() -> Self {
        Self {
            candidate: None,
            standing: None,
            asked_from: Vec2::ZERO,
            heading: Vec2::DOWN,
            came_off: false,
        }
    }
}

/// Whether the thought's test holds: the thing is gone or behind her, she has crossed to the other side of its
/// street, or she already crosses the street of a thing to cross for.
fn holds(ask: &Ask<'_, '_>, thing: &SeenThing, frame: &HintFrame) -> bool {
    let Some(event) = ask.around.event(thing.id) else {
        return true;
    };
    if is_behind(event, thing.way, frame) {
        return true;
    }
    let place = her_place(&thing.street, ask.around.city, frame);
    if thing.case != seen_case::Kind::Cross {
        return place == HerPlace::AcrossIt;
    }
    place != HerPlace::OnHerSide
}

impl SeenThingWatcher {
    fn is_done_with_the_standing(&self, ask: &Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.standing.as_ref().is_some_and(|standing| {
            !is_in_sight(ask.around, standing.id) || holds(ask, standing, frame)
        })
    }
}

impl Watcher for SeenThingWatcher {
    fn kind(&self) -> HintKind {
        HintKind::WalkWide
    }

    fn begin_walk(&mut self, ask: &mut Ask<'_, '_>) {
        ask.things.begin_walk();
        *self = Self::default();
    }

    /// The thing the thought is about, as its thought picture shows it.
    fn subject(&self) -> Option<Subject> {
        self.candidate
            .as_ref()
            .map(|thing| Subject::Thought(thing.row.picture()))
    }

    fn about(&self) -> &'static str {
        self.standing
            .as_ref()
            .map_or("", |thing| seen_case::id_of(thing.case))
    }

    fn thing(&self, ask: &Ask<'_, '_>) -> Option<EventId> {
        self.standing
            .as_ref()
            .map(|thing| thing.id)
            .filter(|id| ask.around.event(*id).is_some())
    }

    fn called(&self) -> &'static str {
        self.standing.as_ref().map_or("", |thing| thing.called())
    }

    fn counted_as(&self) -> Cow<'static, str> {
        let hint = self.kind().id();
        match &self.candidate {
            Some(thing) => Cow::Owned(format!("{hint}/{}", thing.row.id())),
            None => Cow::Borrowed(hint),
        }
    }

    fn shows_a_run(&self) -> i64 {
        ONCE_A_RUN
    }

    fn counts_per_thing(&self) -> bool {
        true
    }

    fn way(&self, _ask: &Ask<'_, '_>) -> Way {
        let Some(thing) = &self.candidate else {
            return Way::NONE;
        };
        if thing.case != seen_case::Kind::Cross {
            return Way::NONE;
        }
        if thing.street.is_headed_from_the_far_side(self.heading) {
            return Way::back(thing.street.way_across());
        }
        Way::walk(thing.street.way_across())
    }

    /// The arrow of a thing to cross for is over once she does not follow it and crossing is no longer the answer;
    /// one that came off stays off for that cloud.
    fn is_over(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let Some(standing) = &self.standing else {
            return false;
        };
        if standing.case != seen_case::Kind::Cross {
            return false;
        }
        if self.came_off {
            return true;
        }
        if her_place(&standing.street, ask.around.city, frame) != HerPlace::OnHerSide {
            return false;
        }
        self.came_off = !is_still_to_cross_for(ask.around, ask.crossings, standing);
        self.came_off
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.heading = frame.heading;
        self.asked_from = frame.position;
        ask.things.end_the_leave(ask.around, frame);
        ask.things.look(ask.around, ask.crossings, frame);
        self.candidate = ask.things.nearest(ask.around);
        self.candidate
            .as_ref()
            .is_some_and(|candidate| !holds(ask, candidate, frame))
    }

    fn is_obsolete(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.is_done_with_the_standing(ask, frame)
    }

    /// Whether she still sees the thing ahead of her on her side of the street, as she had to for it to go up.
    fn comes_back(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        !self.is_done_with_the_standing(ask, frame)
            && self
                .standing
                .as_ref()
                .is_some_and(|thing| ask.things.is_still_named(ask.around, thing))
    }

    fn shown(&mut self, ask: &mut Ask<'_, '_>) {
        self.standing.clone_from(&self.candidate);
        self.came_off = false;
        if let Some(standing) = &self.standing {
            ask.things.spend(standing.id);
            if standing.case == seen_case::Kind::Cross {
                ask.things.give_leave(Rc::clone(standing), self.asked_from);
            }
        }
    }

    fn show_given_back(&mut self, ask: &mut Ask<'_, '_>) {
        if let Some(standing) = &self.standing {
            ask.things.give_back(standing.id);
        }
    }
}

#[cfg(test)]
mod tests;
