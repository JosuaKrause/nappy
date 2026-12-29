//! Day 12's park: **it closes in front of her** once she has reached its swing. It takes its block's requisition now, so
//! it stays requisitioned for the rest of the run, the city stops counting it as calm, and the police close it with a
//! cordon, which `the-cordon` walks.

use super::BesideHer;
use base::{Cell, CellRect, words};
use ports::{AroundHer, Cordon, KeptWalk};
use rows::resistance_steps;

/// How far from the swing park's edge she is when the ground outside it is made current: near enough that the day's
/// units round the park have drawn as she came to them, far enough that what that costs falls before the touch.
const GROUND_AHEAD: f64 = 5.0 * base::tuning::TILE_SIZE as f64;

/// The park of a day: the one the swing's task will take, and the cordon once it has gone up.
#[derive(Clone, Debug, Default)]
pub(super) struct Park {
    /// The swing park and its tiles on the park's day, until it is taken.
    ahead: Option<(Cell, CellRect)>,
    /// How often the day had shut more ground when the ground outside the park was last made current.
    ground_laid_at: Option<u32>,
    cordon_is_up: bool,
}

impl Park {
    /// Notes the park the day's swing task will take, gives up the ground worked out for an earlier day and works out
    /// today's as the day starts, where no step of the walk waits on the sweep.
    pub(super) fn look_ahead(
        &mut self,
        day: i64,
        around: &mut AroundHer<'_>,
        ground: &mut dyn KeptWalk,
    ) {
        ground.forget();
        if day != resistance_steps::swing_day() {
            return;
        }
        let Some(city) = around.on.ground.city() else {
            return;
        };
        let Some(park) = city.map.swing_park() else {
            return;
        };
        self.ahead = Some((park, city.map.calm_area_rect(park)));
        self.make_the_ground_current(around, ground);
    }

    /// The cordon's step once it is up, else the ground outside the park made ready as she nears it.
    pub(super) fn step(
        &mut self,
        delta: f64,
        around: &mut AroundHer<'_>,
        beside: &mut BesideHer<'_>,
    ) {
        if self.cordon_is_up {
            beside.cordon.step(delta, around, beside.folk);
            return;
        }
        let Some((_, rect)) = self.ahead else {
            return;
        };
        let near = around
            .on
            .ground
            .tile_rect_to_world(rect)
            .grow(GROUND_AHEAD)
            .has_point(around.her.place);
        if near {
            self.make_the_ground_current(around, beside.park_ground);
        }
    }

    /// Unless nothing has shut more ground since it was last made current.
    fn make_the_ground_current(&mut self, around: &AroundHer<'_>, ground: &mut dyn KeptWalk) {
        let Some((_, rect)) = self.ahead else {
            return;
        };
        let times = around.reach.times_shut_more();
        if self.ground_laid_at == Some(times) {
            return;
        }
        let Some(city) = around.on.ground.city() else {
            return;
        };
        ground.outside(city, rect, around.reach.shut());
        self.ground_laid_at = Some(times);
    }

    pub(super) fn take(
        &mut self,
        day: i64,
        day_shut: &[Cell],
        around: &mut AroundHer<'_>,
        cordon: &mut dyn Cordon,
    ) -> bool {
        let Some(city) = around.on.ground.city() else {
            return false;
        };
        let Some(park) = city.map.swing_park() else {
            return false;
        };
        let arcs = around.run.attempt_spend_mut().block_arcs_mut();
        if !arcs.take(city.map.plans_by_block(), park, day, around.trace) {
            return false;
        }
        around
            .on
            .ground
            .recompute_calm(around.run.attempt_spend().block_arcs());
        if let Some(city) = around.on.ground.city() {
            cordon.go_up(city, park, day_shut);
        }
        self.cordon_is_up = true;
        self.ahead = None;
        let line = format!(
            "the park at block {} is being taken: the police are sent to cordon it",
            words::cell(park)
        );
        around.trace.note("contact", line);
        true
    }
}

#[cfg(test)]
mod tests;
