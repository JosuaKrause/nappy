//! The arithmetic of a chase that `tuning::unfair_in_pursuit()` holds every pursuer to: how far off one has to stand so
//! that she can answer it.
//!
//! Replaces the numbers of `src/events/data/parts/pursuit_spec.gd` that need no row; the row's part itself,
//! `PursuitSpec`, is in `rows`.

use crate::tuning;

/// How long she is allowed to take to answer the lunge, at the speed the gap is actually closing.
///
/// **A notice stated as a duration is not a notice**, because it says nothing about where the pursuer spends
/// it. Buying telegraph time alone gives a dog sited a couple of hundred pixels across her line that closes the
/// gap in three quarters of a second and then stands inside its own lethal radius for the rest of a telegraph
/// it is not allowed to kill her during. The instant it ends, it does — from a standing start, with nothing she
/// could have done after the first second.
///
/// So the telegraph is spent **closing to a stand-off and holding there**, which is `standoff()`,
/// and this is the number that sets it: far enough out that the lunge itself can be answered rather than merely
/// watched.
///
/// **This number is the one thing about the day-3 dog a player has said is right** — *"it was enough time to
/// react properly"* — so it is the wrong lever to reach for. The arithmetic that says the real window is two
/// tenths of a second once her walking speed and the about-turn are counted is correct and answers a different
/// complaint: *the dog kept following for too long* is the **break-off**. See `tuning::PURSUIT_SHAKEN_OFF`.
///
/// What boxes it in, in both directions: **walking must still lose** and **running must still win** inside
/// `tuning::PURSUIT_TIME`, both at 51px/s of authority against the day-3 dog, and the stand-off has to be **on
/// screen** — the visible world is 640x360 at zoom 2, so a dog standing much past 180px in front of her
/// telegraphs off the top of the screen when she walks north or south, and the sight of it is the whole cue.
pub const PURSUIT_REACTION: f64 = 0.6;

/// How close a pursuer comes while it is still only telegraphing.
///
/// Derived rather than authored, because it is the fairness contract in geometric form: between the moment
/// it is allowed to end her day and the moment it can, she is owed `PURSUIT_REACTION` seconds of the
/// thing's own approach. Anything nearer and the telegraph is a formality; anything much further and it is
/// off the screen, which is worse — the sight of it closing is the whole cue.
///
/// **The edge case it does not price, and it is a known gap.** At the instant of the lunge she is usually
/// walking *into* it — a pursuer is sited in front of her, forward is where she was going, and it is her
/// walking into the stand-off that fires the lunge rather than her stopping — so the gap closes at
/// `pursue_speed + WALK_SPEED` and the notice is worth about a third of what this buys. Reversing a walk
/// into a run costs another `WALK_SPEED / FRICTION + RUN_SPEED / ACCELERATION` seconds on top, during which
/// the thing keeps coming. Measured against the day-3 dog the real window is about **two tenths of a
/// second**.
///
/// **Both terms belong outside this function**, and folding them in is the tempting fix. The stand-off they
/// produce is 70px wider, and the extra ground is spent *reversing away from her* through the telegraph,
/// which reads as a dog that has changed its mind — a wider window bought on the one part of the encounter
/// a player has said was already right. What the answer costs is priced by `tuning::PURSUIT_SHAKEN_OFF`
/// instead.
pub fn standoff(pursue_speed: f64, inner: f64) -> f64 {
    inner + pursue_speed * PURSUIT_REACTION
}

/// **The least gap a man may be put down from her**, in px, for a pursuer whose lunge is measured from
/// `standoff_reach` (`EventDef::standoff_reach()`: the lunge where a row keeps one, the catch otherwise).
/// It is the gap that keeps her outside his lunge by `tuning::PURSUIT_MIN_MARGIN` when she walks straight
/// at him, reacts `PURSUIT_REACTION` after his hand goes up, and has to brake her walk before she can run
/// the other way:
///
/// standoff_reach + PURSUIT_MIN_MARGIN + WALK_SPEED × PURSUIT_REACTION + WALK_SPEED² / (2 × FRICTION)
///
/// rounded up to a whole pixel, 138 for the robber's 38px lunge. **It is measured from his lunge and not
/// from his catch**, as every distance rule this man has is (`standoff()`; azure-tapir #526: the player's
/// last answer there is "116px, keep every rule", 0.6s of his run and a 38px lunge at the pace he had then;
/// the same 0.6s and 38px are 143px now). Derived, never chosen: `tuning::unfair_in_pursuit()` refuses a
/// copy that keeps a lower one.
///
/// **What it does not price: her running at him.** Like `standoff()`, it is priced for a walk; answering a
/// raised hand is never done by running at it.
pub fn least_gap_beside_her(standoff_reach: f64) -> f64 {
    (standoff_reach
        + tuning::PURSUIT_MIN_MARGIN
        + tuning::WALK_SPEED * PURSUIT_REACTION
        + tuning::WALK_SPEED * tuning::WALK_SPEED / (2.0 * tuning::FRICTION))
        .ceil()
}

/// Whether a man put down `gap` from her leaves her room to answer his raised hand, for a pursuer whose
/// lunge is measured from `standoff_reach`: the gap is no less than `least_gap_beside_her()`.
pub fn leaves_her_room_to_answer(gap: f64, standoff_reach: f64) -> bool {
    gap >= least_gap_beside_her(standoff_reach)
}

/// Whether a notice of `notice` seconds lasts until she can be running away at full speed from a walk
/// toward him (`time_to_run_from_a_walk()`): the least gap is sound only then.
pub fn lasts_until_she_can_run(notice: f64) -> bool {
    notice >= time_to_run_from_a_walk()
}

/// **How long she needs, from the frame his hand goes up, to be running away from him at full speed**, in
/// seconds: her reaction, then the about-turn from a walk toward him into a run. The least gap is sound
/// only while this is no more than his notice (`tuning::unfair_in_pursuit()`).
pub fn time_to_run_from_a_walk() -> f64 {
    PURSUIT_REACTION
        + tuning::WALK_SPEED / tuning::FRICTION
        + tuning::RUN_SPEED / tuning::ACCELERATION
}

#[cfg(test)]
mod tests;
