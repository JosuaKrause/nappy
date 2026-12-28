//! What is laid on the city of one day, and the tags of the run: the object the street, the ground, the houses and the
//! posters ask (`ports::Dressing`). Replaces the garbage and litter half of `src/city/city.gd`.

use crate::graffiti::{Graffiti, GraffitiPlaces};
use crate::sacks::{self, Sacks};
use crate::taken::{AsWalked, Asked, AtDawn, TakenGround};
use crate::{ground, litter};
use base::{Cell, Rect, Vec2};
use facts::{BodyOwner, ChalkMarks, CityMap, CityNow, EventPlan, Today, WorldMap};
use ports::{
    DaysPlans, Solid, SolidNearHer, SolidOf, SolidShape, SolidThings, TagNow, WhatComesToStand,
};
use std::rc::Rc;

/// The day's sacks and litter, and the run's tags.
///
/// **A day has two moments here, in this order**: `begin_the_day()` takes away what yesterday left, and `lay_the_day()`
/// lays today's once the day's plans are placed. Whoever makes the plans tells each at once
/// (`ports::Dressing::make_way_for()`), which between the two finds nothing that could be in its way.
pub struct Dressing {
    shown: Rc<CityMap>,
    whole: Rc<CityMap>,
    graffiti: Graffiti,
    garbage: Option<Garbage>,
    litter: Vec<(&'static str, Vec2)>,
    /// The litter and then the sacks, kept as `laid()` answers.
    laid: Vec<(&'static str, Vec2)>,
}

/// The garbage of a day that is laid.
struct Garbage {
    sacks: Sacks,
    /// Where a chalk mark may stand today, on the ground she walks.
    marks: ChalkMarks,
    /// The numbers of those outside what an authored scene shows: they keep their ground from the next one, and are
    /// neither drawn nor solid.
    unseen: Vec<usize>,
}

impl Dressing {
    /// **An authored scene hands two maps of its city**: `shown`, with the scene's edges, which is what she walks in and
    /// where the litter lies; and `whole`, that map's `CityMap::whole_city()`, on which a day's garbage is laid. Where
    /// the scene ends is no wall, and garbage laid on `shown` would lean on it. In a run both are the one map there is.
    pub fn new(shown: Rc<CityMap>, whole: Rc<CityMap>) -> Self {
        Self {
            shown,
            whole,
            graffiti: Graffiti::default(),
            garbage: None,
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

    /// Takes away yesterday's garbage with its solid ground on `today`, and yesterday's litter; the tags stay. **The root
    /// calls it as a day begins, with the clearing of yesterday's bodies (`Today::clear_day_obstructions()`) and before
    /// the first plan of the day is made**: yesterday's garbage knows yesterday's plans by their numbers, and a plan of
    /// today that it is told of would be asked under a number of the other list.
    pub fn begin_the_day(&mut self, today: &mut Today) {
        if let Some(garbage) = self.garbage.take() {
            for (at, _) in garbage.sacks.placed() {
                today.release_obstruction(BodyOwner::Garbage(at as u32));
            }
        }
        self.laid.clear();
    }

    /// Lays the litter and the garbage of `day` on the city, once `today` is painted for it and the day's `plans` are
    /// placed. Asked again it lays them anew.
    ///
    /// **`kept_free` is all the ground no garbage touches**: the ways into the houses (`ports::Fronts::doorways()`)
    /// *and* what shuts the streets today, the ground under each barrier, each crane and each road that is dug up.
    /// Without the second, sacks lie under the barriers of a closed street. `kept_open` is the wall where sheets are
    /// pasted (`ports::Fronts::sheet_ground()`), which only what is solid keeps off, from the day the large heaps come.
    pub fn lay_the_day(
        &mut self,
        today: &mut Today,
        day: i64,
        plans: &[EventPlan],
        kept_free: &[Rect],
        kept_open: &[Rect],
    ) {
        self.begin_the_day(today);
        let kept_open = if day >= sacks::LARGE_DAY {
            kept_open
        } else {
            &[]
        };
        let shown = CityNow {
            map: &self.shown,
            today,
        };
        let marks = ChalkMarks::of(shown);
        let stretch = self.shown.stretch();
        self.litter = match stretch {
            Some(stretch) => litter::scene_litter(&stretch.litter),
            None => litter::placed(shown, day, &marks)
                .into_iter()
                .filter(|&(_, at)| shows(&self.shown, at))
                .collect(),
        };
        let city = CityNow {
            map: &self.whole,
            today,
        };
        // In a run the map she walks in is the whole city, and so are its marks.
        let of_the_whole = (!Rc::ptr_eq(&self.shown, &self.whole)).then(|| ChalkMarks::of(city));
        let sites = match stretch {
            Some(stretch) => sacks::scene_sites(city, &stretch.props),
            None => sacks::sites_on(city, day),
        };
        let mut sacks = Sacks::new(day, TakenGround::new(plans, kept_free, kept_open));
        let on = Asked {
            city,
            plans: &AtDawn(plans),
            marks: of_the_whole.as_ref().unwrap_or(&marks),
        };
        let out = sacks.put_out(on, &sites);
        let mut garbage = Garbage {
            sacks,
            marks,
            unseen: Vec::new(),
        };
        for at in out {
            garbage.write_on(today, &self.whole, at);
        }
        self.garbage = Some(garbage);
        self.list();
    }

    /// The tiles under the large heaps the last day of the run would put along the front walls, were nothing planned:
    /// ground a day's plan is asked to keep off. Here `kept_free` is the ways into the houses alone, since it is asked
    /// once, as the city is built, before any street is shut.
    pub fn before_a_large_heap(&self, today: &Today, kept_free: &[Rect]) -> Vec<Cell> {
        if self.shown.has_stretch() {
            return Vec::new();
        }
        let city = CityNow {
            map: &self.shown,
            today,
        };
        let last = base::tuning::RUN_LENGTH_DAYS;
        let piles: Vec<sacks::Site> = sacks::sites_on(city, last)
            .into_iter()
            .filter(|site| site.pile && site.wall == Cell::UP)
            .collect();
        let mut heaps = Sacks::new(last, TakenGround::new(&[], kept_free, &[]));
        let on = Asked {
            city,
            plans: &AtDawn(&[]),
            marks: &ChalkMarks::of(city),
        };
        heaps.put_out(on, &piles);
        heaps
            .placed()
            .filter(|(_, placed)| placed.stops_her())
            .flat_map(|(_, placed)| placed.tiles_under(city.grid()))
            .collect()
    }

    fn list(&mut self) {
        self.laid.clone_from(&self.litter);
        if let Some(garbage) = &self.garbage {
            self.laid.extend(
                garbage
                    .sacks
                    .placed()
                    .filter(|(at, _)| !garbage.unseen.contains(at))
                    .map(|(_, placed)| (placed.picture(), placed.at)),
            );
        }
    }
}

/// Whether `at` is in what `map` shows of its city: the stretch of a scene that lays one, whether or not its edges
/// stand, or the window of one that shows its city through a window.
fn shows(map: &CityMap, at: Vec2) -> bool {
    let tile = map.grid().tile_at(at);
    if map.has_stretch() {
        return map.in_stretch(tile);
    }
    !map.shows_a_part() || map.scene().is_none_or(|scene| scene.window.has_cell(tile))
}

impl Garbage {
    /// Has the thing `at` be seen on the ground that `map` shows. A solid heap there is ground nobody walks through.
    fn write_on(&mut self, today: &mut Today, map: &CityMap, at: usize) {
        let Some((_, placed)) = self.sacks.placed().find(|&(other, _)| other == at) else {
            return;
        };
        if !shows(map, placed.at) {
            self.unseen.push(at);
        } else if placed.stops_her() {
            let tiles = placed.tiles_under(map.grid());
            today.obstruct_tiles(BodyOwner::Garbage(at as u32), &tiles, true);
        }
    }
}

/// What of the day's garbage stops her: the large heaps alone, each as the rectangles of its sacks and its chair drawn
/// out to the wall it leans on. One that stands where an authored scene shows nothing stops nobody. Replaces the body
/// of `Prop._add_the_heap()`.
impl SolidThings for Dressing {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        let Some(garbage) = &self.garbage else {
            return;
        };
        let shown = garbage
            .sacks
            .heaps()
            .filter(|(at, _)| !garbage.unseen.contains(at));
        for (_, heap) in shown {
            let near = heap.solid().filter(|rect| rect.intersects(within));
            out.extend(near.map(|rect| Solid {
                at: rect.center(),
                axis: Vec2::RIGHT,
                shape: SolidShape::Rectangle(rect.size * 0.5),
                of: SolidOf::StreetThing,
            }));
        }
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
        let Some(garbage) = &mut self.garbage else {
            return;
        };
        let on = Asked {
            city: CityNow {
                map: &self.shown,
                today,
            },
            plans: &AsWalked(plans),
            marks: &garbage.marks,
        };
        let (gone, new) = garbage.sacks.make_way_for(on, what, what.plan(plans));
        for &at in &gone {
            today.release_obstruction(BodyOwner::Garbage(at as u32));
        }
        garbage.unseen.retain(|at| !gone.contains(at));
        for at in new {
            garbage.write_on(today, &self.shown, at);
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

    fn has_a_tag_place(&self, tile: Cell) -> bool {
        self.graffiti.has_a_place_at(tile)
    }
}

#[cfg(test)]
pub(crate) mod tests;
