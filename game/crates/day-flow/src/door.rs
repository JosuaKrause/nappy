//! Her street door as a day begins: it opens and stands open with her not yet to be seen, she walks out of it, and it
//! shuts in the first picture in which nothing of her or of the pram is drawn over the doorway. It is the same on every
//! day, and day 1's opening shot ends in it. Replaces `src/day/door_opening.gd`.

use crate::step_out::{StepOut, Walked};
use base::Rect;
use ports::{FrontOrder, HerNow, HerOrder, HerPicture, HerSeen};

/// Seconds her door stands open with the view held on it before she sets off.
const OPEN_SECONDS: f64 = 0.5;

#[derive(Clone, Debug, PartialEq)]
pub struct DoorOpening {
    /// Seconds left of the open beat, `None` once she has set off.
    beat: Option<f64>,
    walk: StepOut,
    /// She is through the wall and the door still stands open.
    is_waiting_for_her_to_be_clear: bool,
}

impl DoorOpening {
    /// Opens the door and starts the open beat; `walk` has her waiting inside.
    pub fn begin(walk: StepOut, fronts: &mut Vec<FrontOrder>) -> Self {
        fronts.push(FrontOrder::HomeDoor { is_open: true });
        Self {
            beat: Some(OPEN_SECONDS),
            walk,
            is_waiting_for_her_to_be_clear: false,
        }
    }

    /// Her walk's own tick ([`ports::StepPart::LedByAScene`]). Answers the height she is set on, if she came down, and
    /// whether she stepped out in this tick.
    pub fn lead(
        &mut self,
        delta: f64,
        her: &HerNow,
        orders: &mut Vec<HerOrder>,
    ) -> (Option<f64>, bool) {
        // Nothing while she waits for the beat, nor once she is out.
        let walked = self.walk.step(delta, her, orders);
        (walked.stand_at, self.take(walked))
    }

    /// The open beat's tick ([`ports::StepPart::Scenes`]): once it has run out she sets off, led from this tick on.
    pub fn count(&mut self, delta: f64, her: &HerNow, orders: &mut Vec<HerOrder>) -> bool {
        let Some(left) = self.beat.map(|left| left - delta) else {
            return false;
        };
        if left > 0.0 {
            self.beat = Some(left);
            return false;
        }
        self.beat = None;
        let walked = self.walk.set_off(delta, her, orders);
        self.take(walked)
    }

    /// Ends the walk now: she stands where play begins, and the door shuts by the same rule. Answers whether she
    /// stepped out by this call; nothing where the sequence does not run.
    pub fn step_out_now(&mut self, her: &HerNow, orders: &mut Vec<HerOrder>) -> bool {
        self.beat = None;
        let walked = self.walk.arrive_now(her, orders);
        self.take(walked)
    }

    /// Asked once a picture, after her own: the door shuts once she is through and nothing of her is drawn over its
    /// `doorway`, whether that comes on the walk out or after she is the player's.
    pub fn watch(
        &mut self,
        her: &HerSeen,
        between: f64,
        picture: &dyn HerPicture,
        doorway: Rect,
        fronts: &mut Vec<FrontOrder>,
    ) {
        if self.is_waiting_for_her_to_be_clear && !picture.covers(her, between, doorway) {
            self.is_waiting_for_her_to_be_clear = false;
            fronts.push(FrontOrder::HomeDoor { is_open: false });
        }
    }

    /// Seconds until she steps out, by the rest of the beat and her walking speed; 0 where the sequence does not run.
    pub fn seconds_until_she_steps_out(&self, her: &HerNow) -> f64 {
        self.beat.unwrap_or(0.0) + self.walk.seconds_left(her)
    }

    /// Seconds the whole sequence takes from its beginning, for a walk that has her waiting.
    pub fn takes(walk: &StepOut, her: &HerNow) -> f64 {
        OPEN_SECONDS + walk.seconds_left(her)
    }

    fn take(&mut self, walked: Walked) -> bool {
        if walked.came_through {
            self.is_waiting_for_her_to_be_clear = true;
        }
        walked.walked_out
    }
}

#[cfg(test)]
mod tests;
