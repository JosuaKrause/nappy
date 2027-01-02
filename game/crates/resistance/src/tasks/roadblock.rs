//! **Day 13's roadblock**: one the day placed near where she read the mark, else one put across a section of a street
//! beside her routes in place of what it held. Nothing is added to the street in the walk. **Any roadblock answers the
//! task**, and its guard waits at the one she comes to ([`guard`]).

mod guard;

use super::arrow::{Arrow, Target};
use super::contact::{self, Touch};
use super::look_alikes::LookAlikes;
use super::{Lent, OnOffer, Task, kept, mark, near, way};
use base::{Cell, CellRect, OrderedMap, Random, TileType, Vec2, run_trace, words};
use facts::{EventId, EventPlan, WorldMap, mark_rings};
use guard::Guard;
use ports::{AroundHer, BuildAsk, LocationId, SendAsk, Sent, WayOnFoot};
use rows::resistance_steps::Step;
use rows::{EventDef, PlacementView};
use std::rc::Rc;

/// The tiles her paths reach, each with how far it is.
type Paths = OrderedMap<Cell, f64>;

#[derive(Default)]
pub(super) struct Roadblock {
    alike: Option<LookAlikes>,
    arrow: Arrow,
    guard: Guard,
}

impl Task for Roadblock {
    fn place(&mut self, step: &Step, _: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let (roadblock, ground) = way::openly_first(|by| a_way_leads_to_one(step, by, lent))?;
        let around = &mut *lent.around;
        around.reach.keep_a_way_to(None);
        self.alike = Some(LookAlikes::of(step, roadblock));
        self.arrow = Arrow::at(Target::Event(roadblock));
        let at = contact::there(around, roadblock)?.place;
        let lattice = around.on.ground.city()?.map.lattice();
        let (touch, reach) = contact::of_a_place(step, None, lattice);
        debug_assert_eq!(touch, Touch::Near);
        let mut offer = OnOffer::of_a_place(step.clone(), at, ground, touch, reach);
        offer.rider = Some(roadblock);
        Some(offer)
    }

    fn is_told_of(&mut self, offer: &OnOffer, lent: &mut Lent<'_, '_, '_>) {
        if let Some(roadblock) = offer.rider {
            self.guard.set_over(roadblock, lent);
        }
    }

    fn step(&mut self, delta: f64, offer: &mut OnOffer, lent: &mut Lent<'_, '_, '_>) {
        let Some(alike) = &mut self.alike else {
            return;
        };
        alike.follow_her(offer, lent);
        self.guard.grows_older(delta);
        if self.arrow.choose_in_time(delta, alike, lent) {
            self.guard.go_to(self.arrow.event(), lent.around);
        }
        self.arrow.sweep_on(alike, lent);
        let points_at = self.arrow.event();
        let side_decided = self.guard.note_her_approach(points_at, lent.around);
        if side_decided || self.guard.was_asked_to() != points_at {
            self.guard.go_to(points_at, lent.around);
        }
    }

    fn arrow(&self) -> Option<EventId> {
        self.arrow.event()
    }

    fn done(&mut self, _: &OnOffer, lent: &mut Lent<'_, '_, '_>) {
        self.guard.come_after_her(lent);
    }

    fn after(&mut self, _: f64, lent: &mut Lent<'_, '_, '_>) {
        if self.guard.is_held() {
            self.guard.come_after_her(lent);
        }
    }
}

/// The roadblock of the task and the tile she is sent to for it, once a way of the kind `by` is confirmed to that.
fn a_way_leads_to_one(
    step: &Step,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(EventId, Cell)> {
    let (roadblock, ground) = close_by(step, by, lent)?;
    let is_open = lent.ways.lead_to(
        ground,
        by,
        &mut |around| mark::nothing_stands_on(around, ground),
        lent.around,
        lent.task.confirms,
    );
    if !is_open {
        let line = format!(
            "step {}: no way stands to {} over ground that has drawn; it has no place",
            step.index,
            run_trace::tile(ground)
        );
        lent.around.trace.note("contact", line);
    }
    is_open.then_some((roadblock, ground))
}

/// The roadblock of the task and the tile she is sent to for it: the nearest of the day's own within each of three
/// distances in turn, else one swapped in.
fn close_by(
    step: &Step,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(EventId, Cell)> {
    let row = lent.around.rows.by_id(step.task_event_id)?;
    let her = lent.around.her.place;
    let rings = mark_rings(lent.around.on.ground.city()?.map.lattice());
    let farthest = *rings.last().expect("three of them");
    // Before her paths are walked: a body a unit draws later must not shut one.
    near::draw_the_ground(farthest, lent);
    let around = &mut *lent.around;
    let paths = paths_from(her, farthest, around);
    for &reach in &rings {
        let Some((at, ground)) = the_days_nearest(&row, &paths, (reach, by), around) else {
            continue;
        };
        if let Some(roadblock) = kept::the_days_own(row.id(), at, around) {
            let line = format!(
                "the task takes the roadblock the day placed at {}, {}px from the mark",
                run_trace::tile(around.on.ground.world_to_tile(at)),
                words::fixed(at.distance_to(her), 0)
            );
            around.trace.note("contact", line);
            return Some((roadblock, ground));
        }
    }
    if let Some(swapped) = swapped_in(&row, &paths, by, lent) {
        return Some(swapped);
    }
    let line = format!(
        "no roadblock the day placed is within {}px of her paths and no section beside her routes can take one; the task has no roadblock",
        words::fixed(farthest, 0)
    );
    lent.around.trace.note("contact", line);
    None
}

/// The tiles her paths reach nearer than `far`, her own tile not among them. None where she stands on no ground.
fn paths_from(her: Vec2, far: f64, around: &mut AroundHer<'_>) -> Paths {
    let Some(city) = around.on.ground.city() else {
        return Paths::new();
    };
    let start = city.world_to_tile(her);
    if !city.map.is_walkable(start) {
        return Paths::new();
    }
    let center = city.tile_to_world(start);
    let mut paths = Paths::new();
    for (tile, distance) in around.reach.paths_within(city, &[start], center, far) {
        if tile != start {
            paths.insert(tile, distance);
        }
    }
    paths
}

/// Where the nearest roadblock the day placed stands, of those she can touch from ground her paths reach within `reach`,
/// and that ground. No body of a district door or of the wall is one.
fn the_days_nearest(
    row: &EventDef,
    paths: &Paths,
    (reach, by): (f64, WayOnFoot),
    around: &AroundHer<'_>,
) -> Option<(Vec2, Cell)> {
    let plans = &*around.on.plans;
    let mut nearest = None;
    let mut nearest_far = f64::INFINITY;
    for &id in plans.ids() {
        let plan = plans.plan(id);
        if !plan.is_placed()
            || plans.today(id).is_spent()
            || plan.row_id() != row.id()
            || plan.is_door()
            || plan.is_in_the_wall()
        {
            continue;
        }
        if let Some((tile, far)) = touched_from(plan, paths, (reach, by), around)
            && far < nearest_far
        {
            nearest = Some((plan.placed_at(), tile));
            nearest_far = far;
        }
    }
    nearest
}

/// The nearest tile along her paths she can touch `plan` from, nearer than `reach`, and how far it is.
fn touched_from(
    plan: &EventPlan,
    paths: &Paths,
    (reach, by): (f64, WayOnFoot),
    around: &AroundHer<'_>,
) -> Option<(Cell, f64)> {
    let map = around.on.ground.city()?.map;
    let tiles = facts::tiles_touching(map, plan);
    nearest_of(tiles.into_iter(), paths, by, around).filter(|&(_, far)| far < reach)
}

/// The nearest along her paths of the tiles a way of the kind `by` leads to from home, of two as near the first.
fn nearest_of(
    tiles: impl Iterator<Item = Cell>,
    paths: &Paths,
    by: WayOnFoot,
    around: &AroundHer<'_>,
) -> Option<(Cell, f64)> {
    let mut nearest: Option<(Cell, f64)> = None;
    for tile in tiles {
        let Some(&far) = paths.get(&tile) else {
            continue;
        };
        if nearest.is_none_or(|(_, best)| far < best) && around.reach.reaches(tile, by) {
            nearest = Some((tile, far));
        }
    }
    nearest
}

fn tiles_in(area: CellRect) -> impl Iterator<Item = Cell> {
    let (from, to) = (area.position, area.end());
    (from.y..to.y).flat_map(move |y| (from.x..to.x).map(move |x| Cell::new(x, y)))
}

/// The roadblock put across the nearest section beside her routes that takes it, nothing of either in her view: first
/// among those her paths of now reach, then over the whole city.
fn swapped_in(
    row: &Rc<EventDef>,
    paths: &Paths,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(EventId, Cell)> {
    let row = row.for_day(lent.day);
    let her = lent.around.her.place;
    let found = section_to_swap(&row, paths, by, lent).or_else(|| {
        let whole = lent.around.on.ground.city()?.world_size().length();
        let paths = paths_from(her, whole, lent.around);
        section_to_swap(&row, &paths, by, lent)
    });
    let (section, roadblock, ground) = found?;
    let ask = SendAsk::InASection(section, Box::new(roadblock));
    let Sent::Placed(plans) = lent.task.sender.ask(ask, lent.around) else {
        return None;
    };
    let around = &mut *lent.around;
    let id = around.events.of_plan(*plans.first()?)?;
    let at = contact::there(around, id)?.body_place;
    let line = format!(
        "the task's roadblock is put across a section at {}, {}px from the mark",
        run_trace::tile(around.on.ground.world_to_tile(at)),
        words::fixed(at.distance_to(her), 0)
    );
    around.trace.note("contact", line);
    Some((id, ground))
}

/// The section nearest along `paths` that takes the roadblock, the roadblock as it stands across it, and the ground there
/// she is sent to.
fn section_to_swap(
    row: &Rc<EventDef>,
    paths: &Paths,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(LocationId, EventPlan, Cell)> {
    let around = &*lent.around;
    let mut ranked: Vec<(f64, LocationId)> = Vec::new();
    for id in around.book.sections_in(PlacementView::RouteAdjacent) {
        let Some(section) = around.book.get(id) else {
            continue;
        };
        if let Some((_, far)) = nearest_of(tiles_in(section.tiles()), paths, by, around) {
            ranked.push((far, id));
        }
    }
    base::sort::sort_custom(&mut ranked, |one, other| one.0 < other.0);
    ranked.into_iter().find_map(|(_, id)| {
        let across = across_the_section(row, id, lent.around)?;
        if shows(row, across.body_at(), lent.around) {
            return None;
        }
        // Asked anew: what was drawn for the way to a section refused before may have shut the tile it was ranked by.
        let tiles = lent.around.book.get(id)?.tiles();
        let (ground, _) = nearest_of(tiles_in(tiles), paths, by, lent.around)?;
        // It replaces what the section holds, so nothing more is asked of the tile.
        let is_open = lent
            .ways
            .lead_to(ground, by, &mut |_| true, lent.around, lent.task.confirms);
        (is_open && may_be_replaced(id, lent.around)).then_some((id, across, ground))
    })
}

/// Whether nothing the section holds is in her view or one of the city's fixed parts.
fn may_be_replaced(section: LocationId, around: &AroundHer<'_>) -> bool {
    let (Some(section), Some(city)) = (around.book.get(section), around.on.ground.city()) else {
        return false;
    };
    let area = city.tile_rect_to_world(section.tiles());
    let plans = &*around.on.plans;
    plans.ids().iter().all(|&id| {
        let (plan, today) = (plans.plan(id), plans.today(id));
        !plan.is_placed()
            || today.is_spent()
            || !area.has_point(plan.placed_at())
            || !(plan.is_a_fixed_part()
                || shows(plan.row(), today.where_it_stands_now(plan), around))
    })
}

/// Whether any of `row`'s drawing with its feet at `at` would be in her view.
fn shows(row: &EventDef, at: Vec2, around: &AroundHer<'_>) -> bool {
    let drawing = rows::event_boxes::footprint_of(around.sizes, row);
    !mark::is_unseen(around, drawing, at)
}

/// The roadblock across the section: on the tile of its road nearest its middle where it stands over the foot of nothing.
/// None on the main road.
fn across_the_section(
    row: &Rc<EventDef>,
    section: LocationId,
    around: &AroundHer<'_>,
) -> Option<EventPlan> {
    let city = around.on.ground.city()?;
    let section = around.book.get(section)?;
    if city.map.is_main_road_segment(section.segment()?) {
        return None;
    }
    let middle = city.world_to_tile(section.center());
    let mut roads: Vec<Cell> = tiles_in(section.tiles())
        .filter(|&tile| city.tile_at(tile) == TileType::Road)
        .collect();
    roads.sort_unstable_by_key(|tile| {
        let (x, y) = (i64::from(tile.x - middle.x), i64::from(tile.y - middle.y));
        (x * x + y * y, tile.y, tile.x)
    });
    // It stands still, so it draws nothing from this stream.
    let mut nothing = Random::new(0);
    roads.into_iter().find_map(|tile| {
        let ask = BuildAsk {
            row: Rc::clone(row),
            tile,
            within: CellRect::default(),
            passes_todays_bodies: false,
        };
        let plan = around.builds.build(city, &ask, &mut nothing)?;
        let over = ports::stands_over_a_foot(city, plan.row(), plan.placed_at(), plan.faces());
        (!over).then_some(plan)
    })
}

#[cfg(test)]
mod tests;
