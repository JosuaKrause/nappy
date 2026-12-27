//! The wrong-way bubble on day 1, before she has reached the park.
//!
//! Replaces `src/player/hints/back_to_route_watcher.gd`.

use crate::{
    HintKind,
    frame::HintFrame,
    shut_streets::is_shut,
    watcher::{Ask, Watcher},
    way::Way,
    way_to_route::WayToRoute,
};
use base::{Cell, Vec2};
use facts::WorldMap;
use rows::picture_names;

/// Seconds she is off the route before the bubble goes up, so that a corner cut does not flash one.
const OFF_ROUTE_SECONDS: f64 = 0.6;
/// How many steps behind her furthest point along the route she is walking it backwards.
const BACK_TILES: i64 = 6;
/// How much of her heading must lie along the arrow for her to be walking its way already.
const ALONG_COSINE: f64 = 0.7;
/// How far, in px, she walks the arrow's way from her furthest point against it before the bubble comes down.
const WALKED_BACK_PIXELS: f64 = 8.0;

/// **The park tree with the U-turn arrow**, each time she goes the wrong way: off the route's ground for a moment,
/// or walking the route backwards. It shows every time, and one per time she goes wrong: going up disarms it, and
/// one step the right way on the route arms it again. Beside the park nothing asks. **The arrow is read from the
/// route and the world and never from her heading**, which only says whether to speak.
#[derive(Debug)]
pub(crate) struct BackToRoute {
    way: WayToRoute,
    off_for: f64,
    armed: bool,
    reached_the_park: bool,
    beside_the_park: bool,
    on_the_route: bool,
    /// Where she is along the route, in steps.
    position: i64,
    last_on_the_route: i64,
    furthest: i64,
    lowest: i64,
    direction: Cell,
    shown_direction: Cell,
    tile: Cell,
    about: &'static str,
    /// Her place, and its coordinate along the shown arrow furthest against it since the bubble went up.
    at: Vec2,
    furthest_against: f64,
}

impl Default for BackToRoute {
    fn default() -> Self {
        Self {
            way: WayToRoute::default(),
            off_for: 0.0,
            armed: true,
            reached_the_park: false,
            beside_the_park: false,
            on_the_route: false,
            position: 0,
            last_on_the_route: 0,
            furthest: 0,
            lowest: 0,
            direction: Cell::ZERO,
            shown_direction: Cell::ZERO,
            tile: Cell::ZERO,
            about: "",
            at: Vec2::ZERO,
            furthest_against: 0.0,
        }
    }
}

impl BackToRoute {
    /// Keeps her furthest point while armed, her lowest while not, and arms it again by one step the right way.
    fn keep_the_points(&mut self, on_the_route: bool) {
        if self.armed {
            self.furthest = self.furthest.max(self.position);
            return;
        }
        self.lowest = self.lowest.min(self.position);
        if on_the_route && self.position > self.lowest {
            self.armed = true;
            self.furthest = self.position;
        }
    }

    fn walks_the_way_of(&self, heading: Vec2) -> bool {
        self.direction != Cell::ZERO
            && heading.normalized().dot(self.direction.to_vec2()) >= ALONG_COSINE
    }

    fn along_of(&self, point: Vec2) -> f64 {
        point.dot(self.shown_direction.to_vec2())
    }
}

impl Watcher for BackToRoute {
    fn kind(&self) -> HintKind {
        HintKind::BackToRoute
    }

    fn pre_empts(&self) -> bool {
        true
    }

    fn every_time(&self) -> bool {
        true
    }

    fn get_ready(&mut self, ask: &mut Ask<'_, '_>) {
        if let Some(route) = ask.around.route {
            self.way.sweep(ask.around.city, route);
        }
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        let mut way = std::mem::take(&mut self.way);
        way.begin_walk();
        *self = Self {
            way,
            ..Self::default()
        };
    }

    fn about(&self) -> &'static str {
        self.about
    }

    fn way(&self, _ask: &Ask<'_, '_>) -> Way {
        Way::back(self.direction)
    }

    /// Its direction is another one than the bubble went up with, or she has stood off the route with no walk back.
    /// A direction of none while she stands on the route is not an untrue arrow: she has followed it.
    fn is_over(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        if self.direction == Cell::ZERO {
            return !self.on_the_route && self.off_for >= OFF_ROUTE_SECONDS;
        }
        self.direction != self.shown_direction
    }

    /// She is beside the park or in it, or has walked the arrow's way.
    fn is_obsolete(&mut self, ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        if ask.around.route.is_none() || self.reached_the_park || self.beside_the_park {
            return true;
        }
        self.along_of(self.at) - self.furthest_against >= WALKED_BACK_PIXELS
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let Some(route) = ask.around.route else {
            return false;
        };
        if self.reached_the_park {
            return false;
        }
        let city = ask.around.city;
        self.at = frame.position;
        if self.shown_direction != Cell::ZERO {
            self.furthest_against = self.furthest_against.min(self.along_of(self.at));
        }
        let tile = city.world_to_tile(self.at);
        self.tile = tile;
        let walk_back = self.way.steps_from(city, route, tile);
        self.direction = Cell::ZERO;
        if route.has_in_its_park(city, tile) {
            self.reached_the_park = true;
            return false;
        }
        self.beside_the_park = route.is_beside_its_park(tile);
        let on_the_route = route.runs_over(tile);
        self.on_the_route = on_the_route;
        if on_the_route {
            self.last_on_the_route = route.steps_along(tile);
            self.position = self.last_on_the_route;
            self.off_for = 0.0;
        } else {
            self.off_for += frame.delta;
            self.position = self.last_on_the_route - walk_back.max(0);
        }
        self.keep_the_points(on_the_route);
        if self.beside_the_park {
            self.off_for = 0.0;
            return false;
        }
        if on_the_route {
            if self.position <= self.furthest - BACK_TILES {
                self.direction = route.way_on(tile);
            }
        } else if self.off_for >= OFF_ROUTE_SECONDS {
            self.direction = self.way.toward(city, route, tile, frame.heading);
        }
        self.armed && self.direction != Cell::ZERO && !self.walks_the_way_of(frame.heading)
    }

    fn shown(&mut self, ask: &mut Ask<'_, '_>) {
        self.armed = false;
        self.lowest = self.position;
        self.shown_direction = self.direction;
        self.furthest_against = self.along_of(self.at);
        self.about = if !self.on_the_route && is_shut(ask.around.city, self.tile) {
            picture_names::SHUT_WAY
        } else {
            ""
        };
    }
}

#[cfg(test)]
mod tests;
