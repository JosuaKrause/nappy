//! A checkpoint's boom over the road, its arm going up and down picture by picture. It is drawn in slices, so that the
//! arm sorts between the lanes and the counterweight before the booth. Replaces
//! `src/events/simulation/views/boom_look.gd`.

use crate::common::Stage;
use base::{Rect, Vec2, floats::floori};
use paint::{DrawList, Drawn, Layer, Look, Pictures, Shape};
use ports::EventSeen;
use rows::{barrier_kit, event_pictures};

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct BoomLook;

impl Look<EventSeen> for BoomLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        let runs_up = event_pictures::gate_runs_north_south(seen.facing);
        let here = barrier_kit::boom(runs_up, step(seen), seen.has_power);
        stage.cast_picture(&here.shadow(), -here.middle_of_the_shadow());
        slices(stage, &here, runs_up);
        stage.caret();
    }
}

/// Which of the arm's pictures shows: lowered is 0, raised the last, and between them one picture each
/// [`barrier_kit::BOOM_STEP_SECONDS`] since the arm last moved.
fn step(seen: &EventSeen) -> i64 {
    let (is_up, moved_at) = seen
        .guard
        .map_or((false, f64::NEG_INFINITY), |g| (g.is_raised, g.moved_at));
    let last = barrier_kit::boom_steps() - 1;
    let since = seen.clock - moved_at;
    let gone = if since < last as f64 * barrier_kit::BOOM_STEP_SECONDS {
        1 + floori(since / barrier_kit::BOOM_STEP_SECONDS)
    } else {
        last
    };
    if is_up { gone } else { last - gone }
}

/// The feet of the slices from where the boom's body stands: the arm and the foot of a boom over a street running
/// up, three over one running across.
fn plan(seen: &EventSeen, runs_up: bool) -> Vec<Vec2> {
    if runs_up {
        vec![
            Vec2::new(0.0, barrier_kit::BOOM_ARM_STANDS),
            Vec2::new(0.0, barrier_kit::BOOM_FOOT_STANDS),
        ]
    } else {
        let half = seen.row.obstructs_within();
        vec![Vec2::new(0.0, -half), Vec2::ZERO, Vec2::new(0.0, half)]
    }
}

/// The parts of the whole picture, laid at `whole` from the body, that the slice `index` shows.
fn parts_of(whole: Rect, index: usize, runs_up: bool) -> [Option<Rect>; 2] {
    let end = whole.end();
    if !runs_up {
        let cuts = barrier_kit::BOOM_CUTS;
        let from = if index == 0 {
            whole.position.y()
        } else {
            cuts[index - 1]
        };
        let to = if index == cuts.len() {
            end.y()
        } else {
            cuts[index]
        };
        let strip = Rect::new(whole.position.x(), from, whole.size.x(), to - from);
        return [Some(strip), None];
    }
    let corner = barrier_kit::BOOM_FOOT;
    if index > 0 {
        return [Some(Rect::at(corner, end - corner)), None];
    }
    let above = Rect::at(
        whole.position,
        Vec2::new(whole.size.x(), corner.y() - whole.position.y()),
    );
    let beside = Rect::new(
        whole.position.x(),
        corner.y(),
        corner.x() - whole.position.x(),
        end.y() - corner.y(),
    );
    [Some(above), Some(beside)]
}

fn slices(stage: &mut Stage<'_>, here: &barrier_kit::Picture, runs_up: bool) {
    let name = here.picture();
    let Some(picture) = stage.pictures.find(&name) else {
        return;
    };
    let size = stage.pictures.region(picture).size;
    let whole = Rect::at(-here.middle(), size);
    for (index, foot) in plan(stage.seen, runs_up).into_iter().enumerate() {
        let node = stage.seen.body_place + foot;
        for part in parts_of(whole, index, runs_up).into_iter().flatten() {
            if !part.has_area() {
                continue;
            }
            let on = Rect::at(node + (part.position - foot), part.size);
            let cut = Rect::at(part.position - whole.position, part.size);
            let what = Shape::Part {
                picture,
                part: cut,
                on,
            };
            stage.list.add(Drawn::new(Layer::Entities, node.y(), what));
        }
    }
}

#[cfg(test)]
mod tests;
