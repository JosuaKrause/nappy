//! What lies across a whole street and is none of the vehicles': the barricade, piles side by side, and the fallen tree,
//! one scene cut into strips. Replaces `src/events/simulation/views/spread_look.gd`. Both are drawn in slices along
//! their run, each at its own feet.

use crate::common::Stage;
use base::{Rect, Vec2, tuning};
use paint::{DrawList, Drawn, Layer, Look, Pictures, Shape, slice_feet};
use ports::EventSeen;
use rows::{event_def::Look as Picture, event_pictures};

/// How far either side of its own run a strip of the wide scene reaches.
const FAR: f64 = 4096.0;

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct SpreadLook;

impl Look<EventSeen> for SpreadLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        // The caret is the event's own and its slices are put in after it, so a slice level with it is drawn over it.
        stage.caret();
        match stage.look() {
            Picture::Barricade => barricade(&mut stage),
            Picture::FallenTree => fallen_tree(&mut stage),
            _ => {}
        }
    }
}

/// The two ends of the run a barricade covers, from where its body stands: along the long side of its solid ground
/// where it has one, and otherwise half its drawn width either way along its street.
fn barricade_run(seen: &EventSeen) -> (Vec2, Vec2) {
    if seen.row.has_a_body() && seen.footprint.has_area() {
        let middle = seen.footprint.center() - seen.body_place;
        let half = seen.footprint.size * 0.5;
        let along = if half.y() > half.x() {
            Vec2::new(0.0, half.y())
        } else {
            Vec2::new(half.x(), 0.0)
        };
        return (middle - along, middle + along);
    }
    let along = seen.axis * (seen.row.body().drawn_width() * 0.5);
    (-along, along)
}

/// How many slices of `each` px it takes to cover the run, one at the least.
fn count_of(run: (Vec2, Vec2), each: f64) -> u32 {
    ((run.0.distance_to(run.1) / each).ceil() as u32).max(1)
}

fn barricade(stage: &mut Stage<'_>) {
    let vertical = stage.runs_vertically();
    let name = event_pictures::BARRICADE_PILE;
    let Some(picture) = stage.pictures.find(name) else {
        return;
    };
    let pile = stage.pictures.region(picture).size;
    let run = barricade_run(stage.seen);
    let count = count_of(run, if vertical { pile.y() } else { pile.x() });
    let width = run.0.distance_to(run.1) * 0.5 * 2.0 / f64::from(count);
    let size = if vertical {
        Vec2::new(pile.x(), width)
    } else {
        Vec2::new(width, pile.y())
    };
    for (slice, foot) in slice_feet(run.0, run.1, count).into_iter().enumerate() {
        if slice == 0 {
            stage.slice_shadow(foot);
        }
        stage.stand_in_slice(name, foot, Some(size), false);
    }
}

fn fallen_tree(stage: &mut Stage<'_>) {
    let seen = stage.seen;
    let vertical = stage.runs_vertically();
    let Some(shape) = seen.row.ground_shape() else {
        return;
    };
    let reach = if shape.is_rect() {
        let sides = shape.rect_half_extents();
        sides.x().max(sides.y())
    } else {
        shape.reach()
    };
    let along = if vertical { Vec2::DOWN } else { Vec2::RIGHT } * reach;
    let run = (-along, along);
    let name = event_pictures::wide_scene_texture(stage.look(), vertical);
    let Some(picture) = stage.pictures.find(&name) else {
        return;
    };
    let natural = stage.pictures.region(picture).size;
    let half = seen.row.body().drawn_width() * 0.5;
    let size = if vertical {
        Vec2::new(natural.x(), half * 2.0)
    } else {
        Vec2::new(half * 2.0, natural.y())
    };
    // A scene that runs down the street stands on its near end.
    let anchor = Vec2::new(0.0, if vertical { half } else { 0.0 });
    let whole = Rect::at(anchor - Vec2::new(size.x() * 0.5, size.y()), size);
    let count = count_of(run, tuning::TILE_SIZE as f64);
    for (slice, foot) in slice_feet(run.0, run.1, count).into_iter().enumerate() {
        if slice == 0 {
            stage.slice_shadow(foot);
        }
        let strip = slice as f64;
        let clip = if vertical {
            let share = (run.1.y() - run.0.y()) / f64::from(count);
            Rect::new(-FAR, run.0.y() + share * strip, FAR * 2.0, share)
        } else {
            let share = (run.1.x() - run.0.x()) / f64::from(count);
            Rect::new(run.0.x() + share * strip, -FAR, share, FAR * 2.0)
        };
        let band = whole.intersection(clip);
        if !band.has_area() {
            continue;
        }
        // The part of the picture's own px that the band of the laid scene shows.
        let (across, down) = (natural.x() / size.x(), natural.y() / size.y());
        let from = band.position - whole.position;
        let part = Rect::new(
            from.x() * across,
            from.y() * down,
            band.size.x() * across,
            band.size.y() * down,
        );
        let on = Rect::at(seen.body_place + band.position, band.size);
        let what = Shape::Part { picture, part, on };
        let depth = seen.body_place.y() + foot.y();
        stage.list.add(Drawn::new(Layer::Entities, depth, what));
    }
}

#[cfg(test)]
mod tests;
