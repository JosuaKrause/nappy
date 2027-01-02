//! What a seal is judged against: the day's ground, its routes and what already stands.

use base::tuning::PLAYER_BODY_RADIUS;
use base::{Cell, CellRect, OrderedSet, Rect, Vec2};
use facts::map::street_network::Segment;
use facts::plan::barriers::mouths_onto;
use facts::{BodyStance, CityMap, CityNow, DayWalk, EventPlan, WorldMap};
use rows::sidewalk_filling::{Place, SidewalkFilling};
use rows::{DaySpec, EventCatalogue};

/// The day's ground as a seal is judged against it, lent for one call.
#[derive(Clone, Copy)]
pub struct SealGround<'a> {
    pub rows: &'a EventCatalogue,
    pub city: CityNow<'a>,
    /// The day's routes.
    pub walk: &'a DayWalk,
    /// The tiles a fixture refuses: the pits of the street trees among them.
    pub trees: &'a OrderedSet<Cell>,
}

/// Whether the day may seal `segment` at all: a street off the routes that is there, is not the one she steps out on and,
/// unless the day seals it too, is not the main road.
pub fn may_seal(map: &CityMap, spec: &DaySpec, walk: &DayWalk, segment: &Segment) -> bool {
    !walk.walks_the_street(segment, None)
        && map.has_street(segment.key())
        && may_seal_a_mouth(map, spec, walk, segment)
}

/// Whether the day may seal the mouth of `segment` the first walk names, which may be a dead end and no street of the city.
pub(crate) fn may_seal_a_mouth(
    map: &CityMap,
    spec: &DaySpec,
    walk: &DayWalk,
    segment: &Segment,
) -> bool {
    walk.street_it_starts_in() != Some(segment.key())
        && (spec.seals_off_the_main_road() || !map.is_main_road_segment(segment))
}

/// The tiles across `segment`, at its middle or at the tile `along` it.
pub(crate) fn cross_section(segment: &Segment, along: Option<i32>) -> Vec<Cell> {
    let rect = segment.tile_rect();
    if segment.is_horizontal() {
        let x = along.unwrap_or(rect.position.x + rect.size.x / 2);
        (0..rect.size.y)
            .map(|row| Cell::new(x, rect.position.y + row))
            .collect()
    } else {
        let y = along.unwrap_or(rect.position.y + rect.size.y / 2);
        (0..rect.size.x)
            .map(|column| Cell::new(rect.position.x + column, y))
            .collect()
    }
}

/// The tile along its street that `plan` is placed on.
pub(crate) fn tile_along(city: CityNow<'_>, segment: &Segment, plan: &EventPlan) -> i32 {
    let tile = city.world_to_tile(plan.placed_at());
    if segment.is_horizontal() {
        tile.x
    } else {
        tile.y
    }
}

/// The way along `segment`, from its first end.
pub(crate) fn axis_of(segment: &Segment) -> Vec2 {
    if segment.is_horizontal() {
        Vec2::RIGHT
    } else {
        Vec2::DOWN
    }
}

/// Whether the ground of one of `bodies`, taken her own width wider, covers a tile `counts` says yes to.
pub(crate) fn reaches_a_tile(
    city: CityNow<'_>,
    bodies: &[EventPlan],
    counts: impl Fn(Cell) -> bool,
) -> bool {
    bodies.iter().any(|body| {
        body.shut_ground()
            .tiles_within(city.map.grid(), PLAYER_BODY_RADIUS)
            .into_iter()
            .any(&counts)
    })
}

/// Whether one of `bodies` covers a tile a route runs over.
pub(crate) fn reaches_a_route(ground: SealGround<'_>, bodies: &[EventPlan]) -> bool {
    reaches_a_tile(ground.city, bodies, |tile| {
        ground.walk.carries_a_route(tile)
    })
}

/// Whether `body` cannot stand where it is: on a fixture's tile, pit or foot, with no house front to lean on where it
/// needs one, or on what stands already.
pub(crate) fn has_no_room_for(
    ground: SealGround<'_>,
    body: &EventPlan,
    standing: &[EventPlan],
) -> bool {
    let city = ground.city;
    if ground.trees.has(&city.world_to_tile(body.placed_at()))
        || has_no_front_to_lean_on(city, body)
    {
        return true;
    }
    if city
        .map
        .fixtures()
        .has_a_pit_under(body.shut_ground().bounds(0.0))
        || city
            .map
            .fixtures()
            .has_a_foot_under(&BodyStance::of_plan(&city, body).pieces())
    {
        return true;
    }
    standing.iter().any(|other| body.shares_ground_with(other))
}

/// Whether `body` fills a sidewalk in a way its place does not take, or leans on a house front that is not there.
fn has_no_front_to_lean_on(city: CityNow<'_>, body: &EventPlan) -> bool {
    let thing = body.row().body().fills_as();
    if thing.is_empty() {
        return false;
    }
    let stance = BodyStance::of_plan(&city, body);
    let place = stance.sidewalk_place();
    if !SidewalkFilling::of(thing).stands_at(place) {
        return true;
    }
    if !stance
        .filling_picture()
        .is_some_and(|picture| picture.leans_on_a_front())
    {
        return false;
    }
    let ground = stance.footprint();
    let behind = match place {
        Place::Left => Rect {
            position: ground.position + Vec2::new(-1.0, 0.0),
            size: Vec2::new(1.0, ground.size.y()),
        },
        Place::Right => Rect {
            position: Vec2::new(ground.end().x(), ground.position.y()),
            size: Vec2::new(1.0, ground.size.y()),
        },
        Place::Upper | Place::Lower => Rect {
            position: ground.position + Vec2::new(0.0, -1.0),
            size: Vec2::new(ground.size.x(), 1.0),
        },
    };
    let first = city.world_to_tile(behind.position);
    let last = city.world_to_tile(behind.end() - Vec2::new(0.5, 0.5));
    (first.x..=last.x).any(|x| {
        (first.y..=last.y).any(|y| city.tile_at(Cell::new(x, y)) != base::TileType::Building)
    })
}

/// Whether the row has people standing beside what it is.
pub(crate) fn has_people(rows: &EventCatalogue, ids: &[&str]) -> bool {
    ids.iter().any(|id| {
        rows.by_id(id)
            .is_some_and(|row| !row.body().people_beside().is_empty())
    })
}

/// Whether the people beside `body` stand in a way in, leaving her no way through it.
pub(crate) fn has_somebody_in_a_way_in(
    city: CityNow<'_>,
    segment: &Segment,
    body: &EventPlan,
) -> bool {
    if body.row().body().people_beside().is_empty() {
        return false;
    }
    let mut ways: Vec<CellRect> = mouths_onto(city, segment)
        .into_iter()
        .filter_map(|mouth| {
            let first = *mouth.first()?;
            let last = *mouth.last()?;
            Some(CellRect::at(first, last - first + Cell::ONE))
        })
        .collect();
    if is_the_station_doors_street(city.map, segment) {
        ways.push(city.map.power_station_door_tiles());
    }
    let axis = axis_of(segment);
    let ground = body.body_ground();
    ways.into_iter().any(|way| {
        let strip = city.tile_rect_to_world(way);
        ground.widest_way_through(strip, axis)
            < base::floats::minf(PLAYER_BODY_RADIUS * 2.0, axis.dot(strip.size))
    })
}

pub(crate) fn is_the_station_doors_street(map: &CityMap, segment: &Segment) -> bool {
    map.power_station_door_street()
        .is_some_and(|street| street.key() == segment.key())
}

/// Whether `body`, which shuts a rectangle, shuts the power station's door: it goes past its street's end, or every
/// tile of the door is within her reach of it.
pub(crate) fn shuts_the_station_door(
    city: CityNow<'_>,
    segment: &Segment,
    body: &EventPlan,
) -> bool {
    if !body.shuts_a_rectangle() {
        return false;
    }
    let ground = body.shut_ground();
    let around = ground.bounds(0.0);
    let street = city.tile_rect_to_world(segment.tile_rect());
    if around.position.x() < street.position.x() || around.end().x() > street.end().x() {
        return true;
    }
    city.map
        .rect_tiles(city.map.power_station_door_tiles())
        .into_iter()
        .all(|tile| ground.is_within(city.tile_to_world(tile), PLAYER_BODY_RADIUS))
}

#[cfg(test)]
mod tests;
