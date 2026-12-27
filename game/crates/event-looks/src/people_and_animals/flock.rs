//! Pigeons that fly up and squirrels that scatter, each drawn at its own place in the flock. Replaces
//! `src/events/simulation/views/flock_look.gd`; the way each is drawn in is [`ports::Carried::bird_ways`].

use crate::common::{Stage, picture_of, view_of};
use base::{Vec2, angles, eight_direction, sort};
use paint::{DrawList, Look, Pictures};
use ports::{EventPhase, EventSeen};
use rows::{event_def::Look as Picture, event_pictures};

/// A bird higher than this has no shadow; under it the shadow grows as it comes down.
const BIRD_SHADOW_CEILING: f64 = 46.0;
const BIRD_SHADOW_RADIUS: f64 = 5.0;
const SQUIRREL_SHADOW_RADIUS: f64 = 3.0;

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct FlockLook;

impl Look<EventSeen> for FlockLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let birds = &seen.flock;
        // Farthest first.
        let mut order: Vec<usize> = (0..birds.len()).collect();
        sort::sort_custom(&mut order, |a, b| birds[*a].place.y() < birds[*b].place.y());
        for i in order {
            let bird = &birds[i];
            let way = seen.carried.bird_ways.get(i).copied();
            let way = way.unwrap_or(eight_direction::nearest(bird.heading) as u8);
            let (view, mirrored) = view_of(way);
            if stage.look() == Picture::Birds {
                if bird.lift < BIRD_SHADOW_CEILING {
                    let faded = 1.0 - bird.lift / BIRD_SHADOW_CEILING;
                    stage.oval(bird.place, BIRD_SHADOW_RADIUS * faded);
                }
                let is_up = bird.lift > 0.0 && angles::sin(bird.wingbeat) >= 0.0;
                let table = if is_up {
                    event_pictures::PIGEON_BY_VIEW
                } else {
                    event_pictures::PIGEON_DOWN_BY_VIEW
                };
                if let Some(name) = picture_of(table, view) {
                    let at = bird.place - Vec2::new(0.0, bird.lift);
                    stage.stand_lifted(name, at, mirrored);
                }
            } else {
                stage.oval(bird.place, SQUIRREL_SHADOW_RADIUS);
                let runs = seen.phase == EventPhase::Leaving;
                // Every other one is a step ahead.
                let name = if !runs {
                    picture_of(event_pictures::SQUIRREL_SITTING_BY_VIEW, view)
                } else if stage.is_stepping() != (i % 2 == 1) {
                    picture_of(event_pictures::SQUIRREL_RUNNING_BY_VIEW_B, view)
                } else {
                    picture_of(event_pictures::SQUIRREL_RUNNING_BY_VIEW, view)
                };
                if let Some(name) = name {
                    stage.stand_lifted(name, bird.place, mirrored);
                }
            }
        }
        stage.caret();
    }
}

#[cfg(test)]
mod tests;
