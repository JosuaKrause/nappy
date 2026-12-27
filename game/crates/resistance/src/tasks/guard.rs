//! The robber who waits by a chalk mark: at the far end of its alley, so that reading the mark means standing between him
//! and the street with the way out behind her.

use super::REACH;
use super::alley::{self, Ends};
use base::{Random, Rect, Vec2, floats::clampf, floats::maxf, tuning, words};
use facts::{ChalkMarks, CityNow, EventId};
use ports::{AroundHer, Sight, Spawn, StartAsk, StartRule};
use rows::EventDef;

/// How far along an alley that leads through he stands, from the edge nearer the mark.
const THROUGH_THE_ALLEY: f64 = 2.0 / 3.0;
/// How far in from a courtyard's inner end he stands at the most, in px.
const IN_FROM_THE_INNER_END: f64 = 96.0;
/// How many places in from the inner end are drawn before the inner end itself is taken.
const DRAWS: usize = 24;

/// Sets the guard of the mark at `at` as the day begins. He stands nowhere he would notice her from at her door, nor
/// where he would reach her as she steps out. **No guard is better than one in a wall**, so there may be none.
pub(super) fn set_over_the_mark(
    marks: &ChalkMarks,
    at: Vec2,
    chance: &mut Random,
    around: &mut AroundHer<'_>,
) -> Option<EventId> {
    let city = around.on.ground.city()?;
    let robber = around.rows.mark_guard();
    let clear_of = [
        (city.map.doorstep_world_position(), robber.notice_within()),
        (
            city.map.stepping_out_position(),
            rows::event_rules::clearance_around_her(&robber),
        ),
    ];
    let edges = alley::edges_of_a_through_alley(city, at);
    let (kind, places) = match edges {
        Some(edges) => (
            "two-thirds in",
            two_thirds_through(city, at, edges, &robber),
        ),
        None => (
            "courtyard's inner end",
            alley::ends_from(city, marks, at).map_or_else(Vec::new, |ends| {
                near_the_inner_end(at, ends.far, &robber, chance)
            }),
        ),
    };
    let stands = places.into_iter().find(|&place| {
        clear_of
            .iter()
            .all(|&(from, within)| place.distance_to(from) > within)
            && is_ground_for_him(around, place)
    });
    let Some(place) = stands else {
        let line =
            format!("chalk mark unguarded: no walkable ground for the robber in {DRAWS} draws");
        around.trace.note("roll", line);
        return None;
    };
    let away = words::fixed(at.distance_to(place), 0);
    let line = format!("chalk mark guarded ({kind}): robber {away}px away");
    around.trace.note("roll", line);
    let facing = facts::unplanned_heading(&*around.on.ground, &robber, place);
    let asked = Spawn::at(&robber, place, facing);
    Some(around.events.spawn(&mut around.on, &asked))
}

/// The places along an alley that leads through, the best first: two thirds of the way, but never so near the mark that
/// she reads it within his reach, then on to the far end in quarters of a tile, then back.
fn two_thirds_through(city: CityNow<'_>, at: Vec2, edges: Ends, robber: &EventDef) -> Vec<Vec2> {
    let axis = (edges.far - edges.near).normalized();
    let length = edges.near.distance_to(edges.far);
    let lowest = (at - edges.near).dot(axis) + robber.core_within() + REACH;
    let highest = length - alley::tile_along(city, edges.far - axis, axis) * 0.5;
    let two_thirds =
        length * THROUGH_THE_ALLEY + alley::depth_of_the_mark(city, at, edges.near, axis);
    let wanted = clampf(maxf(two_thirds, lowest), lowest, maxf(highest, lowest));
    let step = tuning::TILE_SIZE as f64 * 0.25;
    let mut along = vec![wanted];
    let mut further = wanted + step;
    while further <= highest + 0.01 {
        along.push(further);
        further += step;
    }
    let mut nearer = wanted - step;
    while nearer >= lowest - 0.01 {
        along.push(nearer);
        nearer -= step;
    }
    along
        .into_iter()
        .map(|offset| edges.near + axis * offset)
        .collect()
}

/// The places in a courtyard, the best first: some way in from its inner end where he would still notice her at the mark,
/// drawn anew for each mark, and the inner end last. None where the courtyard is so shallow that he would reach her there.
/// **All the draws are taken before the first place is asked**, so that no refusal moves what the day draws next.
fn near_the_inner_end(
    at: Vec2,
    inner_end: Vec2,
    robber: &EventDef,
    chance: &mut Random,
) -> Vec<Vec2> {
    let span = at.distance_to(inner_end);
    if span < robber.core_within() + REACH {
        return Vec::new();
    }
    let toward_the_mark = (at - inner_end) / span;
    let room = clampf(
        span - (robber.notice_within() + REACH),
        0.0,
        IN_FROM_THE_INNER_END,
    );
    let mut places = Vec::new();
    if room > 0.0 {
        for _ in 0..DRAWS {
            places.push(inner_end + toward_the_mark * chance.randf_range(0.0, room));
        }
    }
    places.push(inner_end);
    places
}

fn is_ground_for_him(around: &AroundHer<'_>, place: Vec2) -> bool {
    let asked = StartAsk {
        her: Vec2::INF,
        drawing: Rect::default(),
        mover: None,
        in_sight: false,
    };
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    around
        .starts
        .allows(sight, &StartRule::CONTACT_GROUND, &asked, place)
}
