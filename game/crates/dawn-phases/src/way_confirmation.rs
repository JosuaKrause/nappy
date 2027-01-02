//! Whether she can be sent to a place. Replaces `src/events/model/way_confirmation.gd`.

use base::{Cell, StreetLattice, Vec2};
use facts::{CityNow, EventPlan, PlanId, WorldMap};
use ports::{AroundHer, ConfirmsAWay, WayOnFoot, ground_round};

/// How often a way is walked and the ground round it drawn before the place is refused.
const PASSES: u32 = 8;
/// Every how many tiles of a way the ground round it is drawn, what [`ground_round`] steps by.
const STEP: f64 = 8.0;

/// **A place she is sent to stands, with a way to it over drawn ground that nothing drawn later can reach.** Inside the
/// ground drawn round her it stands as it is, where her own paths reach it well short of the nearest undrawn unit. Beyond, a
/// way from home is walked and the units round it drawn, until a pass draws none: a pass that drew may have shut the way it
/// walked. A row a unit draws for her walk stands nowhere yet; it is kept until whoever runs the day takes it.
#[derive(Clone, Debug, Default)]
pub struct WayConfirmation {
    owed: Vec<PlanId>,
}

impl ConfirmsAWay for WayConfirmation {
    fn a_way_stands(
        &mut self,
        tile: Cell,
        by: WayOnFoot,
        still_stands: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        around: &mut AroundHer<'_>,
    ) -> bool {
        her_own_way_stands(tile, by, around)
            || a_way_from_home_stands(tile, by, still_stands, around, &mut self.owed)
    }

    fn take_what_her_walk_is_owed(&mut self) -> Vec<PlanId> {
        std::mem::take(&mut self.owed)
    }
}

/// How far, at the least, the nearest undrawn unit lies from a way that stands: farther than any rule of the street reads.
fn clear_by(lattice: &StreetLattice, draw_ahead: f64) -> f64 {
    let tile = lattice.sizes().tile();
    draw_ahead - STEP * f64::from(tile.x.max(tile.y)) / 2.0
}

/// Whether her own paths reach the place inside the ground drawn round her. Draws nothing. **Where they have to be open,
/// one has to lead there from home as well**: she may stand where she got to along a road herself.
fn her_own_way_stands(tile: Cell, by: WayOnFoot, around: &mut AroundHer<'_>) -> bool {
    let her = around.her.place;
    let Some(city) = around.on.ground.city().filter(|_| her != Vec2::INF) else {
        return false;
    };
    let her_tile = city.world_to_tile(her);
    let Some(&nearest) = around.draw.undrawn_within(her, f64::INFINITY).first() else {
        return tile == her_tile || around.reach.reaches(tile, by);
    };
    let clear = clear_by(city.map.lattice(), around.draw.draw_ahead());
    let within = around.draw.distance_from(nearest, her) - clear;
    if city.tile_to_world(tile).distance_to(her) >= within {
        return false;
    }
    let from = [her_tile];
    (by == WayOnFoot::AlongARoad || around.reach.reaches(tile, by))
        && around
            .reach
            .path_reaches_within(city, &from, her, within, tile, by)
}

fn a_way_from_home_stands(
    tile: Cell,
    by: WayOnFoot,
    still_stands: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
    around: &mut AroundHer<'_>,
    owed: &mut Vec<PlanId>,
) -> bool {
    for _ in 0..PASSES {
        let way = around.reach.way_from_home(tile, by);
        let Some(city) = around.on.ground.city().filter(|_| !way.is_empty()) else {
            return false;
        };
        let points = ground_round(&way, &city);
        let mut drew = false;
        for at in points {
            drew |= draw_the_ground_round(at, around, owed);
        }
        if !drew {
            return still_stands(around);
        }
    }
    false
}

/// Draws every unit round `at` that is not yet, shuts the ground of what they placed and puts what they have for her walk on
/// `owed`. True where it drew any.
fn draw_the_ground_round(at: Vec2, around: &mut AroundHer<'_>, owed: &mut Vec<PlanId>) -> bool {
    let near = around.draw.undrawn_within(at, around.draw.draw_ahead());
    for &unit in &near {
        let ids = around.draw.draw(unit, &mut around.on, around.book);
        let city: Option<CityNow<'_>> = around.on.ground.city();
        let placed: Vec<&EventPlan> = ids.iter().map(|id| around.on.plans.plan(*id)).collect();
        let is_owed = |id: &&PlanId| {
            let plan = around.on.plans.plan(**id);
            !plan.is_placed() && plan.is_handed_to_her_walk()
        };
        owed.extend(ids.iter().filter(is_owed));
        if let Some(city) = city.filter(|_| !placed.is_empty()) {
            around.reach.shut_more(city, &placed);
        }
    }
    !near.is_empty()
}

#[cfg(test)]
mod tests;
