//! The loudspeaker masts and the places the region wall's bodies hold. Replaces
//! `src/events/model/dawn_phases/dawn_masts.gd` and `dawn_wall_bodies.gd`.

use crate::{Given, Made};
use base::{Vec2, tuning};
use facts::{EventPlan, PlanId};
use ports::is_clear_of_the_doors;
use rows::EventDef;
use rows::event_rules::added_mast_id;
use std::rc::Rc;

/// The day the masts carry the curfew's announcement beside their broadcast.
const CURFEW_DAY: i64 = 6;
/// The mark a mast she silenced leaves at its foot. No row has this name.
pub const SILENCED_MAST: &str = "silenced_mast";
/// How near a mark lies to the foot of the mast it is of.
const AT_THE_FOOT: f64 = tuning::TILE_SIZE as f64;

/// **The run's masts, at the same places every day from the first of them on.** A site gives way for the day to ground the
/// day has shut or holds, to a door its field would reach and to a vehicle parked on it. A mast she silenced stands
/// silent, one put up for her task too, which has no site and is known by its mark alone.
pub(crate) fn stand_the_masts(given: &Given<'_>, made: &mut Made) {
    let day = given.day();
    if day < tuning::MAST_FIRST_DAY {
        return;
    }
    let mast = given.rows.mast().expect("the catalogue has the masts' row");
    let mast = given.rows.heated(&mast, given.heat);
    let curfew = given
        .heated("curfew_announce")
        .filter(|_| day == CURFEW_DAY);
    // The bodies planned ahead of the masts, which a mast gives way to.
    let events = made.events();
    let before: Vec<&EventPlan> = events
        .standing()
        .iter()
        .chain(events.placements())
        .filter(|plan| plan.is_placed())
        .collect();
    let silenced: Vec<Vec2> = given
        .scars
        .iter()
        .filter(|scar| scar.id == SILENCED_MAST && scar.since_day < day)
        .map(|scar| scar.position)
        .collect();
    let mut planned = Vec::new();
    for &foot in &silenced {
        let is_a_sites = |site: &Vec2| site.distance_to(foot) < AT_THE_FOOT;
        if given.mast_sites.iter().any(|site| is_a_sites(&site.foot)) {
            continue;
        }
        let stands = stand(given, &mast, foot, &added_mast_id(foot), true);
        planned.extend(stands.filter(|plan| !shares_ground(plan, &before)));
    }
    for site in given.mast_sites {
        let is_silent = silenced
            .iter()
            .any(|foot| foot.distance_to(site.foot) < AT_THE_FOOT);
        let stands = stand(given, &mast, site.foot, &site.id, is_silent);
        let Some(plan) = stands.filter(|plan| !shares_ground(plan, &before)) else {
            continue;
        };
        planned.push(plan);
        if let Some(curfew) = &curfew {
            planned.push(as_a_mast(curfew, site.foot, &site.id, is_silent));
        }
    }
    let ids: Vec<PlanId> = planned.iter().map(|plan| made.add(plan.clone())).collect();
    for (plan, id) in planned.iter().zip(ids) {
        made.hold_its_place(given, plan, id);
    }
}

/// A mast at `foot`, where the day leaves the ground and the doors room for one.
fn stand(
    given: &Given<'_>,
    row: &Rc<EventDef>,
    foot: Vec2,
    id: &str,
    is_silent: bool,
) -> Option<EventPlan> {
    let tile = given.tile_of(foot);
    let city = given.city;
    let is_taken =
        city.today.is_closed(tile) || city.is_held_at(tile) || city.map.is_on_home_block(tile);
    let is_clear = is_clear_of_the_doors(foot, &[], given.doors, row.field_reach());
    (!is_taken && is_clear).then(|| as_a_mast(row, foot, id, is_silent))
}

fn as_a_mast(row: &Rc<EventDef>, foot: Vec2, id: &str, is_silent: bool) -> EventPlan {
    let mut plan = EventPlan::new(row, foot, &[]);
    plan.stand_as_a_mast(id);
    if is_silent {
        plan.silence_from_dawn();
    }
    plan
}

fn shares_ground(mast: &EventPlan, before: &[&EventPlan]) -> bool {
    before.iter().any(|other| mast.shares_ground_with(other))
}

/// **Each body of the region wall holds its place**, so nothing is drawn there. A seal's bodies hold none: a row may stand
/// elsewhere in their street. A body that stands beside the day's plans has no number in their list yet, so its place is
/// held by one counted from the end, which no plan ever has: that it is held is all anybody asks.
pub(crate) fn hold_the_walls_places(given: &Given<'_>, made: &mut Made) {
    for (part, line) in given.standing.iter().zip(0u32..) {
        if part.is_in_the_wall() && part.is_placed() {
            made.hold_its_place(given, part, PlanId(u32::MAX - line));
        }
    }
}
