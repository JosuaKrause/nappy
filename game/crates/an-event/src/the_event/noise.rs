//! What an event gives at a place, as it is now and in the seconds ahead.
//!
//! Replaces `src/events/simulation/event_excitement.gd` and the emission half of
//! `src/events/simulation/event_instance.gd`. A question and nothing more: nobody pushes a value at the baby.

use super::core::Core;
use super::turn::{Slot, Turn};
use base::angles::{TAU, sin};
use base::floats::clampf;
use base::{GroundShape, Vec2, tuning};
use facts::WorldMap;
use ports::{AbilityAsk, BirdSeen, EventState};
use std::ops::Deref;

/// The share of its full noise an event makes that warns quietly.
const WARNS_AT: f64 = 0.15;
/// What a pulsing field averages to over whole beats, as a share of its top, and half the swing round it.
const PULSE_MEAN: f64 = 0.625;
const PULSE_SWING: f64 = 0.375;

/// What a read of the event is lent, with the abilities all in their places.
pub(super) type Reading<'a> = Turn<'a, &'a Core, &'a [Slot]>;

/// How loud it is at its middle now, a second, with this beat of its pulse in place of its own.
fn loudness<C: Deref<Target = Core>, S: Deref<Target = [Slot]>>(
    event: &Turn<'_, C, S>,
    beat: Option<f64>,
) -> f64 {
    let core = event.core();
    if core.is_gone() || core.is_leaving() || core.is_silenced {
        return 0.0;
    }
    if let Some(own) = event
        .abilities()
        .find_map(|ability| ability.loudness(event_state(event)))
    {
        return own;
    }
    // The swell goes by the encounter's clock, so that a wait does not begin it at its end; the pulse is the thing's own
    // rhythm and goes by its age.
    let into_its_burst = core.chase_age() - core.notice_time();
    core.row
        .peak_through(core.age, into_its_burst, beat.unwrap_or(-1.0))
        * damping(core)
}

/// How loud it is at its middle now, a second.
#[cfg(test)]
pub(super) fn loudness_now(event: &Reading<'_>) -> f64 {
    loudness(event, None)
}

fn event_state<'a, C: Deref<Target = Core>, S: Deref<Target = [Slot]>>(
    event: &'a Turn<'_, C, S>,
) -> &'a dyn EventState {
    event
}

/// What its phase takes off its noise: this has not started yet. What waits is loud all the same but where its row warns
/// quietly, since the man stands there already and only his lunge has not begun.
fn damping(core: &Core) -> f64 {
    let has_not_started = core.is_waiting() || core.is_telegraphing();
    if has_not_started && core.row.warns_quietly() {
        WARNS_AT
    } else {
        1.0
    }
}

/// The same with the damping undone and the pulse at its average over the seconds ahead: a warning that reads a share of
/// its noise would else count too little of what it is on its way to give.
fn loudness_ahead(event: &Reading<'_>) -> f64 {
    let beat = event.core().row.pulses_every();
    let mean = (beat > 0.0).then(|| {
        let (age, ahead, turn) = (
            event.core().age,
            tuning::EXPECTED_IMPACT_HORIZON,
            TAU / beat,
        );
        PULSE_MEAN - PULSE_SWING * ((sin(turn * (age + ahead)) - sin(turn * age)) / (turn * ahead))
    });
    loudness(event, mean) / damping(event.core())
}

/// Its noise at `at` with its middle at `from`, going at `velocity`.
fn field(event: &Reading<'_>, from: Vec2, at: Vec2, loud: f64, velocity: Vec2) -> f64 {
    let core = event.core();
    if core.is_gone() || core.is_leaving() {
        return 0.0;
    }
    let birds = &core.seen.flock;
    if let Some(reach) = bird_reach(event) {
        // The birds stand round where it is now, so what moves is slid the other way.
        let at = at - (from - core.place);
        let share = loud / birds.len() as f64;
        let mut total = 0.0;
        for bird in birds {
            total += core
                .row
                .bird_emission_at(bird_distance(core, bird, at), share, reach);
        }
        return total;
    }
    core.row
        .emission_at_distance(distance(core, from, at, velocity), loud)
}

/// How far each bird is heard, `None` for one without birds.
fn bird_reach<C: Deref<Target = Core>, S: Deref<Target = [Slot]>>(
    event: &Turn<'_, C, S>,
) -> Option<f64> {
    if event.core().seen.flock.is_empty() {
        return None;
    }
    event.abilities().find_map(|ability| ability.bird_reach())
}

fn bird_distance(core: &Core, bird: &BirdSeen, at: Vec2) -> f64 {
    GroundShape::eccentric_distance(core.place + bird.place, bird.velocity, at)
}

/// The distance its noise is priced at: round its long body where it stands, stretched ahead of it where it goes.
fn distance(core: &Core, from: Vec2, at: Vec2, velocity: Vec2) -> f64 {
    match core.row.datum() {
        Some(shape) => shape.field_distance(from, core.axis(), velocity, at),
        None => GroundShape::eccentric_distance(from, velocity, at),
    }
}

/// Whether its noise reaches `at`, whatever it is worth now.
pub(super) fn reaches<C: Deref<Target = Core>, S: Deref<Target = [Slot]>>(
    event: &Turn<'_, C, S>,
    at: Vec2,
) -> bool {
    let core = event.core();
    match bird_reach(event) {
        Some(reach) => core
            .seen
            .flock
            .iter()
            .any(|bird| bird_distance(core, bird, at) <= reach),
        None => distance(core, core.place, at, core.velocity()) <= core.row.heard_within(),
    }
}

/// How loud it is now, of its own most; all of it for a row with no noise.
pub(super) fn share_of_its_most(event: &Reading<'_>) -> f64 {
    let most = event.core().row.peak();
    if most <= 0.0 {
        1.0
    } else {
        clampf(loudness(event, None) / most, 0.0, 1.0)
    }
}

/// At the top of its beat, its swell and its warning left out: what it could cost her on a way she walks.
pub(super) fn loudest_at(event: &Reading<'_>, at: Vec2) -> f64 {
    let most = event.core().row.peak();
    if most <= 0.0 {
        0.0
    } else {
        field(event, event.core().place, at, most, event.core().velocity())
    }
}
pub(super) fn mean_at(event: &Reading<'_>, at: Vec2) -> f64 {
    let over_a_beat = if event.core().row.pulses_every() > 0.0 {
        PULSE_MEAN
    } else {
        1.0
    };
    loudest_at(event, at) * over_a_beat
}

/// What reaches `at` in `after` seconds, or now for none. **The two differ in more than the place**: what lies ahead goes
/// by where it is on its way to and by its noise once it has begun, and leaves out whom she startled.
/// **A barrier another outranks says here what it would give all the same**, since the strongest is found by asking each: one
/// that answered nothing for being outranked could never become the strongest when she comes to it.
pub(super) fn gives_at(event: &Reading<'_>, world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
    let core = event.core();
    let is_now = after <= 0.0;
    let velocity = if is_now {
        core.velocity()
    } else {
        core.velocity_ahead()
    };
    let from = if is_now {
        core.place
    } else {
        core.place + velocity * after
    };
    let mut gives = 0.0;
    // Nothing of it is asked where it is silent whatever it does; its birds carry their noise away from its middle.
    let silent = core.row.silent_beyond();
    if bird_reach(event).is_some() || from.distance_squared_to(at) <= silent * silent {
        let loud = if is_now {
            loudness(event, None)
        } else {
            loudness_ahead(event)
        };
        gives = field(event, from, at, loud, velocity);
    }
    if is_now {
        for ability in event.abilities() {
            gives += ability.adds_at(event, at);
        }
    }
    let is_walled = gives > 0.0
        && !core.row.passes_walls()
        && world.wall_between(
            from,
            at,
            tuning::WALL_SHIELD_DEPTH,
            tuning::THIN_WALL_SHIELD_DEPTH,
        );
    if is_walled { 0.0 } else { gives }
}

/// The points a stop costs her that is about to reach her, whole: it lands in a second, and no five seconds of rest are
/// taken off it. The gap shuts in time by his pace of a chase less hers along the line between them, so that one who runs
/// away from him has no caret.
pub(super) fn costs_if_it_catches(event: &Reading<'_>, at: Vec2) -> f64 {
    let core = event.core();
    let points = core
        .row
        .pursuit()
        .map_or(0.0, |chase| chase.stop_excitement());
    let is_no_danger = points <= 0.0
        || core.is_outranked
        || core.is_gone()
        || core.is_leaving()
        || core.is_waiting()
        || event.says(AbilityAsk::HasStoppedHer)
        || core.her.as_ref().is_some_and(|her| her.is_held_at_a_door);
    if is_no_danger {
        return 0.0;
    }
    let (her_velocity, sensitivity) = core.lands.map_or((Vec2::ZERO, 1.0), |lands| {
        (lands.her_velocity, lands.sensitivity)
    });
    let to_her = at - core.place;
    let gap = to_her.length() - core.row.lethal_reach();
    if gap > 0.0 {
        let closing = core.row.chase_speed() - her_velocity.dot(to_her.normalized());
        if closing <= 0.0 || gap > closing * tuning::EXPECTED_IMPACT_HORIZON {
            return 0.0;
        }
    }
    points * sensitivity
}

#[cfg(test)]
mod tests;
