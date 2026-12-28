//! **A loose dog sent ahead of her arrives and runs past, or is over out of her sight**, never left running for good
//! where she cannot see it: she may turn round once it is on its way, and stand, walk off or run.
//!
//! The old suite is `tests/test_loose_dog_arrives.gd`: its city, run seed, day, speeds and bounds. She walks the arterial's
//! sidewalk until the director sends a dog down her line, then turns round. Standing or walking off, it reaches her and
//! is over; running, it is over within the bound and out of her sight.
//!
//! **What differs from the old suite.** The director is not forced to send the dog, since the root does not hand the run's
//! forced row to the director (`?force=loose_dog` does nothing on the new page), so she walks until it sends one of its
//! own. The old third case, a dog put down 700 px behind her and retired where it stands before its route runs out, has no
//! way in through `Play`: the director's own dog, run from, comes to the end of its route about when it would be retired,
//! so this file holds only that it is over out of her sight. The retiring itself is `an-event`'s
//! `the_event/unreachable/tests.rs`. Without `OLD_SWEEPS=all` she runs from it; with it, she also stands and walks.

use crate::rig::{self, STEP};
use base::{Vec2, tuning};
use facts::{CrowdLanes, WorldMap};
use ports::{EventPhase, LiveEvents as _};
use std::collections::BTreeSet;
use the_game::Play;

const ROW: &str = "loose_dog";
const CITY: i64 = 4242;
const RUN_SEED: i64 = 2;
const QUERY: &str = "day=5&invincible";
/// How near it comes to count as having reached her, px: her body and its own.
const REACHED: f64 = 40.0;
/// Game seconds her walk may take before the director sends one, and the ones after she turns.
const SEND_WITHIN: f64 = 180.0;
const AFTER_THE_TURN: f64 = 25.0;
/// Within how long one she runs from is retired, in seconds.
const RETIRED_WITHIN: f64 = 7.0;
/// How near the map's end she turns back, in px.
const MARGIN: f64 = 400.0;
/// Every so many steps she must have gained this much, in px, or she turns back.
const EVERY: usize = 90;
const GAINS: f64 = 60.0;
/// How far down her line she looks as she comes back to it, in px.
const AHEAD: f64 = 48.0;

#[test]
fn a_dog_she_runs_away_from_is_over_out_of_her_sight() {
    let seen = meet_and_turn(1.0, true);
    assert!(
        seen.over_after < RETIRED_WITHIN,
        "a dog she runs from is over within {RETIRED_WITHIN} s ({:.1} s)",
        seen.over_after
    );
    assert!(
        seen.gap > seen.out_of_sight,
        "and out of sight, nothing it draws on the screen, its lead included ({:.0} px from her, past {:.0} px)",
        seen.gap,
        seen.out_of_sight
    );
}

#[test]
fn a_dog_she_stands_for_reaches_her_and_is_over() {
    if rig::is_the_large_set_asked_for() {
        reaches_her(0.0);
    }
}

#[test]
fn a_dog_she_walks_away_from_reaches_her_and_is_over() {
    if rig::is_the_large_set_asked_for() {
        reaches_her(1.0);
    }
}

fn reaches_her(pace: f64) {
    let seen = meet_and_turn(pace, false);
    assert!(
        seen.over_after < AFTER_THE_TURN,
        "a dog sent from behind her is over"
    );
    assert!(
        seen.closest < REACHED,
        "and it reached her ({:.0} px at its nearest)",
        seen.closest
    );
}

/// What came of the dog, from the step she turned round.
struct Came {
    /// Seconds from her turn until it was gone, infinite for one that was not.
    over_after: f64,
    closest: f64,
    /// How far from her it was as it vanished.
    gap: f64,
    out_of_sight: f64,
}

/// The nearest point up the street from `start` with walkable ground under the dog's whole line and no body of the day
/// within two tiles of it: the day's own draw decides what stands on any one stretch of the arterial, so the stretch is
/// chosen rather than the draw.
fn on_a_clear_line() -> Vec2 {
    let play = rig::play(CITY, RUN_SEED, QUERY);
    let city = play.city().now();
    let start = CrowdLanes::arterial_sidewalk(city.map);
    let tile = tuning::TILE_SIZE as f64;
    let bodies: Vec<Vec2> = play
        .events()
        .plans()
        .plans()
        .iter()
        .filter(|plan| plan.is_placed() && plan.obstructs())
        .map(|plan| plan.placed_at())
        .collect();
    (0..64)
        .map(|step| start + Vec2::UP * (tile * f64::from(step)))
        .find(|her| {
            (0..=50).all(|half| {
                let at = *her + Vec2::DOWN * (tile * 0.5 * f64::from(half));
                city.is_walkable(city.world_to_tile(at))
                    && bodies.iter().all(|body| body.distance_to(at) > tile * 2.0)
            })
        })
        .unwrap_or(start)
}

/// She walks the arterial until a dog is sent, turns round and goes at `pace` (0 stands), running if `runs`.
fn meet_and_turn(pace: f64, runs: bool) -> Came {
    let at = on_a_clear_line();
    let mut play = rig::play(
        CITY,
        RUN_SEED,
        &format!("{QUERY}&at={},{}", at.x(), at.y()),
    );
    let (dog, heading) = walk_until_one_is_sent(&mut play);
    let out_of_sight = rig::row(&play, ROW).out_of_sight_beyond();
    let mut came = Came {
        over_after: f64::INFINITY,
        closest: f64::INFINITY,
        gap: 0.0,
        out_of_sight,
    };
    let mut place = Vec2::ZERO;
    for number in 0..(AFTER_THE_TURN / STEP).round() as usize {
        rig::step(&mut play, heading * -pace, runs);
        let her = rig::her(&play);
        let now = play.events().living().now(dog);
        let Some(now) = now.filter(|now| now.phase != EventPhase::Gone) else {
            came.over_after = number as f64 * STEP;
            // Where it was as it vanished, from where she is now.
            came.gap = place.distance_to(her);
            break;
        };
        place = now.place;
        came.gap = now.place.distance_to(her);
        came.closest = came.closest.min(came.gap);
    }
    came
}

/// Walks her up and down the arterial until a dog appears that the director sent for her, and says which way she walked.
fn walk_until_one_is_sent(play: &mut Play) -> (facts::EventId, Vec2) {
    let mut known: BTreeSet<facts::EventId> = play.events().living().ids().iter().copied().collect();
    let mut heading = Vec2::DOWN;
    let (mut before, mut stuck) = (rig::her(play), 0.0);
    let bottom = play.city().now().world_size().y();
    let mut mark = rig::her(play);
    let line = mark.x();
    for number in 0..(SEND_WITHIN / STEP).round() as usize {
        let owed = play.events().owed();
        // Back to the sidewalk's own line once she is past what she went round, on one side and then the other.
        let here = rig::her(play);
        let back = Vec2::new(line - here.x(), 0.0) + heading * AHEAD;
        let way = match stuck {
            held if held <= 0.5 => back.normalized(),
            held if held <= 1.5 => Vec2::LEFT,
            _ => Vec2::RIGHT,
        };
        rig::step(play, way, false);
        let her = rig::her(play);
        stuck = if (her - before).dot(heading) > 1.0 {
            0.0
        } else {
            stuck + STEP
        };
        // The end of the street, or nothing to get past: back the way she came.
        let at_an_end = (heading == Vec2::DOWN && her.y() > bottom - MARGIN)
            || (heading == Vec2::UP && her.y() < MARGIN);
        // Looked at every few seconds, since a step to the side that gains a little is no way past.
        let blocked = number % EVERY == EVERY - 1 && (her - mark).dot(heading) < GAINS;
        if number % EVERY == EVERY - 1 {
            mark = her;
        }
        if blocked || at_an_end {
            (heading, stuck) = (-heading, 0.0);
        }
        before = her;
        let was_sent = play.events().owed() < owed;
        let living = play.events().living();
        for id in living.ids() {
            let is_new = known.insert(*id);
            if is_new && was_sent && living.now(*id).is_some_and(|now| now.row.id() == ROW) {
                return (*id, heading);
            }
        }
        assert!(play.end().is_none(), "the day ended at step {number}");
    }
    panic!("the director sent no loose dog down her line in {SEND_WITHIN} s of her walk");
}
