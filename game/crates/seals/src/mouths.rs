//! The first walk's side streets, sealed at their mouth so that she sees the seal from the junction she passes: a soft
//! pair on the two sidewalks, as near the box as each has room, or a hard picture from house to house where the walk asks
//! for one.

use crate::ground::{SealGround, axis_of, has_no_room_for, reaches_a_route};
use crate::pictures::{Candidate, FALLEN_TREE_SEAL_ID, Strength, candidate_named, offers};
use crate::place::{place, soft_body, soft_place};
use crate::sited::SitedSeal;
use crate::sites::{covers_the_main_road, stands_in_something};
use crate::ways::MOUTH_STEP;
use base::tuning::PLAYER_BODY_RADIUS;
use base::{Cell, Random, words};
use facts::map::street_network::Segment;
use facts::plan::placing::ends_at_its_corners;
use facts::{CityMap, EventPlan, TutorialRoute, WorldMap};
use rows::EventCatalogue;
use rows::fixture::Kind as FixtureKind;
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
            .filter_map(|(side, id)| body_in_a_mouth(ground, mouth, id, side, standing))
            .collect();
        if bodies.len() == rows_here.len() {
            return Some(SitedSeal::new(*segment, pair, bodies));
        }
        ids.extend_from_slice(pair.def_ids);
    }
    let mixed = (0..2)
        .filter_map(|side| {
            ids.iter()
                .find_map(|id| body_in_a_mouth(ground, mouth, id, side, standing))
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

/// What shuts a mouth from house to house: the first of the pictures `ids` that has room in the half of the street nearest
/// the mouth, as near the mouth as it has; where none has any there, the first on the rest of the street. A tree falls where
/// one of the street's own stands, and the pit it leaves empty is given beside it. None where no picture has room anywhere.
pub(crate) fn seal_across(
    ground: SealGround<'_>,
    mouth: Mouth<'_>,
    ids: &[&str],
    day: i64,
    standing: &[EventPlan],
) -> Option<(SitedSeal, Option<Cell>)> {
    let Mouth { segment, at_a, .. } = mouth;
    let map = ground.city.map;
    let rect = segment.tile_rect();
    let along_of = |tile: Cell| {
        if segment.is_horizontal() {
            tile.x
        } else {
            tile.y
        }
    };
    let long = along_of(rect.size);
    let (first, last) = (along_of(rect.position), along_of(rect.end()) - 1);
    let steps_in_to = |along: i32| if at_a { along - first } else { last - along };
    let junction = if at_a { segment.a() } else { segment.b() };
    let middle = map
        .grid()
        .rect_of(map.lattice().box_rect(junction))
        .center();
    let pits = map
        .fixtures()
        .nearest_first(FixtureKind::StreetTree, segment.key(), middle);
    let offered = ids
        .iter()
        .filter_map(|id| candidate_named(id))
        .filter(|candidate| {
            let on_a_precinct = map.is_a_precinct(segment);
            offers(ground.rows, candidate, day, !pits.is_empty(), on_a_precinct)
        });
    // Clear of the junctions at both ends of the street by her own width, and of the routes. Asked of the ground it lies on:
    // the disc a felled tree is judged by elsewhere is as wide as the street.
    let street = ground.city.tile_rect_to_world(rect);
    let axis = axis_of(segment);
    let is_clear = |body: &EventPlan| {
        let lies_on = body.body_ground();
        let around = lies_on.bounds(0.0);
        let near_it = lies_on.tiles_within(map.grid(), PLAYER_BODY_RADIUS);
        axis.dot(around.position - street.position) >= PLAYER_BODY_RADIUS
            && axis.dot(street.end() - around.end()) >= PLAYER_BODY_RADIUS
            && !near_it
                .into_iter()
                .any(|tile| ground.walk.carries_a_route(tile))
    };
    // Each picture with the places it may take, the one nearest the mouth first: where along the street, and which tree's pit.
    let offered: Vec<(Candidate, Vec<(i32, Option<Cell>)>)> = offered
        .map(|candidate| {
            let places = if candidate.id == FALLEN_TREE_SEAL_ID {
                let of = |pit: Cell| (along_of(pit), Some(pit));
                pits.iter().map(|pit| of(pit.tile())).collect()
            } else {
                let of = |steps_in: i32| (steps_in_to(steps_in + first) + first, None);
                (0..long).map(of).collect()
            };
            (candidate, places)
        })
        .collect();
    for (is_near, takes_any_foot) in [(true, false), (true, true), (false, false), (false, true)] {
        for (candidate, places) in &offered {
            for &(along, pit) in places
                .iter()
                .filter(|(along, _)| (steps_in_to(*along) < long / 2) == is_near)
            {
                if pit.is_none() && stands_in_something(ground, segment, candidate, along, &[])
                    || covers_the_main_road(ground, segment, candidate, along)
                {
                    continue;
                }
                let bodies = place(ground.rows, ground.city, segment, candidate, Some(along));
                // A tree lies in the pit it stood in, which has no room for anything else. A lamp may stand in what shuts
                // the street only where it would else stay open so near the corner.
                let has_room = |body: &EventPlan| {
                    if pit.is_some() || takes_any_foot {
                        !standing.iter().any(|other| body.shares_ground_with(other))
                    } else {
                        !has_no_room_for(ground, body, standing)
                    }
                };
                if bodies.iter().all(|body| is_clear(body) && has_room(body)) {
                    return Some((SitedSeal::new(*segment, *candidate, bodies), pit));
                }
            }
        }
    }
    None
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
    mouth: Mouth<'_>,
    id: &str,
    side: usize,
    standing: &[EventPlan],
) -> Option<EventPlan> {
    let Mouth { segment, at_a, .. } = mouth;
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

/// What the run's log says of the mouths the walk names pictures for where none of them stands.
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
    let named = tutorial.named_mouths().iter();
    let named = named.map(|((key, _), picture)| (*key, vec![picture.as_str()]));
    let across = tutorial.shut_across().iter();
    for (key, pictures) in named.chain(across.map(|((key, _), ids)| (*key, ids.to_vec()))) {
        let candidates: Vec<Candidate> = pictures.into_iter().filter_map(candidate_named).collect();
        let Some(segment) = map.street_network().by_key(key) else {
            continue;
        };
        let stands = seals.iter().any(|plan| {
            candidates
                .iter()
                .any(|candidate| plan.row_id() == candidate.def_ids[0])
                && segment
                    .tile_rect()
                    .has_cell(map.grid().tile_at(plan.body_at()))
        });
        if !stands && !candidates.is_empty() {
            let ids: Vec<&str> = candidates.iter().map(|candidate| candidate.id).collect();
            notes.push(format!(
                "day {day}'s tutorial: the {} is refused its tile at the mouth of street {}",
                ids.join(" or "),
                words::street(segment.key())
            ));
        }
    }
    notes
}

#[cfg(test)]
mod tests;
