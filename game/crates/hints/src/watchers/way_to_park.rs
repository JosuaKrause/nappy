//! The way to the park, day 1's first lesson.
//!
//! Replaces `src/player/hints/way_to_park_watcher.gd`.

use crate::{
    HintKind,
    frame::HintFrame,
    watcher::{Ask, Watcher},
    way::Way,
};
use base::{Cell, Rect, Vec2, tuning};
use facts::WorldMap;

/// How long she must have stood on her doorstep, having control, for the start's thought to go up: the walking
/// line's seven seconds and a beat.
const ON_THE_DOORSTEP_SECONDS: f64 = 8.0;

/// **The bubble goes up when she is still on her doorstep a while into having control, and again when the tutorial
/// park first comes into her view**; it stops once she is in the park. On a route she has walked before, day 2's,
/// the start shows nothing. **On day 1 it carries the slim arrow of the route's next step from where she stands,
/// each step the cloud stands**; on day 2 the tree stands alone.
#[derive(Debug, Default)]
pub(crate) struct WayToPark {
    park: Rect,
    start_due: bool,
    sight_due: bool,
    in_the_park: bool,
    /// How long she has had control on this walk, and where she stood at its first step.
    walked_for: f64,
    doorstep: Option<Vec2>,
    left_the_doorstep: bool,
    start_standing: bool,
    /// The route's next step from where she stood at the last step it was asked.
    direction: Cell,
    /// Whether the cloud it put up stands.
    stands: bool,
}

impl WayToPark {
    /// Counts the time she has had control and notes the moment she steps a tile off her doorstep. Steps the game
    /// leads her through are none of it.
    fn watch_the_doorstep(&mut self, frame: &HintFrame) {
        if frame.led {
            return;
        }
        self.doorstep.get_or_insert(frame.position);
        self.walked_for += frame.delta;
        if self.is_off_the_doorstep(frame.position) {
            self.left_the_doorstep = true;
        }
    }

    fn is_off_the_doorstep(&self, at: Vec2) -> bool {
        self.doorstep
            .is_some_and(|doorstep| at.distance_to(doorstep) > tuning::TILE_SIZE as f64)
    }

    fn the_start_is_due(&self) -> bool {
        self.start_due && !self.left_the_doorstep && self.walked_for >= ON_THE_DOORSTEP_SECONDS
    }
}

impl Watcher for WayToPark {
    fn kind(&self) -> HintKind {
        HintKind::WayToPark
    }

    fn begin_walk(&mut self, ask: &mut Ask<'_, '_>) {
        let route = ask.around.route;
        let mut park = self.park;
        if let Some(route) = route {
            let city = ask.around.city;
            park = city.tile_rect_to_world(city.map.lattice().block_rect(route.park_block()));
        }
        *self = Self {
            park,
            start_due: route.is_some_and(|route| !route.is_walked_again()),
            sight_due: route.is_some(),
            ..Self::default()
        };
    }

    fn way(&self, _ask: &Ask<'_, '_>) -> Way {
        Way::walk(self.direction)
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let standing = self.stands;
        self.direction = Cell::ZERO;
        let Some(route) = ask.around.route else {
            return false;
        };
        if self.in_the_park {
            return standing;
        }
        let city = ask.around.city;
        let tile = city.world_to_tile(frame.position);
        if !route.is_walked_again() {
            self.direction = route.way_to_park(tile);
        }
        if route.has_in_its_park(city, tile) {
            self.in_the_park = true;
            return standing;
        }
        self.watch_the_doorstep(frame);
        standing
            || self.the_start_is_due()
            || (self.sight_due && ask.around.view.sees_any(self.park))
    }

    fn shown(&mut self, ask: &mut Ask<'_, '_>) {
        self.stands = true;
        self.start_standing = self.the_start_is_due();
        self.start_due = false;
        if ask.around.view.sees_any(self.park) {
            self.sight_due = false;
        }
    }

    /// The start's thought is obsolete once she has left her doorstep: she walks on.
    fn is_obsolete(&mut self, _ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.start_standing && (self.left_the_doorstep || self.is_off_the_doorstep(frame.position))
    }

    fn cloud_down(&mut self) {
        self.stands = false;
    }

    /// The cloud takes the arrow of the route's next step each step it stands.
    fn stands_again(&mut self) -> bool {
        true
    }
}

#[cfg(test)]
mod tests;
