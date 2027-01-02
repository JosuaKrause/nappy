//! **The chalk mark while she walks**: when she has noticed it, and where one she has not noticed goes. A mark in her
//! view and near her for a while is seen, and stays. One she has not seen moves to the alley she has come near, so that
//! it is found wherever she walks, and never in front of her.

use super::guard;
use base::{Cell, Rect, Vec2};
use facts::{ChalkMarks, EventId, Mover, WorldMap};
use ports::{AroundHer, EventPhase, Sight, StartAsk, StartRule, WayOnFoot};

/// How near her middle has to come for a mark in her view to be noticed, in px.
const SEEN_WITHIN: f64 = 150.0;
/// How long she has to have it near and in view, in one go, in seconds.
const SEEN_AFTER: f64 = 1.0;
/// How near her an unseen mark is moved, in px, and no mark that near is moved.
const MOVES_WITHIN: f64 = 400.0;

/// The box round its middle that a mark is drawn in.
const MARK_BOX: Rect = Rect::new(-16.0, -16.0, 32.0, 32.0);

/// Whether she has noticed the day's mark, and how long she has looked at it.
#[derive(Clone, Copy, Debug, Default)]
pub(super) enum Notice {
    /// She has looked for so long without a break, in seconds; 0 while she does not.
    #[default]
    NotLooked,
    Looking(f64),
    Seen,
}

impl Notice {
    pub(super) fn is_seen(self) -> bool {
        matches!(self, Self::Seen)
    }

    /// Takes a step with her at `her`, and says whether she notices the mark at `at` in it. **A break starts the look
    /// over**: who walks up, looks away and comes back has not looked the whole time between.
    pub(super) fn look(&mut self, delta: f64, at: Vec2, her: Vec2, in_view: bool) -> bool {
        if her.distance_to(at) > SEEN_WITHIN || !in_view {
            *self = Self::NotLooked;
            return false;
        }
        let looked = match *self {
            Self::Looking(before) => before + delta,
            _ => delta,
        };
        let noticed = looked >= SEEN_AFTER;
        *self = if noticed {
            Self::Seen
        } else {
            Self::Looking(looked)
        };
        noticed
    }
}

/// Where the unseen mark at `at` goes with her at `her`, `None` where it stays.
///
/// **It stays while its guard is awake or any part of him is in her view**: a robber never vanishes where she sees it or
/// out of a chase. It stays too while she is near it or it is in her view.
pub(super) fn where_it_goes(
    marks: &ChalkMarks,
    at: Vec2,
    guard: Option<EventId>,
    guards_within: f64,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let her = around.her.place;
    let holds_it = guard
        .and_then(|id| around.events.now(id))
        .filter(|robber| robber.phase != EventPhase::Gone)
        .is_some_and(|robber| !robber.is.waiting || !is_unseen(around, guard::BOX, robber.place));
    if holds_it || her.distance_to(at) <= MOVES_WITHIN || !is_unseen(around, MARK_BOX, at) {
        return None;
    }
    nearest_alley(marks, her, guards_within, around)
}

/// The mark tile nearest `her`, within reach of a move, where the mark and its guard would both stand out of her view
/// and the guard out of his notice of her. A tile no earlier task used is taken first, and a used one where no other is
/// left: a move keeps the mark findable, which outranks that. **No open way, no move**: the mark stays where a way to it was
/// confirmed.
fn nearest_alley(
    marks: &ChalkMarks,
    her: Vec2,
    guards_within: f64,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let city = around.on.ground.city()?;
    let used = around.run.facts().completed_resistance_alley_tiles();
    let robber = around.rows.mark_guard();
    let notice = robber.notice_within();
    let (mut unused_best, mut unused_far) = (None, MOVES_WITHIN);
    let (mut any_best, mut any_far) = (None, MOVES_WITHIN);
    for &tile in marks.tiles() {
        let place = city.tile_to_world(tile);
        let far = her.distance_to(place);
        let unused = !used.contains(&tile);
        // No nearer than the nearest of all, and no use as the nearest unused: nothing is asked of it.
        if far >= any_far && (!unused || far >= unused_far) {
            continue;
        }
        if !is_open(around, &StartRule::CONTACT_GROUND, place)
            || !around.reach.reaches(tile, WayOnFoot::Open)
        {
            continue;
        }
        let guard_at = guard::spot(city, marks, place, &robber, guards_within);
        if !is_unseen(around, MARK_BOX, place)
            || !is_unseen(around, guard::BOX, guard_at)
            || guard_at.distance_to(her) <= notice
        {
            continue;
        }
        if far < any_far {
            (any_best, any_far) = (Some(place), far);
        }
        if unused && far < unused_far {
            (unused_best, unused_far) = (Some(place), far);
        }
    }
    unused_best.or(any_best)
}

/// Whether nothing of a drawing in `drawing` round `at` would be in her view.
pub(super) fn is_unseen(around: &AroundHer<'_>, drawing: Rect, at: Vec2) -> bool {
    allows(around, &[StartRule::DrawingOffTheView], drawing, None, at)
}

pub(super) fn is_open(around: &AroundHer<'_>, rules: &[StartRule], at: Vec2) -> bool {
    allows(around, rules, Rect::default(), None, at)
}

/// As [`is_open`] for a man who is put down there: a heap of garbage makes way for him or lets him run off it, so it refuses him
/// no place.
pub(super) fn is_open_to_a_man_put_down(around: &AroundHer<'_>, at: Vec2) -> bool {
    let man = Some(Mover::put_down());
    allows(around, &StartRule::CONTACT_GROUND, Rect::default(), man, at)
}

/// The tile's own question of the siting: whether nothing stands on it today.
pub(super) fn nothing_stands_on(around: &AroundHer<'_>, tile: Cell) -> bool {
    is_open(
        around,
        &[StartRule::OpenToIt],
        around.on.ground.tile_to_world(tile),
    )
}

fn allows(
    around: &AroundHer<'_>,
    rules: &[StartRule],
    drawing: Rect,
    mover: Option<Mover>,
    at: Vec2,
) -> bool {
    let asked = StartAsk {
        her: Vec2::INF,
        drawing,
        mover,
        in_sight: false,
    };
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    around.starts.allows(sight, rules, &asked, at)
}

#[cfg(test)]
mod tests;
