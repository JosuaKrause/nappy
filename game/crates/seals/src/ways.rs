//! A seal kept out of the ways in: moved along its street, hung under a house's window, or another picture in its
//! place.

use crate::ground::{
    SealGround, axis_of, has_no_room_for, has_somebody_in_a_way_in, is_the_station_doors_street,
    reaches_a_route, shuts_the_station_door, tile_along,
};
use crate::pictures::{Candidate, FALLEN_TREE_SEAL_ID, Strength};
use crate::sited::SitedSeal;
use crate::sites::{has_a_site_clear_of_the_walk, seal_street};
use base::tuning::PLAYER_BODY_RADIUS;
use base::{Cell, FrontPlaces, Vec2};
use facts::map::street_network::Segment;
use facts::plan::barriers::{mouths_onto, shuts_a_way_in};
use facts::{BodyStance, EventPlan, WorldMap};

/// The step a body is moved by along its street.
pub(crate) const MOUTH_STEP: f64 = 8.0;

/// How far from a front's middle a window may be for a chute to hang from it.
const TO_A_WINDOW: f64 = 96.0;

/// Whether `body` may stand on `segment` as moved: clear of both ends, of the half of the street past each mouth in
/// `mouths` (true: the first end), of what stands, of every way in and of the routes.
pub(crate) fn may_stand_moved(
    ground: SealGround<'_>,
    segment: &Segment,
    body: &EventPlan,
    standing: &[EventPlan],
    mouths: &[bool],
) -> bool {
    let city = ground.city;
    let street = city.tile_rect_to_world(segment.tile_rect());
    let around = body.shut_ground().bounds(0.0);
    let axis = axis_of(segment);
    let from_a = axis.dot(around.position - street.position);
    let from_b = axis.dot(street.end() - around.end());
    if base::floats::minf(from_a, from_b) < PLAYER_BODY_RADIUS {
        return false;
    }
    let past_the_middle = axis.dot(street.size) * 0.5 + PLAYER_BODY_RADIUS;
    if mouths
        .iter()
        .any(|&at_a| (if at_a { from_a } else { from_b }) > past_the_middle)
    {
        return false;
    }
    if has_no_room_for(ground, body, standing)
        || has_somebody_in_a_way_in(city, segment, body)
        || is_the_station_doors_street(city.map, segment)
            && shuts_the_station_door(city, segment, body)
    {
        return false;
    }
    !reaches_a_route(ground, std::slice::from_ref(body))
}

/// The body set where `at` says, facing up the screen: at the house above it.
fn turned_to_the_house(body: &EventPlan, at: Vec2) -> EventPlan {
    let mut turned = EventPlan::new(body.row(), at, &[]);
    turned.face(Vec2::UP);
    turned
}

/// Moves each body that hangs from a window under the nearest window it may stand under.
pub(crate) fn hang_the_chutes(
    ground: SealGround<'_>,
    sited: &mut SitedSeal,
    windows: &FrontPlaces,
    standing: &[EventPlan],
    mouths: &[bool],
) {
    let segment = sited.segment;
    for body in &mut sited.bodies {
        if body.row().body().fills_as().is_empty() {
            continue;
        }
        let turned = turned_to_the_house(body, body.placed_at());
        let stance = BodyStance::of_plan(&ground.city, &turned);
        if !stance
            .filling_picture()
            .is_some_and(|picture| picture.hangs_from_a_window())
        {
            continue;
        }
        let foot = Vec2::new(stance.center().x(), stance.footprint().position.y());
        for x in windows.near(foot, TO_A_WINDOW) {
            let below = turned_to_the_house(body, body.placed_at() + Vec2::new(x - foot.x(), 0.0));
            if may_stand_moved(ground, &segment, &below, standing, mouths) {
                *body = below;
                break;
            }
        }
    }
}

/// Whether the seal leaves every way in open: one whose bodies loop along the ground may be moved to do so.
pub(crate) fn leaves_the_ways_in_open(
    ground: SealGround<'_>,
    sited: &mut SitedSeal,
    house_doors: Option<&FrontPlaces>,
    standing: &[EventPlan],
) -> bool {
    !sited
        .bodies
        .iter()
        .any(|body| !body.row().body().loops_as().is_empty())
        || is_moved_off_the_ways_in(ground, sited, house_doors, standing)
}

/// Moves the seal's bodies together along the street to the first place that shuts no way in and says so; where every
/// place with room shuts one, they are left at the first with room.
fn is_moved_off_the_ways_in(
    ground: SealGround<'_>,
    sited: &mut SitedSeal,
    house_doors: Option<&FrontPlaces>,
    standing: &[EventPlan],
) -> bool {
    let segment = sited.segment;
    let city = ground.city;
    let mouths = mouths_onto(city, &segment);
    let mut with_room: Vec<EventPlan> = Vec::new();
    let mut is_open = false;
    let Some(first) = sited.bodies.first() else {
        return false;
    };
    for by in steps_along(ground, &segment, first) {
        let moved: Vec<EventPlan> = if by == Vec2::ZERO {
            sited.bodies.clone()
        } else {
            sited
                .bodies
                .iter()
                .map(|body| EventPlan::new(body.row(), body.placed_at() + by, &[]))
                .collect()
        };
        if moved.iter().any(|body| {
            let along = i64::from(tile_along(city, &segment, body));
            ground.walk.walks_the_street(&segment, Some(along))
                || !may_stand_moved(ground, &segment, body, standing, &[])
        }) {
            continue;
        }
        is_open = !moved
            .iter()
            .any(|body| shuts_a_way_in(city, &segment, body, house_doors, &mouths));
        if is_open || with_room.is_empty() {
            with_room = moved;
        }
        if is_open {
            break;
        }
    }
    for (body, moved) in sited.bodies.iter_mut().zip(with_room) {
        *body = moved;
    }
    is_open
}

/// The moves to try, the shortest first and back before forth, as far as the street has room.
fn steps_along(ground: SealGround<'_>, segment: &Segment, body: &EventPlan) -> Vec<Vec2> {
    let street = ground.city.tile_rect_to_world(segment.tile_rect());
    let around = body.shut_ground().bounds(0.0);
    let axis = axis_of(segment);
    let back = axis.dot(around.position - street.position);
    let forth = axis.dot(street.end() - around.end());
    let mut found = vec![Vec2::ZERO];
    let steps = (base::floats::maxf(back, forth) / MOUTH_STEP).floor() as i64;
    for step in 1..=steps {
        let by = step as f64 * MOUTH_STEP;
        if by <= back {
            found.push(-axis * by);
        }
        if by <= forth {
            found.push(axis * by);
        }
    }
    found
}

/// What a picture put in another's place is held to.
#[derive(Clone, Copy)]
pub(crate) struct Around<'a> {
    pub keeps_the_main_road_open: bool,
    pub house_doors: Option<&'a FrontPlaces>,
    /// The bodies of the region's walls and doors.
    pub region: &'a [EventPlan],
}

/// What the day seals a street with whose first seal shuts a way in: a hard picture that does not or can be moved off
/// it, else a soft one, else the best with room. None where nothing has room.
pub(crate) fn in_its_place(
    ground: SealGround<'_>,
    sited: SitedSeal,
    has_room: bool,
    in_turn: &[Candidate],
    around: Around<'_>,
    emptied: &mut Vec<Cell>,
) -> Option<SitedSeal> {
    let Around {
        keeps_the_main_road_open,
        house_doors,
        region,
    } = around;
    let segment = sited.segment;
    let tried = sited.candidate.id;
    let mouths = mouths_onto(ground.city, &segment);
    let mut before_a_way_in = has_room.then_some(sited);
    let mut emptied_before_it = None;
    for strength in [Strength::Hard, Strength::Soft] {
        for other in in_turn {
            if other.id == tried
                || other.strength != strength
                || !has_a_site_clear_of_the_walk(
                    ground,
                    &segment,
                    other,
                    keeps_the_main_road_open,
                    region,
                    false,
                )
            {
                continue;
            }
            let (mut instead, emptied_by_it) =
                seal_street(ground, &segment, other, keeps_the_main_road_open, region);
            if strength == Strength::Soft
                || !instead
                    .bodies
                    .iter()
                    .any(|body| shuts_a_way_in(ground.city, &segment, body, house_doors, &mouths))
                || other.id != FALLEN_TREE_SEAL_ID
                    && is_moved_off_the_ways_in(ground, &mut instead, house_doors, region)
            {
                emptied.extend(emptied_by_it);
                return Some(instead);
            }
            if before_a_way_in.is_none() {
                before_a_way_in = Some(instead);
                emptied_before_it = emptied_by_it;
            }
        }
        if before_a_way_in.is_some() {
            break;
        }
    }
    emptied.extend(emptied_before_it);
    before_a_way_in
}

#[cfg(test)]
mod tests;
