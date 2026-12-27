//! **The seam "may it go on this way".**

use crate::DaysPlans;
use base::Vec2;
use facts::WorldMap;
use rows::EventDef;
use std::rc::Rc;

/// Whether a thing that walks or drives through may take this way next.
///
/// In the old game the director gave a `WayOn` its rule as a call, and each event kept that `WayOn` and asked it when it
/// came to a corner. Here an event keeps nothing but [`GoesOnBy`], and asks through this trait, which the root hands to
/// the events' step. `the-event-manager` implements it: the leg keeps clear of the day's doors, which it knows from the
/// day's beginning, and of every placed plan, not spent, that keeps its field clear and lies near the leg. Replaces the kept rule of `src/events/simulation/way_on.gd`; the laying of a leg is
/// [`LaysLegs`].
pub trait MayGoOn {
    /// Whether `row` may take `leg`, whose first point is where it stands.
    fn may_take(
        &self,
        on: WhatStands<'_>,
        rule: GoesOnBy,
        row: &Rc<EventDef>,
        leg: &[Vec2],
    ) -> bool;
}

/// What a leg is judged by: the ground and the plans of now, lent and never kept.
#[derive(Clone, Copy)]
pub struct WhatStands<'a> {
    pub world: &'a dyn WorldMap,
    pub plans: &'a dyn DaysPlans,
}

/// The rule an event goes on by, kept in the event and written into its save.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum GoesOnBy {
    /// It has one route and ends with it.
    #[default]
    ItsRouteAlone,
    /// It goes on at each corner, wherever [`LaysLegs`] finds a leg, for nobody forbids it one.
    AnyWay,
    /// It goes on where the day's rule lets it.
    TheDaysRule,
}

/// The next leg of a thing that goes on through the city, laid on the lanes by `an-event`. The
/// director asks it as well, to know a whole way before it sends the thing.
///
/// **Where she is decides only which of a corner's two turns a `next_leg` tries first, by which side of the middle of
/// the street it starts along she is on**; `leg_out_by` and `driven` do not ask where she is. So an asker may keep an
/// answer **for one row and one rule, within one call**: by where it was asked from, the heading and, of `next_leg`, her
/// side, of `leg_out_by` the way out, of `driven` the path alone. Never over steps: a plan that is over frees its ground,
/// and a body, a closure or a fallen front changes it without any plan.
pub trait LaysLegs {
    /// The next leg from `at`, headed `heading`, away from her where two are as good; empty where none may be taken.
    fn next_leg(&self, on: WhatStands<'_>, may: &dyn MayGoOn, asked: &LegAsk) -> Vec<Vec2>;
    /// The leg that leaves the picture by the way `out`; empty where there is none.
    fn leg_out_by(
        &self,
        on: WhatStands<'_>,
        may: &dyn MayGoOn,
        asked: &LegAsk,
        out: Vec2,
    ) -> Vec<Vec2>;
    /// `path` as this row drives it, its corners as the arcs its vehicle takes.
    fn driven(&self, on: WhatStands<'_>, row: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2>;
}

/// Who asks for a leg, and from where.
#[derive(Clone, Debug)]
pub struct LegAsk {
    pub row: Rc<EventDef>,
    pub rule: GoesOnBy,
    pub at: Vec2,
    pub heading: Vec2,
    pub her: Vec2,
}

/// Answers what a test or a recording says, by the row's id and the leg.
#[derive(Clone, Debug, Default)]
pub struct FakeMayGoOn(pub crate::Answers<(&'static str, Vec<Vec2>), bool>);

impl MayGoOn for FakeMayGoOn {
    fn may_take(
        &self,
        _on: WhatStands<'_>,
        rule: GoesOnBy,
        row: &Rc<EventDef>,
        leg: &[Vec2],
    ) -> bool {
        rule == GoesOnBy::AnyWay || self.0.of((row.id(), leg.to_vec()))
    }
}

/// Lays the legs it is given, by where the asker stands, and drives a path as it is.
#[derive(Clone, Debug, Default)]
pub struct FakeLegs(pub crate::Answers<Vec2, Vec<Vec2>>);

impl LaysLegs for FakeLegs {
    fn next_leg(&self, on: WhatStands<'_>, may: &dyn MayGoOn, asked: &LegAsk) -> Vec<Vec2> {
        let leg = self.0.of(asked.at);
        if may.may_take(on, asked.rule, &asked.row, &leg) {
            leg
        } else {
            Vec::new()
        }
    }
    fn leg_out_by(
        &self,
        on: WhatStands<'_>,
        may: &dyn MayGoOn,
        asked: &LegAsk,
        _out: Vec2,
    ) -> Vec<Vec2> {
        self.next_leg(on, may, asked)
    }
    fn driven(&self, _on: WhatStands<'_>, _row: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2> {
        path.to_vec()
    }
}
