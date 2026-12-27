//! Where the next thing owed goes: in its lane, at her down her own sidewalk, or across her path just ahead of her.
//!
//! Replaces `_sited()` of `src/events/simulation/event_director.gd` and what it asks.

use super::clear_ways::ClearWays;
use super::queue::Queue;
use super::{down_her_line, in_the_lane};
use base::{Cell, Vec2, floats, offscreen, tuning};
use ports::{AroundHer, SeenGround};
use rows::EventDef;
use std::rc::Rc;

#[cfg(test)]
mod tests;

const TILE: f64 = tuning::TILE_SIZE as f64;
/// What a run across her path may be short of the whole width and still count as whole.
const HAIR: f64 = 0.01;

/// A way found for a thing.
#[derive(Clone, Debug, PartialEq)]
pub(super) struct Sited {
    pub path: Vec<Vec2>,
    /// How much longer it holds still before it runs, for a run that something solid cut short.
    pub holds_longer: f64,
    /// Where it crosses her line; `None` for one that comes down it.
    pub crosses_at: Option<Vec2>,
}

impl Sited {
    pub(super) fn down(path: Vec<Vec2>) -> Self {
        Self {
            path,
            holds_longer: 0.0,
            crosses_at: None,
        }
    }
}

/// A way for `row` with her at `at` going `heading`, `None` where she is nowhere it could come.
pub(super) fn find(
    row: &Rc<EventDef>,
    at: Vec2,
    heading: Vec2,
    queue: &mut Queue,
    ways: &ClearWays,
    around: &AroundHer<'_>,
) -> Option<Sited> {
    let mut comes_on_foot = None;
    let sited = if row.is_warned_in_its_lane() {
        Sited::down(in_the_lane::beside_her(row, at, heading, ways, around))
    } else if row.comes_toward_her() {
        if row.keeps_to_the_carriageway() {
            Sited::down(in_the_lane::toward_her(row, at, heading, ways, around))
        } else {
            let straightened = onto_her_side(at, heading, around);
            comes_on_foot = Some(straightened);
            Sited::down(toward_her_on_foot(row, at, straightened, around))
        }
    } else {
        across_her_path(row, at, heading, queue, around)?
    };
    let start = sited.path.first().copied()?;
    let is_clear = ways
        .among_all()
        .to_send(&sited.path, row, &*around.on.plans);
    let passes = comes_on_foot
        .filter(|_| row.warns_before_it_exists())
        .is_none_or(|way| passes_the_doors(row, start, at, way, ways, around));
    (is_clear && passes).then_some(sited)
}

/// Its run across her path, timed to meet her there. Each way is cut at the first solid: the run starts no nearer her line
/// than its row crouches, from both sides alike where both leave that much, else from the side that does. One that is
/// nearer than the lead was timed for holds still for longer, and a row that cannot is refused a cut start.
fn across_her_path(
    row: &Rc<EventDef>,
    at: Vec2,
    heading: Vec2,
    queue: &mut Queue,
    around: &AroundHer<'_>,
) -> Option<Sited> {
    let world = &*around.on.ground;
    let lead = if row.pursues() {
        let closing = row.chase_speed() + tuning::WALK_SPEED;
        offscreen::lead(heading, closing, row.warned_for())
    } else {
        row.ahead_of_player_lead()
    };
    let center = at + heading * lead;
    let mover = ports::mover_for(row);
    if !around.ways.passable_at(world, center, mover) {
        return None;
    }
    if row.pursues() {
        return Some(Sited {
            path: vec![center],
            holds_longer: 0.0,
            crosses_at: Some(center),
        });
    }
    let half_a_run = world.lattice()?.widest_street_px();
    let mut across = Vec2::new(-heading.y(), heading.x()) * half_a_run;
    if queue.draw() < 0.5 {
        across = -across;
    }
    let (from, to) = (center - across, center + across);
    if !world.in_bounds(world.world_to_tile(from)) || !world.in_bounds(world.world_to_tile(to)) {
        return None;
    }
    let mut way = across.normalized();
    let open_toward = |end: Vec2| {
        let cut = around.ways.trim(world, &[center, end], mover);
        cut.last().map_or(0.0, |last| center.distance_to(*last))
    };
    let (behind, ahead) = (open_toward(from), open_toward(to));
    let nearest = floats::maxf(row.nearest_crouch(), TILE * 0.5);
    let mut start = floats::minf(behind, ahead);
    let mut finish = start;
    if start < nearest {
        if ahead > behind {
            way = -way;
        }
        start = floats::maxf(behind, ahead);
        finish = floats::minf(behind, ahead);
    }
    let is_cut = start < across.length() - HAIR;
    if start < nearest || start + finish < TILE || (is_cut && !row.holds_still()) {
        return None;
    }
    Some(Sited {
        path: vec![center - way * start, center + way * finish],
        holds_longer: row.crouch_for_a_run(start),
        crosses_at: Some(center),
    })
}

fn toward_her_on_foot(
    row: &Rc<EventDef>,
    at: Vec2,
    heading: Vec2,
    around: &AroundHer<'_>,
) -> Vec<Vec2> {
    down_her_line::down_her_line(row, at, heading, around)
        .map(|place| open_route(row, place, at, heading, around))
        .filter(|path| leads_somewhere(path))
        .unwrap_or_default()
}

/// From `place` down her line past her, as far as the ground lets it.
pub(super) fn open_route(
    row: &EventDef,
    place: Vec2,
    her: Vec2,
    direction: Vec2,
    around: &AroundHer<'_>,
) -> Vec<Vec2> {
    let world = &*around.on.ground;
    let route = down_her_line::route_down_her_line(world, place, her, direction);
    around.ways.trim(world, &route, ports::mover_for(row))
}

/// Whether a route goes a tile at least before anything stops it.
pub(super) fn leads_somewhere(path: &[Vec2]) -> bool {
    matches!(path, [first, second, ..] if first.distance_to(*second) >= TILE)
}

/// A badge that goes up is followed by its thing wherever she walks meanwhile, so every place it could then come from has
/// to have a way past the day's doors.
fn passes_the_doors(
    row: &Rc<EventDef>,
    place: Vec2,
    at: Vec2,
    direction: Vec2,
    ways: &ClearWays,
    around: &AroundHer<'_>,
) -> bool {
    if !ways.has_doors() {
        return true;
    }
    let is_clear = |path: &[Vec2]| ways.among_all().to_send(path, row, &*around.on.plans);
    // Her picture goes with her: the camera's is of where she is now, and these are places she may walk to.
    let further = |her: Vec2| {
        let view = SeenGround::around(her);
        down_her_line::further_along_the_line(row, place, at, her, direction, &view, around)
    };
    let reach = down_her_line::reach_during_the_badge(row)
        + down_her_line::growth_during_the_badge(direction);
    // Every such route lies on this one line, which is nearly always clear.
    if let Some(furthest) = further(at + direction * reach) {
        let as_far_back = ((furthest - at).dot(direction) + reach) * 2.0;
        if is_clear(&[furthest, furthest - direction * as_far_back]) {
            return true;
        }
    }
    let mut shift = -reach;
    while shift <= reach {
        let her = at + direction * shift;
        if let Some(from) = further(her) {
            let world = &*around.on.ground;
            let route = down_her_line::route_down_her_line(world, from, her, direction);
            if !is_clear(&route)
                && !is_clear(&around.ways.trim(world, &route, ports::mover_for(row)))
            {
                return false;
            }
        }
        shift += TILE * 0.5;
    }
    true
}

/// Her heading as the street's own way, on a sidewalk that has one.
fn onto_her_side(at: Vec2, heading: Vec2, around: &AroundHer<'_>) -> Vec2 {
    let world = &*around.on.ground;
    let inward = world.sidewalk_inward(world.world_to_tile(at));
    if inward == Cell::ZERO {
        return heading;
    }
    let along = Vec2::new(f64::from(inward.y), f64::from(inward.x));
    let component = heading.dot(along);
    if floats::is_zero_approx(component) {
        heading
    } else {
        along * floats::signf(component)
    }
}
