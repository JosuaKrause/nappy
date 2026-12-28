//! Day 11's market: **gone, and she finds it gone**. A commercial block ahead of her on the route she is walking, out of
//! sight, is boarded up there and then, its shops shuttered and its stalls taken away, so the street she was walking
//! toward is dark by the time she reaches it. It takes its block's own next step today rather than on its own later day,
//! so it stays boarded for the rest of the run.

use base::{BlockCause, BlockPurpose, Cell, Rect, Vec2, floats::clampf, tuning, words};
use facts::{BodyOwner, CityNow, CityState, PlanId, WorldMap};
use ports::{AroundHer, EventWord, FrontOrder, SendAsk, SendsToHer};
use rows::event_rules;

/// How far into the day the market goes at the latest: nothing on her way having qualified, it goes where she is not
/// looking, so the city has lost it whichever way she walked. Chosen, not measured.
const GONE_BY: f64 = 90.0;
/// The row whose plans are the stalls of a market.
const STALLS: &str = "market_stall";

/// Whether today still owes the market, and when it is looked for again.
#[derive(Clone, Debug, Default)]
pub(super) struct Market {
    owed: bool,
    look_in: f64,
}

/// What the market is sited by: how she has walked today.
#[derive(Clone, Copy)]
pub(super) struct Way {
    pub walked: f64,
    pub elapsed: f64,
    pub heading: Vec2,
}

impl Market {
    pub(super) fn of(owed: bool) -> Self {
        Self { owed, look_in: 0.0 }
    }

    /// Looked for once she has walked long enough to have chosen a way, once a second.
    pub(super) fn step(
        &mut self,
        delta: f64,
        day: i64,
        way: Way,
        around: &mut AroundHer<'_>,
        sender: &mut dyn SendsToHer,
    ) {
        if !self.owed || (way.walked < event_rules::ON_HER_WAY_AFTER && way.elapsed < GONE_BY) {
            return;
        }
        self.look_in -= delta;
        if self.look_in > 0.0 {
            return;
        }
        self.look_in = event_rules::ON_HER_WAY_LOOK;
        let Some(city) = around.on.ground.city() else {
            return;
        };
        let candidates = candidates(city, around.run.attempt_spend().block_arcs());
        if candidates.is_empty() {
            self.owed = false;
            let line = "no block is waiting to board up, so there is no market to lose".to_owned();
            around.trace.note("contact", line);
            return;
        }
        let her = around.her.place;
        let mut block = ahead_of(city, around, her, way.heading, &candidates);
        if block.is_none() && way.elapsed >= GONE_BY {
            block = out_of_her_sight(city, her, &candidates);
        }
        if let Some(block) = block {
            self.board_up(day, block, around, sender);
        }
    }

    pub(super) fn board_up(
        &mut self,
        day: i64,
        block: Cell,
        around: &mut AroundHer<'_>,
        sender: &mut dyn SendsToHer,
    ) -> bool {
        let Some(city) = around.on.ground.city() else {
            return false;
        };
        let lot = frontage_of(city, block);
        let moved = around.run.attempt_spend_mut().block_arcs_mut().advance_now(
            city.map.plans_by_block(),
            block,
            day,
            BlockPurpose::BoardedUp,
            BlockCause::Scheduled,
            around.trace,
        );
        if !moved {
            return false;
        }
        self.owed = false;
        around.fronts_do.push(FrontOrder::PresentBlock(block));
        let stalls = take_away_the_stalls(lot, around, sender);
        let line = format!(
            "the market at block {} is gone: boarded up, {stalls} stall(s) taken away",
            words::cell(block)
        );
        around.trace.note("contact", line);
        true
    }
}

/// Every block that is commercial today and waits to board up next, in the lattice's own order.
fn candidates(city: CityNow<'_>, arcs: &CityState) -> Vec<Cell> {
    let plans = city.map.plans_by_block();
    let blocks = (0..tuning::CITY_BLOCKS.y)
        .flat_map(|y| (0..tuning::CITY_BLOCKS.x).map(move |x| Cell::new(x, y)));
    blocks
        .filter(|&block| {
            city.map.has_plan_for(block)
                && arcs.purpose_of(plans, block) == BlockPurpose::Commercial
                && arcs.next_purpose(plans, block) == Some(BlockPurpose::BoardedUp)
        })
        .collect()
}

/// A block's lot and the sidewalk round it: what a market on it stands in.
fn frontage_of(city: CityNow<'_>, block: Cell) -> Rect {
    let sidewalk = i32::try_from(city.map.lattice().sidewalk()).expect("a sidewalk's tiles");
    city.tile_rect_to_world(city.map.lot_rect(block).grow(sidewalk))
}

fn distance_to_rect(point: Vec2, rect: Rect) -> f64 {
    let nearest = Vec2::new(
        clampf(point.x(), rect.position.x(), rect.end().x()),
        clampf(point.y(), rect.position.y(), rect.end().y()),
    );
    point.distance_to(nearest)
}

/// The block whose frontage she reaches first along the branch of the day's route tree she is walking, out of her
/// sight.
fn ahead_of(
    city: CityNow<'_>,
    around: &AroundHer<'_>,
    her: Vec2,
    heading: Vec2,
    candidates: &[Cell],
) -> Option<Cell> {
    let tree = around.routes?;
    let ahead = tree.cells_ahead(her, heading, f64::INFINITY);
    let mut best = None;
    let mut nearest = f64::INFINITY;
    for &block in candidates {
        let lot = frontage_of(city, block);
        if distance_to_rect(her, lot) < tuning::OUT_OF_SIGHT {
            continue;
        }
        for (&cell, &walk) in ahead.iter() {
            if walk < nearest && lot.has_point(tree.cell_center(cell)) {
                nearest = walk;
                best = Some(block);
            }
        }
    }
    best
}

/// The candidate nearest her that she cannot see.
fn out_of_her_sight(city: CityNow<'_>, her: Vec2, candidates: &[Cell]) -> Option<Cell> {
    let mut best = None;
    let mut nearest = f64::INFINITY;
    for &block in candidates {
        let distance = distance_to_rect(her, frontage_of(city, block));
        if distance >= tuning::OUT_OF_SIGHT && distance < nearest {
            nearest = distance;
            best = Some(block);
        }
    }
    best
}

/// Takes every stall of today's plans that stands in `lot` out of the day, the ground there drawn first, so that no unit
/// draws one after. A stall in the world is taken out as it stands; one that is not is spent. How many there were.
fn take_away_the_stalls(lot: Rect, around: &mut AroundHer<'_>, sender: &mut dyn SendsToHer) -> u32 {
    let ask = SendAsk::TheGroundRound(lot.center(), lot.size.length() * 0.5);
    sender.ask(ask, around);
    let plans: Vec<PlanId> = around.on.plans.ids().to_vec();
    let mut taken = 0;
    for id in plans {
        let plan = around.on.plans.plan(id);
        if plan.row().id() != STALLS
            || !plan.is_placed()
            || around.on.plans.today(id).is_spent()
            || !lot.has_point(plan.placed_at())
        {
            continue;
        }
        taken += 1;
        if let Some(stall) = around.events.of_plan(id) {
            around
                .events
                .tell(&mut around.on, Some(around.her), stall, EventWord::TakeAway);
        } else {
            around.on.plans.today_mut(id).spend();
            around.on.ground.release(BodyOwner::Plan(id));
        }
    }
    taken
}

#[cfg(test)]
mod tests;
