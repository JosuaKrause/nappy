//! What shuts a street from house to house, rendered from a model: the burst water main, whose water never stands
//! still, the fence round street works and the heap of a fallen house front. Each part of it sorts at its own foot.
//! Replaces `src/events/simulation/views/street_loop_look.gd`.

use crate::common::Stage;
use base::{Rect, Vec2, floats::floori};
use paint::{DrawList, Drawn, Layer, Look, Pictures, Shape, Shine};
use ports::EventSeen;
use rows::street_loop::{self, Part};

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct StreetLoopLook;

impl Look<EventSeen> for StreetLoopLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        let Some(it) = seen
            .stance
            .as_deref()
            .and_then(|stance| stance.street_loop())
        else {
            return;
        };
        if !it.shadow().is_empty() {
            stage.cast_picture(it.shadow(), -it.middle_of_the_shadow());
        }
        let now = seen.clock + seen.carried.idle_offset * it.lasts();
        for part in it.parts() {
            lay(stage, part, now);
        }
        stage.caret();
    }
}

/// The picture of a part at `now` seconds on the thing's own clock.
fn picture_at(part: &Part, now: f64) -> Option<&str> {
    let pictures = part.pictures();
    let count = pictures.len() as i64;
    let at = floori(now / street_loop::SECONDS_A_PICTURE).rem_euclid(count.max(1));
    pictures.get(at as usize).map(String::as_str)
}

/// One part, or the pieces of its canvas it shows, sorted by the foot it stands on.
fn lay(stage: &mut Stage<'_>, part: &Part, now: f64) {
    let Some(name) = picture_at(part, now) else {
        return;
    };
    let Some(picture) = stage.pictures.find(name) else {
        return;
    };
    let region = stage.pictures.region(picture);
    let piece = part.piece();
    let foot = Vec2::new(0.0, piece.foot());
    let node = stage.seen.body_place + foot;
    let whole = Rect::at(-part.middle() - foot, region.size);
    let row = region
        .is_by_number
        .then(|| colors_row(stage.pictures, name))
        .flatten();
    for &shown in piece.parts() {
        let what = if shown.has_area() {
            Shape::Part {
                picture,
                part: shown,
                on: Rect::at(node + whole.position + shown.position, shown.size),
            }
        } else {
            Shape::picture(picture, Rect::at(node + whole.position, whole.size))
        };
        let drawn = Drawn::new(Layer::Entities, node.y(), what).tinted(part.color());
        stage.list.add(match row {
            Some(row) => drawn.shining(Shine::ByNumber(row)),
            None => drawn,
        });
    }
}

/// The row of colors of the page a picture of numbers is on: the page is named by the picture's folder and name without
/// its number, and its colors are the picture `<page>_colors`.
fn colors_row(pictures: &dyn Pictures, name: &str) -> Option<u16> {
    let mut path = name.rsplit('/');
    let file = path.next()?;
    let folder = path.next()?.replace('-', "_");
    let kind = file.rsplit_once('_').map_or(file, |(kind, _)| kind);
    let colors = pictures.find(&format!("{folder}_{kind}_colors"))?;
    Some(pictures.region(colors).rect.position.y() as u16)
}

#[cfg(test)]
mod tests;
