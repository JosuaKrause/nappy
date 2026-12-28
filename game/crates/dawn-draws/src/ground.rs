//! The judge of a place: the plan a row would have at a location, if it fits there and the street's rules leave it
//! valid, and how much the location weighs the row.
//!
//! Replaces `src/events/model/location_ground.gd`, `ruled_location_ground.gd`, `location_offer.gd` and
//! `location_fit.gd`. The rules themselves and the plan a tile gets are another part's, asked through
//! [`ports::RoomOnTheStreet`] and [`ports::BuildsPlans`].
//!
//! **Which tile is a setting**: a unit's draw takes the first tile no rule refuses; a scripted row takes the first
//! with room all round, else the roomiest a rule leaves valid. **The offer takes one rule's question a step**, so that
//! work done ahead of a unit's turn is never held for more than that.

use base::hash::hash_text;
use base::words::cell_rect;
use base::{BlockerRole, Cell, CellRect, OrderedMap, OrderedSet, Random, StreetKind};
use facts::{CityNow, Corridor, EventPlan, Location, LocationKind, WorldMap as _};
use ports::{
    BuildAsk, BuildsPlans, GroundForRows, JudgeAsk, PlaceJudge, RoomLeft, RoomOnTheStreet,
};
use rows::EventDef;
use rows::event_rules::{clearance_around_her, role_for};
use std::rc::Rc;

/// How near a pile of sacks a tile has to be to count as beside it, in tiles.
const PILE_ADJACENCY: i32 = 1;
/// A location beside a pile weighs a row drawn to the piles this many times over, and one.
const PILE_EXTRA_COPIES: i64 = 4;

/// A row by which object it is: two days' copies of one row are two rows. The row is kept beside what is noted of it,
/// so that no other takes its address.
type RowKey = usize;

fn row_key(row: &Rc<EventDef>) -> RowKey {
    Rc::as_ptr(row) as usize
}

/// A location by its ground and kind: no two of a day share both.
type PlaceKey = (CellRect, LocationKind);

fn place_key(location: &Location) -> PlaceKey {
    (location.tiles(), location.kind())
}

/// What is noted of one row for the day.
struct Noted {
    _row: Rc<EventDef>,
    /// Tile to whether it is the row's own ground for its role.
    own: OrderedMap<Cell, bool>,
    /// The locations the row stands nowhere in whatever else is placed: every tile there was refused by the ground
    /// alone.
    nowhere: OrderedSet<PlaceKey>,
    /// Whether a street in a gap between two routes weighs it the gap's times over.
    is_weighed_by_the_gap: bool,
}

/// What a location alone puts into a row's weight.
#[derive(Clone, Copy)]
struct PlaceWeights {
    precinct: f64,
    is_in_a_gap: bool,
}

/// What tells one plan in a list from another, to know the same question again.
type Told = (RowKey, u32, u32, i64);

fn told(plan: &EventPlan) -> Told {
    let at = plan.placed_at();
    (
        row_key(plan.row()),
        at.x.to_bits(),
        at.y.to_bits(),
        plan.version(),
    )
}

/// What an offer is asked for: a row at a place among these plans.
type Question = (RowKey, PlaceKey, Vec<Told>);

fn question(row: &Rc<EventDef>, location: &Location, among: &[&EventPlan]) -> Question {
    let plans = among.iter().map(|plan| told(plan)).collect();
    (row_key(row), place_key(location), plans)
}

/// One offer under way: the candidates of the tiles, in order, one tile's judging a step.
struct Offer {
    row: Rc<EventDef>,
    role: BlockerRole,
    tiles: Vec<Cell>,
    draws: Random,
    run: CellRect,
    place: PlaceKey,
    /// Where the offer ends with no plan and the ground alone refused every tile, the judge remembers it.
    remembers: bool,
    /// The next tile to build a candidate on.
    at: usize,
    candidate: Option<(EventPlan, Cell)>,
    best: Option<EventPlan>,
    best_room: f64,
    ground_alone_refused: bool,
}

/// The offer a piece at a time, kept by what was asked.
struct UnderWay {
    asked: Question,
    offer: Offer,
}

/// The judge of one day's places.
pub(crate) struct Ground {
    day: i64,
    seed: i64,
    corridor: Option<Corridor>,
    sack_piles: OrderedSet<Cell>,
    standing: Rc<Vec<EventPlan>>,
    she_starts_at: Option<base::Vec2>,
    takes_the_roomiest: bool,
    keeps_routes_on_the_run: bool,
    passes_todays_bodies: bool,
    builds: Rc<dyn BuildsPlans>,
    ground: Rc<dyn GroundForRows>,
    room: Box<dyn RoomOnTheStreet>,
    noted: OrderedMap<RowKey, Noted>,
    place_weights: OrderedMap<PlaceKey, PlaceWeights>,
    beside_piles: OrderedMap<PlaceKey, bool>,
    under_way: Option<UnderWay>,
}

impl Ground {
    pub(crate) fn new(
        asked: &JudgeAsk<'_>,
        builds: Rc<dyn BuildsPlans>,
        ground: Rc<dyn GroundForRows>,
        room: Box<dyn RoomOnTheStreet>,
    ) -> Self {
        Self {
            day: asked.day,
            seed: asked.seed,
            corridor: asked.corridor.cloned(),
            sack_piles: asked.sack_piles.iter().copied().collect(),
            standing: Rc::new(asked.standing.to_vec()),
            she_starts_at: asked.she_starts_at,
            takes_the_roomiest: asked.takes_the_roomiest,
            keeps_routes_on_the_run: asked.keeps_routes_on_the_run,
            passes_todays_bodies: asked.passes_todays_bodies,
            builds,
            ground,
            room,
            noted: OrderedMap::new(),
            place_weights: OrderedMap::new(),
            beside_piles: OrderedMap::new(),
            under_way: None,
        }
    }

    fn noted(&mut self, row: &Rc<EventDef>) -> &mut Noted {
        let (day, ground) = (self.day, &self.ground);
        self.noted.get_or_insert_with(row_key(row), || Noted {
            _row: Rc::clone(row),
            own: OrderedMap::new(),
            nowhere: OrderedSet::new(),
            is_weighed_by_the_gap: ground.is_a_wall_by_cost(row)
                && !row.ends_the_day()
                && role_for(row, day) == BlockerRole::Wall,
        })
    }

    /// The tiles of `location` the row may stand on, row by row: those the location takes that are the row's own ground
    /// for its role, and for a body or a lethal field not the ground she is put down on.
    fn tiles(&mut self, city: CityNow<'_>, row: &Rc<EventDef>, location: &Location) -> Vec<Cell> {
        let clear_of_her = self.she_starts_at.map(|_| clearance_around_her(row));
        let role = role_for(row, self.day);
        let mut fits = Vec::new();
        for tile in location.tiles().cells() {
            if !location.takes(city.tile_at(tile)) {
                continue;
            }
            let own = match self.noted(row).own.get(&tile) {
                Some(own) => *own,
                None => {
                    let own = self.ground.is_offered(row, role, tile);
                    self.noted(row).own.insert(tile, own);
                    own
                }
            };
            if !own {
                continue;
            }
            if let (Some(start), Some(clear)) = (self.she_starts_at, clear_of_her)
                && city.tile_to_world(tile).distance_to(start) <= clear
            {
                continue;
            }
            fits.push(tile);
        }
        fits
    }

    /// The stream a location's candidates for a row are built on: the day, the location and the row alone, so that the
    /// same row at the same location has the same route and facing whoever asks.
    fn stream_of(&self, row: &EventDef, location: &Location) -> Random {
        Random::new(hash_text(&format!(
            "{}:{}:{}",
            self.seed,
            cell_rect(location.tiles()),
            row.id()
        )))
    }

    fn is_beside_a_pile(&self, tiles: CellRect) -> bool {
        tiles
            .grow(PILE_ADJACENCY)
            .cells()
            .any(|tile| self.sack_piles.has(&tile))
    }

    /// The offer a unit's draw or a dawn phase makes over every tile that suits the row, in an order of the location's
    /// own stream, those beside a pile first for a row drawn to the piles. None where no step is needed.
    fn begin(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
    ) -> Option<Offer> {
        if self.noted(row).nowhere.has(&place_key(location)) {
            return None;
        }
        let mut fits = self.tiles(city, row, location);
        if fits.is_empty() {
            return None;
        }
        let mut draws = self.stream_of(row, location);
        for i in (1..fits.len()).rev() {
            let j = draws.randi_range(0, i as i64) as usize;
            fits.swap(i, j);
        }
        if row.is_drawn_to_sack_piles() {
            let beside = |tile: &Cell| self.is_beside_a_pile(CellRect::at(*tile, Cell::new(1, 1)));
            let (mut first, rest): (Vec<Cell>, Vec<Cell>) = fits.into_iter().partition(beside);
            first.extend(rest);
            fits = first;
        }
        Some(self.offer_over(row, location, fits, draws, true))
    }

    fn offer_over(
        &self,
        row: &Rc<EventDef>,
        location: &Location,
        tiles: Vec<Cell>,
        draws: Random,
        remembers: bool,
    ) -> Offer {
        let run = if self.keeps_routes_on_the_run {
            location.run()
        } else {
            CellRect::default()
        };
        Offer {
            row: Rc::clone(row),
            role: role_for(row, self.day),
            tiles,
            draws,
            run,
            place: place_key(location),
            remembers,
            at: 0,
            candidate: None,
            best: None,
            best_room: f64::NEG_INFINITY,
            ground_alone_refused: true,
        }
    }

    /// Builds a candidate on the next tile one can be built on. False where no tile is left.
    fn build_the_next(&mut self, city: CityNow<'_>, offer: &mut Offer) -> bool {
        while let Some(tile) = offer.tiles.get(offer.at).copied() {
            offer.at += 1;
            let asked = BuildAsk {
                row: Rc::clone(&offer.row),
                tile,
                within: offer.run,
                passes_todays_bodies: self.passes_todays_bodies,
            };
            if let Some(mut plan) = self.builds.build(city, &asked, &mut offer.draws) {
                plan.give_role(self.room.role_it_takes(city, &plan, offer.role));
                offer.candidate = Some((plan, tile));
                return true;
            }
        }
        false
    }

    /// One step: one rule's question of the candidate at most. `judged` is what it is judged among, the day's standing
    /// bodies after them. The outer answer is given once the offer is over.
    fn advance(
        &mut self,
        city: CityNow<'_>,
        offer: &mut Offer,
        judged: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        if offer.candidate.is_none() && !self.build_the_next(city, offer) {
            return Some(self.end(offer, None));
        }
        let (candidate, tile) = offer.candidate.as_ref().expect("built above");
        let left = self
            .room
            .go_on_with_room(city, candidate, offer.role, *tile, judged)?;
        self.hear(offer, left)
    }

    /// What the rules left of the candidate they were asked of. The outer answer is given once the offer is over.
    fn hear(&mut self, offer: &mut Offer, left: RoomLeft) -> Option<Option<EventPlan>> {
        let (candidate, _) = offer.candidate.take().expect("the rules were asked of it");
        if left.room == f64::NEG_INFINITY {
            if !left.is_the_grounds {
                offer.ground_alone_refused = false;
            }
        } else if left.room == f64::INFINITY || !self.takes_the_roomiest {
            return Some(self.end(offer, Some(candidate)));
        } else if left.room > offer.best_room {
            offer.best_room = left.room;
            offer.best = Some(candidate);
        }
        if offer.at >= offer.tiles.len() {
            return Some(self.end(offer, None));
        }
        None
    }

    /// The offer is over with `taken`, or with the roomiest tile found where none was taken outright.
    fn end(&mut self, offer: &mut Offer, taken: Option<EventPlan>) -> Option<EventPlan> {
        let plan = taken.or_else(|| offer.best.take());
        if plan.is_none() && offer.ground_alone_refused && offer.remembers {
            let place = offer.place;
            self.noted(&offer.row).nowhere.insert(place);
        }
        plan
    }

    /// The rest of the offer in one go: every rule asked of a candidate at once, since the plans it is judged among are gone through
    /// anew at each question.
    fn finish(
        &mut self,
        city: CityNow<'_>,
        mut offer: Offer,
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        let standing = Rc::clone(&self.standing);
        let judged = judged_with(among, &standing);
        loop {
            if offer.candidate.is_none() && !self.build_the_next(city, &mut offer) {
                return self.end(&mut offer, None);
            }
            let (candidate, tile) = offer.candidate.as_ref().expect("built above");
            let left = self.room.room(city, candidate, offer.role, *tile, &judged);
            if let Some(answer) = self.hear(&mut offer, left) {
                return answer;
            }
        }
    }

    fn weights_of(&mut self, city: CityNow<'_>, location: &Location) -> PlaceWeights {
        if let Some(kept) = self.place_weights.get(&place_key(location)) {
            return *kept;
        }
        let mut found = PlaceWeights {
            precinct: 1.0,
            is_in_a_gap: false,
        };
        if location.segment().is_some() {
            let middle = city.world_to_tile(location.center());
            if city.street_kind_at(true, middle) == StreetKind::Pedestrian
                || city.street_kind_at(false, middle) == StreetKind::Pedestrian
            {
                found.precinct = self.ground.weights().precinct as f64;
            }
            found.is_in_a_gap = self
                .corridor
                .as_ref()
                .is_some_and(|corridor| corridor.is_in_a_gap(middle));
        }
        self.place_weights.insert(place_key(location), found);
        found
    }
}

/// What the rules read a candidate among: the plans handed in and what the day stands besides.
fn judged_with<'a>(among: &[&'a EventPlan], standing: &'a [EventPlan]) -> Vec<&'a EventPlan> {
    among.iter().copied().chain(standing).collect()
}

impl PlaceJudge for Ground {
    fn prepare(&mut self) {
        self.under_way = None;
    }

    /// The rules read what they are asked among as it is asked: there is nothing to read ahead on this side of the
    /// trait.
    fn read_ahead(&mut self, _among: &[&EventPlan]) {}

    fn offer_on(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        tiles: &[Cell],
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        if tiles.is_empty() {
            return None;
        }
        let draws = self.stream_of(row, location);
        let offer = self.offer_over(row, location, tiles.to_vec(), draws, false);
        self.finish(city, offer, among)
    }

    fn offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        let is_asked = |kept: &mut UnderWay| kept.asked == question(row, location, among);
        let offer = match self.under_way.take_if(is_asked) {
            Some(kept) => kept.offer,
            None => self.begin(city, row, location)?,
        };
        self.finish(city, offer, among)
    }

    fn go_on_with_offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        let asked = question(row, location, among);
        let kept = self.under_way.take().filter(|kept| kept.asked == asked);
        let mut under_way = match kept {
            Some(kept) => kept,
            None => {
                let Some(offer) = self.begin(city, row, location) else {
                    return Some(None);
                };
                UnderWay { asked, offer }
            }
        };
        let standing = Rc::clone(&self.standing);
        let judged = judged_with(among, &standing);
        let answer = self.advance(city, &mut under_way.offer, &judged);
        if answer.is_none() {
            self.under_way = Some(under_way);
        }
        answer
    }

    fn scale(&mut self, city: CityNow<'_>, row: &Rc<EventDef>, location: &Location) -> f64 {
        let of_location = self.weights_of(city, location);
        let mut times = of_location.precinct;
        if self.noted(row).is_weighed_by_the_gap && of_location.is_in_a_gap {
            times *= self.ground.weights().gap as f64;
        }
        if row.is_drawn_to_sack_piles() {
            let key = place_key(location);
            let beside = match self.beside_piles.get(&key) {
                Some(beside) => *beside,
                None => {
                    let beside = self.is_beside_a_pile(location.tiles());
                    self.beside_piles.insert(key, beside);
                    beside
                }
            };
            if beside {
                times *= (PILE_EXTRA_COPIES + 1) as f64;
            }
        }
        times
    }

    fn ground(&self) -> Rc<dyn GroundForRows> {
        Rc::clone(&self.ground)
    }
}

#[cfg(test)]
mod tests;
