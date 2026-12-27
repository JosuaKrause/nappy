//! Use the crosswalk: she has stepped onto the carriageway away from one.
//!
//! Replaces `src/player/hints/use_zebra_watcher.gd`.

use crate::{
    HintKind,
    frame::HintFrame,
    watcher::{Ask, Watcher},
};
use base::{Cell, TileType, Vec2, floats::signf};
use facts::{CityNow, WorldMap, ways::tutorial_route::TutorialRoute};

/// How many tiles ahead along her facing the stripes are looked for.
const TOWARD_STRIPES_TILES: i32 = 4;

/// **The crosswalk, when one is within reach.** Armed again once she is off the road. Not while she already uses
/// it, nor while she crosses as a thought told her to, nor on day 1 while she is off the route before the park,
/// which is the wrong-way bubble's to answer.
#[derive(Debug)]
pub(crate) struct UseZebra {
    armed: bool,
    across: Cell,
    stood_in_the_park: bool,
}

impl Default for UseZebra {
    fn default() -> Self {
        Self {
            armed: true,
            across: Cell::ZERO,
            stood_in_the_park: false,
        }
    }
}

impl UseZebra {
    fn is_going_the_wrong_way(&self, route: Option<&TutorialRoute>, tile: Cell) -> bool {
        route.is_some_and(|route| !self.stood_in_the_park && !route.runs_over(tile))
    }
}

/// Whether stripes lie within reach of `tile` along the larger axis of `heading`.
fn heads_for_the_stripes(city: CityNow<'_>, tile: Cell, heading: Vec2) -> bool {
    if heading.length() < 0.5 {
        return false;
    }
    let step = if heading.x().abs() >= heading.y().abs() {
        Cell::new(signf(heading.x()) as i32, 0)
    } else {
        Cell::new(0, signf(heading.y()) as i32)
    };
    (1..=TOWARD_STRIPES_TILES).any(|ahead| city.is_crossing(tile + step * Cell::new(ahead, ahead)))
}

impl Watcher for UseZebra {
    fn kind(&self) -> HintKind {
        HintKind::UseZebra
    }

    fn pre_empts(&self) -> bool {
        true
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        self.stood_in_the_park = false;
        self.armed = true;
    }

    fn across_the_street(&self) -> Cell {
        self.across
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let city = ask.around.city;
        let tile = city.world_to_tile(frame.position);
        let route = ask.around.route;
        if route.is_some_and(|route| route.has_in_its_park(city, tile)) {
            self.stood_in_the_park = true;
        }
        if city.tile_at(tile) != TileType::Road {
            self.armed = true;
            self.across = Cell::ZERO;
            return false;
        }
        let offsets = city.corridor_offsets(tile);
        self.across = Cell::ZERO;
        if offsets.x >= 0 && offsets.y < 0 {
            self.across = Cell::RIGHT;
        } else if offsets.y >= 0 && offsets.x < 0 {
            self.across = Cell::DOWN;
        }
        if !self.armed
            || self.is_going_the_wrong_way(route, tile)
            || heads_for_the_stripes(city, tile, frame.heading)
        {
            return false;
        }
        if ask.things.sent_her_across(ask.around, frame) {
            return false;
        }
        ask.crossings.is_near(&city, tile)
    }

    /// Whether she is off the carriageway, or on it headed onto the stripes.
    fn is_obsolete(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let city = ask.around.city;
        let tile = city.world_to_tile(frame.position);
        city.tile_at(tile) != TileType::Road || heads_for_the_stripes(city, tile, frame.heading)
    }

    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {
        self.armed = false;
    }
}

#[cfg(test)]
mod tests;
