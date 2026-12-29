//! **Nothing that stands or drives appears or goes while its place is in the picture** (olive-hedgehog #598), asked of
//! whole real days walked and run over every bearing: the live events, everybody and every car of the crowd, and what
//! is laid on the ground. The picture is all of her camera, which is all any screen shows: a desktop's, a phone's held
//! either way, and the closer look as a day changes each show that or less of it. Carried from
//! `tests/test_no_pop_in.gd`, which asked the geometry each arrival is made by; `the-event-manager` holds that of what
//! is sent to her, and this is what she would see.

use super::real_day::{is_the_large_set_asked_for, play};
use super::*;
use ports::{Crowd, CrowdId, EventPhase};
use std::collections::BTreeMap;

/// Half a car of the crowd along the way it heads and across it.
const HALF_A_CAR: (f64, f64) = (base::vehicle_footprint::CROWD_CAR_LONG * 0.5, 23.0);
/// What nothing walks or drives in a step, so that more is a place it was put.
const A_STEPS_MOST: f64 = 10.0;
/// Whoever she walks into is pushed a little farther than a step's walk: more than this, from one place in the picture
/// to another in a step, is somebody moved.
const A_PUSHS_MOST: f64 = 20.0;
/// Nobody who was hidden comes out farther from where he went in than a hut and its door.
const THROUGH_A_HUT: f64 = 100.0;
/// A chaser who gave up is taken away after this long, watched or not (`an-event`'s `LEAVING_GIVES_UP`): his departure
/// is not held to her sight, as a car's, a guard's or a man's walk back to his van is.
const LEAVING_GIVES_UP: f64 = 6.0;

#[derive(Clone, Copy)]
struct Body {
    at: Vec2,
    heading: Vec2,
    is_shown: bool,
    is_a_car: bool,
}

impl Body {
    fn is_in(self, picture: Rect) -> bool {
        if !self.is_a_car {
            return self.is_shown && picture.has_point(self.at);
        }
        let (long, across) = HALF_A_CAR;
        let half = if self.heading.x().abs() > self.heading.y().abs() {
            Vec2::new(long, across)
        } else {
            Vec2::new(across, long)
        };
        self.is_shown && picture.intersects(Rect::at(self.at - half, half * 2.0))
    }
}

struct Event {
    row: String,
    drawn: Rect,
    at: Vec2,
    leaving_for: f64,
    gave_up_a_chase: bool,
}

#[derive(Default)]
struct Seen {
    events: BTreeMap<String, Event>,
    bodies: BTreeMap<String, Body>,
    laid: Vec<(String, Vec2)>,
}

fn look(play: &Play, before: &Seen) -> Seen {
    let living = play.events().living();
    let events = living
        .ids()
        .iter()
        .filter_map(|&id| living.now(id))
        .map(|one| {
            let key = format!("{:?}", one.id);
            let leaving_for = if one.phase >= EventPhase::Leaving {
                before.events.get(&key).map_or(0.0, |was| was.leaving_for) + STEP
            } else {
                0.0
            };
            let event = Event {
                row: one.row.id().to_owned(),
                drawn: one.drawn,
                at: one.place,
                leaving_for,
                gave_up_a_chase: one.is.given_up && one.row.pursues() && !one.is.after_a_passer_by,
            };
            (key, event)
        })
        .collect();
    let bodies = play
        .people()
        .crowd()
        .seen()
        .into_iter()
        .map(|one| {
            let body = Body {
                at: one.place,
                heading: one.heading,
                is_shown: one.is_shown,
                is_a_car: matches!(one.id, CrowdId::Car(_)),
            };
            (format!("{:?}", one.id), body)
        })
        .collect();
    let laid = play.city().dressing.laid();
    let laid = laid
        .iter()
        .map(|(what, at)| ((*what).to_owned(), *at))
        .collect();
    Seen {
        events,
        bodies,
        laid,
    }
}

/// What appeared or went in the picture from `was` to `now`. `picture` and `before` are the camera's now and a step
/// ago, and a thing counts only where both hold it, so that one the camera just reaches is not held against it. Unless
/// `strict`, the two breaks both games have are let by
/// (`not_even_a_queued_car_or_a_given_up_dog_appears_or_goes_in_the_picture`).
fn faults(was: &Seen, now: &Seen, before: Rect, picture: Rect, strict: bool) -> Vec<String> {
    let inside = |rect: Rect| picture.intersects(rect) && before.intersects(rect);
    let mut found = Vec::new();
    for (id, one) in &now.events {
        match was.events.get(id) {
            None if inside(one.drawn) => {
                found.push(format!("{} {id} appeared at {:?}", one.row, one.at));
            }
            Some(old)
                if old.at.distance_to(one.at) > A_STEPS_MOST * 4.0
                    && (inside(old.drawn) || inside(one.drawn)) =>
            {
                found.push(format!(
                    "{} {id} jumped {:?} to {:?}",
                    one.row, old.at, one.at
                ));
            }
            _ => {}
        }
    }
    for (id, old) in &was.events {
        let was_given_up =
            !strict && old.gave_up_a_chase && old.leaving_for >= LEAVING_GIVES_UP - 2.0 * STEP;
        if !now.events.contains_key(id) && !was_given_up && inside(old.drawn) {
            found.push(format!("{} {id} went at {:?}", old.row, old.at));
        }
    }
    let both = |body: Body| body.is_in(picture) && body.is_in(before);
    // A car that the queue's spacing pushed back down its lane, out of the car ahead of it.
    let was_nudged = |old: Option<&Body>, new: Option<&Body>| {
        !strict
            && old.zip(new).is_some_and(|(old, new)| {
                let went = new.at - old.at;
                old.is_a_car
                    && new.heading == old.heading
                    && went.dot(old.heading) < 0.0
                    && went.length() <= base::vehicle_footprint::CROWD_CAR_LONG
            })
    };
    for (id, one) in &now.bodies {
        let old = was.bodies.get(id);
        let was_put = old.is_none_or(|old| {
            old.at.distance_to(one.at) > A_STEPS_MOST
                && (old.is_shown || old.at.distance_to(one.at) > THROUGH_A_HUT)
        });
        let is_new_there =
            old.is_none_or(|old| !old.is_in(before) || old.at.distance_to(one.at) > A_PUSHS_MOST);
        if was_put && both(*one) && is_new_there && !was_nudged(old, Some(one)) {
            found.push(format!("{id} appeared at {:?}", one.at));
        }
    }
    for (id, old) in &was.bodies {
        let new = now.bodies.get(id);
        let was_put = new.is_none_or(|new| {
            old.at.distance_to(new.at) > A_STEPS_MOST
                && (new.is_shown || old.at.distance_to(new.at) > THROUGH_A_HUT)
        });
        let is_gone_from_there = new.is_none_or(|new| !new.is_in(picture));
        if was_put && both(*old) && is_gone_from_there && !was_nudged(Some(old), new) {
            found.push(format!("{id} went at {:?}", old.at));
        }
    }
    let laid_in = |from: &Seen, not: &Seen, what_it_did: &str, found: &mut Vec<String>| {
        for thing in &from.laid {
            let at = Rect::at(thing.1, Vec2::ZERO);
            if inside(at.grow(1.0)) && !not.laid.contains(thing) {
                found.push(format!("{} {what_it_did} at {:?}", thing.0, thing.1));
            }
        }
    };
    laid_in(now, was, "was laid", &mut found);
    laid_in(was, now, "was taken up", &mut found);
    found
}

struct Walked {
    faults: Vec<String>,
    /// Steps on which something whose departure is held to her sight was still leaving in the picture after the six
    /// seconds that end the others.
    watched_past_its_time: usize,
}

/// Walks and runs her over eight bearings for `seconds` of the day `day` of the run and city of `seed`, turning every
/// five seconds and where something holds her.
fn watch(seed: i64, day: i64, seconds: f64, strict: bool) -> Walked {
    let mut play = play(seed, seed, &format!("day={day}&invincible"));
    let mut seen = look(&play, &Seen::default());
    let shown = |play: &Play| play.day().her().camera().view(None).picture;
    let (mut before, mut was) = (shown(&play), play.day().her().now().place);
    let (mut turn, mut found, mut came, mut watched) = (0_u32, Vec::new(), 0, 0);
    for step in 0..(seconds / STEP) as u32 {
        let way = Vec2::from_angle(std::f64::consts::TAU * f64::from(turn % 8) / 8.0);
        let runs = (turn / 3) % 2 == 1;
        play.step(STEP, HerKeys { way, runs });
        if step % 150 == 149
            || (step % 30 == 29 && play.day().her().now().place.distance_to(was) < 1.0)
        {
            turn += 1;
        }
        if step % 30 == 0 {
            was = play.day().her().now().place;
        }
        let picture = shown(&play);
        let now = look(&play, &seen);
        came += now
            .events
            .keys()
            .filter(|id| !seen.events.contains_key(*id))
            .count();
        watched += now
            .events
            .values()
            .filter(|one| !one.gave_up_a_chase && one.leaving_for > LEAVING_GIVES_UP + STEP)
            .filter(|one| picture.intersects(one.drawn))
            .count();
        if step > 0 {
            let at = f64::from(step) * STEP;
            found.extend(
                faults(&seen, &now, before, picture, strict)
                    .into_iter()
                    .map(|fault| format!("seed {seed} day {day} at {at:.1} s: {fault}")),
            );
        }
        (seen, before) = (now, picture);
    }
    assert!(
        came > 0 && !seen.bodies.is_empty(),
        "seed {seed} day {day}: events came and there is a crowd"
    );
    Walked {
        faults: found,
        watched_past_its_time: watched,
    }
}

#[test]
fn nothing_appears_or_goes_in_the_picture_on_days_walked_and_run_every_way() {
    let (days, seconds): (&[i64], f64) = if is_the_large_set_asked_for() {
        (&[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], 100.0)
    } else {
        (&[3], 35.0)
    };
    let found: Vec<String> = days
        .iter()
        .flat_map(|&day| watch(4242, day, seconds, false).faults)
        .collect();
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// **A departure that is held to her sight outlasts the six seconds that end the others.** 67 s into day 11 of city 1 a
/// dog walker is still leaving in the picture; the walks of the test above meet no such moment.
#[test]
fn what_is_held_to_her_sight_is_not_taken_away_while_she_watches_it_leave() {
    let walked = watch(1, 11, 70.0, false);
    assert!(walked.faults.is_empty(), "{}", walked.faults.join("\n"));
    assert!(
        walked.watched_past_its_time > 0,
        "nothing was still leaving in the picture after its six seconds"
    );
}

/// **Two breaks the old game has as well**, in the city and run of 4242, as a run of the old game on the same keys
/// shows. On day 6 at 15.8 s a car that stands just out of the picture is pushed 50 px back into it, from y 4174.8 to
/// 4224.7, by the spacing of its queue (`CrowdAgent.nudge_back()`), as the car ahead of it is pushed back into it. On
/// day 3 at 16.4 s the lesson's dog, which she ran from and then walked back toward, is taken away in the picture at
/// (3916, 4203): a departure that is not held to her sight, as a chaser's who gave up is not, ends after six seconds,
/// watched or not.
#[test]
#[ignore = "both games break it: a queued car is pushed back into the picture, a given-up dog ends in it"]
fn not_even_a_queued_car_or_a_given_up_dog_appears_or_goes_in_the_picture() {
    let found: Vec<String> = [3, 6]
        .iter()
        .flat_map(|&day| watch(4242, day, 20.0, true).faults)
        .collect();
    assert!(found.is_empty(), "{}", found.join("\n"));
}
