//! Cross the street: a body on her sidewalk ahead leaves her no room, and the far sidewalk is open.
//!
//! Replaces `src/player/hints/cross_street_watcher.gd`.

use crate::{
    Around, HintKind,
    far_sidewalk::{FarSidewalk, HerPlace, ROOM, her_place},
    frame::HintFrame,
    her_way::{HerWay, axis_of},
    seen::{her_way, is_ahead, is_left_behind},
    watcher::{Ask, Watcher},
    way::Way,
};
use base::{Cell, TileType};
use facts::WorldMap;

/// How closely her heading runs along the street, or across it where it is the test of stepping toward the
/// carriageway.
const ALONG_COSINE: f64 = 0.7;

/// **The crosswalk with a slim blue arrow from her sidewalk to the far one**, for a solid body that leaves her no
/// room on her own sidewalk straight ahead, with a crosswalk within reach. The direction is read from the world.
/// Not while she already crosses her own street; walking straight on through a junction is not crossing. A
/// checkpoint's hut she may walk through, or its boom, shuts her sidewalk for nothing.
#[derive(Debug)]
pub(crate) struct CrossStreet {
    armed: bool,
    /// Whether its own cloud stands: it is about the street it went up on, so no other is read as hers.
    stands: bool,
    direction: Cell,
    shown_direction: Cell,
    /// The street last looked along as hers.
    street: Option<FarSidewalk>,
}

impl Default for CrossStreet {
    fn default() -> Self {
        Self {
            armed: true,
            stands: false,
            direction: Cell::ZERO,
            shown_direction: Cell::ZERO,
            street: None,
        }
    }
}

/// The street her way's first sidewalk lies on, where her heading runs along it and it runs as the way does.
fn street_along(around: &Around<'_>, way: HerWay, frame: &HintFrame) -> Option<(FarSidewalk, f64)> {
    let city = around.city;
    let from = way.first_sidewalk(city)?;
    if frame.heading.dot(way.direction()).abs() < ALONG_COSINE
        || city.map.street_runs_along(city.world_to_tile(from)) != way.street_runs()
    {
        return None;
    }
    let street = FarSidewalk::new(city, from, way.direction());
    let length = way.length() - from.distance_to(way.start());
    Some((street, length))
}

impl CrossStreet {
    /// Whether she already crosses her own street: between its sidewalks, across it, headed across from the
    /// junction's tiles in her sidewalk's band, or stepping toward the carriageway the arrow's way.
    fn crosses(&self, around: &Around<'_>, frame: &HintFrame) -> bool {
        let city = around.city;
        let inward = city.sidewalk_inward(city.world_to_tile(frame.position));
        if inward != Cell::ZERO {
            return frame.heading.normalized().dot((-inward).to_vec2()) >= ALONG_COSINE;
        }
        let Some(street) = &self.street else {
            return false;
        };
        if street.is_between_the_sidewalks(frame.position)
            || her_place(street, city, frame) != HerPlace::OnHerSide
        {
            return true;
        }
        street.is_headed_across(frame.heading)
    }

    /// Whether her sidewalk is shut ahead and the far one open, asked along her way from where its sidewalk
    /// begins. On a junction's corner square that is the sidewalk past the box she faces.
    fn shut_ahead_and_open_across(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let around = ask.around;
        let city = around.city;
        let tile = city.world_to_tile(frame.position);
        if city.tile_at(tile) != TileType::Sidewalk {
            return false;
        }
        let way = her_way(around, frame);
        let Some((street, length)) = street_along(around, way, frame) else {
            return false;
        };
        if !street.is_on_a_sidewalk()
            || !is_shut_by_a_body(around, &street, length, frame)
            || !street.is_a_way_across(around, ask.crossings, 0.0, length)
        {
            return false;
        }
        if !self.stands && city.sidewalk_inward(tile) == Cell::ZERO {
            self.direction = street.way_across();
        }
        true
    }

    /// Reads the street she walks, or on a corner square the one she faces, as hers, while no thought of this kind
    /// stands.
    fn look_along(&mut self, around: &Around<'_>, frame: &HintFrame) {
        let city = around.city;
        let tile = city.world_to_tile(frame.position);
        if self.stands || city.tile_at(tile) != TileType::Sidewalk {
            return;
        }
        let way = HerWay::straight_on(city, frame.position, frame.heading);
        if let Some((street, _)) = street_along(around, way, frame)
            && street.is_on_a_sidewalk()
        {
            self.street = Some(street);
        }
    }
}

/// Whether a solid body she sees stands on her sidewalk's stretch ahead of her and leaves her no room: not one she
/// stands alongside or walks away from, and no checkpoint's hut or boom.
fn is_shut_by_a_body(
    around: &Around<'_>,
    street: &FarSidewalk,
    length: f64,
    frame: &HintFrame,
) -> bool {
    let along = axis_of(frame.heading);
    around
        .bodies_centred_on(street.her_stretch(length))
        .any(|body| {
            !(body.row.detains_again()
                || body.row.is_a_boom()
                || !around.sees_half_of(body)
                || !is_ahead(body.body_place, frame)
                || is_left_behind(around, body, along, frame))
                && body
                    .solid_box
                    .is_some_and(|solid| street.room_beside(solid) < ROOM)
        })
}

impl Watcher for CrossStreet {
    fn kind(&self) -> HintKind {
        HintKind::CrossStreet
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        *self = Self::default();
    }

    fn way(&self, _ask: &Ask<'_, '_>) -> Way {
        Way::walk(self.direction)
    }

    fn across_the_street(&self) -> Cell {
        self.direction
    }

    /// Whether the way across is no longer the one the bubble went up with.
    fn is_over(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        self.direction != self.shown_direction
    }

    fn is_obsolete(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.crosses(ask.around, frame)
    }

    /// Whether her sidewalk is still shut ahead as she faces now.
    fn comes_back(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        !self.crosses(ask.around, frame) && self.shut_ahead_and_open_across(ask, frame)
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let city = ask.around.city;
        let across = -city.sidewalk_inward(city.world_to_tile(frame.position));
        if across != Cell::ZERO {
            self.direction = across;
        }
        self.look_along(ask.around, frame);
        let applies = !self.crosses(ask.around, frame)
            && self.shut_ahead_and_open_across(ask, frame)
            && ask
                .crossings
                .is_near(&city, city.world_to_tile(frame.position));
        if !applies {
            self.armed = true;
        }
        applies && self.armed
    }

    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {
        self.armed = false;
        self.stands = true;
        self.shown_direction = self.direction;
    }

    fn cloud_down(&mut self) {
        self.stands = false;
    }
}

#[cfg(test)]
mod tests;
