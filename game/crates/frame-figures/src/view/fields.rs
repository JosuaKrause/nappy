//! The fields: where each thing's noise ends and where its core is, as `Field::falloff()` reckons them, cut away
//! where a wall keeps it from a point.
//!
//! **Not carried over: the cuts kept from one picture to the next.** The old view asked a standing source's walls
//! once a second and not every picture; here each picture asks, and only the layer that shows pays.

use super::{closed, line};
use base::{Color, GroundShape, Rect, Vec2, palette, tuning};
use facts::WorldMap;
use paint::DrawList;
use ports::{Burst, CrowdId, LaneBodyNow, LiveEvents};

/// How many points an outline is sampled at: what `base` uses where a caller has no count of its own.
const SAMPLES: i64 = 28;
/// The longest stretch of an outline asked about as one, in px: the widest outlines have edges of a hundred.
const PIECE: f64 = 8.0;
/// How often a piece is halved to find where the wall starts: the cut is then within half a px.
const HALVINGS: usize = 4;

/// A level of a field about a point, its outline as `base` gives it.
struct Level {
    source: Vec2,
    at: Vec2,
    axis: Vec2,
    velocity: Vec2,
    level: f64,
    shape: Option<GroundShape>,
    /// Whether a wall keeps it from a point: one whose row's noise passes walls is asked nothing.
    walls: bool,
    color: Color,
}

/// Every emitter's two levels: amber, and deep red for one whose event ends the day. A flock has a pair for each bird;
/// a body of the crowd is a point, and one that is startled has the two levels of the burst it gives out beside its own.
pub fn fields(
    list: &mut DrawList,
    events: &dyn LiveEvents,
    crowd: &[(&LaneBodyNow, Option<Burst>)],
    world: &dyn WorldMap,
) {
    for id in events.ids() {
        let (Some(now), Some(seen)) = (events.now(*id), events.seen(*id)) else {
            continue;
        };
        let (row, core) = (&now.row, now.row.core_within());
        let color = if row.ends_the_day() {
            palette::MARK_LETHAL
        } else {
            palette::MARK_COSTLY
        };
        let walls = !row.passes_walls();
        let one = |at: Vec2, axis: Vec2, velocity: Vec2, level: f64, shape| Level {
            source: now.place,
            at,
            axis,
            velocity,
            level,
            shape,
            walls,
            color,
        };
        if seen.flock.is_empty() {
            let shape = row.datum();
            for level in [core, row.heard_within()] {
                draw(
                    list,
                    world,
                    one(now.place, seen.axis, now.velocity, level, shape),
                );
            }
            continue;
        }
        let outer = (core + 1.0).max(row.heard_within() - row.flock().spread());
        for bird in &seen.flock {
            for level in [core, outer] {
                let at = now.place + bird.place;
                draw(
                    list,
                    world,
                    one(at, Vec2::RIGHT, bird.velocity, level, None),
                );
            }
        }
    }
    for (body, burst) in crowd {
        let (inner, outer) = match body.id {
            CrowdId::Car(_) => (tuning::CAR_INNER_RADIUS, tuning::CAR_OUTER_RADIUS),
            CrowdId::Walker(_) => (
                tuning::PEDESTRIAN_INNER_RADIUS,
                tuning::PEDESTRIAN_OUTER_RADIUS,
            ),
        };
        let bursting = burst.iter().flat_map(|burst| [burst.inner, burst.outer]);
        for level in [inner, outer].into_iter().chain(bursting) {
            let point = Level {
                source: body.place,
                at: body.place,
                axis: Vec2::RIGHT,
                velocity: body.velocity,
                level,
                shape: None,
                walls: true,
                color: palette::MARK_COSTLY,
            };
            draw(list, world, point);
        }
    }
}

fn draw(list: &mut DrawList, world: &dyn WorldMap, of: Level) {
    // No outline reaches further from its emitter than this, past the end of a body's own spine.
    let spine = of.shape.map_or(0.0, |shape| shape.spine_half_length());
    let reach = of.level / (1.0 - tuning::FIELD_ECCENTRICITY_MAX) + spine;
    if !list.now().view.grow(reach).has_point(of.at) {
        return;
    }
    let outline = match of.shape {
        Some(shape) => shape.field_outline(of.at, of.axis, of.velocity, of.level, SAMPLES),
        None => GroundShape::field_outline_at(of.at, of.velocity, of.level, SAMPLES),
    };
    if outline.is_empty() || !list.shows(bounds(&outline)) {
        return;
    }
    let walled = |to: Vec2| {
        of.walls
            && world.wall_between(
                of.source,
                to,
                tuning::WALL_SHIELD_DEPTH,
                tuning::THIN_WALL_SHIELD_DEPTH,
            )
    };
    match open_runs(&outline, &walled) {
        None => closed(list, outline, of.color),
        Some(runs) => {
            for run in runs {
                line(list, run, of.color);
            }
        }
    }
}

fn bounds(points: &[Vec2]) -> Rect {
    let first = points.first().copied().unwrap_or(Vec2::ZERO);
    points
        .iter()
        .fold(Rect::at(first, Vec2::ZERO), |rect, point| {
            rect.expand(*point)
        })
}

/// A closed outline as the open lines left once every stretch a wall keeps the field from is cut away: `None` where
/// nothing is walled and it stays whole. It is asked piece by piece, and where a piece runs from open to walled the
/// cut is found by halving it.
pub fn open_runs(points: &[Vec2], walled: &dyn Fn(Vec2) -> bool) -> Option<Vec<Vec<Vec2>>> {
    let pieces = in_pieces(points);
    let shut: Vec<bool> = pieces.iter().map(|piece| walled(*piece)).collect();
    // From a walled point on, every open stretch begins and ends inside one pass.
    let first = shut.iter().position(|is_shut| *is_shut)?;
    let count = pieces.len();
    let mut runs = Vec::new();
    let mut run = Vec::new();
    for k in 0..count {
        let i = (first + k) % count;
        let j = (i + 1) % count;
        match (shut[i], shut[j]) {
            (true, true) => {}
            (true, false) => run = vec![cut(pieces[j], pieces[i], walled), pieces[j]],
            (false, true) => {
                run.push(cut(pieces[i], pieces[j], walled));
                runs.push(std::mem::take(&mut run));
            }
            (false, false) => run.push(pieces[j]),
        }
    }
    Some(runs)
}

fn in_pieces(points: &[Vec2]) -> Vec<Vec2> {
    let mut pieces = Vec::new();
    for (i, from) in points.iter().enumerate() {
        let to = points[(i + 1) % points.len()];
        let parts = ((from.distance_to(to) / PIECE).ceil() as usize).max(1);
        pieces.extend((0..parts).map(|k| from.lerp(to, k as f64 / parts as f64)));
    }
    pieces
}

/// The last point from `open` toward `shut` that is not walled.
fn cut(mut open: Vec2, mut shut: Vec2, walled: &dyn Fn(Vec2) -> bool) -> Vec2 {
    for _ in 0..HALVINGS {
        let middle = (open + shut) * 0.5;
        if walled(middle) {
            shut = middle;
        } else {
            open = middle;
        }
    }
    open
}
