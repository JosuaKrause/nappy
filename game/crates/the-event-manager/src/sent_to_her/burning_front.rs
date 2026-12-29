//! The house that burns on her way. The day owes it to her walk and names no street: it is lit at the first front she is
//! about to come to, whatever street she is on, while it is still out of her picture, and what the day had put there is
//! gone. Until then nothing is chosen, so no turn of hers can leave it behind.
//!
//! **Only what the city is built of keeps it out**, and the calm ground she has not used yet, which no field of the day
//! reaches. Taking a body away can only open ground, so every way that was there stays.

use super::on_her_way::BEYOND_HOME;
use base::{Cell, OrderedMap, Rect, TileType, Vec2, compass, run_trace, tuning};
use facts::{CityNow, EventPlan, Location, PlanId, WorldMap as _};
use ports::{AroundHer, DaysPlans, LocationId, Told, middle_of_the_fire};
use rows::EventDef;
use rows::event_rules::{EVENT_SPACING_ANY, ON_HER_WAY_AFTER};
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// How often she is looked at, in seconds of walking.
const LOOKS_EVERY: f64 = 0.25;
/// How long she has gone one way, in seconds, before it is hers, and how far she may turn and still go it: the cosine.
const HER_WAY_IS_CLEAR_AFTER: f64 = 0.5;
const THE_SAME_WAY: f64 = 0.8;
/// How far past what her picture can reach a front may be to be lit, in px: what she comes to within the next looks, at a
/// run as well.
const ABOUT_TO_BE_SEEN: f64 = 192.0;
/// How far inside her picture a front has to come as she goes by, in px, so that she sees the wall burn; and after how many
/// seconds of one way with none like it she is given one whose foot alone she sees, across the street from her: its engine
/// comes all the same.
const WELL_INSIDE: f64 = 32.0;
const JUST_INSIDE: f64 = 4.0;
const NONE_BETTER_AFTER: f64 = 4.0;
/// How far a front has to be inside her picture for her to have seen it burn, in px.
const IS_SEEN_FROM: f64 = 16.0;
/// How far over a front's wall its smoke reaches, and how far what burns reaches to each side of it.
const OVER_THE_WALL: f64 = 200.0;
const BESIDE_THE_FRONT: f64 = 64.0;
/// Farther than this no front reaches from its feet, in px.
const WIDEST_HOUSE: f64 = 480.0;

/// Why a look lit nothing, as the line of the log at dusk says it.
const NO_WAY_OF_HERS: &str = "she was on no street, or had just turned";
const NO_FRONT_AHEAD: &str = "no front she was about to come to";
const NO_FRONT_FREE: &str = "every front she came to was kept from burning";

/// See the module.
#[derive(Clone, Debug, Default)]
pub(super) struct BurningFront {
    /// The fires of the day she has not seen.
    owed: Vec<Fire>,
    walked: f64,
    since_the_last_look: f64,
    /// The way she goes, and for how long she has gone it.
    heading: Vec2,
    kept_to_it_for: f64,
    waits: OrderedMap<&'static str, u32>,
}

#[derive(Clone, Copy, Debug)]
struct Fire {
    id: PlanId,
    /// Where it burns, once it is lit, and the place it holds there.
    burns: Option<(Burns, LocationId)>,
}

/// The front of the house that burns, and all that is drawn of its fire, the smoke over it with it.
#[derive(Clone, Copy, Debug)]
struct Burns {
    front: Rect,
    all: Rect,
}

/// A front she is about to come to.
#[derive(Clone, Copy, Debug)]
struct Next {
    tile: Cell,
    burns: Burns,
    /// How far down her way.
    ahead: f64,
}

impl BurningFront {
    pub(super) fn of_the_day(plans: &dyn DaysPlans) -> Self {
        let is_owed = |id: &PlanId| {
            let plan = plans.plan(*id);
            plan.is_a_set_piece_on_her_way() && !plan.is_placed()
        };
        let owed = plans.ids().iter().copied().filter(is_owed);
        Self {
            owed: owed.map(|id| Fire { id, burns: None }).collect(),
            ..Self::default()
        }
    }

    /// The row it burns as, its fronts read before the walk begins, since that is a scan of the city. `None` where none is owed.
    pub(super) fn prepare(&self, around: &AroundHer<'_>) -> Option<Rc<EventDef>> {
        let row = Rc::clone(around.on.plans.plan(self.owed.first()?.id).row());
        around.ground.fronts_to_burn(&row);
        Some(row)
    }

    /// Why nothing was lit, and how often.
    pub(super) fn waits(&self) -> &OrderedMap<&'static str, u32> {
        &self.waits
    }

    /// One step.
    pub(super) fn step(&mut self, delta: f64, around: &mut AroundHer<'_>) {
        self.see_what_burns(around);
        if self.owed.is_empty() || !super::is_under_way(around) {
            return;
        }
        self.walked += delta;
        let heading = around.her.velocity / around.her.velocity.length();
        if heading.dot(self.heading) < THE_SAME_WAY {
            self.heading = heading;
            self.kept_to_it_for = 0.0;
        }
        self.kept_to_it_for += delta;
        self.since_the_last_look += delta;
        if self.walked < ON_HER_WAY_AFTER || self.since_the_last_look < LOOKS_EVERY {
            return;
        }
        self.since_the_last_look = 0.0;
        let at = around.her.place;
        let is_on_her_way = around.on.ground.city().is_some_and(|city| {
            at.distance_to(city.map.home_world_position()) >= BEYOND_HOME
                && city.map.is_street(city.world_to_tile(at))
        });
        if !is_on_her_way || self.kept_to_it_for < HER_WAY_IS_CLEAR_AFTER {
            self.waited(NO_WAY_OF_HERS);
            return;
        }
        for line in 0..self.owed.len() {
            let is_before_her = self.owed[line].burns.is_some_and(|(burns, _)| {
                burns.all.touches(out_of_her_sight(around))
                    || comes_by(
                        at,
                        heading,
                        burns_at(self.owed[line].id, around),
                        JUST_INSIDE,
                    )
            });
            if !is_before_her {
                let inside = if self.kept_to_it_for < NONE_BETTER_AFTER {
                    WELL_INSIDE
                } else {
                    JUST_INSIDE
                };
                self.light(line, inside, around);
            }
        }
    }

    /// One that comes into her picture has come to pass, and calls its engine: it burns there for the rest of the run.
    fn see_what_burns(&mut self, around: &mut AroundHer<'_>) {
        let picture = around.view.picture().grow(-IS_SEEN_FROM);
        self.owed.retain(|fire| {
            let is_seen = fire.burns.is_some_and(|(burns, _)| {
                burns.front.intersects(picture) || around.view.sees(burns_at(fire.id, around))
            });
            if is_seen {
                comes_to_pass(fire.id, around);
            }
            !is_seen
        });
    }

    fn waited(&mut self, why: &'static str) {
        *self.waits.get_or_insert_with(why, || 0) += 1;
    }

    /// Lights it at the first front she is about to come to that can have it, or puts one she turned away from there.
    fn light(&mut self, line: usize, inside: f64, around: &mut AroundHer<'_>) {
        let id = self.owed[line].id;
        let row = Rc::clone(around.on.plans.plan(id).row());
        let fronts = fronts_she_comes_to(&row, inside, around);
        if fronts.is_empty() {
            self.waited(NO_FRONT_AHEAD);
            return;
        }
        for next in fronts {
            let Some((place, sited, gone)) = as_it_would_burn(id, &row, next.tile, around) else {
                continue;
            };
            if let Some((_, before)) = self.owed[line].burns {
                around.events.stream(&mut around.on, id, false);
                around.book.give_back(before, id);
            }
            around.on.plans.stand_where(id, &sited);
            around.on.plans.today_mut(id).wait_to_be_seen();
            around.book.take_for_her_walk(place, id);
            around.events.swap_section(&mut around.on, &gone, id);
            self.owed[line].burns = Some((next.burns, place));
            say(id, &gone, around);
            return;
        }
        self.waited(NO_FRONT_FREE);
    }
}

/// What is done exactly once is done: its scar stands in the run and the run owes it no more.
pub(super) fn comes_to_pass(id: PlanId, around: &mut AroundHer<'_>) {
    around.on.plans.today_mut(id).has_come_to_pass();
    let plan = around.on.plans.plan(id);
    let row = plan.row();
    around
        .on
        .told
        .push(Told::ScarLeft(row.scar_id(), plan.placed_at()));
    around.on.told.push(Told::OneShotSpent(row.id()));
}

fn burns_at(id: PlanId, around: &AroundHer<'_>) -> Vec2 {
    around.on.plans.plan(id).placed_at()
}

/// Whether what stands at `feet` comes `inside` px into her picture if she goes on from `at` as she goes.
fn comes_by(at: Vec2, heading: Vec2, feet: Vec2, inside: f64) -> bool {
    let offset = feet - at;
    let ahead = offset.dot(heading);
    let beside = (offset - heading * ahead).abs();
    let half = tuning::VIEW_HALF_EXTENT;
    ahead > 0.0 && beside.x() <= half.x() - inside && beside.y() <= half.y() - inside
}

/// The fronts out of her picture that would come into it within the next looks if she went on as she goes, nearest first.
fn fronts_she_comes_to(row: &Rc<EventDef>, inside: f64, around: &AroundHer<'_>) -> Vec<Next> {
    let (at, velocity) = (around.her.place, around.her.velocity);
    let heading = velocity / velocity.length();
    let seen = out_of_her_sight(around);
    let soon = seen.grow(ABOUT_TO_BE_SEEN);
    let near = soon.grow(WIDEST_HOUSE);
    let mut found: Vec<Next> = Vec::new();
    for tile in around.ground.fronts_to_burn(row) {
        let feet = around.on.ground.tile_to_world(*tile);
        if !near.has_point(feet) || !comes_by(at, heading, feet, inside) {
            continue;
        }
        let burns = what_burns_at(feet, around);
        if turns_in_before(feet, heading, around) {
            continue;
        }
        if !seen.touches(burns.all) && soon.touches(burns.all) {
            found.push(Next {
                tile: *tile,
                burns,
                ahead: (feet - at).dot(heading),
            });
        }
    }
    base::sort::sort_custom(&mut found, |one, other| one.ahead < other.ahead);
    found
}

/// Whether a calm area lies before the front on her way while the baby is awake: she is looking for one, and what burns
/// behind the first she comes to she would never see.
fn turns_in_before(front: Vec2, heading: Vec2, around: &AroundHer<'_>) -> bool {
    let Some(city) = around.on.ground.city().filter(|_| around.her.baby_is_awake) else {
        return false;
    };
    let at = around.her.place;
    let way = Rect::at(at, Vec2::ZERO).expand(front);
    let beside = city.map.lattice().up().width_px();
    city.today.calm_blocks_now().iter().any(|block| {
        let lot = city.tile_rect_to_world(city.map.lot_rect(*block));
        (lot.center() - at).dot(heading) > 0.0 && lot.grow(beside).intersects(way)
    })
}

/// What has to be left clear for nothing to appear or go before her eyes: her picture and as far as it may stand off.
fn out_of_her_sight(around: &AroundHer<'_>) -> Rect {
    around
        .view
        .picture_to_place_out_of()
        .grow(tuning::TILE_SIZE as f64 * 0.5)
}

/// What burns with the front at `feet`: the whole house.
fn what_burns_at(feet: Vec2, around: &AroundHer<'_>) -> Burns {
    let (west, east, head) = around
        .fronts
        .front_behind(feet, f64::INFINITY)
        .map(|front| around.fronts.parts(&front))
        .map_or((feet.x(), feet.x(), 0.0), |parts| {
            let foot = parts.foot.x();
            let windows = parts.windows.iter().map(|(_, at)| at.x());
            let walls = parts.open_wall.iter().map(|(_, to)| *to);
            (
                foot,
                foot + windows.chain(walls).fold(0.0, f64::max),
                parts.head,
            )
        });
    let front = Rect::new(west, feet.y() + head, (east - west).max(1.0), -head);
    Burns {
        front,
        all: front.grow_individual(BESIDE_THE_FRONT, OVER_THE_WALL, BESIDE_THE_FRONT, 0.0),
    }
}

/// The place, the plan as it would stand there, and the plans that go for it. `None` where a rule of the day that is not
/// about them refuses it, where one of them has to stay, or where one of them is in her picture.
fn as_it_would_burn(
    id: PlanId,
    row: &Rc<EventDef>,
    tile: Cell,
    around: &mut AroundHer<'_>,
) -> Option<(LocationId, EventPlan, Vec<PlanId>)> {
    let place = around.book.holding(tile, TileType::Sidewalk)?;
    if !an_engine_comes_near(row, tile, around) {
        return None;
    }
    let mut fire = around.on.plans.plan(id).clone();
    fire.stand_where(&EventPlan::new(
        row,
        around.on.ground.tile_to_world(tile),
        &[],
    ));
    let gone = in_the_way_of(&fire, id, around)?;
    let plans = &*around.on.plans;
    let among: Vec<&EventPlan> = plans
        .ids()
        .iter()
        .filter(|other| **other != id && !gone.contains(other))
        .map(|other| plans.plan(*other))
        .collect();
    let city = around.on.ground.city()?;
    let location: &Location = around.book.get(place)?;
    let sited = around
        .judge
        .offer_on(city, row, location, &[tile], &among)?;
    Some((place, sited, gone))
}

/// Whether a road leads the engine it calls to where it burns, or ends within the reach of its sound: the one thing beside
/// the house itself that the city has to have there.
fn an_engine_comes_near(row: &EventDef, tile: Cell, around: &AroundHer<'_>) -> bool {
    let (Some(engine), Some(city)) = (around.rows.by_id(row.calls_in()), around.on.ground.city())
    else {
        return false;
    };
    let at = around.on.ground.tile_to_world(tile);
    let burning = around
        .fronts
        .front_behind(at, f64::INFINITY)
        .and_then(|front| {
            let parts = around.fronts.parts(&front);
            let middle = middle_of_the_fire(&parts, around.sizes)?;
            Some(Vec2::new(parts.foot.x() + middle, at.y()))
        })
        .unwrap_or(at);
    let within = engine.heard_within();
    !around
        .ground
        .stops_for(city, at, within, burning)
        .is_empty()
}

/// What the day has put where the fire burns or on the road of its street, which its engine comes by. `None` where some of
/// it may not go.
fn in_the_way_of(fire: &EventPlan, id: PlanId, around: &AroundHer<'_>) -> Option<Vec<PlanId>> {
    let city = around.on.ground.city()?;
    let seen = out_of_her_sight(around);
    let plans = &*around.on.plans;
    let mut gone = Vec::new();
    for other in plans.ids() {
        let plan = plans.plan(*other);
        if *other == id
            || !plan.is_placed()
            || plans.today(*other).is_spent()
            || !(stands_in(plan, fire) || shuts_the_road_before(plan, fire, city))
        {
            continue;
        }
        let is_seen = around
            .events
            .of_plan(*other)
            .and_then(|live| around.events.now(live))
            .is_some_and(|now| now.drawn.touches(seen));
        let stays = plan.is_door() || plan.is_in_the_wall() || plan.is_a_one_shot();
        if is_seen || stays || !plan.mast_id().is_empty() {
            return None;
        }
        gone.push(*other);
    }
    Some(gone)
}

/// Whether the two are nearer each other than the day puts things.
fn stands_in(plan: &EventPlan, fire: &EventPlan) -> bool {
    let gap = fire.gap_to(plan);
    gap < EVENT_SPACING_ANY
        || fire.shares_ground_with(plan)
        || plan.keeps_its_field_clear() && gap < plan.field_reach()
}

fn shuts_the_road_before(plan: &EventPlan, fire: &EventPlan, city: CityNow<'_>) -> bool {
    let streets = city.map.street_network();
    let street_of = |tile: Cell| streets.segment_containing(tile).map(|street| street.key());
    let street = street_of(city.world_to_tile(fire.placed_at()));
    plan.obstructs()
        && street.is_some()
        && plan
            .shut_ground()
            .tiles_within(city.map.grid(), 0.0)
            .iter()
            .any(|tile| city.map.is_carriageway(*tile) && street_of(*tile) == street)
}

/// The log says where it burns, since no seed does, and what went for it.
fn say(id: PlanId, gone: &[PlanId], around: &mut AroundHer<'_>) {
    let plans = &*around.on.plans;
    let plan = plans.plan(id);
    let world = &*around.on.ground;
    let (at, place) = (around.her.place, plan.placed_at());
    let mut text = format!(
        "{} is lit {:.0}px ahead of her at {}, {} of where she is at {}",
        plan.row_id(),
        place.distance_to(at),
        run_trace::tile(world.world_to_tile(place)),
        compass::heading_name(around.her.velocity.normalized()),
        run_trace::tile(world.world_to_tile(at)),
    );
    if !gone.is_empty() {
        let names: Vec<String> = gone.iter().map(|gone| plans.plan(*gone).row_id()).collect();
        text += &format!(", in the place of {}", names.join(", "));
    }
    around.trace.note("ahead", text);
}
