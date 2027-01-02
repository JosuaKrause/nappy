//! The robber who waits by a chalk mark: on in its alley, between the mark and the other end, or in the courtyard past
//! its passage. **Near enough that whoever reads the mark wakes him, and far enough to get away with it**: he walks up
//! to her for a while before he charges, and the way out is behind her.

use super::alley;
use super::{REACH, mark};
use base::{Rect, Vec2, floats::clampf, floats::maxf, tuning, words};
use facts::{ChalkMarks, CityNow, EventId};
use ports::{AroundHer, Spawn, StartRule};
use rows::EventDef;

/// How far along an alley that leads through he is wanted, from the edge nearer the mark.
const THROUGH_THE_ALLEY: f64 = 2.0 / 3.0;
/// **How far from the mark he stands at the most, in px**, in an alley that leads through and in a courtyard alike: where
/// two thirds of an alley of eight tiles put him. At two thirds of today's alleys, ten tiles long or twelve, he notices few of those
/// who read the mark or none: he is out of his notice of her, or out of her picture, where he cannot warn her.
pub const MARK_GUARD_WITHIN: f64 = 155.0;

/// The box round its feet that a robber who waits is drawn in, the shadow he throws to the south-west with it.
pub(super) const BOX: Rect = Rect::new(-28.0, -48.0, 42.0, 72.0);

/// Where the guard of a mark may not stand for where she is.
pub(super) enum ClearOf {
    /// The day begins: he notices her from nowhere at her door, nor reaches her as she steps out. Where she and the
    /// camera are is not yet the day's, so neither is asked.
    TheDoor,
    /// The mark moved as she walks: out of his notice of her, and drawn nowhere in her view.
    Her,
}

/// Sets the guard of the mark at `at`, no farther from it than `farthest` where the ground takes him. **No guard is better
/// than one in a wall**, so there may be none.
pub(super) fn set_over_the_mark(
    marks: &ChalkMarks,
    at: Vec2,
    clear: ClearOf,
    farthest: f64,
    around: &mut AroundHer<'_>,
) -> Option<EventId> {
    let city = around.on.ground.city()?;
    let robber = around.rows.mark_guard();
    let clear_of = match clear {
        ClearOf::TheDoor => vec![
            (city.map.doorstep_world_position(), robber.notice_within()),
            (
                city.map.stepping_out_position(),
                rows::event_rules::clearance_around_her(&robber),
            ),
        ],
        ClearOf::Her => vec![(around.her.place, robber.notice_within())],
    };
    let places = places(city, marks, at, &robber, farthest).unwrap_or_default();
    let Places { kind, best_first } = places;
    let stands = best_first.into_iter().find(|&place| {
        clear_of
            .iter()
            .all(|&(from, within)| place.distance_to(from) > within)
            && (matches!(clear, ClearOf::TheDoor) || mark::is_unseen(around, BOX, place))
            && mark::is_open(around, &StartRule::CONTACT_GROUND, place)
    });
    let Some(place) = stands else {
        let line = "chalk mark unguarded: no walkable ground for the robber";
        around.trace.note("roll", line.to_owned());
        return None;
    };
    let away = words::fixed(at.distance_to(place), 0);
    let line = format!("chalk mark guarded ({kind}): robber {away}px away");
    around.trace.note("roll", line);
    let facing = facts::unplanned_heading(&*around.on.ground, &robber, place);
    let asked = Spawn::at(&robber, place, facing);
    Some(around.events.spawn(&mut around.on, &asked))
}

/// Where the guard of a mark at `at` would stand before anything refused his ground, for a mark that is to move. Nowhere
/// off an alley.
pub(super) fn spot(
    city: CityNow<'_>,
    marks: &ChalkMarks,
    at: Vec2,
    robber: &EventDef,
    farthest: f64,
) -> Vec2 {
    places(city, marks, at, robber, farthest)
        .and_then(|places| places.best_first.first().copied())
        .unwrap_or(Vec2::INF)
}

/// Where he may stand for a mark, and in what words the log says it.
#[derive(Default)]
struct Places {
    kind: &'static str,
    best_first: Vec<Vec2>,
}

/// `None` for a mark in no alley.
fn places(
    city: CityNow<'_>,
    marks: &ChalkMarks,
    at: Vec2,
    robber: &EventDef,
    farthest: f64,
) -> Option<Places> {
    if let Some(edges) = alley::edges_of_a_through_alley(city, at) {
        let axis = (edges.far - edges.near).normalized();
        let length = edges.near.distance_to(edges.far);
        let mark_along = (at - edges.near).dot(axis);
        let two_thirds =
            length * THROUGH_THE_ALLEY + alley::depth_of_the_mark(city, at, edges.near, axis);
        let last_tile = length - alley::tile_along(city, edges.far - axis, axis) * 0.5;
        let way = WayOn {
            axis,
            wanted: two_thirds - mark_along,
            end: last_tile - mark_along,
        };
        return Some(Places {
            kind: if way.wanted <= farthest {
                "two-thirds in"
            } else {
                "near enough, in the alley"
            },
            best_first: way.places(at, robber, farthest),
        });
    }
    let far_side = alley::ends_from(city, marks, at)?.far;
    let span = at.distance_to(far_side);
    let way = WayOn {
        axis: (far_side - at).normalized(),
        wanted: span,
        end: span,
    };
    // In a courtyard so shallow that he would reach her at the mark from its far side, he stands nowhere.
    let is_too_shallow = span < nearest_to_the_mark(robber);
    Some(Places {
        kind: if span <= farthest {
            "courtyard's inner end"
        } else {
            "near enough, in the courtyard"
        },
        best_first: if is_too_shallow {
            Vec::new()
        } else {
            way.places(at, robber, farthest)
        },
    })
}

/// How near a mark he may stand: whoever reads it stands outside his catch.
fn nearest_to_the_mark(robber: &EventDef) -> f64 {
    robber.core_within() + REACH
}

/// The line he stands on, from the mark on: along the alley, or straight into a courtyard. In px from the mark.
struct WayOn {
    axis: Vec2,
    wanted: f64,
    end: f64,
}

impl WayOn {
    /// The places on it for a mark at `at`, the best first and a quarter of a tile apart: where he is wanted, but no
    /// farther than he comes from; on as far as that; back toward the mark; and past it at the last, since a robber who
    /// is not woken is still met by whoever comes in from the other end.
    fn places(&self, at: Vec2, robber: &EventDef, farthest: f64) -> Vec<Vec2> {
        const HAIR: f64 = 0.01;
        let step = tuning::TILE_SIZE as f64 * 0.25;
        let lowest = nearest_to_the_mark(robber);
        let end = maxf(self.end, lowest);
        let comes_from = clampf(farthest, lowest, end);
        let wanted = clampf(self.wanted, lowest, comes_from);
        let mut along = Vec::new();
        let mut further = wanted;
        while further <= comes_from + HAIR {
            along.push(further);
            further += step;
        }
        let mut nearer = wanted - step;
        while nearer >= lowest - HAIR {
            along.push(nearer);
            nearer -= step;
        }
        while further <= end + HAIR {
            along.push(further);
            further += step;
        }
        along.into_iter().map(|far| at + self.axis * far).collect()
    }
}

#[cfg(test)]
mod tests;
