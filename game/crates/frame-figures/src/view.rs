//! Replaces `src/dev/debug_layers.gd`, `route_lines.gd` and `event_route_lines.gd`: the debug view's lines, in the
//! world, on [`Layer::Debug`].
//!
//! Each is drawn from what the parts answer at that moment and changes nothing of it. The root calls one only while
//! its layer shows ([`crate::Switches::shows`]), so off it costs nothing.

mod fields;

pub use fields::{fields, open_runs};

use base::vehicle_footprint::CROWD_CAR;
use base::{Cell, Color, GroundShape, Vec2, VehicleFootprint, angles, palette, tuning};
use facts::{CityMap, RouteTree};
use paint::{DrawList, Drawn, Layer, Shape};
use ports::{CrowdId, HerNow, LaneBodyNow, LiveEvents, Solid, SolidShape};
use rows::picture_names::CORRIDOR_MARK;

const LINE: f64 = 1.5;
/// Hot pink, unlike every other line of the view: an event's way.
const EVENT_WAY: Color = Color::with_alpha(1.0, 0.35, 0.75, 0.95);
const SHADOW: Color = Color::with_alpha(0.32, 0.78, 0.95, 0.85);
const BODY: Color = Color::with_alpha(0.55, 1.0, 0.55, 0.9);
/// The half size of a way's end marks.
const MARK: f64 = 4.0;
const SEGMENTS: usize = 40;

fn line(list: &mut DrawList, points: Vec<Vec2>, color: Color) {
    if points.len() >= 2 {
        list.add(Drawn::new(Layer::Debug, 0.0, Shape::Line(points, LINE)).tinted(color));
    }
}

fn closed(list: &mut DrawList, mut points: Vec<Vec2>, color: Color) {
    if let Some(first) = points.first().copied() {
        points.push(first);
        line(list, points, color);
    }
}

fn filled(list: &mut DrawList, outline: Vec<Vec2>, color: Color) {
    list.add(Drawn::new(Layer::Debug, 0.0, Shape::Outline(outline)).tinted(color));
}

/// Points round a circle, from `from` over `sweep` radians, both ends in.
fn arc(at: Vec2, radius: f64, from: f64, sweep: f64, steps: usize) -> impl Iterator<Item = Vec2> {
    (0..=steps).map(move |i| {
        let angle = from + sweep * i as f64 / steps as f64;
        at + Vec2::new(angles::cos(angle) * radius, angles::sin(angle) * radius)
    })
}

fn rectangle(at: Vec2, axis: Vec2, half: Vec2) -> Vec<Vec2> {
    let along = axis.normalized();
    let across = Vec2::new(-along.y(), along.x());
    [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
        .map(|(x, y)| at + along * (x * half.x()) + across * (y * half.y()))
        .to_vec()
}

fn capsule(at: Vec2, axis: Vec2, half_length: f64, radius: f64) -> Vec<Vec2> {
    let along = axis.normalized();
    let base = angles::atan2(along.y(), along.x());
    let side = angles::PI * 0.5;
    let lead = arc(
        at + along * half_length,
        radius,
        base - side,
        angles::PI,
        SEGMENTS / 2,
    );
    let trail = arc(
        at - along * half_length,
        radius,
        base + side,
        angles::PI,
        SEGMENTS / 2,
    );
    lead.chain(trail).collect()
}

/// The way each live event walks, a dot where it starts and a square where it ends.
pub fn event_ways(list: &mut DrawList, events: &dyn LiveEvents) {
    for now in events.ids().iter().filter_map(|id| events.now(*id)) {
        let (Some(first), Some(last)) = (now.ways.first(), now.ways.last()) else {
            continue;
        };
        if now.ways.len() < 2 {
            continue;
        }
        line(list, now.ways.clone(), EVENT_WAY);
        filled(
            list,
            arc(*first, MARK, 0.0, angles::TAU, 12).collect(),
            EVENT_WAY,
        );
        let end = rectangle(*last, Vec2::RIGHT, Vec2::new(MARK, MARK));
        filled(list, end, EVENT_WAY);
    }
}

/// The day's planned routes, one line each from the doorstep's end to the calm ground it goes to.
pub fn routes(list: &mut DrawList, tree: &RouteTree, map: &CityMap) {
    for branch in tree.branches() {
        let edge = map.calm_edge(branch.area);
        for cells in &branch.routes {
            let points = route_points(
                cells,
                |cell| tree.cell_center(cell),
                |last| {
                    let inside = edge?.tile_inside_from(last);
                    (inside.x >= 0).then(|| map.grid().middle_of(inside))
                },
            );
            line(list, points, CORRIDOR_MARK);
        }
    }
}

/// A branch's cells run from the calm ground to the doorstep: turned round, the tile of the calm ground put on.
fn route_points(
    cells: &[Cell],
    center: impl Fn(Cell) -> Vec2,
    inside: impl FnOnce(Cell) -> Option<Vec2>,
) -> Vec<Vec2> {
    let mut points: Vec<Vec2> = cells.iter().rev().map(|cell| center(*cell)).collect();
    if let Some(calm) = cells.first() {
        points.extend(inside(*calm));
    }
    points
}

fn solid_outline(solid: &Solid) -> Vec<Vec2> {
    let round = |radius: f64| arc(solid.at, radius, 0.0, angles::TAU, SEGMENTS).collect();
    match &solid.shape {
        SolidShape::Rectangle(half) => rectangle(solid.at, solid.axis, *half),
        SolidShape::Disc(radius) => round(*radius),
        SolidShape::Capsule(half_length, radius) => {
            capsule(solid.at, solid.axis, *half_length, *radius)
        }
        SolidShape::Outline(corners) => corners.iter().map(|corner| solid.at + *corner).collect(),
        SolidShape::Ground(shape) if shape.is_segment() => capsule(
            solid.at,
            solid.axis,
            shape.spine_half_length(),
            shape.rounding_radius(),
        ),
        SolidShape::Ground(shape) if shape.rounding_radius() > 0.0 => {
            round(shape.rounding_radius())
        }
        SolidShape::Ground(shape) => rectangle(solid.at, solid.axis, shape.rect_half_extents()),
    }
}

/// Every solid thing her slide is handed, so that the lines cannot differ from what stops her, and the front half of
/// each car fast enough to strike, which is no body and ends the day all the same.
pub fn bodies(list: &mut DrawList, solids: &[Solid], crowd: &[&LaneBodyNow]) {
    for solid in solids {
        closed(list, solid_outline(solid), BODY);
    }
    for car in crowd {
        if !matches!(car.id, CrowdId::Car(_)) || car.speed < tuning::CAR_STRIKE_MIN_SPEED {
            continue;
        }
        let body = VehicleFootprint::of(CROWD_CAR).half_extents(car.heading);
        let half = body.x() * 0.5;
        let front = car.place + car.heading * half;
        let strike = rectangle(front, car.heading, Vec2::new(half, body.y()));
        closed(list, strike, palette::MARK_LETHAL);
    }
}

/// The ground each shadow is cast over: the events', hers and the stroller's, and `others`, those of the crowd and the
/// street things, each as its shape, its place and the way its long side runs.
pub fn shadows(
    list: &mut DrawList,
    events: &dyn LiveEvents,
    her: &HerNow,
    stroller_at: Vec2,
    others: &[(GroundShape, Vec2, Vec2)],
) {
    for id in events.ids() {
        let Some((shape, at)) = events.now(*id).and_then(|now| now.solid) else {
            continue;
        };
        let axis = events.seen(*id).map_or(Vec2::RIGHT, |seen| seen.axis);
        closed(list, shape.shadow_outline(at, axis), SHADOW);
    }
    for (shape, at, axis) in others {
        closed(list, shape.shadow_outline(*at, *axis), SHADOW);
    }
    closed(
        list,
        her.body.shadow_outline(her.place, Vec2::RIGHT),
        SHADOW,
    );
    if let Some(stroller) = her.stroller.filter(|_| !her.is_carrying) {
        closed(
            list,
            stroller.shadow_outline(stroller_at, Vec2::RIGHT),
            SHADOW,
        );
    }
}

#[cfg(test)]
mod tests;
