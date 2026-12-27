//! The walker with their dog, the loose dog with its trailing lead and the dog that comes at her. Replaces
//! `src/events/simulation/views/dog_walker_look.gd`, `loose_dog_look.gd`, `charging_dog_look.gd` and `dog_look.gd`. Where
//! the walked dog is, what the charging one does and the ground of their legs are [`ports::Carried`].

use super::figure::ground_back;
use super::leash;
use crate::common::Stage;
use base::{Color, DrawnStep, Vec2, angles, eight_direction, floats};
use paint::{DrawList, Look, Pictures, Shape};
use ports::{EventSeen, FigurePose, ModelledFigure, dog_barks};

/// The points of the lead that lies behind a loose dog, this far apart, and how far it swings.
const PLACES: u32 = 9;
const APART: f64 = 2.0;
const SWINGS: f64 = 2.0;
/// How far behind the spot the dog comes at her from it is drawn at first, and its shadow drawn in, and over what ground
/// both come out.
const HELD_BACK: f64 = 4.0;
const DRAWN_IN: f64 = 10.0;
const COMES_OUT_OVER: f64 = 32.0;

/// Lays a lead worked out on the ground the old canvas has: under its lift, so every point is lifted by the bob after. A
/// lead is worked out with the lift taken off its ends, which the loose dog's hanging lead does not undo.
fn line(stage: &mut Stage<'_>, (mut points, color): (Vec<Vec2>, Color)) {
    let lift = stage.at + Vec2::new(0.0, stage.bob());
    for point in &mut points {
        *point += lift;
    }
    stage.add(Shape::Line(points, leash::WIDTH), color);
}

/// The walker and the dog ahead of them.
#[derive(Clone, Copy, Debug, Default)]
pub struct DogWalkerLook;

impl Look<EventSeen> for DogWalkerLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let (man, dog) = (ModelledFigure::DogWalker, ModelledFigure::WalkedDog);
        let walking = FigurePose::Walking;
        let carried = &seen.carried;
        // As far on from the step's ground as the walk is drawn. The dog too is laid between the step before and this
        // one, on its own ground and in its place beside him, or a paw that stands would slide.
        let on = stage.ground_drawn(man, walking) - seen.travelled;
        let ground = carried.ground + on;
        let its_ground =
            DrawnStep::between_ticks(carried.dog_ground, carried.dog_covered_last_step, between);
        let dog_at = carried.dog_at_before.lerp(carried.dog_at, between);
        let (way, its_way) = (seen.way, carried.dog_way);
        let barks = dog_barks(seen.intensity);
        let its_pose = if barks {
            FigurePose::WalkingBarking
        } else {
            walking
        };
        stage.cast_modelled(man, walking, way, ground, Vec2::ZERO);
        stage.cast_modelled(dog, walking, its_way, its_ground, dog_at);
        let dog_is_nearer = dog_at.y() > 0.0;
        if dog_is_nearer {
            stage.modelled(man, walking, way, ground, Vec2::ZERO, None);
        } else {
            stage.modelled(dog, its_pose, its_way, its_ground, dog_at, None);
        }
        let hand = leash::point(&leash::HAND, way) + man.off_his_ground(walking, way, ground);
        let collar = dog_at
            + leash::point(&leash::WALKED_COLLAR, its_way)
            + dog.off_his_ground(walking, its_way, its_ground);
        let on_the_ground = Vec2::new(0.0, -stage.bob());
        line(
            &mut stage,
            leash::held(on_the_ground + hand, on_the_ground + collar),
        );
        if dog_is_nearer {
            stage.modelled(dog, its_pose, its_way, its_ground, dog_at, None);
        } else {
            stage.modelled(man, walking, way, ground, Vec2::ZERO, None);
        }
        stage.caret();
    }
}

/// A dog that has slipped its walker, its lead dragging.
#[derive(Clone, Copy, Debug, Default)]
pub struct LooseDogLook;

impl Look<EventSeen> for LooseDogLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let (dog, running) = (ModelledFigure::LooseDog, FigurePose::Running);
        let way = seen.way;
        let ran = if seen.trail.is_empty() {
            seen.travelled
        } else {
            seen.trail_covered
        };
        let drawn = DrawnStep::between_ticks(ran, seen.covered_last_step, between);
        let covered = seen.carried.ground + (drawn - ran);
        let bound = std::f64::consts::TAU * dog.into_a_cycle(running, way, covered);
        stage.cast_modelled(dog, running, way, covered, Vec2::ZERO);
        let on_the_ground = Vec2::new(0.0, -stage.bob());
        let mut lies = lies_along(seen, way, bound);
        for point in &mut lies {
            *point += on_the_ground;
        }
        line(&mut stage, leash::lying(&lies));
        let pose = if dog_barks(seen.intensity) {
            FigurePose::RunningBarking
        } else {
            running
        };
        stage.modelled(dog, pose, way, covered, Vec2::ZERO, None);
        let bob = Vec2::new(0.0, leash::RUNNING_BOB * angles::sin(bound + 0.3));
        let collar = leash::point(&leash::LOOSE_COLLAR, way) - bob;
        let lies_on = lies[0].direction_to(lies[1]);
        let collar = on_the_ground + collar;
        line(&mut stage, leash::hanging(way, collar, lies[0], lies_on));
        stage.caret();
    }
}

/// The lead where it lies, back along the way the dog ran, swinging less the farther back.
fn lies_along(seen: &EventSeen, way: u8, bound: f64) -> Vec<Vec2> {
    let comes_down = leash::point(&leash::ON_THE_GROUND, way);
    let toward = eight_direction::way(i64::from(way));
    let first = floats::maxf(-comes_down.dot(toward), 0.0);
    let beside = comes_down + toward * first;
    let cycle = ModelledFigure::LooseDog.ground_of_a_cycle(FigurePose::Running, way);
    (0..PLACES)
        .map(|k| {
            let back = first + f64::from(k) * APART;
            let left = 1.0 - f64::from(k) / f64::from(PLACES);
            let turn = bound - std::f64::consts::TAU * f64::from(k) * APART / cycle;
            let swing = SWINGS * left * angles::sin(turn);
            ground_back(seen, back) + beside * left + toward.orthogonal() * swing
        })
        .collect()
}

/// The dog that sits, stands up and comes at her.
#[derive(Clone, Copy, Debug, Default)]
pub struct ChargingDogLook;

impl Look<EventSeen> for ChargingDogLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let dog = ModelledFigure::ChargingDog;
        let carried = &seen.carried;
        let pose = carried.charge_pose.unwrap_or(FigurePose::Sitting);
        let way = carried.charge_way;
        let into = match pose {
            FigurePose::Running | FigurePose::Jogging => {
                let on = stage.ground_drawn(dog, pose) - seen.travelled;
                carried.charge_into + on
            }
            FigurePose::Rising => carried.charge_into,
            _ => seen.clock,
        };
        let still = if seen.row.waits_for_her() {
            0.0
        } else {
            let ran = stage.ground_drawn(dog, FigurePose::Running);
            floats::maxf(1.0 - ran / COMES_OUT_OVER, 0.0)
        };
        let held_back = -seen.facing * (HELD_BACK * still);
        let drawn_in = Vec2::new(1.0, -1.0) * (DRAWN_IN * still);
        // A bark has no shadow of its own.
        let shadows = if pose == FigurePose::AlertBarking {
            FigurePose::Alert
        } else {
            pose
        };
        stage.cast_modelled(dog, shadows, way, into, held_back + drawn_in);
        stage.modelled(dog, pose, way, into, held_back, None);
        stage.caret();
    }
}

#[cfg(test)]
mod tests;
