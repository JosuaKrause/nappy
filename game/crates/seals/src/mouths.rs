//! The first walk's side streets, sealed at their mouth so that she sees the seal from the junction she passes: a soft
//! pair on the two sidewalks, as near the box as each has room.

use crate::ground::{SealGround, axis_of, has_no_room_for, reaches_a_route};
use crate::pictures::{Candidate, Strength, candidate_named, offers};
use crate::place::{place, soft_body, soft_place};
use crate::sited::SitedSeal;
use crate::sites::stands_in_something;
use crate::ways::MOUTH_STEP;
use base::tuning::PLAYER_BODY_RADIUS;
use base::{Cell, Random, words};
use facts::map::street_network::Segment;
use facts::plan::placing::ends_at_its_corners;
use facts::{CityMap, EventPlan, TutorialRoute, WorldMap};
use rows::EventCatalogue;
use rows::tutorial_lessons::{SHUTS_HER_FIRST_SIDEWALK, SHUTS_HER_SIDEWALK};

/// The rows of the walk's own lessons, which a side street's mouth is not given.
const LESSON_ROWS: [&str; 2] = [SHUTS_HER_FIRST_SIDEWALK, SHUTS_HER_SIDEWALK];

/// Whether a picture may seal a side street's mouth: a soft one of no lesson, whose rows say nothing across the street.
fn seals_a_mouth(rows: &EventCatalogue, candidate: &Candidate) -> bool {
    let most = rows.lattice().nearest_far_lane_px();
    candidate.strength == Strength::Soft
        && !candidate.def_ids.iter().any(|id| {
            LESSON_ROWS.contains(id) || rows.by_id(id).is_some_and(|row| row.line_reach() > most)
        })
}

/// One mouth of a side street of the walk.
#[derive(Clone, Copy)]
pub(crate) struct Mouth<'a> {
    pub segment: &'a Segment,
    /// The mouth at the street's first end.
    pub at_a: bool,
    /// The id of the picture the walk names for it.
    pub named: Option<&'a str>,
}

/// The seal of one mouth of a side street: the named picture where it stands, else a drawn pair, the next one that has
/// room for both of its bodies, else what any row of them finds room for on each side.
pub(crate) fn seal_a_mouth(
    ground: SealGround<'_>,
    mouth: Mouth<'_>,
    pictures: &[Candidate],
    day: i64,
    draws: &mut Random,
    standing: &[EventPlan],
) -> Option<SitedSeal> {
    let Mouth {
        segment,
        at_a,
        named,
    } = mouth;
    let rows = ground.rows;
    let eligible: Vec<Candidate> = pictures
        .iter()
        .filter(|candidate| {
            offers(rows, candidate, day, false, false) && seals_a_mouth(rows, candidate)
        })
        .copied()
        .collect();
    let picked = if eligible.is_empty() {
        None
    } else {
        Some(draws.randi_range(0, eligible.len() as i64 - 1) as usize)
    };
    if let Some(named) = named.filter(|named| !named.is_empty())
        && let Some(sited) = seal_a_named_mouth(ground, segment, at_a, named, day)
    {
        return Some(sited);
    }
    let first = picked?;
    let mut ids: Vec<&str> = Vec::new();
    for step in 0..eligible.len() {
        let pair = eligible[(first + step) % eligible.len()];
        let rows_here = pair.rows_on(segment);
        let bodies: Vec<EventPlan> = rows_here
            .iter()
            .enumerate()
            .filter_map(|(side, id)| body_in_a_mouth(ground, segment, at_a, id, side, standing))
            .collect();
        if bodies.len() == rows_here.len() {
            return Some(SitedSeal::new(*segment, pair, bodies));
        }
        ids.extend_from_slice(pair.def_ids);
    }
    let mixed = (0..2)
        .filter_map(|side| {
            ids.iter()
                .find_map(|id| body_in_a_mouth(ground, segment, at_a, id, side, standing))
        })
        .collect();
    Some(SitedSeal::new(*segment, eligible[first], mixed))
}

/// The named picture at the mouth, where its field stays off the junction and nothing is in its way.
fn seal_a_named_mouth(
    ground: SealGround<'_>,
    segment: &Segment,
    at_a: bool,
    picture: &str,
    day: i64,
) -> Option<SitedSeal> {
    let city = ground.city;
    let map = city.map;
    let rows = ground.rows;
    let candidate = candidate_named(picture)
        .filter(|candidate| offers(rows, candidate, day, false, map.is_a_precinct(segment)))?;
    let mut field_reach = 0.0;
    for id in candidate.def_ids {
        let row = rows.by_id(id).expect("a picture's rows are rows");
        field_reach = base::floats::maxf(field_reach, row.heard_within());
    }
    let steps_in = tiles_in_from_the_box(
        map,
        segment,
        base::floats::maxf(field_reach, reach_of(ground, &candidate, segment)),
    );
    let mouth = segment.mouth_rect(at_a);
    let rect = segment.tile_rect();
    let (from, long) = if segment.is_horizontal() {
        (mouth.position.x, rect.size.x)
    } else {
        (mouth.position.y, rect.size.y)
    };
    let along = from + if at_a { steps_in } else { -steps_in };
    if steps_in >= long / 2 || stands_in_something(ground, segment, &candidate, along, &[]) {
        return None;
    }
    let bodies = place(rows, city, segment, &candidate, Some(along));
    if reaches_a_route(ground, &bodies) {
        return None;
    }
    let junction = if at_a { segment.a() } else { segment.b() };
    let box_tiles = map.rect_tiles(map.lattice().box_rect(junction));
    let is_along_the_field = |body: &EventPlan, tile: Cell| {
        let offset = city.tile_to_world(tile) - body.body_at();
        let along = if segment.is_horizontal() {
            offset.x()
        } else {
            offset.y()
        };
        along.abs() <= field_reach
    };
    if bodies
        .iter()
        .any(|body| box_tiles.iter().any(|&tile| is_along_the_field(body, tile)))
    {
        return None;
    }
    Some(SitedSeal::new(*segment, candidate, bodies))
}

/// How far along the street the widest body of the picture reaches, her own width more.
fn reach_of(ground: SealGround<'_>, candidate: &Candidate, segment: &Segment) -> f64 {
    let on_it = ground.city.tile_rect_to_world(segment.tile_rect()).center();
    let mut reach = 0.0;
    for id in candidate.def_ids {
        let row = ground.rows.by_id(id).expect("a picture's rows are rows");
        let there = row.on_the_street_at(on_it);
        reach = base::floats::maxf(
            reach,
            there.body().half_along_its_street(!segment.is_horizontal()),
        );
    }
    reach + PLAYER_BODY_RADIUS
}

/// The fewest tiles in from the box that something reaching `reach` px stays out of it.
fn tiles_in_from_the_box(map: &CityMap, segment: &Segment, reach: f64) -> i32 {
    let tile = map.lattice().sizes().tile();
    let along = if segment.is_horizontal() {
        tile.x
    } else {
        tile.y
    };
    let tiles = (reach / f64::from(along) - 0.5).ceil() as i32;
    tiles.max(0)
}

/// The body of one sidewalk nearest the mouth: stepped in until it ends inside the street, at its house's corner at the
/// latest, clear of what stands and of the routes; none once it would reach past the street's middle or its other end.
fn body_in_a_mouth(
    ground: SealGround<'_>,
    segment: &Segment,
    at_a: bool,
    id: &str,
    side: usize,
    standing: &[EventPlan],
) -> Option<EventPlan> {
    let city = ground.city;
    let street = city.tile_rect_to_world(segment.tile_rect());
    let from = if at_a { street.position } else { street.end() };
    let axis = axis_of(segment);
    let inward = if at_a { axis } else { -axis };
    let long = axis.dot(street.size).abs();
    let clear = PLAYER_BODY_RADIUS;
    let row = ground.rows.by_id(id).expect("a picture's rows are rows");
    let mut at = 0.0;
    while at < long {
        at += MOUTH_STEP;
        let along_px = (from + inward * at).dot(axis);
        if !ends_at_its_corners(
            city.map,
            row.body(),
            soft_place(city, segment, side, along_px),
        ) {
            continue;
        }
        let body = soft_body(ground.rows, city, segment, id, side, along_px);
        let around = body.shut_ground().bounds(0.0);
        let one = inward.dot(around.position - from);
        let other = inward.dot(around.end() - from);
        let starts = base::floats::minf(one, other);
        let stops = base::floats::maxf(one, other);
        if starts > long * 0.5 + PLAYER_BODY_RADIUS || stops > long - clear {
            return None;
        }
        if starts < clear || has_no_room_for(ground, &body, standing) {
            continue;
        }
        if !reaches_a_route(ground, std::slice::from_ref(&body)) {
            return Some(body);
        }
    }
    None
}

/// What the run's log says of the mouths the walk names a picture for where it does not stand.
pub fn named_mouth_notes(
    map: &CityMap,
    seals: &[EventPlan],
    tutorial: Option<&TutorialRoute>,
    day: i64,
) -> Vec<String> {
    let mut notes = Vec::new();
    let Some(tutorial) = tutorial else {
        return notes;
    };
    for (&(key, _), picture) in tutorial.named_mouths().iter() {
        let (Some(segment), Some(candidate)) =
            (map.street_network().by_key(key), candidate_named(picture))
        else {
            continue;
        };
        let stands = seals.iter().any(|plan| {
            plan.row_id() == candidate.def_ids[0]
                && segment
                    .tile_rect()
                    .has_cell(map.grid().tile_at(plan.body_at()))
        });
        if !stands {
            notes.push(format!(
                "day {day}'s tutorial: the {} is refused its tile at the mouth of street {}",
                candidate.id,
                words::street(segment.key())
            ));
        }
    }
    notes
}

#[cfg(test)]
mod tests;
