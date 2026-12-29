//! The escape basement's steam vent and rat. Replaces `src/events/simulation/views/steam_look.gd` and `rat_look.gd`.
//! Their pictures are drawn smooth where the old game drew them so, and their sheet is the building's.

use crate::common::Stage;
use base::{Rect, Stride, Vec2};
use paint::{DrawList, Drawn, Layer, Look, Pictures, SHADOW_WAYS, Shape};
use ports::EventSeen;

/// The room of a vent's cloud, from its place.
const STEAM_BOX: Rect = Rect::new(-24.0, -74.0, 48.0, 84.0);
const RISING_PICTURES: i64 = 15;
const BLOWING_PICTURES: i64 = 16;
const THINNING_PICTURES: i64 = 15;
const BLOWING_FOR: f64 = 0.05;
const SLOWER_FOR: f64 = 0.1;
const LIFTING_PICTURES: i64 = 7;
const LIFTS_FOR: f64 = 0.15;
/// The most of the vent's rest the last puffs may take.
const SHARE_OF_THE_REST: f64 = 0.5;

const RAT_BOX: Rect = Rect::new(-15.0, -15.0, 30.0, 25.0);
const BOUND: f64 = 24.0;
const RUNNING_PICTURES: i64 = 6;
/// The pictures a waiting rat goes through, and how long each shows.
const SNIFFS: [i64; 4] = [0, RUNNING_PICTURES, 0, RUNNING_PICTURES + 1];
const SNIFF_FOR: f64 = 0.13;

fn smooth(list: &mut DrawList, pictures: &dyn Pictures, name: &str, at: Vec2, on: Rect) {
    if let Some(picture) = pictures.find(name) {
        let what = Shape::picture(picture, Rect::at(at + on.position, on.size));
        list.add(Drawn::new(Layer::Entities, at.y(), what).smooth());
    }
}

/// A vent that blows: it rises and then roils.
#[derive(Clone, Copy, Debug, Default)]
pub struct SteamLook;

impl Look<EventSeen> for SteamLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let at = stage.at;
        let rising = ((seen.age / SLOWER_FOR) as i64 - 1).max(0);
        let name = if rising < RISING_PICTURES {
            format!("illustrated/escape-basement/steam_rise_{rising}")
        } else {
            let blowing = (seen.age / BLOWING_FOR) as i64 % BLOWING_PICTURES;
            format!("illustrated/escape-basement/steam_{blowing}")
        };
        let lift = Vec2::new(0.0, stage.bob());
        let on = Rect::at(STEAM_BOX.position + lift, STEAM_BOX.size);
        smooth(stage.list, pictures, &name, at, on);
        let mut stage = stage;
        stage.caret();
    }
}

/// The last puffs over a vent that has stopped, `seconds` after: they lift and thin, and are gone before the vent has
/// rested half of `rest`. Whoever keeps the vent's place draws them, since the event is gone by then.
pub fn steam_puffs(
    seconds: f64,
    rest: f64,
    at: Vec2,
    pictures: &dyn Pictures,
    list: &mut DrawList,
) {
    let thinning = (THINNING_PICTURES - LIFTING_PICTURES) as f64;
    let lasts = base::floats::minf(rest * SHARE_OF_THE_REST, LIFTS_FOR + thinning * SLOWER_FOR);
    if seconds >= lasts {
        return;
    }
    let picture = if seconds < LIFTS_FOR {
        (seconds / LIFTS_FOR * LIFTING_PICTURES as f64) as i64
    } else {
        LIFTING_PICTURES + ((seconds - LIFTS_FOR) / (lasts - LIFTS_FOR) * thinning) as i64
    };
    let name = format!("illustrated/escape-basement/steam_end_{picture}");
    smooth(list, pictures, &name, at, STEAM_BOX);
}

/// A rat that runs, or waits and sniffs.
#[derive(Clone, Copy, Debug, Default)]
pub struct RatLook;

impl Look<EventSeen> for RatLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        stage.body_shadow(Vec2::ZERO);
        let now = if seen.covered_last_step > 0.0 {
            Stride::new(RUNNING_PICTURES, BOUND).picture_after(seen.travelled)
        } else {
            let turn = seen.clock / SNIFF_FOR + seen.carried.idle_offset * SNIFFS.len() as f64;
            SNIFFS[turn as usize % SNIFFS.len()]
        };
        let way = SHADOW_WAYS[usize::from(seen.way)];
        let name = if now < RUNNING_PICTURES {
            format!("illustrated/escape-basement/rat_run_{way}_{now}")
        } else {
            let sniff = now - RUNNING_PICTURES;
            format!("illustrated/escape-basement/rat_wait_{way}_{sniff}")
        };
        // Its feet are in its pictures, so the lift every picture laid gets is taken off again.
        let grounded = RAT_BOX.position - Vec2::new(0.0, stage.bob());
        stage.paint(&name, Rect::at(grounded, RAT_BOX.size));
        stage.caret();
    }
}

#[cfg(test)]
mod tests;
