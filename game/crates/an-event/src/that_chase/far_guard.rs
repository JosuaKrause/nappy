//! **The guard at a roadblock's far post, once his partner walks away**: he sets off with him, at the pace his partner
//! leaves at, over ground he may walk, and is gone once she could not be watching. He notices nothing, chases nothing and
//! costs nothing.
//!
//! Replaces `src/events/simulation/behaviours/roadblock_far_guard.gd`.

use crate::the_event::moved_by;
use base::{CellRect, Vec2, eight_direction, tuning};
use facts::WorldMap;
use ports::{AroundAnEvent, FarGuardSeen, mover_for};
use rows::{EventDef, event_boxes};

/// How long he walks where there is nobody to be out of sight of, in seconds: as long as whoever leaves does.
const LEAVING_GIVES_UP: f64 = 6.0;

#[derive(Default)]
pub(super) struct FarGuard {
    /// Where he walks; `None` while he stands at his post and once he is gone.
    walks: Option<FarGuardSeen>,
    walking_for: f64,
    /// He is gone for good, or there never was one.
    is_gone: bool,
    /// The way he walks, planned from where he stands whenever it is empty.
    way: Vec<Vec2>,
}

impl FarGuard {
    /// Walking or gone.
    pub(super) fn has_left(&self) -> bool {
        self.walks.is_some() || self.is_gone
    }
    pub(super) fn seen(&self) -> Option<FarGuardSeen> {
        self.walks
    }
    /// The barrier came back into the world without either.
    pub(super) fn went_with_his_partner(&mut self) {
        self.is_gone = true;
    }

    /// He leaves his post on `side` of the barrier at `barrier`, turned away from her.
    pub(super) fn send_off(
        &mut self,
        side: Option<i64>,
        barrier: Vec2,
        is_vertical: bool,
        her: Option<Vec2>,
    ) {
        if self.has_left() {
            return;
        }
        let Some(side) = side else {
            self.is_gone = true;
            return;
        };
        let place = barrier + event_boxes::guard_post_offset(is_vertical, side);
        let away = her.filter(|her| !her.is_equal_approx(place));
        let heading = away.map_or_else(
            || event_boxes::guard_post_heading(is_vertical, side),
            |her| (place - her).normalized(),
        );
        self.walks = Some(FarGuardSeen {
            place,
            place_before: place,
            heading,
            travelled: 0.0,
            way: eight_direction::nearest(heading) as u8,
        });
        self.walking_for = 0.0;
        self.way.clear();
    }

    pub(super) fn walk_off(
        &mut self,
        row: &EventDef,
        around: &AroundAnEvent<'_>,
        keeps_off: CellRect,
        delta: f64,
    ) {
        let Some(mut walks) = self.walks else { return };
        walks.place_before = walks.place;
        let her = around.her.map(|her| her.place);
        let world: &dyn WorldMap = &*around.on.ground;
        let mover = mover_for(row);
        let step = row.chase_speed() * delta;
        let mut left = step;
        if let Some(her) = her {
            if self.way.is_empty() {
                self.way = around.ways.way_out(
                    world,
                    walks.place,
                    her,
                    tuning::OUT_OF_SIGHT,
                    mover,
                    keeps_off,
                );
            }
            let walked = around.ways.walk(world, walks.place, &self.way, left, mover);
            if walked.heading != Vec2::ZERO {
                walks.heading = walked.heading;
            }
            walks.place = walked.at;
            self.way = walked.left;
            if walked.stopped {
                self.way.clear();
            }
            left = walked.unwalked;
        }
        if left > 0.0 {
            let away = her.filter(|her| !her.is_equal_approx(walks.place));
            let away = away.map_or(walks.heading, |her| (walks.place - her).normalized());
            let to = around.ways.step(world, walks.place, away * left, mover);
            let moved = moved_by(walks.place, away * left, to);
            if !keeps_off.has_cell(world.world_to_tile(to)) && !moved.is_zero_approx() {
                walks.heading = moved.normalized();
                walks.place = to;
            }
        }
        walks.travelled += step;
        walks.way = eight_direction::update(i64::from(walks.way), walks.heading, 0.0) as u8;
        self.walking_for += delta;
        let is_out_of_sight = match her {
            Some(her) => walks.place.distance_to(her) > tuning::OUT_OF_SIGHT,
            None => self.walking_for >= LEAVING_GIVES_UP,
        };
        self.is_gone = is_out_of_sight;
        self.walks = (!is_out_of_sight).then_some(walks);
    }
}

#[cfg(test)]
mod tests;
