//! **A barrier its guards stand at, and walk out of**: the roadblock's. One stands on each side; the one on her side sets
//! off after her, since the other is blocked by his own barrier, and that one stays at his post until his partner walks
//! away for good.
//!
//! **The barrier stays where it was built**, solid and with the street shut behind him, and outlives its guard: once he is
//! gone the event is only the barrier, with his post empty, for as long as it would have stood. Taken out of the world
//! then, or while he walks off, it comes back so, and never as a guard who has forgotten and chases again.
//!
//! Replaces `src/events/simulation/behaviours/event_barrier_post.gd`.

use super::far_guard::FarGuard;
use super::kept::{is, number, record};
use base::{Cell, CellRect, Json, Vec2};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase,
    EventSeen, EventState, GroundAndPlans, HerNow, PostsSeen,
};
use rows::{EventDef, event_boxes};

#[derive(Default)]
pub(super) struct BarrierPost {
    /// Where the barrier was left standing as its guard walked out of it.
    left_at: Option<Vec2>,
    /// The side of the one who set off, -1 or 1; 0 while both stand.
    chaser_side: i64,
    far: FarGuard,
    /// The ground the far guard keeps off: the barrier's, for as long as his partner is on his way.
    keeps_off: CellRect,
}

/// The smallest box of tiles round these.
fn round(tiles: &[Cell]) -> CellRect {
    let Some((first, others)) = tiles.split_first() else {
        return CellRect::default();
    };
    let (mut low, mut high) = (*first, *first);
    for tile in others {
        low = low.min(*tile);
        high = high.max(*tile);
    }
    let size = high - low + Cell::new(1, 1);
    CellRect::new(low.x, low.y, size.x, size.y)
}

/// The barrier's tiles where it was left.
fn tiles_under(core: &dyn EventState, world: &dyn facts::WorldMap, at: Vec2) -> Vec<Cell> {
    core.row().ground_shape().map_or_else(Vec::new, |shape| {
        shape.tiles_under(world.grid(), at, core.axis())
    })
}

impl BarrierPost {
    /// The sides somebody still stands at.
    fn sides_still_posted(&self, row: &EventDef) -> impl Iterator<Item = i64> {
        let sides = row.look().guard_sides().iter().copied();
        sides.filter(|side| *side != self.chaser_side && !self.far.has_left())
    }

    fn is_spent(&self, core: &dyn EventState) -> bool {
        core.phase() == EventPhase::BarrierAlone
            || (core.phase() == EventPhase::Leaving && self.left_at.is_some())
    }

    /// **He sets off from his own post**: where he stands and is drawn while he waits, though what he noticed her from is
    /// the barrier's middle. So it is no step and nothing slides.
    fn set_off(&mut self, core: &mut dyn EventCore, her: Option<&HerNow>) {
        let (at, is_vertical) = (core.place(), core.runs_up());
        let toward = her.map_or(Vec2::ZERO, |her| her.place - at);
        self.left_at = Some(at);
        self.chaser_side = event_boxes::guard_side_toward(is_vertical, toward);
        core.pin_its_body(Some(at));
        core.arrive_at(at + event_boxes::guard_post_offset(is_vertical, self.chaser_side));
        core.appear_where_it_stands();
        if let Some(her) = her.filter(|her| !her.place.is_equal_approx(core.place())) {
            core.turn_to((her.place - core.place()).normalized());
        }
    }

    /// She went back out of his warning: he is at the barrier he stood at, with its body under him again.
    fn go_back(&mut self, core: &mut dyn EventCore) {
        let Some(at) = self.left_at.take() else {
            return;
        };
        self.chaser_side = 0;
        core.arrive_at(at);
        core.pin_its_body(None);
        core.appear_where_it_stands();
    }
}

impl Ability for BarrierPost {
    fn kind(&self) -> AbilityKind {
        AbilityKind::BarrierPost
    }
    fn is_stepped(&self) -> bool {
        false
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}

    fn go_on_beside_it(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        self.far.walk_off(core.row(), around, self.keeps_off, delta);
    }

    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> bool {
        if *what == Begin::TheGuardsChase {
            // Asked in every step he is after her.
            if self.left_at.is_none() {
                self.set_off(core, her);
            }
        } else if *what == Begin::BackAtTheBarrier {
            self.go_back(core);
        } else if *what == Begin::TheFarGuardGoes {
            let at = core.body_place();
            self.keeps_off = round(&tiles_under(core, &*on.ground, at));
            let mut sides = core.row().look().guard_sides().iter();
            let far = sides.find(|side| **side != self.chaser_side);
            self.far
                .send_off(far.copied(), at, core.runs_up(), her.map(|her| her.place));
        } else if *what == Begin::StandingAsTheBarrier {
            // The departure says it and has ended itself. Nothing appears and nothing disappears.
            core.be_only_its_barrier();
            self.keeps_off = CellRect::default();
            if let Some(at) = self.left_at {
                core.arrive_at(at);
            }
            core.appear_where_it_stands();
        } else {
            return false;
        }
        true
    }

    fn says(&self, ask: AbilityAsk) -> bool {
        ask == AbilityAsk::HasLeftItsBody && self.left_at.is_some()
    }

    fn shows(&self, now: &mut EventNow, seen: &mut EventSeen) {
        let whole = |side: i64| i32::try_from(side).unwrap_or(0);
        let posts = seen.posts.get_or_insert_with(PostsSeen::default);
        posts.chaser_side = whole(self.chaser_side);
        posts.posted.clear();
        posts
            .posted
            .extend(self.sides_still_posted(&now.row).map(whole));
        posts.far_guard = self.far.seen();
    }

    /// **Nothing before its guard is gone for good or on his way**: until then it comes back as it was built.
    fn save(&self, core: &dyn EventState) -> Option<Json> {
        self.is_spent(core).then(|| {
            record([
                ("spent", Json::Bool(true)),
                ("side", Json::Number(self.chaser_side as f64)),
            ])
        })
    }
    fn restore(&mut self, state: &Json, core: &mut dyn EventCore, on: &mut GroundAndPlans<'_>) {
        if !is(state, "spent") {
            return;
        }
        core.be_only_its_barrier();
        // The walk off he was on is over with him.
        core.begin(Begin::NoLongerLeaving, on);
        self.chaser_side = number(state, "side").unwrap_or(0.0) as i64;
        self.far.went_with_his_partner();
        self.left_at = Some(core.place());
        core.charge_is_over();
        core.pin_its_body(Some(core.place()));
    }
}

#[cfg(test)]
mod tests;
