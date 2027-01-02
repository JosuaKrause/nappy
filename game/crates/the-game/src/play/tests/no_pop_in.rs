//! **Nothing that stands or drives appears or goes while its place is in the picture** (olive-hedgehog #598), asked of
//! whole real days walked and run over every bearing: the live events, everybody and every car of the crowd, and what
//! is laid on the ground. The picture is all of her camera, which is all any screen shows: a desktop's, a phone's held
//! either way, and the closer look as a day changes each show that or less of it. Carried from
//! `tests/test_no_pop_in.gd`, which asked the geometry each arrival is made by; `the-event-manager` holds that of what
//! is sent to her, and this is what she would see.
//!
//! **What comes or goes in the picture and is right as it is**, each by [`is_right`] or by the bounds below: a man who
//! steps out at his own hut or vehicle or goes back in ("Or guards that pursue her should spawn at the huts",
//! 2026-09-24, `docs/EVENTS.md`), and the passer-by he takes in with him; the neighbor who goes in at a door or a hut
//! (minty-hedgehog #449); and a walker who makes room at once for a cyclist or a charging dog (#884 in plaid-raven).
//!
//! Without `OLD_SWEEPS=all` four short walks; with it all fourteen days of five cities, in each of which something came or
//! went that a walk of the others did not show.

use super::real_day::{is_the_large_set_asked_for, play};
use super::*;
use ports::{Crowd, CrowdId, EventPhase};
use std::collections::BTreeMap;

/// Half a car of the crowd along the way it heads and across it.
const HALF_A_CAR: (f64, f64) = (base::vehicle_footprint::CROWD_CAR_LONG * 0.5, 23.0);
/// What nothing walks or drives in a step, so that a car that goes farther was put there.
const A_STEPS_MOST: f64 = 10.0;
/// Whoever she walks into is pushed a little farther than a step's walk, and whoever a cyclist or a dog comes through is
/// aside at once: a walker that goes farther than this was put there.
const A_WALKERS_MOST: f64 = 24.0;
/// Nobody who was hidden comes out farther from where he went in than a hut and its door.
const THROUGH_A_HUT: f64 = 100.0;
/// How far from the middle of a hut or of a vehicle its door is at the most, and who is taken from whoever takes him.
const AT_A_HUTS_DOOR: f64 = 40.0;
const AT_A_VEHICLES_DOOR: f64 = 80.0;
const WITHIN_HIS_REACH: f64 = 40.0;
/// Less of a thing than this at the picture's edge is seen by nobody, in px.
const A_SLIVER: f64 = 2.0;
/// A departure in her sight goes on for longer than this, the time after which one while she is nobody's ends (`an-event`'s
/// `LEAVING_GIVES_UP`).
const LONG_LEAVING: f64 = 6.0;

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
    is_inside_a_hut: bool,
}

/// The door of a hut or of a vehicle, and who alone comes out of it and goes in at it.
struct Door {
    /// The middle of the hut or the vehicle, and how far from it the door is at the most.
    of: Vec2,
    reach: f64,
    whose: Whose,
}

enum Whose {
    /// The guard of a checkpoint.
    TheGuard,
    /// The men a vehicle let out, by their names in [`Seen::events`].
    ItsMen(Vec<String>),
}

impl Door {
    fn is_his(&self, id: &str, one: &Event) -> bool {
        let is_his = match &self.whose {
            Whose::TheGuard => one.row == "door_guard",
            Whose::ItsMen(men) => men.iter().any(|man| man == id),
        };
        is_his && self.of.distance_to(one.at) <= self.reach
    }
}

#[derive(Default)]
struct Seen {
    events: BTreeMap<String, Event>,
    bodies: BTreeMap<String, Body>,
    laid: Vec<(String, Vec2)>,
    doors: Vec<Door>,
    /// Whoever takes a passer-by.
    takers: Vec<Vec2>,
}

impl Seen {
    fn has_his_door(&self, id: &str, one: &Event) -> bool {
        self.doors.iter().any(|door| door.is_his(id, one))
    }
}

fn look(play: &Play, before: &Seen) -> Seen {
    let living = play.events().living();
    let all = || living.ids().iter().filter_map(|&id| living.now(id));
    let doors = all()
        .filter_map(|one| {
            let is_a_hut = one.guard.is_some_and(|guard| guard.detains_again);
            let (reach, whose) = match (is_a_hut, &one.vehicle) {
                (true, _) => (AT_A_HUTS_DOOR, Whose::TheGuard),
                (false, Some(vehicle)) => {
                    let men = vehicle.officers.iter().map(|man| format!("{man:?}"));
                    (AT_A_VEHICLES_DOOR, Whose::ItsMen(men.collect()))
                }
                (false, None) => return None,
            };
            Some(Door {
                of: one.place,
                reach,
                whose,
            })
        })
        .collect();
    let takers = all()
        .filter(|one| one.is.after_a_passer_by)
        .map(|one| one.place)
        .collect();
    let events = all()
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
                is_inside_a_hut: one.is.inside,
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
        doors,
        takers,
    }
}

/// Whether the coming, the going or the jump of `id`, that was `old` and is `new`, is one the player asked for: out of his
/// own door or in at it.
fn is_right(was: &Seen, now: &Seen, id: &str, old: Option<&Event>, new: Option<&Event>) -> bool {
    match (old, new) {
        (None, Some(one)) | (Some(one), None)
            if was.has_his_door(id, one) || now.has_his_door(id, one) =>
        {
            true
        }
        // He is gone in the step in which he is in at his door, and leaves by no way.
        (Some(old), None) => old.row == "neighbor" && old.leaving_for <= STEP,
        (Some(old), Some(new)) => old.is_inside_a_hut || new.is_inside_a_hut,
        (None, _) => false,
    }
}

/// What appeared or went in the picture from `was` to `now`. `picture` and `before` are the camera's now and a step
/// ago, and a thing counts only where both hold it, so that one the camera just reaches is not held against it.
fn faults(was: &Seen, now: &Seen, before: Rect, picture: Rect) -> Vec<String> {
    let (all_of_it, all_before) = (picture.grow(-A_SLIVER), before.grow(-A_SLIVER));
    let inside =
        |rect: Rect| rect.has_area() && all_of_it.intersects(rect) && all_before.intersects(rect);
    let mut found = Vec::new();
    for (id, one) in &now.events {
        let old = was.events.get(id);
        if is_right(was, now, id, old, Some(one)) {
            continue;
        }
        match old {
            None if inside(one.drawn) => {
                found.push(format!("{} {id} appeared at {:?}", one.row, one.at));
            }
            Some(old)
                if old.at.distance_to(one.at) > A_STEPS_MOST * 2.0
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
        let is_gone = !now.events.contains_key(id);
        if is_gone && inside(old.drawn) && !is_right(was, now, id, Some(old), None) {
            found.push(format!("{} {id} went at {:?}", old.row, old.at));
        }
    }
    let both = |body: Body| body.is_in(picture) && body.is_in(before);
    let most_of = |body: Body| {
        if body.is_a_car {
            A_STEPS_MOST
        } else {
            A_WALKERS_MOST
        }
    };
    // Somebody hidden in a hut comes out of it; a walker is taken away by the man who takes him.
    let was_put = |old: Option<&Body>, new: Option<&Body>| {
        let (Some(old), Some(new)) = (old, new) else {
            return true;
        };
        let went = old.at.distance_to(new.at);
        went > most_of(*new) && ((old.is_shown && new.is_shown) || went > THROUGH_A_HUT)
    };
    for (id, one) in &now.bodies {
        if both(*one) && was_put(was.bodies.get(id), Some(one)) {
            found.push(format!("{id} appeared at {:?}", one.at));
        }
    }
    for (id, old) in &was.bodies {
        let new = now.bodies.get(id);
        let is_taken = was
            .takers
            .iter()
            .any(|by| by.distance_to(old.at) <= WITHIN_HIS_REACH);
        let is_still_seen = new.is_some_and(|new| new.is_in(picture));
        if both(*old) && was_put(Some(old), new) && !is_still_seen && !is_taken {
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

/// What is let by is whoever's own door it is, and nobody else beside it: a dog that is gone at a hut or a parked van is
/// a fault, and so is one vehicle's man at another.
#[test]
fn only_who_came_out_of_a_door_may_be_gone_at_it() {
    let at = Vec2::new(100.0, 100.0);
    let went = |id: &str, row: &str, whose: Whose| {
        let event = Event {
            row: row.to_owned(),
            drawn: Rect::at(at, Vec2::new(20.0, 20.0)),
            at,
            leaving_for: 1.0,
            is_inside_a_hut: false,
        };
        let was = Seen {
            events: BTreeMap::from([(id.to_owned(), event)]),
            doors: vec![Door {
                of: at,
                reach: AT_A_HUTS_DOOR,
                whose,
            }],
            ..Seen::default()
        };
        let picture = Rect::at(Vec2::ZERO, Vec2::new(400.0, 400.0));
        !faults(&was, &Seen::default(), picture, picture).is_empty()
    };
    let men = || Whose::ItsMen(vec!["his".to_owned()]);
    assert!(!went("any", "door_guard", Whose::TheGuard));
    assert!(!went("his", "police_officer", men()));
    assert!(went("any", "charging_dog", Whose::TheGuard));
    assert!(went("any", "charging_dog", men()));
    assert!(went("another", "police_officer", men()));
}

struct Walked {
    faults: Vec<String>,
    /// Steps on which something was still leaving in the picture after more than [`LONG_LEAVING`].
    watched_past_its_time: usize,
}

/// Walks and runs her over eight bearings for `seconds` of the day `day` of the run and city of `seed`, turning every
/// five seconds and where something holds her.
fn watch(seed: i64, day: i64, seconds: f64) -> Walked {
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
            .filter(|one| one.leaving_for > LONG_LEAVING + STEP)
            .filter(|one| picture.intersects(one.drawn))
            .count();
        if step > 0 {
            let at = f64::from(step) * STEP;
            found.extend(
                faults(&seen, &now, before, picture)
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

/// The cities of the large set, each also the run of the same number: the everyday one, and those in which garbage changed,
/// a guard went where he stood, a queue was pushed about and a mouse jumped.
const CITIES: [i64; 5] = [4242, 5, 7, 27, 1_009_822_690];

#[test]
fn nothing_appears_or_goes_in_the_picture_on_days_walked_and_run_every_way() {
    let found: Vec<String> = if is_the_large_set_asked_for() {
        std::thread::scope(|scope| {
            let walks = CITIES.map(|city| {
                scope.spawn(move || {
                    let days = (1..=14).flat_map(move |day| watch(city, day, 100.0).faults);
                    days.collect::<Vec<_>>()
                })
            });
            let of_a_city = walks
                .into_iter()
                .map(|walk| walk.join().expect("it was walked"));
            of_a_city.flatten().collect()
        })
    } else {
        watch(4242, 3, 35.0).faults
    };
    assert!(found.is_empty(), "{}", found.join("\n"));
}

/// **A departure lasts for as long as she watches it.** 67 s into day 11 of city 1 a dog walker is still leaving in the
/// picture; the walks of the test above meet no such moment.
#[test]
fn what_leaves_is_not_taken_away_while_she_watches_it() {
    let walked = watch(1, 11, 70.0);
    assert!(walked.faults.is_empty(), "{}", walked.faults.join("\n"));
    assert!(
        walked.watched_past_its_time > 0,
        "nothing was still leaving in the picture after its six seconds"
    );
}

/// The two that both games broke longest, in the city and run of 4242. On day 6 at 15.8 s the queue just out of the
/// picture gets room to make, and its first car stood 50 px farther back in the picture for it. On day 3 at 16.4 s the
/// lesson's dog, which she ran from and then walked back toward, has been leaving for six seconds at (3916, 4203).
#[test]
fn not_even_a_queued_car_or_a_given_up_dog_appears_or_goes_in_the_picture() {
    let found: Vec<String> = [3, 6]
        .iter()
        .flat_map(|&day| watch(4242, day, 20.0).faults)
        .collect();
    assert!(found.is_empty(), "{}", found.join("\n"));
}
