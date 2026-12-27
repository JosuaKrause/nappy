//! Replaces `src/dev/debug_layers.gd`, `route_lines.gd` and `event_route_lines.gd`: the debug view's lines, in the
//! world, on [`Layer::Debug`].
//!
//! Each is drawn from what the parts answer at that moment and changes nothing of it. The root calls one only while
//! its layer shows ([`crate::Switches::shows`]), so off it costs nothing.

mod fields;

pub use fields::{fields, open_runs};

use base::her_numbers::PRAM_BODY_RADIUS;
use base::vehicle_footprint::CROWD_CAR;
use base::{Cell, Color, GroundShape, Rect, Vec2, VehicleFootprint, angles, palette, tuning};
use facts::{CityMap, RouteTree};
use paint::{DrawList, Drawn, Layer, Pictures, SHADOW_OVAL_PICTURE, Shape};
use ports::{CrowdId, HerNow, LaneBodyNow, LiveEvents, Solid, SolidShape};
use rows::picture_names::CORRIDOR_MARK;
use std::ops::Range;

const LINE: f64 = 1.5;
/// Hot pink, unlike every other line of the view: an event's way.
const EVENT_WAY: Color = Color::with_alpha(1.0, 0.35, 0.75, 0.95);
const SHADOW: Color = Color::with_alpha(0.32, 0.78, 0.95, 0.85);
const BODY: Color = Color::with_alpha(0.55, 1.0, 0.55, 0.9);
/// The half size of a way's end marks.
const MARK: f64 = 4.0;
/// The corners of an outline of `base`'s fields, and of a half turn twice.
const SEGMENTS: usize = 40;
/// The points of a solid circle's line: the old engine's arc of 40 points goes round in 39 steps.
const CIRCLE_STEPS: usize = 39;
/// The corners of a filled round, as the old engine draws a circle.
const DISC_CORNERS: usize = 64;

fn line(list: &mut DrawList, points: Vec<Vec2>, color: Color) {
    if points.len() >= 2 {
        list.add(Drawn::new(Layer::Debug, 0.0, Shape::Line(points, LINE)).tinted(color));
    }
}

fn closed_up(mut points: Vec<Vec2>) -> Vec<Vec2> {
    points.extend(points.first().copied());
    points
}

fn closed(list: &mut DrawList, points: Vec<Vec2>, color: Color) {
    line(list, closed_up(points), color);
}

fn filled(list: &mut DrawList, outline: Vec<Vec2>, color: Color) {
    list.add(Drawn::new(Layer::Debug, 0.0, Shape::Outline(outline)).tinted(color));
}

fn disc(at: Vec2, radius: f64) -> Vec<Vec2> {
    let steps = DISC_CORNERS - 1;
    let sweep = angles::TAU * steps as f64 / DISC_CORNERS as f64;
    arc(at, radius, 0.0, sweep, steps).collect()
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
        filled(list, disc(*first, MARK), EVENT_WAY);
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
pub(crate) fn route_points(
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

/// The line round a solid circle, its last point on its first.
fn circle(at: Vec2, radius: f64) -> Vec<Vec2> {
    arc(at, radius, 0.0, angles::TAU, CIRCLE_STEPS).collect()
}

/// A solid's line, ending where it begins: a circle's arc does of itself.
fn solid_outline(solid: &Solid) -> Vec<Vec2> {
    let round = |radius: f64| circle(solid.at, radius);
    let boxed = |half: Vec2| closed_up(rectangle(solid.at, solid.axis, half));
    let long = |half_length: f64, radius: f64| {
        closed_up(capsule(solid.at, solid.axis, half_length, radius))
    };
    match &solid.shape {
        SolidShape::Rectangle(half) => boxed(*half),
        SolidShape::Disc(radius) => round(*radius),
        SolidShape::Capsule(half_length, radius) => long(*half_length, *radius),
        SolidShape::Outline(corners) => {
            closed_up(corners.iter().map(|corner| solid.at + *corner).collect())
        }
        SolidShape::Ground(shape) if shape.is_segment() => {
            long(shape.spine_half_length(), shape.rounding_radius())
        }
        SolidShape::Ground(shape) if shape.rounding_radius() > 0.0 => {
            round(shape.rounding_radius())
        }
        SolidShape::Ground(shape) => boxed(shape.rect_half_extents()),
    }
}

/// Every solid thing her slide is handed, so that the lines cannot differ from what stops her, her own circle and the
/// stroller's (`stroller` is where its middle lies beside hers, `None` while the baby is on her arm), and the front half
/// of each car fast enough to strike, which is no body and ends the day all the same.
pub fn bodies(
    list: &mut DrawList,
    solids: &[Solid],
    her: Vec2,
    stroller: Option<Vec2>,
    crowd: &[&LaneBodyNow],
) {
    for solid in solids {
        line(list, solid_outline(solid), BODY);
    }
    line(list, circle(her, tuning::PLAYER_BODY_RADIUS), BODY);
    if let Some(beside) = stroller {
        line(list, circle(her + beside, PRAM_BODY_RADIUS), BODY);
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

fn corners(on: Rect) -> Vec<Vec2> {
    let end = on.end();
    vec![
        on.position,
        Vec2::new(end.x(), on.position.y()),
        end,
        Vec2::new(on.position.x(), end.y()),
    ]
}

/// The ground each shadow is cast over. Where what is drawn is that ground, it is traced from **the list**, so that the
/// lines cannot differ from the shadows the picture shows: `of` names the stretches that the looks of the events (a
/// flock's left out) and of the crowd wrote, and every shadow in them is outlined (the oval by the ellipse in it, a
/// rendered one by the box of its picture). **A prop casts a rendered picture and a flock's birds cast their own
/// ovals**, where the old view outlined the ground shape of the one and of the other: those come as `shapes`, a polygon
/// each, its first point not said again. Her own and the stroller's are outlined by their shapes too.
pub fn shadows(
    list: &mut DrawList,
    of: &[Range<usize>],
    shapes: &[Vec<Vec2>],
    pictures: &dyn Pictures,
    her: &HerNow,
    stroller_at: Vec2,
) {
    let oval = pictures.find(SHADOW_OVAL_PICTURE);
    let drawn = list.drawn();
    let traced: Vec<Vec<Vec2>> = of
        .iter()
        .filter_map(|stretch| drawn.get(stretch.clone()))
        .flatten()
        .filter(|thing| thing.layer == Layer::Shadows)
        .filter_map(|thing| match &thing.what {
            Shape::Outline(points) => Some(points.clone()),
            Shape::Picture { picture, on, .. } => Some(if Some(*picture) == oval {
                GroundShape::oval_outline(*on)
            } else {
                corners(*on)
            }),
            // No look casts a shadow of another shape.
            Shape::Part { .. }
            | Shape::Tiled { .. }
            | Shape::Filled(_)
            | Shape::Line(..)
            | Shape::Slanted { .. }
            | Shape::Faded { .. }
            | Shape::Harbor { .. }
            | Shape::Text { .. } => None,
        })
        .collect();
    for outline in traced.into_iter().chain(shapes.iter().cloned()) {
        closed(list, outline, SHADOW);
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
