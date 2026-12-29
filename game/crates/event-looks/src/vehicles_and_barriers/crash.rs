//! Two cars that have met, their drivers and two who look on, the steam from the hoods and what lies on the road. The
//! cars and each person sort at their own feet, so that she walks between them. **The cars alone are what is loud**: no glow
//! is round the people, the steam or the road. Replaces
//! `src/events/simulation/views/crash_look.gd`.

use crate::common::Stage;
use base::{Rect, Vec2, sort};
use paint::{DrawList, Drawn, Layer, Look, PartOf, Pictures, Shape};
use ports::EventSeen;
use rows::car_crash::{self, Scene};

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct CrashLook;

/// The cars, among those who stand round them.
const CARS: usize = usize::MAX;

impl Look<EventSeen> for CrashLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        let scene = car_crash::on(!stage.runs_vertically());
        let round = scene
            .people()
            .first()
            .map_or(0.0, |one| one.round_seconds());
        let now = seen.clock + seen.carried.idle_offset * round;
        shadows(stage, scene, now);
        road(stage, scene);
        slices(stage, scene, now);
    }
}

/// Their long shadows and the cars', which are cast from the event's place and lie under all that stands.
fn shadows(stage: &mut Stage<'_>, scene: &Scene, now: f64) {
    stage.cast_picture(&scene.shadow(), -scene.middle_of_the_shadow());
    for one in scene.people() {
        if one.has_shadows() {
            stage.cast_picture(&one.shadow(now), -one.middle_of_the_shadow());
        }
    }
}

/// The marks of the wheels, water, oil and glass, under everybody's feet.
fn road(stage: &mut Stage<'_>, scene: &Scene) {
    let name = scene.on_the_road();
    if let Some(picture) = stage.pictures.find(&name) {
        let size = stage.pictures.region(picture).size;
        let on = Rect::at(stage.at - scene.middle_of_the_road(), size);
        let feet = stage.at.y();
        let mut marks = Drawn::new(Layer::Ground, feet, Shape::picture(picture, on));
        marks.of = PartOf::ItsSurroundings;
        stage.list.add(marks);
    }
}

/// The cars and each person, the farthest first; with the cars go the steam and the mark over them.
fn slices(stage: &mut Stage<'_>, scene: &Scene, now: f64) {
    let feet = scene.feet();
    let line = |who: usize| {
        if who == CARS {
            scene.front()
        } else {
            feet[who].y()
        }
    };
    let mut drawn_by: Vec<usize> = std::iter::once(CARS).chain(0..feet.len()).collect();
    sort::sort_custom(&mut drawn_by, |&one, &other| line(one) < line(other));
    for who in drawn_by {
        let body = stage.seen.body_place;
        let foot = if who == CARS {
            Vec2::new(0.0, scene.front())
        } else {
            feet[who]
        };
        let node = body + foot;
        if who == CARS {
            lay(stage, node, &scene.picture(), -foot - scene.middle());
            let from = stage.list.drawn().len();
            let steam = scene.steam();
            lay(stage, node, &steam.picture(now), -foot - steam.middle());
            stage.list.all_are(from, PartOf::ItsSurroundings);
            stage.caret_over(node - foot, scene.mark_foot(), node.y());
        } else {
            let one = &scene.people()[who];
            let from = stage.list.drawn().len();
            lay(stage, node, &one.picture(now), -foot - one.middle());
            stage.list.all_are(from, PartOf::ItsSurroundings);
        }
    }
}

/// A picture of the slice that stands at `node`, its upper left corner at `at` from there.
fn lay(stage: &mut Stage<'_>, node: Vec2, name: &str, at: Vec2) {
    if let Some(picture) = stage.pictures.find(name) {
        let on = Rect::at(node + at, stage.pictures.region(picture).size);
        stage.list.add(Drawn::new(
            Layer::Entities,
            node.y(),
            Shape::picture(picture, on),
        ));
    }
}
