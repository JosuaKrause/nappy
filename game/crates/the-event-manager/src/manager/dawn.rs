//! What a dawn decides between its parts: which streets are taken before anything is drawn, what the day's rows are judged
//! among, and the order of the finished list. Replaces `src/events/simulation/day_planner.gd`.
//!
//! The root makes each result of a dawn from those before it ([`facts::record`]). It calls these three in between, in this
//! order: [`hold_the_streets`] before the seals are laid, [`before_the_rows`] once they are, and
//! [`BeforeTheRows::with_the_rows`] on what `dawn-phases` made of it.
//!
//! **What stands is planned before the rows**, so that no row is drawn onto a street that is shut: ground is refused before
//! it is taken, and nothing placed is mended afterwards.

use base::{CellRect, Vec2};
use facts::plan::day_events::{CalmAreas, DayEvents};
use facts::plan::placing::target_ground;
use facts::{
    CityMap, CityNow, DayPlan, EventPlan, HeldFor, RegionPlan, RoadClosure, RunState, Today,
};
use rows::resistance_steps::guarded_row_on;
use rows::{DaySpec, EventCatalogue, EventDef};
use std::rc::Rc;

/// The streets the day has taken before its seals and rows: those that are closed, those of the regions' walls and doors,
/// and those round her home.
pub fn hold_the_streets(
    today: &mut Today,
    map: &CityMap,
    spec: &DaySpec,
    closures: &[RoadClosure],
    regions: &RegionPlan,
) {
    today.clear_day_holds();
    for street in closures.iter().filter_map(RoadClosure::street_key) {
        today.hold_segment(street, HeldFor::Closure);
    }
    for wall in regions.wall_segments() {
        today.hold_segment(wall.key(), HeldFor::Wall);
    }
    for door in regions.door_segments() {
        today.hold_segment(door.key(), HeldFor::Door);
    }
    if spec.keeps_the_home_streets_clear() {
        let block = map.home_block_coordinate();
        let home = CellRect::new(block.x, block.y, 1, 1);
        for street in map.street_network().around_blocks(home) {
            today.hold_segment(street.key(), HeldFor::Home);
        }
    }
}

/// What the day's rows are drawn among.
#[derive(Clone, Debug)]
pub struct BeforeTheRows {
    /// The seals and then the bodies of the regions' walls, which stand whatever is drawn.
    pub standing: Vec<EventPlan>,
    /// Where the day's doors stand. The ground she is let out on beside each is kept clear.
    pub doors: Vec<Vec2>,
    pub calm: CalmAreas,
    /// Day 13's roadblock, one of which stands beside her routes wherever she reads its mark; `None` on other days.
    pub roadblock: Option<Rc<EventDef>>,
}

/// What stands before a day's rows are drawn, each seal and each wall saying from here on that it is one: the task of day
/// 13 takes none of them for a roadblock.
pub fn before_the_rows(
    city: CityNow<'_>,
    run: &RunState,
    day: i64,
    rows: &EventCatalogue,
    mut seals: Vec<EventPlan>,
    regions: &RegionPlan,
) -> BeforeTheRows {
    seals.iter_mut().for_each(EventPlan::stand_as_a_seal);
    let mut walls = regions.wall_plans().to_vec();
    walls.iter_mut().for_each(EventPlan::stand_in_the_wall);
    let target = target_ground(city, day, Some(regions));
    let guarded = rows.by_id(guarded_row_on(day));
    let heat = run.resistance().progress();
    seals.append(&mut walls);
    BeforeTheRows {
        standing: seals,
        doors: regions
            .door_plans()
            .iter()
            .map(EventPlan::placed_at)
            .collect(),
        calm: CalmAreas::of(city, &run.settled_this_act(), day, &target),
        roadblock: guarded.map(|row| rows.heated(&row, heat)),
    }
}

impl BeforeTheRows {
    /// The day's plan: its rows in the order they were placed, the seals, the walls, the doors. The order is kept for the
    /// day, since it decides who comes into the world first.
    pub fn with_the_rows(self, events: &DayEvents, regions: &RegionPlan) -> DayPlan {
        let spoiled = self.calm.blocks().into_iter();
        let spoiled = spoiled.filter(|block| events.is_spoiled(*block));
        let spoiled = spoiled.map(|block| self.calm.rect_of(block)).collect();
        let mut plans = events.placements().to_vec();
        plans.extend(self.standing);
        plans.extend_from_slice(regions.door_plans());
        DayPlan::new(
            plans,
            regions.gates().clone(),
            self.doors,
            self.calm,
            spoiled,
        )
    }
}
