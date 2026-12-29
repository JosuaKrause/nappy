//! What a scene that is a stretch of the city may not show, watched on each tick: somebody waiting for her on ground the
//! stretch leaves out, and a walker or a car that comes or goes where she can see it. Replaces `_watch_the_void()` and
//! `_watch_the_crowd()` of `src/dev/scene_recipe_runtime.gd`.
//!
//! **Neither ends the play**: both are what the scene is failed for once it has ended.

use base::{Cell, OrderedMap, Vec2, tuning};
use facts::EventId;
use ports::{CrowdId, EventNow};

/// Farther than anybody walks or drives in a tick, in px: whoever went that far was put somewhere else.
const FARTHER_THAN_A_TICK: f64 = 2.0 * tuning::TILE_SIZE as f64;
/// How far what is drawn of one of them reaches past its middle, in px.
pub(super) const PICTURE_REACH: f64 = tuning::TILE_SIZE as f64;

/// A body that waits where the whole city has ground and the scene has none.
#[derive(Clone, Debug, PartialEq)]
pub struct WaitsInTheVoid {
    pub tile: Cell,
    pub row: &'static str,
    pub tick: i64,
}

/// One of the crowd that was somewhere else a tick before, with one of the two places in view.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct SeenToJump {
    pub who: CrowdId,
    pub from: Vec2,
    pub to: Vec2,
    pub tick: i64,
}

/// See the module.
#[derive(Clone, Debug, Default)]
pub(super) struct StretchWatch {
    waits: Vec<WaitsInTheVoid>,
    known: Vec<EventId>,
    jumps: Vec<SeenToJump>,
    /// Where each of the crowd was on the tick before.
    were: OrderedMap<CrowdId, Vec2>,
}

impl StretchWatch {
    /// Looks at one event, which stands on `tile`. Each is written down once.
    pub fn see(&mut self, tick: i64, event: &EventNow, tile: Cell, is_void: bool) {
        if event.is.waiting && is_void && !self.known.contains(&event.id) {
            self.known.push(event.id);
            self.waits.push(WaitsInTheVoid {
                tile,
                row: event.row.id(),
                tick,
            });
        }
    }

    /// Looks at one of the crowd; `is_unseen` says whether nothing drawn at a place is in the picture.
    pub fn follow(
        &mut self,
        tick: i64,
        (who, to): (CrowdId, Vec2),
        is_unseen: impl Fn(Vec2) -> bool,
    ) {
        let Some(from) = self.were.insert(who, to) else {
            return;
        };
        if from.distance_to(to) > FARTHER_THAN_A_TICK && !(is_unseen(from) && is_unseen(to)) {
            self.jumps.push(SeenToJump {
                who,
                from,
                to,
                tick,
            });
        }
    }

    pub fn waits(&self) -> &[WaitsInTheVoid] {
        &self.waits
    }

    pub fn jumps(&self) -> &[SeenToJump] {
        &self.jumps
    }
}

#[cfg(test)]
mod tests;
