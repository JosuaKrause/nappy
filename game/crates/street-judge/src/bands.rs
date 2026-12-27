//! Whether a run of a street can be walked from one end to the other, past what costs her and past what stands.
//!
//! Replaces the shared questions of `src/events/model/street_rules/route_sidewalk_rule.gd`.

use crate::window::Window;
use base::floats::maxf;
use base::{Cell, CellRect, TileType, Vec2, tuning};
use facts::{BodyStance, CityNow, EventPlan, ShutGround, WorldMap, ground_of};
use rows::EventDef;

/// The reach the rows near a street are gathered by: the wider of what a row charges her for and what its body keeps her
/// off. A parked vehicle's body is no disc and is not in it: the plan counts its rectangle beside it.
pub(crate) fn lane_reach_of(row: &EventDef) -> f64 {
    if row.obstructs_within() <= 0.0 {
        return row.line_reach();
    }
    let body = if row.body().stands_on_its_ground() {
        0.0
    } else {
        row.obstructs_within() + tuning::PLAYER_BODY_RADIUS
    };
    maxf(row.line_reach(), body)
}

/// The ground `plan`'s body keeps her off, where it stands on its street; none for one with no body.
pub(crate) fn body_of(city: CityNow<'_>, plan: &EventPlan) -> Option<ShutGround> {
    (plan.obstructs_within() > 0.0).then(|| {
        let at = BodyStance::of_plan(&city, plan).center();
        ground_of(&city, plan, at, plan.obstructs_within())
    })
}

/// Whether one of `bodies` keeps her off `at`, her own body beside it counted.
fn a_body_takes(at: Vec2, bodies: &[ShutGround]) -> bool {
    bodies
        .iter()
        .any(|body| body.is_within(at, tuning::PLAYER_BODY_RADIUS))
}

/// Whether a tile between two junctions is road a line may not cross there. The tile's own type decides beside its place
/// across the street: a street a calm zone took in is grass, and a precinct is paving from front to front.
pub(crate) fn is_a_carriageway_tile(city: CityNow<'_>, tile: Cell, horizontal: bool) -> bool {
    let street = city.map.lattice().streets(!horizontal);
    let across = if horizontal { tile.y } else { tile.x };
    street.is_road(street.offset_at(i64::from(across)))
        && matches!(city.tile_at(tile), TileType::Road | TileType::Crossing)
}

fn along(tile: Cell, horizontal: bool) -> i32 {
    if horizontal { tile.x } else { tile.y }
}

/// Whether `rows` and `bodies` between them leave no walk from one end of `rect` to the other.
pub(crate) fn closes_the_run(
    city: CityNow<'_>,
    rect: CellRect,
    horizontal: bool,
    rows: &[&EventPlan],
    bodies: &[ShutGround],
) -> bool {
    let mut free = Window::over(rect);
    for tile in rect.cells() {
        if !city.is_open(tile) || is_a_carriageway_tile(city, tile, horizontal) {
            continue;
        }
        let at = city.tile_to_world(tile);
        let is_taken =
            a_body_takes(at, bodies) || rows.iter().any(|plan| plan.denies(at, plan.line_reach()));
        if !is_taken {
            free.put(tile, 1);
        }
    }
    let first = along(rect.position, horizontal);
    let last = along(rect.end(), horizontal) - 1;
    !is_walked(&free, rect, horizontal, (first, last))
}

/// Whether `bodies` leave no lane of a sidewalk's band anywhere along it, whatever they cost. The walk joins the band's own
/// open ends and not its corners, since a street may be built over at one end for the whole run; a band with no sidewalk
/// left has nothing to close.
pub(crate) fn closes_a_sidewalk_band(
    city: CityNow<'_>,
    band: CellRect,
    horizontal: bool,
    bodies: &[ShutGround],
) -> bool {
    let mut free = Window::over(band);
    let mut ends: Option<(i32, i32)> = None;
    for tile in band.cells() {
        if city.tile_at(tile) != TileType::Sidewalk {
            continue;
        }
        let at = along(tile, horizontal);
        ends = Some(ends.map_or((at, at), |(first, last)| (first.min(at), last.max(at))));
        if !city.today.is_closed(tile) && !a_body_takes(city.tile_to_world(tile), bodies) {
            free.put(tile, 1);
        }
    }
    ends.is_some_and(|ends| !is_walked(&free, band, horizontal, ends))
}

/// Whether the free tiles join the first column to the last.
fn is_walked(free: &Window, rect: CellRect, horizontal: bool, (first, last): (i32, i32)) -> bool {
    let starts = rect
        .cells()
        .filter(|tile| along(*tile, horizontal) == first);
    free.joined_to(starts)
        .tiles()
        .iter()
        .any(|tile| along(*tile, horizontal) == last)
}

#[cfg(test)]
mod tests;
