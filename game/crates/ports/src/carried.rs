//! What a figure or an animal is drawn by that goes on from step to step: a look keeps nothing, so the event keeps one of
//! these beside its way of eight, takes it on once a step and hands it in [`crate::EventSeen::carried`]. Replaces the
//! memory of `src/events/simulation/views/dog_walker_look.gd`, `loose_dog_look.gd`, `charging_dog_look.gd`, `rant.gd`,
//! `held_passer_by_look.gd` and `flock_look.gd`, and the stride and idle numbers of `event_instance.gd`.

use crate::{EventPhase, EventSeen, FigurePose, Legs, ModelledFigure, ground_seen};
use base::hash::hash_float;
use base::{Vec2, crowd_numbers, eight_direction, floats};
use rows::{VehicleKit, event_def::Look, event_pictures};

/// How far ahead of its walker the walked dog goes, and how far beside, by the way of eight.
pub const DOG_AHEAD: f64 = 27.0;
pub const DOG_ASIDE: [f64; 8] = [4.0, 5.0, 9.0, 4.0, 4.0, 9.0, 14.0, 9.0];
/// How much faster than the walker's ground the dog comes round to its place, and how far out of step it walks.
const DOG_COMES_ROUND: f64 = 2.0;
const DOG_OUT_OF_STEP: f64 = 2.5;
/// How far a held passer-by comes to their place for each px the man goes.
const HELD_EASE_PER_PX: f64 = 0.3;
/// The share of a beat in which a shouter's next walk is a rant.
const RANT_BEGINS_FROM: f64 = 0.2;
const RANT_BEGINS_BEFORE: f64 = 0.5;
/// The charging dog still stands this long after it stops making ground.
const HOLDS_BACK_FOR: f64 = 0.05;
/// Where a charging dog's barks fall: every so many seconds, each so long, the second so far after the first.
const BARKS_EVERY: f64 = 0.9;
const A_BARK: f64 = 0.1;
const SECOND_BARK: f64 = 0.35;
/// The shares of its loudest between which a walked or loose dog barks.
const BARKS_FROM: f64 = 0.89;
const BARKS_UP_TO: f64 = 0.978;

/// Whether a dog on a lead or trailing one barks at this share of its loudest.
pub fn dog_barks(share: f64) -> bool {
    (BARKS_FROM..BARKS_UP_TO).contains(&share)
}

/// Where the walked dog belongs round a walker who goes this way.
pub fn dog_place(way: u8) -> Vec2 {
    let ahead = eight_direction::way(i64::from(way));
    ahead * DOG_AHEAD * ground_seen(way)
        + Vec2::new(-ahead.y(), ahead.x()) * DOG_ASIDE[usize::from(way)]
}

/// See the module. The fields a look reads are open; what only goes on is not.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Carried {
    /// 0 to 1, from where it was put down: by it one shifts about, strums and pastes unlike the next.
    pub idle_offset: f64,
    /// Where in its stride it is, in radians from 0 to a turn. **Not taken on here**: the event counts its stride by
    /// the ground each step covered and hands it in, since what is here is taken on more than once in a step.
    pub gait_phase: f64,
    /// The ground the legs of the figure have covered, stretched at each turn of one seen as the camera sees it: the
    /// walker of a walked dog, the loose dog, the charging dog while it goes.
    pub ground: f64,
    /// The walked dog: from its walker's place, its way of eight and its legs' ground.
    pub dog_at: Vec2,
    pub dog_way: u8,
    pub dog_ground: f64,
    /// Where it was from its walker at the step before, and the ground its legs covered in the last step: by these it is
    /// laid between the two steps as its walker is.
    pub dog_at_before: Vec2,
    pub dog_covered_last_step: f64,
    /// What a shouter does, and the ground of that picture.
    pub is_ranting: bool,
    pub rant_ground: f64,
    /// What a charging dog does and how far into it.
    pub charge_pose: Option<FigurePose>,
    pub charge_into: f64,
    pub charge_way: u8,
    /// Where the held passer-by is from the man who holds them, in whole px.
    pub held_at: Vec2,
    /// The way of eight of each bird or beast, in their order.
    pub bird_ways: Vec<u8>,
    /// What the person at a van does, `None` for any other vehicle and every other thing.
    pub crew: Option<crate::VanCrew>,
    pub memory: CarriedMemory,
}

/// What only goes on, and no look reads.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CarriedMemory {
    has_begun: bool,
    clock: f64,
    legs: Legs,
    dog_legs: Legs,
    /// The walked dog's own ground before its legs stretch it, and the walker's ground it was last brought along at.
    dog_covered: f64,
    walker_covered: f64,
    walk: i64,
    rant_began: i64,
    sat_at: Option<f64>,
    sat_way: u8,
    ran_at: Option<f64>,
    holds: bool,
    held: Vec2,
    man_was: Vec2,
}

impl Carried {
    /// A step further, from what is seen of the event now. `is_facing_her_shut_off` is one that leaves and stares at her.
    pub fn go_on(&mut self, seen: &EventSeen, is_facing_her_shut_off: bool) {
        let step = if self.memory.has_begun {
            seen.clock - self.memory.clock
        } else {
            0.0
        };
        match seen.row.look().picture() {
            Look::DogWalker => self.walk_the_dog(seen),
            Look::LooseDog => {
                let ran = if seen.trail.is_empty() {
                    seen.travelled
                } else {
                    seen.trail_covered
                };
                self.ground = self.memory.legs.ground(ran, seen.way);
            }
            Look::ChargingDog => self.charge(seen, is_facing_her_shut_off, step),
            Look::Yeller => self.rant(seen),
            _ => {}
        }
        self.hold_somebody(seen);
        self.work_at_the_van(seen);
        for (at, bird) in seen.flock.iter().enumerate() {
            match self.bird_ways.get_mut(at) {
                Some(way) => *way = turned(*way, bird.heading),
                None => self
                    .bird_ways
                    .push(eight_direction::nearest(bird.heading) as u8),
            }
        }
        self.memory.has_begun = true;
        self.memory.clock = seen.clock;
    }

    /// The ice cream van's seller and the repair van's crew go on by the van's clock. A vehicle that stands as one of
    /// several works the set round of its kind.
    fn work_at_the_van(&mut self, seen: &EventSeen) {
        let look = seen.row.look().picture();
        if !matches!(look, Look::IceCreamVan | Look::RepairVan) {
            return;
        }
        let crew = self.crew.get_or_insert_with(|| {
            let parked = seen.row.body().vehicles();
            let kit = parked
                .get(seen.variant as usize % parked.len().max(1))
                .and_then(|name| VehicleKit::of(name));
            crate::VanCrew::new(
                look == Look::IceCreamVan,
                hash_float(self.idle_offset),
                kit.map(VehicleKit::worker_round).unwrap_or_default(),
            )
        });
        crew.go_on_to(seen.clock);
    }

    fn walk_the_dog(&mut self, seen: &EventSeen) {
        let (covered, way) = (seen.travelled, seen.way);
        let place = dog_place(way);
        let memory = &mut self.memory;
        // The first asking of a step keeps where the dog was; one after it in the same step keeps that.
        if seen.clock != memory.clock {
            self.dog_at_before = self.dog_at;
            self.dog_covered_last_step = 0.0;
        }
        if !memory.has_begun {
            self.dog_at = place;
            self.dog_at_before = place;
            self.dog_way = way;
            memory.dog_covered = covered + DOG_OUT_OF_STEP;
            memory.walker_covered = covered;
        } else {
            let had = memory.dog_covered;
            let walked = covered - memory.walker_covered;
            memory.walker_covered = covered;
            if walked > 0.0 {
                let was = self.dog_at;
                self.dog_at = was.move_toward(place, walked * DOG_COMES_ROUND);
                if self.dog_at == was {
                    self.dog_way = way;
                    memory.dog_covered += walked;
                } else {
                    let moved = seen.facing * walked + self.dog_at - was;
                    memory.dog_covered += moved.length();
                    if moved.length() > 0.0 {
                        self.dog_way = turned(self.dog_way, moved);
                    }
                }
            }
            self.dog_covered_last_step += memory.dog_covered - had;
        }
        self.ground = memory.legs.ground(covered, way);
        self.dog_ground = memory.dog_legs.ground(memory.dog_covered, self.dog_way);
    }

    /// A walk that begins while the noise comes up is a rant, over as many walks as one lasts.
    fn rant(&mut self, seen: &EventSeen) {
        let beat = if seen.phase == EventPhase::Leaving {
            0.0
        } else {
            seen.row.field().into_a_beat(seen.age)
        };
        let walk = (seen.travelled / ModelledFigure::SHUFFLE_CYCLE).floor() as i64;
        let walks = i64::from(ModelledFigure::RANT_WALKS);
        let memory = &mut self.memory;
        if !memory.has_begun || walk != memory.walk {
            memory.walk = walk;
            if !self.is_ranting || walk >= memory.rant_began + walks || walk < memory.rant_began {
                self.is_ranting = (RANT_BEGINS_FROM..RANT_BEGINS_BEFORE).contains(&beat);
                memory.rant_began = walk;
            }
        }
        self.rant_ground = if self.is_ranting {
            seen.travelled - memory.rant_began as f64 * ModelledFigure::SHUFFLE_CYCLE
        } else {
            seen.travelled
        };
    }

    fn charge(&mut self, seen: &EventSeen, is_facing_her_shut_off: bool, step: f64) {
        let row = &seen.row;
        let now = seen.clock;
        let pace = if step > 0.0 {
            seen.covered_last_step / step
        } else {
            0.0
        };
        let leaves = seen.phase == EventPhase::Leaving;
        let memory = &mut self.memory;
        if pace >= crowd_numbers::MAKES_GROUND * row.chase_speed()
            || (memory.ran_at.is_none() && !row.waits_for_her())
        {
            memory.ran_at = Some(now);
        }
        let holds_back = memory.ran_at.is_none_or(|at| now - at > HOLDS_BACK_FOR);
        let sat = memory.sat_at;
        let pose = if seen.is_waiting {
            memory.sat_at = Some(now);
            FigurePose::Sitting
        } else if seen.is_standing_for_its_notice
            && sat.is_some_and(|at| now - at < ModelledFigure::DOG_STANDS_UP)
        {
            FigurePose::Rising
        } else if seen.is_standing_for_its_notice || is_facing_her_shut_off || holds_back {
            let since = now
                - memory
                    .sat_at
                    .map_or(0.0, |at| at + ModelledFigure::DOG_STANDS_UP);
            let into = floats::fposmod(since, BARKS_EVERY);
            let barks = into < A_BARK || (SECOND_BARK..SECOND_BARK + A_BARK).contains(&into);
            if !leaves && barks {
                FigurePose::AlertBarking
            } else {
                FigurePose::Alert
            }
        } else if leaves {
            FigurePose::Jogging
        } else {
            FigurePose::Running
        };
        // It turns as it stands up: from where it sat to where it looks, over the time of standing.
        let toward = seen.way;
        if pose == FigurePose::Sitting {
            memory.sat_way = toward;
        }
        self.charge_way = toward;
        self.charge_into = now;
        match pose {
            FigurePose::Running | FigurePose::Jogging => {
                self.ground = memory.legs.ground(seen.travelled, toward);
                self.charge_into = self.ground;
            }
            FigurePose::Rising => {
                let into = floats::minf(
                    now - memory.sat_at.unwrap_or(now),
                    ModelledFigure::DOG_STANDS_UP * 0.9,
                );
                let turns = floats::wrapf(f64::from(toward) - f64::from(memory.sat_way), -4.0, 4.0);
                let on = (turns * into / ModelledFigure::DOG_STANDS_UP).round();
                self.charge_way = floats::fposmod(f64::from(memory.sat_way) + on, 8.0) as u8;
                self.charge_into = into;
            }
            _ => {}
        }
        self.charge_pose = Some(pose);
    }

    fn hold_somebody(&mut self, seen: &EventSeen) {
        let memory = &mut self.memory;
        let Some((stood, _)) = seen.holds else {
            memory.holds = false;
            self.held_at = Vec2::ZERO;
            return;
        };
        if memory.holds {
            let way = i64::from(seen.way);
            let view = event_pictures::EIGHT_VIEW_BY_SECTOR[usize::from(seen.way)];
            let belongs = event_pictures::held_feet(view, eight_direction::is_mirrored(way));
            let went = seen.place.distance_to(memory.man_was);
            memory.held = memory.held.move_toward(belongs, went * HELD_EASE_PER_PX);
        } else {
            memory.holds = true;
            // What is handed in is where they stood in the city, and what is kept is where that is from the man. Whom
            // he took is within his reach; a man put back with them after he has walked on draws them no farther off.
            let from_him = stood - seen.place;
            let take = seen.row.pursuit().and_then(|chase| chase.take());
            memory.held = take.map_or(from_him, |take| from_him.limit_length(take.contact()));
        }
        memory.man_was = seen.place;
        self.held_at = memory.held.round();
    }
}

/// The way of eight kept until the heading has turned well past it.
fn turned(way: u8, heading: Vec2) -> u8 {
    eight_direction::update(i64::from(way), heading, 0.0) as u8
}

#[cfg(test)]
mod tests;
