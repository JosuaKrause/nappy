//! A figure queueing at a checkpoint's hut as a walker does, over the same line.
//!
//! Replaces `src/events/simulation/behaviours/event_door_queue.gd`. He is always held where a walker's answer is rolled,
//! and never turns from a long line: there is nowhere else on his way.

use base::Vec2;
use base::crowd_numbers::{
    WALKER_DOOR_COOLDOWN_RADIUS, WALKER_DOOR_HOLD_SECONDS, WALKER_DOOR_QUEUE_SPACING,
    WALKER_DOOR_STOP_DISTANCE,
};
use facts::GateId;
use ports::{AroundAnEvent, EventCore, HutLines, InLine};

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
enum State {
    #[default]
    Walking,
    Waiting,
    Inside,
    Emerging,
}

#[derive(Default)]
pub(super) struct DoorQueue {
    state: State,
    /// The hut he has committed to.
    hut: Option<GateId>,
    inside_left: f64,
    /// How far short of the hut he stopped, along his heading.
    short_of_it: f64,
    /// From the hut's middle across to the line he walks on, which he comes out on: his next step is on it.
    line_beside_it: Vec2,
}

fn heading_of(core: &dyn EventCore) -> Vec2 {
    let heading = core.heading();
    if heading == Vec2::ZERO {
        Vec2::RIGHT
    } else {
        heading.normalized()
    }
}

/// The nearest hut in front of him, near his line.
fn hut_ahead(core: &dyn EventCore, huts: &dyn HutLines) -> Option<GateId> {
    let heading = heading_of(core);
    let mut found = None;
    let mut nearest = f64::INFINITY;
    for &hut in huts.huts() {
        let reach = base::floats::minf(nearest, huts.seen_from(hut));
        if let Some(along) = huts.in_front_of(hut, core.place(), heading, reach) {
            nearest = along;
            found = Some(hut);
        }
    }
    found
}

impl DoorQueue {
    /// Whether he stands still in this step, waiting his turn or inside a hut. Called once a step, before his walk.
    pub fn holds_still(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) -> bool {
        let me = InLine::Event(core.id());
        match (self.state, self.hut) {
            (State::Walking, _) => self.look_at_the_hut_ahead(core, around.huts, me),
            (State::Waiting, Some(hut)) => {
                if around.huts.admit(hut, me) {
                    self.state = State::Inside;
                    self.inside_left = WALKER_DOOR_HOLD_SECONDS;
                    core.go_inside(around.huts.stands_at(hut));
                }
                true
            }
            (State::Inside, Some(hut)) => {
                self.inside_left -= delta;
                if self.inside_left > 0.0 {
                    return true;
                }
                around.huts.leave(hut, me);
                let heading = heading_of(core);
                let past_it = heading * WALKER_DOOR_STOP_DISTANCE;
                core.come_out(around.huts.stands_at(hut) + self.line_beside_it + past_it);
                // His route goes on from the far side.
                core.cover(self.short_of_it + WALKER_DOOR_STOP_DISTANCE);
                self.state = State::Emerging;
                true
            }
            (State::Emerging, hut) => {
                if hut.is_none_or(|hut| {
                    core.place().distance_to(around.huts.stands_at(hut))
                        > WALKER_DOOR_COOLDOWN_RADIUS
                }) {
                    self.hut = None;
                    self.state = State::Walking;
                }
                false
            }
            (State::Waiting | State::Inside, None) => {
                self.state = State::Walking;
                false
            }
        }
    }

    fn look_at_the_hut_ahead(
        &mut self,
        core: &dyn EventCore,
        huts: &mut dyn HutLines,
        me: InLine,
    ) -> bool {
        let hut = hut_ahead(core, huts);
        if hut != self.hut
            && let Some(old) = self.hut
        {
            huts.leave(old, me);
        }
        self.hut = hut;
        let Some(hut) = hut else {
            return false;
        };
        huts.join(hut, me);
        let heading = heading_of(core);
        let to_it = huts.stands_at(hut) - core.place();
        let along = to_it.dot(heading);
        let place = huts.place_of(hut, me).unwrap_or(0);
        if along > WALKER_DOOR_STOP_DISTANCE + f64::from(place) * WALKER_DOOR_QUEUE_SPACING {
            return false;
        }
        self.short_of_it = along;
        self.line_beside_it = heading * along - to_it;
        self.state = State::Waiting;
        true
    }

    /// The hut he stands in the line of, which whoever takes him out of the world gives back.
    pub fn hut(&self) -> Option<GateId> {
        self.hut
    }
}

#[cfg(test)]
mod tests;
