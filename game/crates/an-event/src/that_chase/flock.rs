//! **A thing made of several bodies**: birds that peck, go up and wheel, and fly off; squirrels that forage, sit up and run
//! off in a file.
//!
//! Each has its own place, heading, speed, height and wingbeat, and its own share of the noise: the middle of a flock
//! stacks several fields and its rim one, so walking round it is cheap and walking through it is not.
//!
//! **None leaves the flock's spread**, which keeps the fairness contract true: it is stated over the event's outer reach
//! from its own place, and a bird's reach is that less the spread.
//!
//! Replaces `src/events/simulation/behaviours/event_flock.gd`.

use super::kept::{as_numbers, numbers, record};
use base::angles::{TAU, cos, sin};
use base::floats::{angle_difference, clampf, maxf, move_toward};
use base::{Json, Vec2};
use ports::{
    Ability, AbilityKind, AroundAnEvent, BirdSeen, EventCore, EventNow, EventSeen, EventState,
    GroundAndPlans,
};

/// How fast a bird crosses the ground once it is up, and how slowly it shuffles before, in px a second.
const FLIGHT_SPEED: f64 = 96.0;
const GROUND_SPEED: f64 = 7.0;
/// How much faster a bird that is getting out of here goes than one that wheels.
const DEPARTURE_GAIN: f64 = 2.1;
/// How fast it comes to either, in px a second each second.
const COMES_UP_TO_SPEED: f64 = 320.0;
const COMES_UP_TO_ITS_DEPARTURE: f64 = 260.0;
/// How hard a bird can turn, in radians a second: the wheel it flies fits inside the flock, and it reads as banking.
const TURN_IN: f64 = 4.6;
/// How far out, as a share of the spread, it begins to turn back. A turn costs ground, so at the rim would be too late.
const TURNS_BACK_FROM: f64 = 0.5;
/// How much of its own wheel one on the ground turns by.
const TURNS_ON_THE_GROUND: f64 = 0.5;
/// A circle on the ground is drawn as an ellipse.
const GROUND_SQUASH: f64 = 0.55;
/// How far behind the group's middle the first of a file runs, how much farther back each next one, and how far to a side
/// at most, in px; and how fast each closes on its place in it, in px a second.
const FILE_FIRST: f64 = 10.0;
const FILE_GAP: f64 = 14.0;
const FILE_SIDE: f64 = 6.0;
const FILE_CLOSING_SPEED: f64 = 90.0;

#[derive(Clone, Copy, Debug, Default, PartialEq)]
struct Bird {
    /// On the ground, round the flock's own place.
    at: Vec2,
    lift: f64,
    heading: Vec2,
    speed: f64,
    /// Radians a second, signed: what makes it wheel instead of flying out of its own event.
    turn: f64,
    /// How high it goes, and how fast it gets there.
    ceiling: f64,
    climb: f64,
    /// Wingbeats a second, and where in one it is, in radians.
    beat: f64,
    phase: f64,
}

impl Bird {
    fn go(&mut self, delta: f64) {
        self.at += self.heading * self.speed * Vec2::new(1.0, GROUND_SQUASH) * delta;
    }
    /// **The guarantee, where the turning back is what it looks like**: it stays inside `spread`.
    fn stay_within(&mut self, spread: f64) {
        if self.at.length() > spread {
            self.at = self.at.normalized() * spread;
        }
    }
}

/// Turns `heading` toward `wanted` by `most` radians at most. **Turned and not blended**: between a way and its opposite a
/// blend runs down the same line and back, so a bird flying straight out of its flock would never come round.
fn steer(heading: Vec2, wanted: Vec2, most: f64) -> Vec2 {
    let difference = angle_difference(heading.angle(), wanted.angle());
    heading.rotated(clampf(difference, -most, most))
}

/// A number from 0 to 1 out of where the flock stands, which bird it is and what it is for, so that the same flock comes
/// back each time and nobody's draws are touched. One `salt` for each use, or two of them would go together.
fn roll(at: Vec2, index: i64, salt: i64) -> f64 {
    let mixed = (at.x() as i64)
        .wrapping_mul(73_856_093)
        .wrapping_add((at.y() as i64).wrapping_mul(19_349_663))
        .wrapping_add(index.wrapping_mul(83_492_791))
        .wrapping_add(salt.wrapping_mul(2_971_215_073));
    (mixed.wrapping_abs() % 4096) as f64 / 4096.0
}

#[derive(Default)]
pub(super) struct Flock {
    birds: Vec<Bird>,
    /// How far each is heard.
    reach: f64,
}

impl Flock {
    fn fly(&mut self, core: &dyn EventState, delta: f64) {
        if self.birds.is_empty() {
            return;
        }
        let flock = core.row().flock();
        let spread = flock.spread();
        if flock.keeps_to_the_ground() {
            self.run(core, spread, delta);
            return;
        }
        // What waits stands on the ground as well: asked for its warning alone it would hold its whole wait in the air.
        let is_on_the_ground = core.is_waiting() || core.is_telegraphing();
        let leaves = is_leaving(core);
        for bird in &mut self.birds {
            bird.phase += bird.beat * TAU * delta;
            if is_on_the_ground {
                bird.speed = GROUND_SPEED;
                bird.heading = bird
                    .heading
                    .rotated(bird.turn * TURNS_ON_THE_GROUND * delta);
                bird.lift = 0.0;
            } else if leaves {
                bird.heading = steer(bird.heading, core.heading(), TURN_IN * delta);
                bird.speed = move_toward(
                    bird.speed,
                    FLIGHT_SPEED * DEPARTURE_GAIN,
                    COMES_UP_TO_ITS_DEPARTURE * delta,
                );
                bird.lift += bird.climb * delta;
            } else {
                bird.heading = bird.heading.rotated(bird.turn * delta);
                bird.speed = move_toward(bird.speed, FLIGHT_SPEED, COMES_UP_TO_SPEED * delta);
                bird.lift = move_toward(bird.lift, bird.ceiling, bird.climb * delta);
                if bird.at.length() > spread * TURNS_BACK_FROM {
                    bird.heading = steer(bird.heading, -bird.at.normalized(), TURN_IN * delta);
                }
            }
            bird.go(delta);
            if !leaves {
                bird.stay_within(spread);
            }
        }
    }

    /// Those that run: foraging through the wait and the alert, standing for the moment between sitting up and bolting, and
    /// away in a loose file behind the group's middle, which the departure carries off. **Each stays inside the spread as
    /// they leave too**: the middle goes round what is solid, so none is drawn inside a wall it walks beside.
    fn run(&mut self, core: &dyn EventState, spread: f64, delta: f64) {
        let leaves = is_leaving(core);
        let forages = core.is_waiting() || core.is_telegraphing();
        for (index, animal) in self.birds.iter_mut().enumerate() {
            animal.lift = 0.0;
            if leaves {
                animal.heading = core.heading();
                animal.speed = 0.0;
                let place = place_in_the_file(core.heading(), index);
                animal.at = animal.at.move_toward(place, FILE_CLOSING_SPEED * delta);
            } else if forages {
                animal.speed = GROUND_SPEED;
                animal.heading = animal
                    .heading
                    .rotated(animal.turn * TURNS_ON_THE_GROUND * delta);
                animal.go(delta);
            } else {
                animal.speed = 0.0;
            }
            animal.stay_within(spread);
        }
    }
}

fn is_leaving(core: &dyn EventState) -> bool {
    core.phase() == ports::EventPhase::Leaving
}

/// Where this one of the file runs behind the middle: farther back by its number and a little to one side, in turns. Out of
/// the number alone, so a flock that comes back keeps its file.
fn place_in_the_file(heading: Vec2, index: usize) -> Vec2 {
    let back = -heading;
    let side = Vec2::new(-back.y(), back.x());
    let aside = FILE_SIDE
        * (0.5 + 0.25 * (index % 3) as f64)
        * if index.is_multiple_of(2) { 1.0 } else { -1.0 };
    (back * (FILE_FIRST + FILE_GAP * index as f64) + side * aside) * Vec2::new(1.0, GROUND_SQUASH)
}

impl Ability for Flock {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Flock
    }

    /// Scatters the flock round its place: spread round the middle and not each by itself, so that it reads as a flock.
    fn is_set_down(&mut self, core: &dyn EventState) {
        let row = core.row();
        let flock = row.flock();
        self.reach = maxf(row.core_within() + 1.0, row.heard_within() - flock.spread());
        let (at, count) = (core.place(), flock.count());
        self.birds = (0..count)
            .map(|index| {
                let roll = |salt| roll(at, index, salt);
                let angle = TAU * (index as f64 + 0.35 * roll(1)) / count as f64;
                let reach = flock.spread() * (0.3 + 0.7 * roll(2));
                // Half of them wheel each way, or the flock turns as one body.
                let round = if index % 2 == 0 { 1.0 } else { -1.0 };
                let flies = !flock.keeps_to_the_ground();
                Bird {
                    at: Vec2::new(cos(angle), sin(angle) * GROUND_SQUASH) * reach,
                    lift: 0.0,
                    heading: Vec2::from_angle(TAU * roll(3)),
                    speed: GROUND_SPEED,
                    turn: (1.2 + 1.4 * roll(4)) * round,
                    ceiling: if flies { 20.0 + 34.0 * roll(5) } else { 0.0 },
                    climb: if flies { 34.0 + 40.0 * roll(6) } else { 0.0 },
                    beat: 6.0 + 5.0 * roll(7),
                    phase: TAU * roll(8),
                }
            })
            .collect();
    }

    fn step(&mut self, core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, delta: f64) {
        self.fly(core, delta);
    }
    fn step_leaving(
        &mut self,
        core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        self.fly(core, delta);
    }

    fn bird_reach(&self) -> Option<f64> {
        Some(self.reach)
    }

    fn shows(&self, _now: &mut EventNow, seen: &mut EventSeen) {
        seen.flock.clear();
        seen.flock.extend(self.birds.iter().map(|bird| BirdSeen {
            place: bird.at,
            lift: bird.lift,
            heading: bird.heading,
            velocity: bird.heading * bird.speed,
            wingbeat: bird.phase,
        }));
    }

    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        let birds = self.birds.iter().map(|bird| {
            numbers([
                bird.at.x(),
                bird.at.y(),
                bird.lift,
                bird.heading.x(),
                bird.heading.y(),
                bird.speed,
                bird.turn,
                bird.ceiling,
                bird.climb,
                bird.beat,
                bird.phase,
            ])
        });
        Some(record([("birds", Json::List(birds.collect()))]))
    }
    /// The birds of a save take the place of those scattered as the event was made anew.
    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        let saved = state.get("birds").and_then(Json::as_list);
        let birds: Vec<Bird> = saved
            .unwrap_or_default()
            .iter()
            .filter_map(as_numbers)
            .map(
                |[
                    x,
                    y,
                    lift,
                    across,
                    down,
                    speed,
                    turn,
                    ceiling,
                    climb,
                    beat,
                    phase,
                ]| Bird {
                    at: Vec2::new(x, y),
                    lift,
                    heading: Vec2::new(across, down),
                    speed,
                    turn,
                    ceiling,
                    climb,
                    beat,
                    phase,
                },
            )
            .collect();
        if !birds.is_empty() {
            self.birds = birds;
        }
    }
}

#[cfg(test)]
mod tests;
