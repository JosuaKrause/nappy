//! The sidewalk she walks for the next ten tiles.
//!
//! Replaces `src/player/hints/her_way.gd`.

use crate::way_back::NO_BOX;
use base::{Cell, TileType, Vec2, polygons, tuning};
use facts::{CityNow, WorldMap, ways::tutorial_route::TutorialRoute};

/// How many tiles ahead of her the way runs.
const LOOK_TILES: i64 = 10;
const LOOK_PX: f64 = (LOOK_TILES * tuning::TILE_SIZE) as f64;
/// How finely a straight way is tested for ground, in px.
pub(crate) const STEP_PX: f64 = 16.0;

/// **Her own sidewalk continued straight on as she faces**, down the middle of its two lanes and through the
/// junction boxes, until a tile that is not an open street stops it: what a thing is judged against. A street she
/// has not turned into is no part of it, whatever the route does next. Made once a look and never stored.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct HerWay {
    start: Vec2,
    end: Vec2,
}

/// The nearest point of a way to a place, and how far along the way it is (in 32 bits, as a place keeps it).
struct Found {
    at: Vec2,
    along: f32,
}

impl HerWay {
    pub(crate) fn line(start: Vec2, end: Vec2) -> Self {
        Self { start, end }
    }

    pub(crate) fn straight_on(city: CityNow<'_>, at: Vec2, heading: Vec2) -> Self {
        let axis = axis_of(heading);
        let along_x = axis.x() != 0.0;
        let mut start = at;
        if let Some(middle) = middle_ahead(city, at, axis, along_x) {
            start = if along_x {
                Vec2::new(at.x(), middle)
            } else {
                Vec2::new(middle, at.y())
            };
        }
        let mut walked = 0.0;
        while walked < LOOK_PX {
            let next = (walked + STEP_PX).min(LOOK_PX);
            let tile = city.world_to_tile(start + axis * next);
            if !city.is_street(tile) || !city.is_open(tile) {
                break;
            }
            walked = next;
        }
        Self::line(start, start + axis * walked)
    }

    /// Where it starts: the point of the line nearest her.
    pub(crate) fn start(self) -> Vec2 {
        self.start
    }

    pub(crate) fn length(self) -> f64 {
        self.start.distance_to(self.end)
    }

    fn step_along(self) -> Cell {
        let axis = self.direction();
        if axis.y().abs() > axis.x().abs() {
            Cell::new(0, if axis.y() > 0.0 { 1 } else { -1 })
        } else {
            Cell::new(if axis.x() > 0.0 { 1 } else { -1 }, 0)
        }
    }

    /// Which way the street this way runs along runs: down or right.
    pub(crate) fn street_runs(self) -> Cell {
        if self.step_along().y != 0 {
            Cell::DOWN
        } else {
            Cell::RIGHT
        }
    }

    /// **This way as far as `route` runs**, whole where she stands off the route: past the first tile that is not
    /// the route's, straight on is a street the route turns away from.
    pub(crate) fn as_far_as_on(self, route: &TutorialRoute, city: CityNow<'_>) -> Self {
        if !route.runs_over(city.world_to_tile(self.start)) {
            return self;
        }
        let axis = self.direction();
        let length = self.length();
        let mut walked = 0.0;
        while walked < length {
            let next = (walked + STEP_PX).min(length);
            if !route.runs_over(city.world_to_tile(self.start + axis * next)) {
                break;
            }
            walked = next;
        }
        Self::line(self.start, self.start + axis * walked)
    }

    /// Where along it the first street's sidewalk begins: its start on one, and from a junction box the point where
    /// the sidewalk past the box does; `None` where it comes to none.
    pub(crate) fn first_sidewalk(self, city: CityNow<'_>) -> Option<Vec2> {
        let axis = self.direction();
        let length = self.length();
        let mut walked = 0.0;
        while walked <= length {
            let at = self.start + axis * walked;
            if city.sidewalk_inward(city.world_to_tile(at)) != Cell::ZERO {
                return Some(at);
            }
            walked += STEP_PX;
        }
        None
    }

    pub(crate) fn nearest_to(self, point: Vec2) -> Vec2 {
        self.locate(point).at
    }

    pub(crate) fn distance_to(self, point: Vec2) -> f64 {
        self.nearest_to(point).distance_to(point)
    }

    /// The way's direction, a unit vector; down for a way with no length.
    pub(crate) fn direction(self) -> Vec2 {
        let along = self.end - self.start;
        if along.length() > 0.0 {
            along.normalized()
        } else {
            Vec2::DOWN
        }
    }

    /// Whether the way reaches as far as `point`: its nearest point is not the way's far end with the point more
    /// than a tile beyond it, so a thing farther ahead than the ten tiles is not yet decided.
    pub(crate) fn covers(self, point: Vec2) -> bool {
        let found = self.locate(point);
        f64::from(found.along) < self.length() - 1.0
            || found.at.distance_to(point) <= tuning::TILE_SIZE as f64
    }

    fn locate(self, point: Vec2) -> Found {
        let closest = polygons::closest_on_segment(point, self.start, self.end);
        Found {
            at: closest,
            along: self.start.distance_to(closest) as f32,
        }
    }
}

/// The street line she faces along with `heading`: the larger of its two parts as one of the four screen
/// directions, and down for no heading at all.
pub(crate) fn axis_of(heading: Vec2) -> Vec2 {
    if heading == Vec2::ZERO {
        return Vec2::DOWN;
    }
    if heading.x().abs() >= heading.y().abs() {
        Vec2::new(base::floats::signf(heading.x()), 0.0)
    } else {
        Vec2::new(0.0, base::floats::signf(heading.y()))
    }
}

/// [`middle_of_her_sidewalk`] at `at`, or, in a junction box, at the first tile past the box along `axis`.
fn middle_ahead(city: CityNow<'_>, at: Vec2, axis: Vec2, along_x: bool) -> Option<f64> {
    let mut walked = 0.0;
    while walked < LOOK_PX {
        let tile = city.world_to_tile(at + axis * walked);
        if city.junction_box_at(tile) == NO_BOX {
            return middle_of_her_sidewalk(city, tile, along_x);
        }
        walked += STEP_PX;
    }
    None
}

/// The coordinate across the street of the middle of the two lanes of the sidewalk `tile` is on; `None` where
/// `tile` is no street's sidewalk, or the street runs the other way.
fn middle_of_her_sidewalk(city: CityNow<'_>, tile: Cell, along_x: bool) -> Option<f64> {
    let inward = city.sidewalk_inward(tile);
    if inward == Cell::ZERO || (inward.y != 0) != along_x {
        return None;
    }
    let across = |place: Vec2| if along_x { place.y() } else { place.x() };
    let mut other = tile + inward;
    if city.tile_at(other) != TileType::Sidewalk {
        other = tile - inward;
    }
    if city.tile_at(other) != TileType::Sidewalk {
        return Some(across(city.tile_to_world(tile)));
    }
    Some(across(
        (city.tile_to_world(tile) + city.tile_to_world(other)) * 0.5,
    ))
}

#[cfg(test)]
mod tests;
