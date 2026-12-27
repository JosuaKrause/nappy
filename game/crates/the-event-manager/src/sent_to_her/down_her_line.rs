//! Where a thing warned of first is created, just out of her sight on the way she walks, and the route it comes by: down
//! her line, down her heading, or in its lane of the road. The place chosen as its badge goes up is kept, and only moves
//! out along the line with her.
//!
//! Replaces the places of `src/events/simulation/pending_warning.gd`; its clock and its badge are
//! [`ports::WarningBoard`]'s, and the road to a stop is [`ports::roads_to_a_stop`].

use base::{Cell, Rect, StreetSection, TileGrid, Vec2, floats, her_numbers, offscreen, tuning};
use facts::{CityMap, WorldMap};
use ports::{AroundHer, InView, SeenGround, Sight, StartAsk, StartRule};
use rows::EventDef;

#[cfg(test)]
mod tests;

const TILE: f64 = tuning::TILE_SIZE as f64;

/// The three axes a place down a line is reckoned in.
#[derive(Clone, Copy, Debug)]
pub(super) struct Lane {
    /// A point of the lane's middle.
    pub at: Vec2,
    /// The way it drives, along one axis.
    pub going: Vec2,
    /// Between which two places along that axis it may be created.
    pub low: f64,
    pub high: f64,
}

/// How far her view can come while the row's badge is up, running and led by the camera.
pub(super) fn reach_during_the_badge(row: &EventDef) -> f64 {
    let up = tuning::CAMERA_LOOK_AHEAD_UP;
    let across = her_numbers::lead_for(Vec2::RIGHT, up).x() * 2.0;
    let up_and_down =
        her_numbers::lead_for(Vec2::DOWN, up).y() - her_numbers::lead_for(Vec2::UP, up).y();
    tuning::RUN_SPEED * row.warned_for() + floats::maxf(across, up_and_down)
}

/// How much more of that a long run adds, going either way along `direction`.
pub(super) fn growth_during_the_badge(direction: Vec2) -> f64 {
    floats::maxf(
        her_numbers::furthest_for(direction).dot(direction).abs(),
        her_numbers::furthest_for(-direction).dot(direction).abs(),
    )
}

pub(super) fn reach_with_the_growth(row: &EventDef) -> f64 {
    reach_during_the_badge(row) + growth_during_the_badge(Vec2::RIGHT)
}

/// The place of a thing that comes down her line on foot: on her own side of the street wherever there is one, the
/// nearest line to hers first, and aside only where her side has no ground at all.
pub(super) fn down_her_line(
    row: &EventDef,
    her: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let city = around.on.ground.city()?;
    let map = city.map;
    let asked = asked_of(row, her, around);
    let ahead = just_out_of_sight(&asked, direction, around);
    let across = Vec2::new(-direction.y(), direction.x());
    let street = map
        .lattice()
        .streets(direction.y().abs() > direction.x().abs());
    let mut lines = vec![0.0];
    for step in 1..=map.lattice().widest_street() {
        for side in [1.0, -1.0] {
            lines.push(side * tiles_on(map.grid(), ahead, across * side, step));
        }
    }
    let mut aside = None;
    let mut her_side_is_shut = false;
    for further in 0..=further_tiles(map) {
        let level = ahead + direction * tiles_on(map.grid(), ahead, direction, further);
        let mut line = 0;
        while let Some(off) = lines.get(line) {
            let at = level + across * *off;
            if !may_start_on(row, at, around) || !allows(StartRule::OutOfSight, &asked, at, around)
            {
                line += 1;
                continue;
            }
            if is_on_her_side(street, at, her, direction, around) {
                if comes_from(row, &asked, at, direction, around) {
                    return Some(at);
                }
                her_side_is_shut = true;
            } else if aside.is_none()
                && !her_side_is_shut
                && comes_from(row, &asked, at, direction, around)
            {
                aside = Some(at);
            }
            lines.remove(line);
        }
        if lines.is_empty() {
            break;
        }
    }
    aside.filter(|_| !her_side_is_shut)
}

/// The place of one that comes for her: straight down her heading, wherever it can stand and has a way to her.
pub(super) fn down_her_heading(
    row: &EventDef,
    her: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let asked = asked_of(row, her, around);
    let ahead = just_out_of_sight(&asked, direction, around);
    first_start(row, &asked, ahead, direction, 0.0, around).filter(|at| {
        around
            .starts
            .comes_to_her(sight(around), &asked, *at, -direction)
            && has_a_start_wherever_she_goes(row, &asked, *at, direction, around)
    })
}

/// The place chosen for her at `warned_at`, asked again with her at `her`: on the same line, out of her sight from where
/// she is by now. `None` where the line is shut between them.
pub(super) fn further_along_the_line(
    row: &EventDef,
    chosen: Vec2,
    warned_at: Vec2,
    her: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let asked = asked_of(row, her, around);
    let level = chosen + direction * (her - chosen).dot(direction);
    let ahead = level + direction * out_of_sight_along(&asked, level, direction, around);
    let to_there = (chosen - ahead).dot(direction);
    let at = first_start(row, &asked, ahead, direction, to_there, around)?;
    let gone_back = floats::clampf(
        (warned_at - her).dot(direction),
        0.0,
        (at - level).dot(direction),
    );
    is_open_way(row, at, level + direction * gone_back, around).then_some(at)
}

/// The place in its lane out of her sight, on the side it comes from.
pub(super) fn in_its_lane(
    row: &EventDef,
    her: Vec2,
    lane: &Lane,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let is_vertical = lane.going.y().abs() > lane.going.x().abs();
    let (toward_her, level) = if is_vertical {
        (
            Vec2::new(0.0, -floats::signf(lane.going.y())),
            Vec2::new(lane.at.x(), her.y()),
        )
    } else {
        (
            Vec2::new(-floats::signf(lane.going.x()), 0.0),
            Vec2::new(her.x(), lane.at.y()),
        )
    };
    let asked = StartAsk {
        mover: None,
        ..asked_of(row, her, around)
    };
    let out = what_she_may_see(her, around).clear_of_sight(
        level,
        toward_her,
        asked.drawing,
        row.nearest_it_is_created(),
    );
    let (along, sign) = if is_vertical {
        (her.y(), toward_her.y())
    } else {
        (her.x(), toward_her.x())
    };
    let wanted = along + sign * out;
    let held = floats::clampf(wanted, lane.low, lane.high);
    let at = if is_vertical {
        Vec2::new(lane.at.x(), held)
    } else {
        Vec2::new(held, lane.at.y())
    };
    #[expect(
        clippy::float_cmp,
        reason = "held is wanted itself unless an end held it back"
    )]
    let was_held_back = held != wanted;
    (!was_held_back || allows(StartRule::OutOfSight, &asked, at, around)).then_some(at)
}

/// Between which two places of the map a thing driving `going` may be created: half a tile in from both edges.
pub(super) fn lane_ends(world: &dyn WorldMap, going: Vec2) -> (f64, f64) {
    let size = world.world_size();
    let extent = if going.y().abs() > going.x().abs() {
        size.y()
    } else {
        size.x()
    };
    (TILE * 0.5, extent - TILE * 0.5)
}

/// Whether the row may stand at `at` with nothing of it in her sight: the far end of the lesson's street.
pub(super) fn may_stand_out_of_sight(
    row: &EventDef,
    her: Vec2,
    at: Vec2,
    around: &AroundHer<'_>,
) -> bool {
    let asked = asked_of(row, her, around);
    allows(StartRule::OpenToIt, &asked, at, around)
        && stands_on_its_ground(row, at, around)
        && allows(StartRule::OutOfSight, &asked, at, around)
}

/// From `place` past her and as far again, cut short at the map's edge.
pub(super) fn route_down_her_line(
    world: &dyn WorldMap,
    place: Vec2,
    her: Vec2,
    direction: Vec2,
) -> [Vec2; 2] {
    let ahead = floats::maxf((place - her).dot(direction), 0.0);
    let mut behind = place - direction * ahead * 2.0;
    let bounds = Rect::at(Vec2::ZERO, world.world_size())
        .grow(-TILE * 0.5)
        .expand(place)
        .grow(0.01);
    while !bounds.has_point(behind) && behind.distance_to(place) > TILE {
        behind += direction * TILE;
    }
    if (behind - her).dot(direction) > 0.0 {
        behind = place - direction * ahead;
    }
    [place, behind]
}

/// What a place is kept out of: all the camera's picture can come to show, the corners under the controls included, since a
/// thing that appears there shows as soon as a thumb is lifted. Where nothing says what she sees, half a view round her.
fn what_she_may_see(her: Vec2, around: &AroundHer<'_>) -> SeenGround {
    let whole = around.view.picture_to_place_out_of();
    let half = tuning::VIEW_HALF_EXTENT;
    SeenGround {
        picture: if whole.has_area() {
            whole
        } else {
            Rect::at(her - half, half * 2.0)
        },
        margin: 0.0,
        covered: None,
    }
}

fn sight<'a>(around: &'a AroundHer<'_>) -> Sight<'a> {
    Sight {
        world: &*around.on.ground,
        view: around.view,
    }
}

fn asked_of(row: &EventDef, her: Vec2, around: &AroundHer<'_>) -> StartAsk {
    StartAsk {
        her,
        drawing: rows::event_boxes::arriving_footprint_of(around.sizes, row),
        mover: Some(ports::mover_for(row)),
        in_sight: true,
    }
}

fn allows(rule: StartRule, asked: &StartAsk, at: Vec2, around: &AroundHer<'_>) -> bool {
    around.starts.allows(sight(around), &[rule], asked, at)
}

fn just_out_of_sight(asked: &StartAsk, direction: Vec2, around: &AroundHer<'_>) -> Vec2 {
    around
        .starts
        .just_out_of_sight(sight(around), asked.drawing, asked.her, direction)
}

fn is_open_way(row: &EventDef, from: Vec2, to: Vec2, around: &AroundHer<'_>) -> bool {
    let world = &*around.on.ground;
    around
        .ways
        .is_open_way(world, from, to, ports::mover_for(row))
}

fn further_tiles(map: &CityMap) -> i64 {
    map.lattice().widest_street() * 2
}

fn tile_of(at: Vec2, around: &AroundHer<'_>) -> Cell {
    around.on.ground.world_to_tile(at)
}

fn stands_on_its_ground(row: &EventDef, at: Vec2, around: &AroundHer<'_>) -> bool {
    let city = around.on.ground.city();
    city.is_some_and(|city| row.stands_on(city.tile_at(tile_of(at, around))))
}

/// A row that walks down her line starts on its own ground; one that comes for her starts anywhere.
fn may_start_on(row: &EventDef, at: Vec2, around: &AroundHer<'_>) -> bool {
    !row.comes_down_her_line() || stands_on_its_ground(row, at, around)
}

/// Whether `at` is on the sidewalk she walks on, or on the road where its way to her stays off the carriageway. From the
/// road she stands on, her side is the nearer sidewalk.
fn is_on_her_side(
    street: &StreetSection,
    at: Vec2,
    her: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> bool {
    let of = |place: Vec2| {
        if street.runs_up() {
            place.x()
        } else {
            place.y()
        }
    };
    let mut hers = street.coordinate_at(of(her));
    if street.offset_at(hers) < 0 {
        return true;
    }
    if street.is_road(street.offset_at(hers)) {
        let index = street.index_at(hers);
        hers = if of(her) < street.middle_px(index) {
            street.start_of(index)
        } else {
            street.end_of(index) - 1
        };
    }
    let column = street.coordinate_at(of(at));
    if street.is_on_the_sidewalk_of(hers, column) {
        return true;
    }
    let offset = street.offset_at(column);
    offset >= 0 && street.is_road(offset) && !runs_over_the_carriageway(at, her, direction, around)
}

fn runs_over_the_carriageway(at: Vec2, her: Vec2, direction: Vec2, around: &AroundHer<'_>) -> bool {
    let is_road = |place: Vec2| around.on.ground.is_carriageway(tile_of(place, around));
    let length = floats::maxf((at - her).dot(direction), 0.0);
    let mut walked = 0.0;
    while walked < length {
        if is_road(at - direction * walked) {
            return true;
        }
        walked += TILE * 0.5;
    }
    is_road(at - direction * length)
}

fn comes_from(
    row: &EventDef,
    asked: &StartAsk,
    at: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> bool {
    allows(StartRule::OpenToIt, asked, at, around)
        && around
            .starts
            .comes_to_her(sight(around), asked, at, -direction)
        && (!row.warns_before_it_exists()
            || has_a_start_wherever_she_goes(row, asked, at, direction, around))
}

/// The first place from `from` on where the row can stand unseen, half a tile at a time, at least as far as `to_there`.
fn first_start(
    row: &EventDef,
    asked: &StartAsk,
    from: Vec2,
    direction: Vec2,
    to_there: f64,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let map = around.on.ground.city()?.map;
    let step = TILE * 0.5;
    let most = (further_tiles(map) * 2).max(floats::ceili(to_there / step));
    (0..=most)
        .map(|further| from + direction * (step * further as f64))
        .find(|at| {
            may_start_on(row, *at, around)
                && allows(StartRule::OpenToIt, asked, *at, around)
                && allows(StartRule::OutOfSight, asked, *at, around)
        })
}

/// Whether the line has a place on it past as far as her view can come while the badge is up, with nothing shut before
/// it: a badge never comes down with nothing after it.
fn has_a_start_wherever_she_goes(
    row: &EventDef,
    asked: &StartAsk,
    at: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> bool {
    let level = at + direction * (asked.her - at).dot(direction);
    let furthest = floats::maxf(
        (at - level).dot(direction),
        out_of_sight_along(asked, level, direction, around)
            + how_far_her_view_can_come(row, asked, direction, around),
    );
    let from = level + direction * furthest;
    first_start(row, asked, from, direction, 0.0, around)
        .is_some_and(|beyond| is_open_way(row, at, beyond, around))
}

fn out_of_sight_along(
    asked: &StartAsk,
    level: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> f64 {
    what_she_may_see(asked.her, around).clear_of_sight(
        level,
        direction,
        asked.drawing,
        offscreen::min_boundary(),
    )
}

fn how_far_her_view_can_come(
    row: &EventDef,
    asked: &StartAsk,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> f64 {
    let lead = (what_she_may_see(asked.her, around).picture.center() - asked.her).dot(direction);
    let furthest = floats::maxf(
        tuning::CAMERA_LOOK_AHEAD,
        her_numbers::longest_lead_for(direction).dot(direction),
    );
    tuning::RUN_SPEED * row.warned_for() + floats::maxf(furthest - lead, 0.0) + TILE
}

/// How far `tiles` whole tiles are from `from` along `way`, on a grid whose tiles need not be one size.
fn tiles_on(grid: &TileGrid, from: Vec2, way: Vec2, tiles: i64) -> f64 {
    let along_y = way.y().abs() > way.x().abs();
    let axis = grid.axis(along_y);
    let (place, sign) = if along_y {
        (from.y(), way.y())
    } else {
        (from.x(), way.x())
    };
    let here = axis.index_at(place);
    let there = here + tiles * if sign > 0.0 { 1 } else { -1 };
    (axis.start_of(there) - axis.start_of(here)
        + (place - axis.start_of(here)) * (axis.size_of(there) / axis.size_of(here) - 1.0))
        .abs()
}
