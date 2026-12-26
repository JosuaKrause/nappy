//! Somebody of the crowd as they are drawn, on foot or a car.
//!
//! Replaces what `src/crowd/crowd_agent.gd` and `src/crowd/agent_look.gd` draw.

use crate::car_look::CarLook;
use crate::picture::Finder;
use crate::walker_look::WalkerLook;
use base::{Rect, Vec2, tuning};
use paint::{DrawList, Look, Pictures};
use ports::{CrowdId, CrowdSeen};
use rows::event_pictures::MARK_WIDTH;

/// The room a body's picture has round its place, its long shadow to the west and the south included, and above that a
/// car's doubled caret at its tallest: the upper chevron's top stands so far over the node, with its outline's width on
/// top.
const ROOM: f64 = 2.0 * tuning::TILE_SIZE as f64;
const HIGHEST_MARK: f64 = 58.0;
const ABOVE: f64 = HIGHEST_MARK + 10.0 + MARK_WIDTH * 1.65 + 4.0;

/// The look of everybody of the crowd. A picture is made of one value and no list or name is made for it.
#[derive(Clone, Debug)]
pub struct CrowdLook {
    walker: WalkerLook,
    car: CarLook,
    missing: Vec<String>,
}

impl CrowdLook {
    pub fn new(pictures: &dyn Pictures) -> Self {
        let mut finder = Finder::new(pictures);
        Self {
            walker: WalkerLook::new(&mut finder),
            car: CarLook::new(&mut finder),
            missing: finder.missing(),
        }
    }

    /// The names the table of pictures had none for: nothing is drawn where one of them would be.
    pub fn missing(&self) -> &[String] {
        &self.missing
    }
}

/// Everything a body's drawing can cover, round its place.
fn reach(at: Vec2) -> Rect {
    Rect::new(at.x() - ROOM, at.y() - ABOVE, ROOM * 2.0, ABOVE + ROOM)
}

impl Look<CrowdSeen> for CrowdLook {
    fn draw(&self, seen: &CrowdSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        if !seen.is_shown {
            return;
        }
        let at = seen.place_before.lerp(seen.place, between);
        // Out of the picture nothing of it is worked out.
        if !list.shows(reach(at)) {
            return;
        }
        match seen.id {
            CrowdId::Walker(_) => self.walker.draw(seen, at, between, pictures, list),
            CrowdId::Car(_) => self.car.draw(seen, at, between, pictures, list),
        }
    }
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
