//! A checkpoint's hut and the guard at it. The guard is not drawn while he is inside with her, and raises his hand as
//! he warns her. Replaces `src/events/simulation/views/checkpoint_look.gd`.

use crate::common::Stage;
use base::{Rect, Vec2, eight_direction};
use paint::{DrawList, Look, Pictures};
use ports::{EventSeen, FigurePose, ModelledFigure};
use rows::{barrier_kit, event_boxes};

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct CheckpointLook;

impl Look<EventSeen> for CheckpointLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        let place = event_boxes::hut_place(seen.doorway);
        let here = barrier_kit::booth(place, seen.is_its_door_open, seen.has_power);
        stage.cast_picture(&here.shadow(), -here.middle_of_the_shadow());
        let name = here.picture();
        if let Some(picture) = stage.pictures.find(&name) {
            let size = stage.pictures.region(picture).size;
            stage.paint(&name, Rect::at(-here.middle(), size));
        }
        guard(stage);
        stage.caret();
    }
}

fn guard(stage: &mut Stage<'_>) {
    let Some(guard) = stage.seen.guard else {
        return;
    };
    if guard.detains_again && guard.is_chatting {
        return;
    }
    let pose = if guard.is_warning {
        FigurePose::Alert
    } else {
        FigurePose::Standing
    };
    let way = eight_direction::nearest(Vec2::DOWN) as u8;
    let at = guard.feet - stage.seen.place;
    let man = ModelledFigure::Guard;
    stage.cast_modelled(man, pose, way, 0.0, at);
    let stands = stage.seen.stands.first().copied();
    stage.modelled(man, pose, way, 0.0, at, stands);
}

#[cfg(test)]
mod tests;
