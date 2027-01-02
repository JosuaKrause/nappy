//! What a staged scene pins of the day's task: where its mark stands, and where day 10's neighbor sets out from. Replaces
//! `start_recipe_task()` and `_the_pinned_mark()` of `src/resistance/resistance_director.gd`.
//!
//! **A pin is refused and never moved**: what a day could not have drawn there does not stand there.

use super::way::Ways;
use super::{OnOffer, REACH, Touch, mark, way};
use base::{Vec2, words};
use facts::ChalkMarks;
use ports::{AroundHer, ConfirmsAWay, StartRule, WayOnFoot};
use rows::resistance_steps::Step;

/// The two places of a day's task a scene may name.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct PinnedTask {
    /// The middle of the tile the mark is chalked on, `None` on a day without a mark.
    pub mark: Option<Vec2>,
    /// The middle of the tile day 10's neighbor begins the walk home on; `None` leaves it to the day's draw.
    pub neighbor: Option<Vec2>,
}

/// What of it lasts while the scene plays: the neighbor's start, which every draw of one takes or has none, and why
/// something cannot be had.
#[derive(Clone, Debug, Default)]
pub(super) struct OfAScene {
    neighbor: Option<Vec2>,
    refusals: Vec<String>,
}

impl OfAScene {
    pub(super) fn with(neighbor: Option<Vec2>) -> Self {
        Self {
            neighbor,
            refusals: Vec::new(),
        }
    }

    pub(super) fn neighbor(&self) -> Option<Vec2> {
        self.neighbor
    }

    pub(super) fn refuse(&mut self, why: String) {
        self.refusals.push(why);
    }

    pub(super) fn refusals(&self) -> &[String] {
        &self.refusals
    }
}

/// The mark at `at`, on ground a day would have drawn one from; `None` where it may not stand, with the reason told but
/// for a place no way from home is confirmed to.
pub(super) fn place_the_mark(
    step: &Step,
    at: Vec2,
    marks: &ChalkMarks,
    (ways, scene): (&mut Ways, &mut OfAScene),
    around: &mut AroundHer<'_>,
    confirms: &mut dyn ConfirmsAWay,
) -> Option<OnOffer> {
    let ground = &*around.on.ground;
    let tile = ground.world_to_tile(at);
    let rules = [StartRule::LegalGround, StartRule::OpenToIt];
    let refusal = if !ground.tile_to_world(tile).is_equal_approx(at) {
        Some("is not a tile centre")
    } else if !(ground.is_walkable(tile) && marks.may_stand_on(tile)) {
        Some("is not one tile in from an alley mouth")
    } else if !mark::is_open(around, &rules, at)
        || !around.reach.reaches(tile, WayOnFoot::AlongARoad)
    {
        Some("is not open ground reachable from home today")
    } else {
        None
    };
    if let Some(why) = refusal {
        scene.refuse(format!("setup.task.mark {} {why}", words::vec2(at)));
        return None;
    }
    let mut free = |around: &mut AroundHer<'_>| mark::nothing_stands_on(around, tile);
    let found = way::openly_first(|by| {
        let stands = ways.lead_from_home_to(tile, by, &mut free, around, confirms);
        stands.then_some(())
    });
    found.map(|()| OnOffer::of_a_place(step.clone(), at, tile, Touch::Near, REACH))
}

#[cfg(test)]
mod tests;
