//! What is drawn by lot at dawn and where in the street it is put: the book of the day's places, the units they are
//! drawn in, each unit's draw from its bag, the judge of a place and what can be walked to today.
//!
//! The root makes [`DawnDraws`] once and lends it to whoever plans a day, as [`ports::MakesTheDraw`].
//!
//! | Module | Holds |
//! |---|---|
//! | `places` | the book of places: what holds which |
//! | `units` | the units of the day and which touch which |
//! | `room`, `fills` | what a unit has left to speak for, and what its bag holds |
//! | `job`, `draw` | one unit's draw, and the order the units draw in |
//! | `ground` | the judge of a place for a row |
//! | `paths` | the ground the day's plans shut, and her paths over the rest |
//! | `reach` | the ground she can get to from home |

mod draw;
mod fills;
mod ground;
mod job;
mod paths;
mod places;
mod reach;
mod room;
mod units;

#[cfg(test)]
mod tests;

use facts::{CityNow, DayWalk, EventPlan};
use ports::{
    BuildsPlans, DawnsDraw, DayPaths, DayReach, DrawAsk, GroundForRows, JudgeAsk, LocationId,
    MakesBags, MakesTheDraw, PlaceBook, PlaceJudge, RoomOnTheStreet,
};
use rows::EventDef;
use std::cell::RefCell;
use std::rc::Rc;

use base::OrderedMap;
use base::hash::hash_text;

use crate::draw::UnitDraw;
use crate::fills::{Bags, Fills};
use crate::job::Settings;
use crate::units::Units;

/// The maker of what a dawn is drawn with. It keeps nothing.
#[derive(Clone, Copy, Debug, Default)]
pub struct DawnDraws;

/// The bag each unit of the day draws from: one for the whole walk where the day holds one, on a stream of its own,
/// else the day's fills.
fn bags_of(asked: &DrawAsk<'_>, ground: Rc<dyn GroundForRows>, makes: &dyn MakesBags) -> Bags {
    let walk_bag = asked.spec.walk_bag();
    if walk_bag.is_empty() {
        return Bags::Fills(Box::new(Fills::new(
            asked.rows,
            asked.spec.day_number(),
            asked.spec.share_of_walls_drawn(),
            ground,
            makes.kept(),
        )));
    }
    let fill: Vec<(Option<&'static str>, u32)> = walk_bag
        .iter()
        .map(|(marble, count)| {
            let row = (*marble != rows::day_spec::EMPTY_MARBLE).then_some(*marble);
            (row, *count as u32)
        })
        .collect();
    let seed = hash_text(&format!("{}:walk-bag", asked.seed));
    Bags::Walk(Rc::new(RefCell::new(makes.bag(&fill, seed))))
}

impl MakesTheDraw for DawnDraws {
    fn book(&self, city: CityNow<'_>, walk: &DayWalk) -> Box<dyn PlaceBook> {
        Box::new(places::Book::of(city, walk))
    }

    fn judge(
        &self,
        asked: &JudgeAsk<'_>,
        builds: Rc<dyn BuildsPlans>,
        ground: Rc<dyn GroundForRows>,
        room: Box<dyn RoomOnTheStreet>,
    ) -> Box<dyn PlaceJudge> {
        Box::new(ground::Ground::new(asked, builds, ground, room))
    }

    fn draw(
        &self,
        city: CityNow<'_>,
        asked: &DrawAsk<'_>,
        book: &dyn PlaceBook,
        judge: Box<dyn PlaceJudge>,
        bags: &dyn MakesBags,
    ) -> Box<dyn DawnsDraw> {
        let lattice = city.map.lattice();
        let ids: Vec<LocationId> = book.all();
        let locations: Vec<_> = ids
            .iter()
            .map(|id| (*id, job::location(book, *id)))
            .collect();
        let units = Units::of(lattice, &locations, asked.seed);
        let mut rows: OrderedMap<&'static str, Rc<EventDef>> = OrderedMap::new();
        for row in asked.rows {
            rows.insert(row.id(), Rc::clone(row));
        }
        let bags = bags_of(asked, judge.ground(), bags);
        let settings = Settings {
            rows,
            spec: asked.spec.clone(),
        };
        Box::new(UnitDraw::new(
            units,
            judge,
            bags,
            settings,
            asked.placed,
            lattice.longest_period_px(),
        ))
    }

    fn reach(&self, city: CityNow<'_>, placed: &[&EventPlan]) -> Box<dyn DayReach> {
        Box::new(reach::Reach::of(city, placed))
    }

    fn paths(&self, city: CityNow<'_>, placed: &[&EventPlan]) -> Box<dyn DayPaths> {
        Box::new(paths::Paths::of(city, placed))
    }
}
