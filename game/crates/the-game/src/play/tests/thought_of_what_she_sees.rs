//! **A thought about a thing goes up only while the thing is in her picture** (inbox #2578 in plush-magpie), asked over
//! the days of one run: she is put a little way off each of a day's things that raise one and walked up to it, and what
//! the thought names is looked for in the picture of that step. Which thing is named, and by what, is `hints`'; that the
//! root lends it the real picture only the root can ask. Without `OLD_SWEEPS=all` the first and the fifth day are asked,
//! which between them raise a thought about each kind of thing the fourteen do.

use super::real_day::is_the_large_set_asked_for;
use super::whole_days::dawns_again;
use super::*;
use base::tuning;

/// How far off a thing she is put, past what the picture reaches up and down it and short of what it reaches across.
const OFF: f64 = 260.0;
/// The things of a day she is walked up to, at most.
const EACH_DAY: usize = 4;

/// The things of the day that raise a thought, as they are planned.
fn things(play: &Play) -> Vec<Vec2> {
    let plans = play.day().planned().plan().plans();
    plans
        .iter()
        .filter(|plan| plan.is_placed() && plan.row().thought().raises())
        .map(facts::EventPlan::placed_at)
        .collect()
}

/// A place `OFF` from `at` that she can stand on, and the way from it to the thing.
fn before(play: &Play, at: Vec2) -> Option<(Vec2, Vec2)> {
    let city = play.city().now();
    [Vec2::RIGHT, Vec2::DOWN, Vec2::LEFT, Vec2::UP]
        .into_iter()
        .map(|way| (at - way * OFF, way))
        .find(|(from, _)| city.passable(city.world_to_tile(*from), facts::Mover::on_foot(0.0)))
}

/// Whether what `id` draws stands in the picture: the whole of it, but for one too large for half a picture.
fn is_in_the_picture(play: &Play, id: facts::EventId) -> bool {
    let picture = play.day().her().camera().view(None).picture;
    let Some(event) = play.events().living().now(id) else {
        return false;
    };
    let half = tuning::VIEW_HALF_EXTENT;
    let is_wide = event.drawn.size.x() > half.x() || event.drawn.size.y() > half.y();
    picture.grow(1.0).encloses(event.drawn) || (is_wide && picture.intersects(event.drawn))
}

#[test]
fn over_the_days_of_a_run_a_thought_names_nothing_but_what_stands_in_the_picture() {
    let mut play = play("day=1&invincible");
    let (mut named, mut kinds) = (0, std::collections::BTreeSet::new());
    let days: Vec<i64> = if is_the_large_set_asked_for() {
        (1..=tuning::RUN_LENGTH_DAYS).collect()
    } else {
        vec![1, 5]
    };
    for day in days {
        dawns_again(&mut play, |run| run.header_mut().set_day(day));
        for at in things(&play).into_iter().take(EACH_DAY) {
            let Some((from, way)) = before(&play, at) else {
                continue;
            };
            put(&mut play, from);
            play.take_what_was_told();
            for _ in 0..50 {
                walk(&mut play, way, 1);
                for told in play.take_what_was_told() {
                    let Told::ThoughtPutUp(thought) = told else {
                        continue;
                    };
                    let Some(thing) = thought.thing else {
                        continue;
                    };
                    assert!(
                        is_in_the_picture(&play, thing),
                        "day {day}: \"{}\" goes up about {thing:?}, which is not in the picture",
                        thought.hint
                    );
                    named += 1;
                    kinds.insert((thought.hint, thought.called));
                }
            }
        }
    }
    assert!(named > 5 && kinds.len() > 3, "{named} thoughts, {kinds:?}");
}
