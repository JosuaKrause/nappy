//! What fills a sidewalk from the houses to the curb: the café, the dumpster, the scaffolding, the roadworks and the
//! market stall, with whoever sits, leans or works there. Replaces
//! `src/events/simulation/views/sidewalk_filling_look.gd`.

use crate::common::Stage;
use base::{Rect, Vec2};
use paint::{DrawList, Look, Pictures};
use ports::EventSeen;
use rows::place_person::PlacePerson;

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct SidewalkFillingLook;

impl Look<EventSeen> for SidewalkFillingLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        let Some(here) = seen
            .stance
            .as_deref()
            .and_then(|stance| stance.filling_picture())
        else {
            return;
        };
        let lift = Vec2::new(0.0, stage.bob());
        stage.cast_picture(&here.shadow(), -here.middle_of_the_shadow());
        lay(stage, &here.picture(), lift - here.middle());
        let people = if here.is_left_alone_at_times() && seen.variant == 0 {
            &[]
        } else {
            here.people()
        };
        let now = people
            .first()
            .map_or(0.0, |one: &PlacePerson| now_of(seen, one));
        for one in people {
            if one.has_shadows() {
                stage.cast_picture(&one.shadow(now), -one.middle_of_the_shadow());
            }
            lay(stage, &one.picture(now), lift - one.middle());
        }
        stage.caret();
    }
}

/// The place's clock, set off by the event's own number so that two of a kind do not move together.
fn now_of(seen: &EventSeen, somebody: &PlacePerson) -> f64 {
    seen.clock + seen.carried.idle_offset * somebody.round_seconds()
}

/// A picture in its own size, its upper left corner at `corner` from the event.
fn lay(stage: &mut Stage<'_>, name: &str, corner: Vec2) {
    if let Some(picture) = stage.pictures.find(name) {
        let size = stage.pictures.region(picture).size;
        stage.paint(name, Rect::at(corner, size));
    }
}

#[cfg(test)]
mod tests;
