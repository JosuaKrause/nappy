//! The first day's lesson on a street with noise and less room: the one dog walker who comes at her down it on her way to
//! the park, quiet until she has seen the whole of him, and the one who comes at her on her way home. Nothing else is
//! sent to her while she walks the way with the lessons.
//!
//! Replaces the lesson's street of `src/events/simulation/event_director.gd`.

use super::clear_ways::ClearWays;
use super::down_her_line;
use super::queue::{DAY_ONE_DOG_WALKER, Next, Queue};
use super::sited::{self, Sited};
use base::{Vec2, tuning};
use facts::{EventPlan, TutorialRoute};
use ports::AroundHer;
use rows::EventDef;
use rows::tutorial_lessons::Lesson;
use std::rc::Rc;

#[cfg(test)]
mod tests;

const LESSON: Lesson = Lesson::NoiseWithLessRoom;
/// How soon a place is looked for again where there was none, in seconds.
const LOOKS_AGAIN_AFTER: f64 = 0.2;
/// How long after she sees the whole of him his dog is quiet, in seconds, and within how many px of her it is not.
const QUIET_FOR: f64 = 2.5;
const QUIET_BEYOND: f64 = 32.0;
const CALLED: &str = "quiet_dog";

/// How far of her two walks the lesson has come.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct LessonWalk {
    has_been_in_the_park: bool,
    came_on_the_way_there: bool,
    came_on_the_way_home: bool,
    looks_again_in: f64,
}

impl LessonWalk {
    pub(super) fn note_where_she_is(&mut self, at: Vec2, around: &AroundHer<'_>) {
        if self.has_been_in_the_park {
            return;
        }
        let tile = around.on.ground.world_to_tile(at);
        self.has_been_in_the_park = around
            .first_days_route
            .zip(around.on.ground.city())
            .is_some_and(|(route, city)| route.has_in_its_park(city, tile));
    }

    /// Whether she is on the way of the lessons, where nothing else is sent to her.
    pub(super) fn holds_her(&self, at: Vec2, around: &AroundHer<'_>) -> bool {
        let Some(route) = around.first_days_route else {
            return false;
        };
        let tile = around.on.ground.world_to_tile(at);
        if !route.runs_over(tile) {
            return !self.has_been_in_the_park && route.touches_its_park(tile);
        }
        !self.has_been_in_the_park
            || (!self.came_on_the_way_home && route.lies_toward_the_park(&LESSON, tile))
    }

    /// The lesson's dog walker, once she turns onto his street or comes to it on her way home.
    pub(super) fn send(
        &mut self,
        delta: f64,
        at: Vec2,
        heading: Vec2,
        queue: &mut Queue,
        ways: &ClearWays,
        around: &AroundHer<'_>,
    ) -> Option<(Rc<EventDef>, Sited)> {
        let route = around.first_days_route?;
        let tile = around.on.ground.world_to_tile(at);
        let homeward = self.has_been_in_the_park;
        let has_come = if homeward {
            self.came_on_the_way_home
        } else {
            self.came_on_the_way_there
        };
        if has_come
            || !route.is_coming_to_lesson(&LESSON, tile, homeward)
            || (!homeward && !route.has_turned_onto_lesson(&LESSON, tile, heading))
        {
            return None;
        }
        self.looks_again_in -= delta;
        if self.looks_again_in > 0.0 || !queue.begins_with_a_marble() {
            return None;
        }
        let row = queue
            .next_marble()
            .filter(|row| row.id() == DAY_ONE_DOG_WALKER)?;
        let is_on_his_street = route.is_on_lesson(&LESSON, tile);
        let mut found = None;
        if homeward && is_on_his_street {
            found = sited::find(&row, at, heading, queue, ways, around);
        }
        if found.is_none() {
            found = down_his_street(&row, at, homeward, route, ways, around).map(Sited::down);
        }
        if found.is_none() && !homeward && is_on_his_street {
            found = sited::find(&row, at, heading, queue, ways, around);
        }
        let Some(sited) = found else {
            self.looks_again_in = LOOKS_AGAIN_AFTER;
            return None;
        };
        let next = Next {
            row,
            is_a_marble: true,
        };
        let handed = queue.hand_out(&next, around.rows);
        Some(if homeward {
            self.came_on_the_way_home = true;
            (handed, sited)
        } else {
            self.came_on_the_way_there = true;
            (
                handed.as_coming_quietly(QUIET_FOR, QUIET_BEYOND, CALLED),
                sited,
            )
        })
    }

    /// Him on his way to the park, as the opening shot shows where he will come from.
    pub(super) fn what_will_be_sent(
        &self,
        queue: &Queue,
        around: &AroundHer<'_>,
    ) -> Option<EventPlan> {
        let route = around.first_days_route?;
        let row = queue.route_row(DAY_ONE_DOG_WALKER)?;
        if queue.day() != 1 || self.came_on_the_way_there {
            return None;
        }
        let door = around.on.ground.city()?.map.doorstep_world_position();
        let way = route.way_toward_her_along(&LESSON, door, false);
        let path = his_path(row, &way, around)?;
        Some(EventPlan::new(row, *path.first()?, &path))
    }
}

/// From the far end of his street, where nothing of him is in her sight. **On the way to the park he has this one place**, so
/// something silent that stands beside it does not hold him back; what is loud is kept off his street at dawn.
fn down_his_street(
    row: &Rc<EventDef>,
    at: Vec2,
    homeward: bool,
    route: &TutorialRoute,
    ways: &ClearWays,
    around: &AroundHer<'_>,
) -> Option<Vec<Vec2>> {
    let way = route.way_toward_her_along(&LESSON, at, homeward);
    let [start, _, ..] = way[..] else {
        return None;
    };
    if !down_her_line::may_stand_out_of_sight(row, at, start, around) {
        return None;
    }
    if homeward && start.distance_to(middle_of_the_picture(at, around)) > as_far_as_he_starts() {
        return None;
    }
    let path = his_path(row, &way, around)?;
    let clear = ways.among_all();
    let is_clear = if homeward {
        clear.to_send(&path, row, &*around.on.plans)
    } else {
        clear.to_go_on(&path, row, &*around.on.plans)
    };
    is_clear.then_some(path)
}

/// Down the whole of `way` and as far again, as far as the ground lets him.
fn his_path(row: &EventDef, way: &[Vec2], around: &AroundHer<'_>) -> Option<Vec<Vec2>> {
    let [start, end, ..] = way[..] else {
        return None;
    };
    let route = [start, end * 2.0 - start];
    let world = &*around.on.ground;
    let path = around.ways.trim(world, &route, ports::mover_for(row));
    sited::leads_somewhere(&path).then_some(path)
}

fn middle_of_the_picture(her: Vec2, around: &AroundHer<'_>) -> Vec2 {
    let picture = around.view.picture();
    if picture.has_area() {
        picture.center()
    } else {
        her
    }
}

fn as_far_as_he_starts() -> f64 {
    tuning::VIEW_HALF_EXTENT.length() + tuning::TILE_SIZE as f64 * 2.0
}
