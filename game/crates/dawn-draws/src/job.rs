//! One unit's draw under way: a marble is drawn first, then goes where it suits in the unit, and the unit draws again
//! until its room is spoken for.
//!
//! Replaces `src/events/model/marble_draw.gd`, `marble_draw_job.gd` and `stepped_work.gd`.
//!
//! Each marble comes from the unit's one bag among the rows it may still take: a row it has drawn already, one whose
//! share of a street does not fit the room left, and one its rows cannot be laid out with under the street's rules are
//! refused and stay in the bag. **The unit's rows are laid out again each time one is added, and the last layout
//! stands**: largest first, each on the location that weighs it most, so no location has first pick. No backtracking.
//!
//! **A step is up to and including one question to the judge**, and a job writes nothing: whoever has it record lays
//! its plans and records its places.

use base::{OrderedMap, OrderedSet};
use facts::plan::placing::owed_to_her_walk;
use facts::{CityNow, EventPlan, Location, LocationKind};
use ports::{LocationId, PlaceBook, PlaceJudge};
use rows::event_def::StreetShare;
use rows::placement_ground::Kind;
use rows::{DaySpec, EventDef};
use std::rc::Rc;

use crate::fills::Bag;
use crate::room::Room;
use crate::units::Unit;

/// The most rows a unit owes the director: a street draws trucks and vans until a row it can stand fits, and a bag of
/// nothing else would draw them for ever.
pub(crate) const OWED_A_UNIT_AT_MOST: usize = 6;

/// What every job of a day is run with.
#[derive(Clone)]
pub(crate) struct Settings {
    /// The rows the bags' marbles name.
    pub rows: OrderedMap<&'static str, Rc<EventDef>>,
    /// The day's own row: how many marbles a unit draws and which rows go to the director.
    pub spec: DaySpec,
}

/// What a step reads and asks: the day's ground, its places and the judge of them.
pub(crate) struct Asked<'a> {
    pub city: CityNow<'a>,
    pub book: &'a dyn PlaceBook,
    pub judge: &'a mut dyn PlaceJudge,
    pub settings: &'a Settings,
}

/// How much of a question to the judge is asked at once: the answer is the same.
#[derive(Clone, Copy)]
enum HowFar {
    /// For a draw worked on ahead, which may stop after it.
    OneStep,
    /// For a draw that is needed now: a question in steps has the judge go through the plans at each of them.
    ToTheAnswer,
}

/// What one row of a layout takes of its unit, where it stands and its event.
#[derive(Clone)]
struct Placing {
    row: Rc<EventDef>,
    share: StreetShare,
    location: LocationId,
    plan: Rc<EventPlan>,
}

/// The layout under way for the marble that is up.
struct Layout {
    row: Rc<EventDef>,
    /// The unit's rows with the new one, the largest first.
    rows: Vec<Rc<EventDef>>,
    at: usize,
    trial: Vec<Placing>,
    used: OrderedSet<u32>,
    judged: Vec<Rc<EventPlan>>,
    /// The locations the row at `at` may stand on, the heaviest first, and which is being asked.
    ranked: Vec<(f64, LocationId)>,
    rank: usize,
}

/// What a finished draw records.
#[derive(Clone, Default)]
pub(crate) struct Draw {
    /// The placed rows in the order drawn and the rows owed to the director after them, a row handed to her walk among
    /// them unplaced.
    pub placed: Vec<Rc<EventPlan>>,
    /// Which location holds which of `placed`.
    pub held: Vec<(LocationId, usize)>,
}

pub(crate) struct Job {
    kind: Kind,
    locations: Vec<LocationId>,
    bag: Bag,
    /// The plans it is judged among.
    among: Vec<Rc<EventPlan>>,
    /// The unit's open locations as found, in the unit's order.
    found_open: Vec<LocationId>,
    /// The same in an order of the unit's own stream, which a tie between two locations is broken in.
    open: Vec<LocationId>,
    room: Room,
    /// A row and a location to how many times over the location weighs the row, asked once a draw.
    scales: OrderedMap<(usize, u32), f64>,
    /// A marble to its weight in the unit, worked out before the first marble comes up.
    weights: Option<OrderedMap<&'static str, f64>>,
    drawn: Vec<Rc<EventDef>>,
    laid: Vec<Placing>,
    owed: Vec<Placing>,
    made: i64,
    layout: Option<Layout>,
    finished: Option<Draw>,
}

/// The unit's open locations, in the unit's order.
pub(crate) fn open_of(unit: &Unit, book: &dyn PlaceBook) -> Vec<LocationId> {
    unit.locations
        .iter()
        .copied()
        .filter(|id| location(book, *id).is_open())
        .collect()
}

pub(crate) fn location(book: &dyn PlaceBook, id: LocationId) -> &Location {
    book.get(id).expect("a place of the day's book")
}

impl Job {
    /// A draw of `unit` from `bag`, judged among `among`. Nothing is judged until it is stepped.
    pub(crate) fn new(
        unit: &Unit,
        bag: Bag,
        among: Vec<Rc<EventPlan>>,
        book: &dyn PlaceBook,
    ) -> Self {
        let found_open = open_of(unit, book);
        let mut open = found_open.clone();
        let mut draws = unit.stream();
        for i in (1..open.len()).rev() {
            let j = draws.randi_range(0, i as i64) as usize;
            open.swap(i, j);
        }
        let locations: Vec<&Location> = unit
            .locations
            .iter()
            .map(|id| location(book, *id))
            .collect();
        Self {
            kind: unit.kind,
            locations: unit.locations.clone(),
            bag,
            among,
            found_open,
            open,
            room: Room::of(unit.kind, &locations),
            scales: OrderedMap::new(),
            weights: None,
            drawn: Vec::new(),
            laid: Vec::new(),
            owed: Vec::new(),
            made: 0,
            layout: None,
            finished: None,
        }
    }

    pub(crate) fn found_open(&self) -> &[LocationId] {
        &self.found_open
    }

    /// What it will record; none until the draw is worked out.
    pub(crate) fn finished(&self) -> Option<&Draw> {
        self.finished.as_ref()
    }

    /// The work up to and including one question to the judge; the step that answers the last question ends the job.
    pub(crate) fn advance(&mut self, on: &mut Asked<'_>) {
        if self.finished.is_some() {
            return;
        }
        self.step(on, HowFar::OneStep);
    }

    fn step(&mut self, on: &mut Asked<'_>, how_far: HowFar) {
        self.go_on(on);
        if self.finished.is_some() {
            return;
        }
        self.ask(on, how_far);
        self.go_on(on);
    }

    pub(crate) fn finish(&mut self, on: &mut Asked<'_>) {
        while self.finished.is_none() {
            self.step(on, HowFar::ToTheAnswer);
        }
    }

    /// Runs what needs no question to the judge.
    fn go_on(&mut self, on: &mut Asked<'_>) {
        while self.finished.is_none() && self.layout.is_none() {
            self.next_marble(on);
        }
    }

    fn share_of(&self, row: &EventDef) -> StreetShare {
        if self.kind == Kind::Street {
            row.takes_of_a_street()
        } else {
            StreetShare::ALocation
        }
    }

    fn next_marble(&mut self, on: &mut Asked<'_>) {
        let marbles = on.settings.spec.marbles_a_street();
        if !self.room.is_open() || (marbles > 0 && self.made >= marbles) {
            self.finish_up();
            return;
        }
        if self.weights.is_none() {
            let weights = self.weigh_the_rows(on);
            self.weights = Some(weights);
        }
        let weights = self.weights.as_ref().expect("weighed above");
        let marble = self.bag.borrow_mut().come_up(&|id| {
            weights
                .iter()
                .find(|(row, _)| **row == id)
                .map_or(0.0, |(_, w)| *w)
        });
        let Some(marble) = marble else {
            self.room.take(StreetShare::ALocation);
            self.made += 1;
            return;
        };
        let row = Rc::clone(
            on.settings
                .rows
                .get(&marble)
                .expect("a marble of the bag names a row that is drawn"),
        );
        if on.settings.spec.hands_the_director(&row) {
            if self.owed.len() >= OWED_A_UNIT_AT_MOST {
                self.bag.borrow_mut().refuse();
                return;
            }
        } else if self.drawn.iter().any(|drawn| Rc::ptr_eq(drawn, &row))
            || !self.room.fits(self.share_of(&row))
        {
            self.bag.borrow_mut().refuse();
            return;
        }
        self.begin_layout(on, row);
    }

    /// Each row's weight in the unit: the largest of what the open locations it may stand on weigh it, 0 where there is
    /// none, so the bag never rolls it.
    fn weigh_the_rows(&mut self, on: &mut Asked<'_>) -> OrderedMap<&'static str, f64> {
        let nothing = OrderedSet::new();
        let mut weights = OrderedMap::new();
        for (marble, row) in on.settings.rows.iter() {
            let share = self.share_of(row);
            let holders: Vec<LocationId> = self
                .open
                .iter()
                .copied()
                .filter(|id| self.may_hold(on.book, share, *id, &nothing))
                .collect();
            let mut best = 0.0;
            for id in holders {
                best = base::floats::maxf(best, self.scale(on, row, id));
            }
            weights.insert(*marble, best);
        }
        weights
    }

    fn scale(&mut self, on: &mut Asked<'_>, row: &Rc<EventDef>, id: LocationId) -> f64 {
        let key = (Rc::as_ptr(row) as usize, id.0);
        if let Some(kept) = self.scales.get(&key) {
            return *kept;
        }
        let scale = on.judge.scale(on.city, row, location(on.book, id));
        self.scales.insert(key, scale);
        scale
    }

    /// The other locations of a street a row taking `share` at `at` takes: a section its two sidewalk locations.
    fn ground_of(
        &self,
        book: &dyn PlaceBook,
        share: StreetShare,
        at: LocationId,
    ) -> Vec<LocationId> {
        let here = location(book, at);
        self.locations
            .iter()
            .copied()
            .filter(|other| {
                let there = location(book, *other);
                *other != at
                    && share == StreetShare::ASection
                    && there.kind() == LocationKind::Sidewalk
                    && here.shares_a_section_with(there)
            })
            .collect()
    }

    /// Whether a row taking `share` may stand in `at`, one of the unit's open locations, with `at` not `used` and the
    /// rest of the ground it would take open. That rest is never used: a section is laid before the smaller rows, and
    /// no two sections share a sidewalk.
    fn may_hold(
        &self,
        book: &dyn PlaceBook,
        share: StreetShare,
        at: LocationId,
        used: &OrderedSet<u32>,
    ) -> bool {
        if used.has(&at.0) {
            return false;
        }
        if self.kind != Kind::Street {
            return true;
        }
        match share {
            StreetShare::ALocation => location(book, at).kind() == LocationKind::Sidewalk,
            StreetShare::ASection => {
                location(book, at).kind() == LocationKind::Section
                    && self
                        .ground_of(book, share, at)
                        .iter()
                        .all(|other| self.open.contains(other))
            }
        }
    }

    fn taken_by(&self, book: &dyn PlaceBook, placing: &Placing) -> Vec<LocationId> {
        let mut taken = vec![placing.location];
        if self.kind == Kind::Street {
            taken.extend(self.ground_of(book, placing.share, placing.location));
        }
        taken
    }

    /// The rows laid before the new one stand as they stood, since they are laid in the same order among the same
    /// plans; it and the rows after it are laid again.
    fn begin_layout(&mut self, on: &mut Asked<'_>, row: Rc<EventDef>) {
        let mut rows = if on.settings.spec.hands_the_director(&row) {
            Vec::new()
        } else {
            self.drawn.clone()
        };
        rows.push(Rc::clone(&row));
        rows.sort_by_key(|row| match self.share_of(row) {
            StreetShare::ASection => 0,
            StreetShare::ALocation => 1,
        });
        let at = rows
            .iter()
            .position(|other| Rc::ptr_eq(other, &row))
            .expect("just put in");
        let trial: Vec<Placing> = self.laid.iter().take(at).cloned().collect();
        let mut used = OrderedSet::new();
        let mut judged = self.among.clone();
        for placing in &trial {
            for taken in self.taken_by(on.book, placing) {
                used.insert(taken.0);
            }
            judged.push(Rc::clone(&placing.plan));
        }
        self.layout = Some(Layout {
            row,
            rows,
            at,
            trial,
            used,
            judged,
            ranked: Vec::new(),
            rank: 0,
        });
        self.begin_row(on);
    }

    /// Ranks the locations of the row to be placed, heaviest first, ties in the order of `open`.
    fn begin_row(&mut self, on: &mut Asked<'_>) {
        let mut layout = self.layout.take().expect("a layout is under way");
        let row = Rc::clone(&layout.rows[layout.at]);
        let share = self.share_of(&row);
        let may: Vec<LocationId> = self
            .open
            .iter()
            .copied()
            .filter(|id| self.may_hold(on.book, share, *id, &layout.used))
            .collect();
        let mut ranked: Vec<(f64, LocationId)> = may
            .into_iter()
            .map(|id| (self.scale(on, &row, id), id))
            .collect();
        ranked.sort_by(|one, two| two.0.total_cmp(&one.0));
        layout.ranked = ranked;
        layout.rank = 0;
        if layout.ranked.is_empty() {
            self.bag.borrow_mut().refuse();
            return;
        }
        self.layout = Some(layout);
    }

    /// The question to the judge that is ready.
    fn ask(&mut self, on: &mut Asked<'_>, how_far: HowFar) {
        let Some(layout) = &mut self.layout else {
            return;
        };
        let row = Rc::clone(&layout.rows[layout.at]);
        let (_, id) = layout.ranked[layout.rank];
        let judged: Vec<&EventPlan> = layout.judged.iter().map(AsRef::as_ref).collect();
        let place = location(on.book, id);
        let answer = match how_far {
            HowFar::OneStep => {
                let answer = on.judge.go_on_with_offer(on.city, &row, place, &judged);
                let Some(answer) = answer else {
                    return;
                };
                answer
            }
            HowFar::ToTheAnswer => on.judge.offer(on.city, &row, place, &judged),
        };
        match answer {
            Some(plan) => self.laid_here(on, plan),
            None => {
                layout.rank += 1;
                if layout.rank >= layout.ranked.len() {
                    // No place is left for a row among the others: the marble that is up is refused.
                    self.bag.borrow_mut().refuse();
                    self.layout = None;
                }
            }
        }
    }

    /// The row being placed stands where its ranking is, as `plan`.
    fn laid_here(&mut self, on: &mut Asked<'_>, plan: EventPlan) {
        let mut layout = self.layout.take().expect("a layout is under way");
        let row = Rc::clone(&layout.rows[layout.at]);
        let (_, id) = layout.ranked[layout.rank];
        // A row handed to her walk or to the director is kept with no place, so that no row drawn after it is spaced
        // from a place it never stands at.
        let plan =
            if plan.is_handed_to_her_walk() || on.settings.spec.hands_the_director(plan.row()) {
                owed_to_her_walk(&plan)
            } else {
                plan
            };
        let placing = Placing {
            share: self.share_of(&row),
            row,
            location: id,
            plan: Rc::new(plan),
        };
        for taken in self.taken_by(on.book, &placing) {
            layout.used.insert(taken.0);
        }
        layout.judged.push(Rc::clone(&placing.plan));
        layout.trial.push(placing);
        layout.at += 1;
        if layout.at < layout.rows.len() {
            self.layout = Some(layout);
            self.begin_row(on);
        } else {
            self.take_the_marble(on, layout);
        }
    }

    /// The layout holds every row: the marble that is up is taken, and the rows stand where the layout put them.
    fn take_the_marble(&mut self, on: &Asked<'_>, layout: Layout) {
        self.bag.borrow_mut().take();
        if on.settings.spec.hands_the_director(&layout.row) {
            self.owed.extend(layout.trial.into_iter().take(1));
            return;
        }
        self.room.take(self.share_of(&layout.row));
        self.drawn.push(layout.row);
        self.laid = layout.trial;
        self.made += 1;
    }

    fn finish_up(&mut self) {
        let mut draw = Draw::default();
        for row in &self.drawn {
            for placing in &self.laid {
                if Rc::ptr_eq(&placing.row, row) {
                    draw.held.push((placing.location, draw.placed.len()));
                    draw.placed.push(Rc::clone(&placing.plan));
                }
            }
        }
        draw.placed
            .extend(self.owed.iter().map(|placing| Rc::clone(&placing.plan)));
        self.finished = Some(draw);
    }
}

#[cfg(test)]
mod tests;
