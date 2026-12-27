//! What a unit's bag holds: the day's fills, one for each view and kind of ground, or one bag for the whole walk.
//!
//! Replaces `src/events/model/unit_fills.gd`, `unit_bags.gd` and `whole_walk_bag.gd`.

use base::floats::roundi;
use base::hash::hash_text;
use base::{BlockerRole, OrderedMap};
use ports::{GroundForRows, MakesBags, ViewBag};
use rows::event_def::StreetShare;
use rows::event_rules::role_for;
use rows::placement_density::events_per_hundred;
use rows::placement_ground::Kind;
use rows::{EventDef, PlacementView};
use std::cell::RefCell;
use std::rc::Rc;

use crate::units::Unit;

/// How many marbles one fill holds: enough that the lightest row of the thinnest cell is several marbles and not one
/// rounded up.
const MARBLES: i64 = 100_000;

/// A fill: so many marbles of each row, `None` for the marble that says nothing stands here, in the order a draw walks
/// over them.
pub(crate) type Fill = Vec<(Option<&'static str>, u32)>;

/// A unit's bag, shared with the walk where there is one bag for all of it.
pub(crate) type Bag = Rc<RefCell<Box<dyn ViewBag>>>;

/// Which bag a unit draws from.
pub(crate) enum Bags {
    /// A day's: a fresh bag for each draw of a unit, on a stream of the unit's own, so that what a far unit drew
    /// changes nothing here.
    Fills(Box<Fills>),
    /// One bag every unit draws from, so the mix is the bag's over each fill of it and not over each street.
    Walk(Bag),
}

impl Bags {
    pub(crate) fn bag_for(&mut self, unit: &Unit) -> Bag {
        match self {
            Self::Walk(bag) => Rc::clone(bag),
            Self::Fills(fills) => fills.bag_for(unit),
        }
    }
}

/// The day's fills, each worked out the first time a unit of its view and ground draws.
pub(crate) struct Fills {
    rows: Vec<Rc<EventDef>>,
    day: i64,
    /// The share of its wall rows the day draws.
    wall_share: f64,
    ground: Rc<dyn GroundForRows>,
    makes: Rc<dyn MakesBags>,
    kept: OrderedMap<(PlacementView, Kind), Fill>,
}

impl Fills {
    pub(crate) fn new(
        rows: &[Rc<EventDef>],
        day: i64,
        wall_share: f64,
        ground: Rc<dyn GroundForRows>,
        makes: Rc<dyn MakesBags>,
    ) -> Self {
        Self {
            rows: rows.to_vec(),
            day,
            wall_share,
            ground,
            makes,
            kept: OrderedMap::new(),
        }
    }

    fn bag_for(&mut self, unit: &Unit) -> Bag {
        let seed = hash_text(&format!(
            "{}:{}:bag:{}",
            unit.stream().seed(),
            unit.name,
            unit.view as i64
        ));
        let key = (unit.view, unit.kind);
        if !self.kept.has(&key) {
            let fill = self.work_out(unit.view, unit.kind);
            self.kept.insert(key, fill);
        }
        let fill = self.kept.get(&key).expect("worked out above");
        Rc::new(RefCell::new(self.makes.bag(fill, seed)))
    }

    /// The fill of `view` and `ground`: the cell's events in a hundred as row marbles, each row's share of them its
    /// weight over every row's weighed with its walls in full, and empty the rest.
    fn work_out(&self, view: PlacementView, ground: Kind) -> Fill {
        let per_hundred = events_per_hundred(&view, ground, self.day);
        let mut whole = 0.0;
        let mut weights: Vec<(&'static str, f64)> = Vec::new();
        for row in &self.rows {
            let on_ground = row.weight_on(ground) * speaks_for(row, ground);
            whole += on_ground * self.in_view(row, view, 1.0);
            let weight = on_ground * self.in_view(row, view, self.wall_share);
            if weight > 0.0 {
                weights.push((row.id(), weight));
            }
        }
        if whole <= 0.0 || per_hundred <= 0.0 {
            return vec![(None, 1)];
        }
        let mut fill = Fill::new();
        let mut taken = 0;
        for (id, weight) in weights {
            let count = roundi(weight / whole * per_hundred / 100.0 * MARBLES as f64).max(1);
            fill.push((Some(id), count as u32));
            taken += count;
        }
        fill.push((None, (MARBLES - taken).max(1) as u32));
        fill
    }

    /// A row's weight in `view`: its own times what the view is to its role on the day, a wall's scaled by
    /// `wall_share`.
    ///
    /// Friction, and a wall by its fit alone, is aimed at the routes; a wall by cost that does not end the day is
    /// pulled to the rim; one that ends the day past the rim; scenery is alike everywhere; and a row with no place on
    /// the route has no marble there.
    fn in_view(&self, row: &Rc<EventDef>, view: PlacementView, wall_share: f64) -> f64 {
        let on = view == PlacementView::OnTheRoute;
        let off = view == PlacementView::OffTheRoute;
        if on && row.stands_off_the_route() {
            return 0.0;
        }
        let on_the_routes = if on {
            self.ground.weight_on_the_routes() as f64
        } else {
            1.0
        };
        let weights = self.ground.weights();
        let times = match role_for(row, self.day) {
            BlockerRole::Friction => on_the_routes,
            BlockerRole::Wall => {
                let times = if !self.ground.is_a_wall_by_cost(row) {
                    on_the_routes
                } else if row.ends_the_day() {
                    if off { weights.deep as f64 } else { 1.0 }
                } else if off {
                    1.0
                } else {
                    weights.rim as f64
                };
                times * wall_share
            }
            BlockerRole::None | BlockerRole::SetPiece => 1.0,
        };
        row.drawn_as_often() * times
    }
}

/// How many draw locations a row's marble speaks for on `ground`: in a street, two where it takes a section, since a
/// section is its two sidewalk locations.
fn speaks_for(row: &EventDef, ground: Kind) -> f64 {
    if ground == Kind::Street && row.takes_of_a_street() == StreetShare::ASection {
        2.0
    } else {
        1.0
    }
}

#[cfg(test)]
mod tests;
