//! One hint's question, and what the watch asks of whoever answers it.
//!
//! Replaces `src/player/hints/hint_watcher.gd`.

use crate::{
    Around, HintKind, frame::HintFrame, nearest_crossing::NearestCrossing, pictures::Subject,
    seen::SeenThings, way::Way,
};
use base::{Cell, tuning};
use facts::EventId;
use std::borrow::Cow;

/// What a watcher is handed with each question: the game of this step, what she has seen (which more than one hint
/// is about), and the one search for a crosswalk they share. No watcher holds another.
pub(crate) struct Ask<'a, 'b> {
    pub around: &'a Around<'b>,
    pub things: &'a mut SeenThings,
    pub crossings: &'a mut NearestCrossing,
}

/// **One hint's question**, asked every step: does the hint apply now. A watcher keeps its own arming (a hint that
/// applied and is still true does not ask again), is handed only what its question needs, and knows no other
/// watcher: the order they win in is [`crate::HintWatch`]'s list.
///
/// [`Watcher::asks`] never changes what the watcher is armed for: a hint that loses to another is neither shown nor
/// counted and asks again next step. [`Watcher::shown`] is called only for the hint that wins.
pub(crate) trait Watcher {
    fn kind(&self) -> HintKind;

    /// Arms it afresh at a walk's start, so a retried day is taught again.
    fn begin_walk(&mut self, ask: &mut Ask<'_, '_>);

    /// Works out now what its first question would otherwise work out on play's first step.
    fn get_ready(&mut self, _ask: &mut Ask<'_, '_>) {}

    /// Whether the hint applies this step.
    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool;

    /// It won and goes up: it may disarm, and the way it stated this step is the one that stands.
    fn shown(&mut self, ask: &mut Ask<'_, '_>);

    /// The very thing this hint is about now; `None` where it has no such thing, and its picture is then the one it
    /// always has.
    fn subject(&self) -> Option<Subject> {
        None
    }

    /// The way this hint names for what it asks about now, a way she can walk from where she stands, read from the
    /// world and never from the way she faces.
    fn way(&self, _ask: &Ask<'_, '_>) -> Way {
        Way::NONE
    }

    /// The step across the street a crosswalk picture shows, a picture's fact and no arrow's.
    fn across_the_street(&self) -> Cell {
        Cell::ZERO
    }

    /// Whether the hint shows every time its moment comes, rather than a few times.
    fn every_time(&self) -> bool {
        false
    }

    /// The id this hint's shows are counted under: the hint's own, or one that names the thing too.
    fn counted_as(&self) -> Cow<'static, str> {
        Cow::Borrowed(self.kind().id())
    }

    /// How many times the ledger lets it show in a run.
    fn shows_a_run(&self) -> i64 {
        tuning::HINT_SHOWS_PER_LESSON
    }

    /// Whether a show of this lesson stays counted through a lost day; it is then counted only once seen.
    fn stays_through_a_lost_day(&self) -> bool {
        false
    }

    /// Whether its shows are counted under the thing it is about.
    fn counts_per_thing(&self) -> bool {
        false
    }

    /// Whether it corrects what she does this moment, so that it replaces a standing thought at once.
    fn pre_empts(&self) -> bool {
        false
    }

    /// The case the standing thought's words are chosen by; empty for none.
    fn about(&self) -> &'static str {
        ""
    }

    /// The thing the standing thought is about.
    fn thing(&self, _ask: &Ask<'_, '_>) -> Option<EventId> {
        None
    }

    /// What she calls that thing; empty for none.
    fn called(&self) -> &'static str {
        ""
    }

    /// Its show was given back (replaced, or come down, before she could see it), so it may ask for the same moment
    /// again.
    fn show_given_back(&mut self, _ask: &mut Ask<'_, '_>) {}

    /// Whether the arrow the standing bubble carries has stopped being true.
    fn is_over(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        false
    }

    /// Whether she already does what this hint asks, so that its bubble is obsolete.
    fn is_obsolete(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        false
    }

    /// Whether the bubble that waited under the exclamation mark comes back now that the mark is down.
    fn comes_back(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        true
    }

    /// Its cloud came down, for whatever reason. A cloud lowered under the exclamation mark is not down.
    fn cloud_down(&mut self) {}

    /// It asks again while its own cloud stands. Whether the cloud's way moves with it.
    fn stands_again(&mut self) -> bool {
        false
    }
}
