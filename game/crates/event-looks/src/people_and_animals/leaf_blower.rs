//! The man with the leaf blower and the air from his machine, by the event's clock alone. Replaces
//! `src/events/simulation/views/leaf_blower_look.gd`.

use crate::common::Stage;
use base::{Rect, Vec2, floats};
use paint::{DrawList, Look, PartOf, Pictures, Shadow};
use ports::EventSeen;

/// The pictures of one sweep of the machine there and back, and how long each shows.
const SWEEP: i64 = 40;
const PICTURE_SECONDS: f64 = 0.05;
const MIDDLE: i64 = SWEEP / 4;
/// Where on each canvas the man's place on the ground is.
const MAN_AT: Vec2 = Vec2::new(29.0, 37.0);
const MANS_SHADOW_AT: Vec2 = Vec2::new(31.0, 16.0);
const AIR_AT: Vec2 = Vec2::new(61.0, 46.0);

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct LeafBlowerLook;

/// The man's picture at the `n`th of a sweep: out and back.
fn mans_picture(n: i64) -> i64 {
    SWEEP / 2 - ((n + MIDDLE).rem_euclid(SWEEP) - SWEEP / 2).abs()
}

impl Look<EventSeen> for LeafBlowerLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let round = SWEEP as f64 * PICTURE_SECONDS;
        let into = floats::fposmod(seen.clock + seen.carried.idle_offset * round, round);
        let n = (into / PICTURE_SECONDS) as i64 % SWEEP;
        let man = mans_picture(n);
        let heading = seen.facing;
        let way = if heading.x().abs() >= heading.y().abs() {
            if heading.x() >= 0.0 { "east" } else { "west" }
        } else if heading.y() > 0.0 {
            "south"
        } else {
            "north"
        };
        let name = format!("illustrated/long-shadows/sweeper_stand_{way}_{}", man / 2);
        if let Some(picture) = stage.pictures.find(&name) {
            let shadow = Shadow::Rendered(picture, stage.at - MANS_SHADOW_AT);
            paint::cast(&[shadow], stage.at, stage.pictures, stage.list);
        }
        // The noise is his: the air is only drawn.
        let mut lay = |name: String, at: Vec2, of: PartOf| {
            let from = stage.list.drawn().len();
            if let Some(picture) = stage.pictures.find(&name) {
                let size = stage.pictures.region(picture).size;
                stage.paint(&name, Rect::at(-at, size));
            }
            stage.list.all_are(from, of);
        };
        let air = format!("illustrated/sweeper/air_{way}_{n}");
        let man = format!("illustrated/sweeper/stand_{way}_{man}");
        // Going north the air is behind him.
        if way == "north" {
            lay(air, AIR_AT, PartOf::ItsSurroundings);
            lay(man, MAN_AT, PartOf::TheThing);
        } else {
            lay(man, MAN_AT, PartOf::TheThing);
            lay(air, AIR_AT, PartOf::ItsSurroundings);
        }
        stage.caret();
    }
}

#[cfg(test)]
mod tests;
