//! Turn here: on day 1, as she crosses the street where the route turns, both sidewalks ahead are blocked.
//!
//! Replaces `src/player/hints/turn_here_watcher.gd`.

use crate::{
    Around, HintKind,
    far_sidewalk::{FarSidewalk, ROOM},
    frame::HintFrame,
    watcher::{Ask, Watcher},
    way::Way,
    way_back::NO_BOX,
};
use base::{Cell, CellRect, Vec2};
use facts::{WorldMap, ways::tutorial_route::Bend};

/// How much of her heading must lie along a way for her to head it.
const ALONG_COSINE: f64 = 0.7;
/// How much she must see of what blocks the sidewalk she is on. Of what blocks the other one any part is enough: from one
/// sidewalk the picture is too low to hold half of what stands on the other.
const HALF: f64 = 0.5;

/// **A shut street's sign with the arrow of the turn into the street the route takes**, so that the turn has
/// a reason she can see. It comes on her way across, from the near curb on, so that she turns before she has walked up to
/// what blocks her. It is true or it is not said: something that leaves her no room, a body or a shut street's barrier, must
/// stand on each of the two sidewalks, half of it in the picture on her own side and any of it on the other. Once a walk,
/// and on the way out alone.
#[derive(Debug)]
pub(crate) struct TurnHere {
    armed: bool,
    /// Whether she has been past the turn on this walk, after which the thought is done with.
    gone_past: bool,
}

impl Default for TurnHere {
    fn default() -> Self {
        Self {
            armed: true,
            gone_past: false,
        }
    }
}

fn bend_of<'a>(around: &Around<'a>) -> Option<&'a Bend> {
    around.route.and_then(|route| route.bend())
}

fn heads(way: Cell, frame: &HintFrame) -> bool {
    frame.heading.normalized().dot(way.to_vec2()) >= ALONG_COSINE
}

fn heads_the_way_on(bend: Option<&Bend>, frame: &HintFrame) -> bool {
    bend.is_some_and(|bend| heads(bend.way_on(), frame))
}

/// Whether she is on her way over the crossing street: in its junction's box, off its near sidewalk and still heading as
/// she came.
fn is_on_her_way_across(around: &Around<'_>, bend: &Bend, frame: &HintFrame) -> bool {
    let city = around.city;
    let tile = city.world_to_tile(frame.position);
    let junction = city.junction_box_at(tile);
    if junction == NO_BOX
        || !bend
            .corners
            .iter()
            .any(|corner| city.junction_box_at(corner.position) == junction)
    {
        return false;
    }
    let came = bend.came_by();
    let near = city.map.lattice().corner_rect(
        junction,
        Cell::new(i32::from(came.x < 0), i32::from(came.y < 0)),
    );
    let along = |tile: Cell| tile.x * came.x + tile.y * came.y;
    let is_past_the_curb = [near.position, near.end() - Cell::new(1, 1)]
        .iter()
        .all(|edge| along(tile) > along(*edge));
    is_past_the_curb && heads(came, frame)
}

/// The whole of the sidewalk `near` is the near stretch of: what blocks it may stand farther in.
fn whole_sidewalk(around: &Around<'_>, near: CellRect) -> CellRect {
    let map = around.city.map;
    let street = map.street_network().segment_containing(near.position);
    let bands = street.map(|street| {
        map.lattice()
            .sidewalk_bands(street.tile_rect(), street.is_horizontal())
    });
    bands
        .into_iter()
        .flatten()
        .find(|band| band.has_cell(near.position))
        .unwrap_or(near)
}

/// How much she sees, 0 to 1, of what leaves her no room to pass on the sidewalk `near` begins; 0 where nothing blocks it.
fn share_seen_of_the_block(around: &Around<'_>, bend: &Bend, near: CellRect) -> f64 {
    let city = around.city;
    let sidewalk = whole_sidewalk(around, near);
    let mouth = mouth_of(sidewalk, bend.came_by());
    if mouth.cells().all(|tile| city.today.is_closed(tile)) {
        return around.view.share_seen(city.tile_rect_to_world(mouth));
    }
    let stretch = city.tile_rect_to_world(sidewalk);
    let street = FarSidewalk::new(city, stretch.center(), bend.came_by().to_vec2());
    around
        .bodies_centred_on(stretch)
        .filter(|body| {
            !body.is.inside
                && body
                    .solid_box
                    .is_some_and(|solid| street.room_beside(solid) < ROOM)
        })
        .map(|body| around.view.share_seen(body.drawn))
        .fold(0.0, f64::max)
}

/// The first row of tiles of `sidewalk` for one who comes by `came`, where the barrier of a shut street stands.
fn mouth_of(sidewalk: CellRect, came: Cell) -> CellRect {
    let back = came * (sidewalk.size - Cell::new(1, 1));
    sidewalk.intersection(CellRect::at(sidewalk.position - back, sidewalk.size))
}

/// Whether she sees that both sidewalks ahead are blocked.
fn sees_both_blocked(around: &Around<'_>, bend: &Bend, at: Vec2) -> bool {
    let across = bend.came_by().to_vec2().orthogonal();
    let off_her_line = |sidewalk: CellRect| {
        let middle = around.city.tile_rect_to_world(sidewalk).center();
        (middle - at).dot(across).abs()
    };
    let hers = bend
        .ahead
        .iter()
        .map(|sidewalk| off_her_line(*sidewalk))
        .fold(f64::INFINITY, f64::min);
    bend.ahead.iter().all(|sidewalk| {
        let seen = share_seen_of_the_block(around, bend, *sidewalk);
        if off_her_line(*sidewalk) <= hers {
            seen >= HALF
        } else {
            seen > 0.0
        }
    })
}

impl TurnHere {
    fn applies(&mut self, around: &Around<'_>, frame: &HintFrame) -> bool {
        let Some(bend) = bend_of(around) else {
            return false;
        };
        if self.gone_past || heads_the_way_on(Some(bend), frame) {
            return false;
        }
        let tile = around.city.world_to_tile(frame.position);
        (bend.corner_at(tile) >= 0 || is_on_her_way_across(around, bend, frame))
            && sees_both_blocked(around, bend, frame.position)
    }
}

impl Watcher for TurnHere {
    fn kind(&self) -> HintKind {
        HintKind::TurnHere
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        *self = Self::default();
    }

    fn way(&self, ask: &Ask<'_, '_>) -> Way {
        bend_of(ask.around).map_or(Way::NONE, |bend| Way::turn(bend.came_by(), bend.way_on()))
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        if bend_of(ask.around)
            .is_some_and(|bend| bend.is_past(ask.around.city.world_to_tile(frame.position)))
        {
            self.gone_past = true;
        }
        self.armed && self.applies(ask.around, frame)
    }

    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {
        self.armed = false;
    }

    fn show_given_back(&mut self, _ask: &mut Ask<'_, '_>) {
        self.armed = true;
    }

    /// Whether the way on is no longer one she can walk from where she stands.
    fn is_over(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        bend_of(ask.around).is_none_or(|bend| {
            !bend.has_the_way_on_from(ask.around.city.world_to_tile(frame.position))
        })
    }

    fn is_obsolete(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        heads_the_way_on(bend_of(ask.around), frame)
    }

    fn comes_back(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.applies(ask.around, frame)
    }
}

#[cfg(test)]
mod tests;
