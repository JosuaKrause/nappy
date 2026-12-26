//! What is laid on the city of one day, and the tags of the run: the object the street, the ground, the houses and the
//! posters ask (`ports::Dressing`). Replaces the garbage and litter half of `src/city/city.gd`.

use crate::graffiti::{Graffiti, GraffitiPlaces};
use crate::sacks::{self, Sacks};
use crate::taken::{AsWalked, AtDawn, TakenGround};
use crate::{ground, litter};
use base::{Cell, Rect, Vec2};
use facts::{BodyOwner, CityMap, CityNow, EventPlan, Today, WorldMap};
use ports::{DaysPlans, TagNow, WhatComesToStand};
use std::rc::Rc;

/// The day's sacks and litter, and the run's tags.
pub struct Dressing {
    map: Rc<CityMap>,
    graffiti: Graffiti,
    sacks: Option<Sacks>,
    litter: Vec<(&'static str, Vec2)>,
    /// The litter and then the sacks, kept as `laid()` answers.
    laid: Vec<(&'static str, Vec2)>,
}

impl Dressing {
    pub fn new(map: Rc<CityMap>) -> Self {
        Self {
            map,
            graffiti: Graffiti::default(),
            sacks: None,
            litter: Vec::new(),
            laid: Vec::new(),
        }
    }

    /// The places of the run's tags, once the walls are known.
    pub fn lay_the_tags(&mut self, places: GraffitiPlaces) {
        self.graffiti = Graffiti::new(places);
    }

    /// The tags follow the tasks done.
    pub fn count_the_tasks(&mut self, progress: i64) {
        self.graffiti.count_the_tasks(progress);
    }

    pub fn has_a_place_at(&self, tile: Cell) -> bool {
        self.graffiti.has_a_place_at(tile)
    }

    /// How many tags stand.
    pub fn standing(&self) -> usize {
        self.graffiti.standing()
    }

    /// Lays the litter and the sacks of `day` on the city, once the day's plans are placed: nothing lies on a plan,
    /// before a way into a house (`kept_free`) or, for what is solid, on the wall where sheets are pasted
    /// (`kept_open`, which counts from the day the large heaps come).
    pub fn lay_the_day(
        &mut self,
        today: &mut Today,
        day: i64,
        plans: &[EventPlan],
        kept_free: &[Rect],
        kept_open: &[Rect],
    ) {
        self.take_away_the_sacks(today);
        let kept_open = if day >= sacks::LARGE_DAY {
            kept_open
        } else {
            &[]
        };
        let mut sacks = Sacks::new(day, TakenGround::new(plans, kept_free, kept_open));
        let city = CityNow {
            map: &self.map,
            today,
        };
        let stretch = city.map.stretch();
        let sites = match stretch {
            Some(stretch) => sacks::scene_sites(city, &stretch.props),
            None => sacks::sites_on(city, day),
        };
        let out = sacks.put_out(city, &AtDawn(plans), &sites);
        self.litter = match stretch {
            Some(stretch) => litter::scene_litter(&stretch.litter),
            None => litter::placed(city, day)
                .into_iter()
                .filter(|&(_, at)| !city.map.is_void(city.world_to_tile(at)))
                .collect(),
        };
        for at in out {
            write_on(today, &self.map, &sacks, at);
        }
        self.sacks = Some(sacks);
        self.list();
    }

    fn take_away_the_sacks(&mut self, today: &mut Today) {
        if let Some(sacks) = self.sacks.take() {
            for (at, _) in sacks.placed() {
                today.release_obstruction(BodyOwner::Garbage(at as u32));
            }
        }
    }

    /// The tiles under the large heaps the last day of the run would put along the front walls, were nothing planned:
    /// ground a day's plan is asked to keep off.
    pub fn before_a_large_heap(&self, today: &Today, kept_free: &[Rect]) -> Vec<Cell> {
        if self.map.stretch().is_some() {
            return Vec::new();
        }
        let city = CityNow {
            map: &self.map,
            today,
        };
        let last = base::tuning::RUN_LENGTH_DAYS;
        let piles: Vec<sacks::Site> = sacks::sites_on(city, last)
            .into_iter()
            .filter(|site| site.pile && site.wall == Cell::UP)
            .collect();
        let mut heaps = Sacks::new(last, TakenGround::new(&[], kept_free, &[]));
        heaps.put_out(city, &AtDawn(&[]), &piles);
        heaps
            .placed()
            .filter(|(_, placed)| placed.stops_her())
            .flat_map(|(_, placed)| placed.tiles_under(city.grid()))
            .collect()
    }

    fn list(&mut self) {
        self.laid.clone_from(&self.litter);
        if let Some(sacks) = &self.sacks {
            let map = &self.map;
            self.laid.extend(
                sacks
                    .placed()
                    .filter(|(_, placed)| !map.is_void(map.grid().tile_at(placed.at)))
                    .map(|(_, placed)| (placed.picture(), placed.at)),
            );
        }
    }
}

/// A solid heap is ground nobody walks through while it stands.
fn write_on(today: &mut Today, map: &CityMap, sacks: &Sacks, at: usize) {
    let Some((_, placed)) = sacks.placed().find(|&(other, _)| other == at) else {
        return;
    };
    if placed.stops_her() && !map.is_void(map.grid().tile_at(placed.at)) {
        today.obstruct_tiles(
            BodyOwner::Garbage(at as u32),
            &placed.tiles_under(map.grid()),
            true,
        );
    }
}

impl ports::Dressing for Dressing {
    fn ground_of(&self, city: CityNow<'_>, tile: Cell, day: u32) -> i64 {
        ground::ground_of(city, tile, i64::from(day))
    }

    fn alley_piles(&self, city: CityNow<'_>, day: u32) -> Vec<Cell> {
        sacks::alley_pile_tiles(city, i64::from(day))
    }

    fn laid(&self) -> &[(&'static str, Vec2)] {
        &self.laid
    }

    fn make_way_for(
        &mut self,
        what: WhatComesToStand<'_>,
        plans: &dyn DaysPlans,
        today: &mut Today,
    ) {
        let Some(sacks) = &mut self.sacks else {
            return;
        };
        let city = CityNow {
            map: &self.map,
            today,
        };
        let (gone, new) = sacks.make_way_for(city, &AsWalked(plans), what, what.plan(plans));
        for &at in &gone {
            today.release_obstruction(BodyOwner::Garbage(at as u32));
        }
        for at in new {
            write_on(today, &self.map, sacks, at);
        }
        if !gone.is_empty() {
            self.list();
        }
    }

    fn tag_at(&self, tile: Cell) -> Option<TagNow> {
        self.graffiti.tag_at(tile)
    }

    fn keeps_bare(&self, tile: Cell) -> bool {
        self.graffiti.keeps_bare(tile)
    }
}

#[cfg(test)]
mod tests;
