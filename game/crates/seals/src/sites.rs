//! Where on its street a seal stands, and which picture a street takes where the drawn one has no good place.
//!
//! **A picture is refused before it stands**: it may cover no tree's tile, no route's end, nobody's way in; where it has
//! no clear tile on the street, another picture is taken.

use crate::ground::{
    SealGround, cross_section, has_no_room_for, has_people, has_somebody_in_a_way_in,
    is_the_station_doors_street, reaches_a_tile, shuts_the_station_door,
};
use crate::pictures::{
    Candidate, FALLEN_TREE_SEAL_ID, Strength, candidate_named, candidates, is_a_fall,
    leaves_the_road_free, offers, pick,
};
use crate::place::{place, soft_place};
use crate::sited::SitedSeal;
use base::tuning::PLAYER_BODY_RADIUS;
use base::{Cell, OrderedSet, Random, StreetId, sort};
use facts::map::street_network::Segment;
use facts::plan::placing::ends_at_its_corners;
use facts::{EventPlan, WorldMap};
use rows::fixture::Kind as FixtureKind;

/// The street and what its offered pictures depend on.
#[derive(Clone, Copy)]
pub(crate) struct Street<'a> {
    pub segment: &'a Segment,
    pub day: i64,
    pub has_trees: bool,
    pub on_a_precinct: bool,
}

/// Whether `candidate` at `along` would stand in something: a tree, a corner, a way in, the station's door or, for one
/// that stands on its ground, what stands already.
pub(crate) fn stands_in_something(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    along: i32,
    region: &[EventPlan],
) -> bool {
    if cross_section(segment, Some(along))
        .iter()
        .any(|tile| ground.trees.has(tile))
    {
        return true;
    }
    if candidate.strength == Strength::Soft
        && would_pass_a_corner(ground, segment, candidate, along)
    {
        return true;
    }
    let is_at_the_station = is_the_station_doors_street(ground.city.map, segment);
    if candidate.strength == Strength::Hard
        && !is_at_the_station
        && !has_people(ground.rows, candidate.def_ids)
    {
        return false;
    }
    place(ground.rows, ground.city, segment, candidate, Some(along))
        .iter()
        .any(|body| {
            has_somebody_in_a_way_in(ground.city, segment, body)
                || is_at_the_station && shuts_the_station_door(ground.city, segment, body)
                || body.stands_on_its_ground() && has_no_room_for(ground, body, region)
        })
}

/// Whether a row of a soft pair, at `along`, would go on past its house's corner.
fn would_pass_a_corner(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    along: i32,
) -> bool {
    let middle = ground
        .city
        .tile_to_world(cross_section(segment, Some(along))[0]);
    let along_px = if segment.is_horizontal() {
        middle.x()
    } else {
        middle.y()
    };
    candidate
        .rows_on(segment)
        .iter()
        .enumerate()
        .any(|(side, id)| {
            let at = soft_place(ground.city, segment, side, along_px);
            let row = ground.rows.by_id(id).expect("a picture's rows are rows");
            !ends_at_its_corners(ground.city.map, row.body(), at)
        })
}

/// Whether `candidate` at `along`, on a street that holds a route's end, would cover a tile of a route, or of an end
/// where `end_cells_only`.
fn covers_the_walk(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    along: i32,
    end_cells_only: bool,
) -> bool {
    let ends = ground.walk.end_tiles();
    let holds_an_end = ground
        .city
        .map
        .rect_tiles(segment.tile_rect().grow(2))
        .iter()
        .any(|tile| ends.has(tile));
    if ends.is_empty() || !holds_an_end {
        return false;
    }
    let bodies = place(ground.rows, ground.city, segment, candidate, Some(along));
    reaches_a_tile(ground.city, &bodies, |tile: Cell| {
        if end_cells_only {
            ends.has(&tile)
        } else {
            ground.walk.carries_a_route(tile)
        }
    })
}

/// The tile of a street tree a tree may be felled from across `segment`, the one nearest its middle first. With
/// `over_the_walk` false nothing is asked of the routes.
fn pit_to_fell(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    keeps_the_main_road_open: bool,
    over_the_walk: bool,
    end_cells_only: bool,
) -> Option<Cell> {
    let center = ground.city.tile_rect_to_world(segment.tile_rect()).center();
    let pits =
        ground
            .city
            .map
            .fixtures()
            .nearest_first(FixtureKind::StreetTree, segment.key(), center);
    pits.into_iter().map(|pit| pit.tile()).find(|&tile| {
        let along = if segment.is_horizontal() {
            tile.x
        } else {
            tile.y
        };
        if keeps_the_main_road_open && covers_the_main_road(ground, segment, candidate, along) {
            return false;
        }
        !over_the_walk || !covers_the_walk(ground, segment, candidate, along, end_cells_only)
    })
}

pub(crate) fn covers_the_main_road(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    along: i32,
) -> bool {
    let map = ground.city.map;
    place(ground.rows, ground.city, segment, candidate, Some(along))
        .iter()
        .any(|body| map.main_road_has_any_of(&body.shut_ground().tiles_within(map.grid(), 0.0)))
}

/// Takes out of `lined` the streets whose every tree would fall on the main road.
pub(crate) fn leave_out_streets_whose_tree_falls_on_the_main_road(
    ground: SealGround<'_>,
    lined: &mut OrderedSet<StreetId>,
) {
    let fallen = candidate_named(FALLEN_TREE_SEAL_ID).expect("the fallen tree is a picture");
    let network = ground.city.map.street_network();
    let keys: Vec<StreetId> = lined.iter().copied().collect();
    for key in keys {
        let has_a_pit = network.by_key(key).is_some_and(|segment| {
            pit_to_fell(ground, segment, &fallen, true, false, false).is_some()
        });
        if !has_a_pit {
            lined.erase(&key);
        }
    }
}

/// The tile along the street the seal stands at, the nearest to its middle that is clear; and the pit its tree leaves
/// empty, for a fallen tree.
fn along_tile(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    keeps_the_main_road_open: bool,
    region: &[EventPlan],
) -> (i32, Option<Cell>) {
    let rect = segment.tile_rect();
    let (base, count) = if segment.is_horizontal() {
        (rect.position.x, rect.size.x)
    } else {
        (rect.position.y, rect.size.y)
    };
    let middle = base + count / 2;
    if candidate.id == FALLEN_TREE_SEAL_ID {
        let felled = |over_the_walk, end_cells_only| {
            pit_to_fell(
                ground,
                segment,
                candidate,
                keeps_the_main_road_open,
                over_the_walk,
                end_cells_only,
            )
        };
        let pit = felled(true, false)
            .or_else(|| felled(true, true))
            .or_else(|| felled(false, false));
        return match pit {
            Some(tile) if segment.is_horizontal() => (tile.x, pit),
            Some(tile) => (tile.y, pit),
            None => (middle, None),
        };
    }
    for end_cells_only in [false, true] {
        for step in 0..count {
            // The middle first, then a tile to one side and the other, farther out each turn.
            let offset = (step + 1) / 2 * if step % 2 == 1 { -1 } else { 1 };
            let along = middle + offset;
            if along < base || along >= base + count {
                continue;
            }
            if !stands_in_something(ground, segment, candidate, along, region)
                && !covers_the_walk(ground, segment, candidate, along, end_cells_only)
            {
                return (along, None);
            }
        }
    }
    (middle, None)
}

/// The seal of `candidate` on `segment` at its best tile, and the tree pit it leaves empty where it fells a tree.
pub fn seal_street(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    keeps_the_main_road_open: bool,
    region: &[EventPlan],
) -> (SitedSeal, Option<Cell>) {
    let (along, emptied) = along_tile(ground, segment, candidate, keeps_the_main_road_open, region);
    // A tile a route runs over is no place for it: it stands at the street's middle then.
    let along = Some(along).filter(|&along| {
        !ground
            .walk
            .walks_the_street(segment, Some(i64::from(along)))
    });
    let bodies = place(ground.rows, ground.city, segment, candidate, along);
    (SitedSeal::new(*segment, *candidate, bodies), emptied)
}

/// Whether the street has any tile where `candidate` stands in nothing and covers nothing of the walk.
pub(crate) fn has_a_site_clear_of_the_walk(
    ground: SealGround<'_>,
    segment: &Segment,
    candidate: &Candidate,
    keeps_the_main_road_open: bool,
    region: &[EventPlan],
    end_cells_only: bool,
) -> bool {
    if candidate.id == FALLEN_TREE_SEAL_ID {
        return pit_to_fell(
            ground,
            segment,
            candidate,
            keeps_the_main_road_open,
            true,
            end_cells_only,
        )
        .is_some();
    }
    let rect = segment.tile_rect();
    let (base, count) = if segment.is_horizontal() {
        (rect.position.x, rect.size.x)
    } else {
        (rect.position.y, rect.size.y)
    };
    (base..base + count).any(|along| {
        !stands_in_something(ground, segment, candidate, along, region)
            && !covers_the_walk(ground, segment, candidate, along, end_cells_only)
    })
}

/// The drawn picture, or where it has no clear tile the nearest of the others that has one; none where the walk leaves
/// none any.
pub(crate) fn picture_clear_of_the_walk(
    ground: SealGround<'_>,
    street: Street<'_>,
    candidate: Candidate,
    keeps_the_main_road_open: bool,
    region: &[EventPlan],
    keeps_the_road: bool,
) -> Option<Candidate> {
    let segment = street.segment;
    let may_have_no_site = !ground.walk.end_tiles().is_empty()
        || is_the_station_doors_street(ground.city.map, segment)
        || candidate.strength == Strength::Soft
        || has_people(ground.rows, candidate.def_ids);
    let has_a_site = |other: &Candidate, end_cells_only| {
        has_a_site_clear_of_the_walk(
            ground,
            segment,
            other,
            keeps_the_main_road_open,
            region,
            end_cells_only,
        )
    };
    if !may_have_no_site || has_a_site(&candidate, false) {
        return Some(candidate);
    }
    let mut others = others_offered(ground, street, candidate, keeps_the_road);
    if let Some(other) = others.iter().find(|other| has_a_site(other, false)) {
        return Some(*other);
    }
    others.insert(0, candidate);
    others.into_iter().find(|other| has_a_site(other, true))
}

/// The other pictures of the city the street is offered, those of the drawn one's strength first and the narrowest
/// first among them.
pub(crate) fn others_offered(
    ground: SealGround<'_>,
    street: Street<'_>,
    candidate: Candidate,
    keeps_the_road: bool,
) -> Vec<Candidate> {
    let rows = ground.rows;
    let mut pictures: Vec<(Candidate, f64)> = candidates()
        .iter()
        .filter(|other| {
            other.id != candidate.id
                && !is_a_fall(rows, other)
                && offers(
                    rows,
                    other,
                    street.day,
                    street.has_trees,
                    street.on_a_precinct,
                )
                && (!keeps_the_road || leaves_the_road_free(other))
        })
        .map(|other| (*other, widest_reach(ground, street.segment, other)))
        .collect();
    sort::sort_custom(&mut pictures, |a, b| {
        let kin_a = a.0.strength == candidate.strength;
        if kin_a != (b.0.strength == candidate.strength) {
            return kin_a;
        }
        a.1 < b.1
    });
    pictures.into_iter().map(|(other, _)| other).collect()
}

/// The hard pictures among `offered` that make no noise.
pub(crate) fn quiet_ones(ground: SealGround<'_>, offered: &[Candidate]) -> Vec<Candidate> {
    offered
        .iter()
        .filter(|other| {
            other.strength == Strength::Hard
                && other
                    .def_ids
                    .iter()
                    .all(|id| ground.rows.by_id(id).is_some_and(|row| !row.has_a_field()))
        })
        .copied()
        .collect()
}

/// The picture the next number of the day's stream would draw, with the stream left where it was.
pub(crate) fn what_the_next_number_draws(
    ground: SealGround<'_>,
    pictures: &[Candidate],
    street: Street<'_>,
    draws: &Random,
) -> Option<Candidate> {
    let mut next = draws.clone();
    pick(
        ground.rows,
        pictures,
        street.day,
        &mut next,
        street.has_trees,
        street.on_a_precinct,
    )
}

fn widest_reach(ground: SealGround<'_>, segment: &Segment, candidate: &Candidate) -> f64 {
    let mut widest = 0.0;
    for body in place(ground.rows, ground.city, segment, candidate, None) {
        widest = base::floats::maxf(widest, body.blocking_radius());
    }
    widest + PLAYER_BODY_RADIUS
}

#[cfg(test)]
mod tests;
