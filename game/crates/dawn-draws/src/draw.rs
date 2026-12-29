//! The day's units drawn one at a time, each after every touching unit of lower rank, which makes a unit's draw the
//! same whatever order the units are asked for in, and so whatever her path.
//!
//! Replaces `src/events/model/unit_draw.gd`.
//!
//! A unit's draw reads the map and the day as dawn left them (through the judge), dawn's plans, its own stream and
//! rank, the plans drawn by the units touching it, and the beats her walk laid in it or in one of those.
//!
//! **A draw may be worked out ahead of its turn and kept**, written nowhere, so the unit stays undrawn to all else. A
//! kept draw is used only where its unit would read exactly what the draw read: the same plans, each as it stood, and
//! the same open locations. **What is kept between two steps** is the kept draws, each with what it was begun among,
//! the one being worked on, and the book's count of writes each was last known to hold at.

use base::{OrderedMap, OrderedSet, Vec2};
use facts::{CityNow, EventPlan, PlanId};
use ports::{
    DawnsDraw, DaysPlans, DrawnStreet, GroundAndPlans, PlaceBook, PlaceJudge, Readiness, UnitId,
};
use std::cell::OnceCell;
use std::rc::Rc;

use crate::fills::Bags;
use crate::job::{Asked, Draw, Job, Settings, location, open_of};
use crate::units::{Drawn, Units};

/// What tells one plan a draw is judged among from another: a plan of the day's list by its number, or a row of a unit
/// by the draw that made it, which is the same before and after it is recorded.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Among {
    Plan(PlanId),
    Row { unit: u32, generation: u32, at: u32 },
}

/// The plans a draw is judged among, each with the version it has.
type AmongList = Vec<(Among, i64)>;

/// A draw worked out ahead or under way, not recorded.
struct Kept {
    job: Job,
    among: AmongList,
    generation: u32,
}

/// The draw of one day's units.
pub(crate) struct UnitDraw {
    units: Units,
    judge: Box<dyn PlaceJudge>,
    bags: Bags,
    settings: Settings,
    /// The plans of dawn handed in.
    placed: Vec<PlanId>,
    /// Those of them that have a place when a draw first reads them; one her walk places later is a beat of its unit.
    dawn: OnceCell<Vec<PlanId>>,
    draw_ahead: f64,
    /// The plans of the day's list a draw has read, so that each is copied once until it changes.
    read: OrderedMap<u32, Rc<EventPlan>>,
    kept: OrderedMap<u32, Kept>,
    /// The unit whose draw is under way: one at a time.
    working: Option<u32>,
    /// Where `read_one_again()` is among the kept draws.
    read_at: usize,
    /// A unit to the book's count of writes when its kept draw was last known to read what its unit reads.
    stamps: OrderedMap<u32, u64>,
    /// The units whose draw was dropped for reading something else and not begun again.
    dropped: OrderedSet<u32>,
    generations: u32,
}

impl UnitDraw {
    /// `placed` are the plans of dawn a unit is judged among, and `draw_ahead` how near she has to be for a unit to be
    /// drawn, beyond the stream radius.
    pub(crate) fn new(
        units: Units,
        judge: Box<dyn PlaceJudge>,
        bags: Bags,
        settings: Settings,
        placed: &[PlanId],
        draw_ahead: f64,
    ) -> Self {
        Self {
            units,
            judge,
            bags,
            settings,
            placed: placed.to_vec(),
            dawn: OnceCell::new(),
            draw_ahead,
            read: OrderedMap::new(),
            kept: OrderedMap::new(),
            working: None,
            read_at: 0,
            stamps: OrderedMap::new(),
            dropped: OrderedSet::new(),
            generations: 0,
        }
    }

    fn is_worked_out(&self, unit: u32) -> bool {
        self.kept
            .get(&unit)
            .is_some_and(|kept| kept.job.finished().is_some())
    }

    /// The lowest-ranked undrawn unit touching `unit` that draws before it, and, where `unworked`, is not worked out.
    fn lowest_before(&self, unit: UnitId, unworked: bool) -> Option<UnitId> {
        let own = self.units.unit(unit);
        self.units.touching(unit).find(|other| {
            let there = self.units.unit(*other);
            !there.is_drawn()
                && there.draws_before(own)
                && !(unworked && self.is_worked_out(other.0))
        })
    }

    /// What `unit`'s draw is judged among: the dawn's plans, the beats her walk laid in it and in every unit touching
    /// it, and what the touching units drew, a row one of them handed to her walk passed over; besides, for a touching
    /// unit that draws before it and is worked out, the rows of its kept draw.
    fn among_of(&self, unit: UnitId, plans: &dyn DaysPlans, book: &dyn PlaceBook) -> AmongList {
        let dawn = self.dawn.get_or_init(|| {
            let has_a_place = |id: &PlanId| plans.plan(*id).is_placed();
            self.placed.iter().copied().filter(has_a_place).collect()
        });
        let listed = |id: PlanId| (Among::Plan(id), plans.plan(id).version());
        let beats = |of: UnitId| {
            let locations = &self.units.unit(of).locations;
            locations
                .iter()
                .filter_map(|id| location(book, *id).beat())
                .map(listed)
        };
        let mut among: AmongList = dawn.iter().copied().map(listed).collect();
        among.extend(beats(unit));
        let own = self.units.unit(unit);
        for other in self.units.touching(unit) {
            among.extend(beats(other));
            let there = self.units.unit(other);
            let row = |generation, at| Among::Row {
                unit: other.0,
                generation,
                at,
            };
            if let Some(drawn) = &there.drawn {
                for (at, id) in (0u32..).zip(&drawn.plans) {
                    let plan = plans.plan(*id);
                    if !plan.is_handed_to_her_walk() {
                        among.push((row(drawn.generation, at), plan.version()));
                    }
                }
            } else if there.draws_before(own)
                && let Some(kept) = self.kept.get(&other.0)
                && let Some(draw) = kept.job.finished()
            {
                for (at, plan) in (0u32..).zip(&draw.placed) {
                    if !plan.is_handed_to_her_walk() {
                        among.push((row(kept.generation, at), plan.version()));
                    }
                }
            }
        }
        among
    }

    /// The plan of the list, copied once until it changes.
    fn read_plan(&mut self, id: PlanId, plans: &dyn DaysPlans) -> Rc<EventPlan> {
        let now = plans.plan(id);
        if let Some(read) = self.read.get(&id.0)
            && read.version() == now.version()
        {
            return Rc::clone(read);
        }
        let read = Rc::new(now.clone());
        self.read.insert(id.0, Rc::clone(&read));
        read
    }

    fn plans_of(&mut self, among: &AmongList, plans: &dyn DaysPlans) -> Vec<Rc<EventPlan>> {
        among
            .iter()
            .map(|(which, _)| match *which {
                Among::Plan(id) => self.read_plan(id, plans),
                Among::Row { unit, at, .. } => match &self.units.unit(UnitId(unit)).drawn {
                    Some(drawn) => {
                        let id = drawn.plans[at as usize];
                        self.read_plan(id, plans)
                    }
                    None => {
                        let kept = self.kept.get(&unit).expect("a row of a kept draw");
                        let draw = kept.job.finished().expect("a row of a finished draw");
                        Rc::clone(&draw.placed[at as usize])
                    }
                },
            })
            .collect()
    }

    /// A draw of `unit` from a fresh bag among what it reads now.
    fn begin(&mut self, unit: UnitId, among: AmongList, street: DrawnStreet<'_>) -> Kept {
        let plans = self.plans_of(&among, street.plans);
        let bag = self.bags.bag_for(self.units.unit(unit));
        self.generations += 1;
        Kept {
            job: Job::new(self.units.unit(unit), bag, plans, street.book),
            among,
            generation: self.generations,
        }
    }

    /// Whether `kept`, the draw of `unit`, was begun among exactly `among` and the unit's open locations as they are.
    fn holds(&self, kept: &Kept, unit: UnitId, among: &AmongList, book: &dyn PlaceBook) -> bool {
        kept.among == *among && open_of(self.units.unit(unit), book) == kept.job.found_open()
    }

    /// Takes the kept draw of `unit` out of the day.
    fn forget(&mut self, unit: u32) -> Option<Kept> {
        self.stamps.erase(&unit);
        if self.working == Some(unit) {
            self.working = None;
        }
        self.kept.erase(&unit)
    }

    /// A draw that read the rows of `unit`'s kept draw reads something else once that draw is dropped or drawn afresh,
    /// which no write of the book counts.
    fn distrust_neighbors(&mut self, unit: UnitId) {
        for other in self.units.touching(unit) {
            self.stamps.erase(&other.0);
        }
    }

    fn drop_the_draw(&mut self, unit: UnitId) {
        self.forget(unit.0);
        self.distrust_neighbors(unit);
        self.dropped.insert(unit.0);
    }

    /// Whether the kept draw of `unit` would read what the unit reads now: yes without reading the list where the
    /// book's writes are the number it was last known to hold at.
    fn still_reads(&mut self, unit: UnitId, street: DrawnStreet<'_>) -> bool {
        let writes = street.book.standing_writes();
        if self.stamps.get(&unit.0) == Some(&writes) {
            return true;
        }
        let among = self.among_of(unit, street.plans, street.book);
        let kept = self.kept.get(&unit.0).expect("asked of a kept draw");
        if !self.holds(kept, unit, &among, street.book) {
            return false;
        }
        self.stamps.insert(unit.0, writes);
        true
    }

    /// The unit to begin a draw of on the way to `unit`; none where it has drawn or is worked out.
    fn to_work_on_towards(&self, unit: UnitId) -> Option<UnitId> {
        if self.units.unit(unit).is_drawn() || self.is_worked_out(unit.0) {
            return None;
        }
        let mut at = unit;
        while let Some(lower) = self.lowest_before(at, true) {
            at = lower;
        }
        Some(at)
    }

    /// Works on the draw of the unit that could draw first on the way to `unit`, until it is worked out or `spent`
    /// answers true, asked once after each step: one step at least. Answers what `spent` said last, false where there
    /// was nothing to work on.
    fn work_ahead(
        &mut self,
        unit: UnitId,
        street: DrawnStreet<'_>,
        spent: &mut dyn FnMut() -> bool,
    ) -> bool {
        if let Some(under_way) = self.working
            && !self.still_reads(UnitId(under_way), street)
        {
            self.drop_the_draw(UnitId(under_way));
        }
        let working = match self.working {
            Some(working) => working,
            None => {
                let Some(next) = self.to_work_on_towards(unit) else {
                    return false;
                };
                let among = self.among_of(next, street.plans, street.book);
                let kept = self.begin(next, among, street);
                self.kept.insert(next.0, kept);
                self.stamps.insert(next.0, street.book.standing_writes());
                self.dropped.erase(&next.0);
                self.working = Some(next.0);
                next.0
            }
        };
        let kept = self.kept.get_mut(&working).expect("the draw under way");
        let mut on = Asked {
            city: street.city,
            book: street.book,
            judge: self.judge.as_mut(),
            settings: &self.settings,
        };
        let mut over;
        loop {
            kept.job.advance(&mut on);
            over = spent();
            if kept.job.finished().is_some() || over {
                break;
            }
        }
        if kept.job.finished().is_some() {
            self.working = None;
        }
        over
    }

    /// Draws `unit` now, every touching unit of lower rank drawn already: its kept draw where it would still read what
    /// the draw read, else a fresh draw from a fresh bag.
    fn draw_alone(
        &mut self,
        unit: UnitId,
        on: &mut GroundAndPlans<'_>,
        book: &mut dyn PlaceBook,
    ) -> Vec<PlanId> {
        let (draw, generation) = {
            let street = DrawnStreet {
                city: on.ground.city().expect("a unit is drawn in the city"),
                plans: &*on.plans,
                book: &*book,
            };
            let among = self.among_of(unit, street.plans, street.book);
            let kept = self.forget(unit.0);
            let mut kept = match kept {
                Some(kept) if self.holds(&kept, unit, &among, street.book) => kept,
                stale => {
                    if stale.is_some() {
                        self.distrust_neighbors(unit);
                    }
                    self.begin(unit, among, street)
                }
            };
            let mut asked = Asked {
                city: street.city,
                book: street.book,
                judge: self.judge.as_mut(),
                settings: &self.settings,
            };
            kept.job.finish(&mut asked);
            let draw = kept.job.finished().expect("finished above").clone();
            (draw, kept.generation)
        };
        let plans: Vec<PlanId> = draw
            .placed
            .iter()
            .map(|plan| on.lay(EventPlan::clone(plan)))
            .collect();
        self.record(unit, &draw, &plans, book);
        self.units.unit_mut(unit).drawn = Some(Drawn {
            plans: plans.clone(),
            generation,
        });
        plans
    }

    /// Records a finished draw in the book: each place a row stands on, then every location of the unit left open, or
    /// holding a beat her walk stood on it, as drawn with nothing.
    fn record(&self, unit: UnitId, draw: &Draw, plans: &[PlanId], book: &mut dyn PlaceBook) {
        for (place, at) in &draw.held {
            book.record(*place, Some(plans[*at]));
        }
        for id in &self.units.unit(unit).locations {
            let place = location(book, *id);
            if place.is_open() || place.beat().is_some() {
                book.record(*id, None);
            }
        }
    }
}

impl DawnsDraw for UnitDraw {
    fn undrawn_within(&self, at: Vec2, reach: f64) -> Vec<UnitId> {
        self.units.undrawn_within(at, reach)
    }

    fn ground_of(&self, unit: UnitId) -> base::CellRect {
        self.units.unit(unit).tiles
    }

    fn name_of(&self, unit: UnitId) -> String {
        self.units.unit(unit).name.clone()
    }

    fn distance_from(&self, unit: UnitId, at: Vec2) -> f64 {
        self.units.unit(unit).distance_from(at)
    }

    fn draw_ahead(&self) -> f64 {
        self.draw_ahead
    }

    /// Each step lowers the rank, so it ends on a unit every touching unit of lower rank of which is drawn.
    fn next_towards(&self, unit: UnitId) -> UnitId {
        let mut at = unit;
        while !self.units.unit(at).is_drawn()
            && let Some(lower) = self.lowest_before(at, false)
        {
            at = lower;
        }
        at
    }

    fn readiness(&self, unit: UnitId, street: DrawnStreet<'_>) -> Readiness {
        let Some(kept) = self.kept.get(&unit.0) else {
            return if self.dropped.has(&unit.0) {
                Readiness::Stale
            } else {
                Readiness::NotBegun
            };
        };
        if kept.job.finished().is_none() {
            return Readiness::UnderWay;
        }
        let among = self.among_of(unit, street.plans, street.book);
        if self.holds(kept, unit, &among, street.book) {
            Readiness::Ready
        } else {
            Readiness::Stale
        }
    }

    fn work_towards(
        &mut self,
        unit: UnitId,
        street: DrawnStreet<'_>,
        spent: &mut dyn FnMut() -> bool,
    ) -> bool {
        while !self.units.unit(unit).is_drawn() && !self.is_worked_out(unit.0) {
            if self.work_ahead(unit, street, spent) {
                break;
            }
        }
        self.units.unit(unit).is_drawn() || self.is_worked_out(unit.0)
    }

    fn rows_worked_out(&self, unit: UnitId) -> Vec<&EventPlan> {
        let kept = self.kept.get(&unit.0);
        let draw = kept.and_then(|kept| kept.job.finished());
        draw.map_or_else(Vec::new, |draw| {
            draw.placed.iter().map(Rc::as_ref).collect()
        })
    }

    fn read_one_again(&mut self, street: DrawnStreet<'_>) -> bool {
        if self.kept.is_empty() {
            return false;
        }
        self.read_at %= self.kept.len();
        let (unit, kept) = self
            .kept
            .iter()
            .nth(self.read_at)
            .expect("within the kept draws");
        let (unit, is_done) = (UnitId(*unit), kept.job.finished().is_some());
        self.read_at += 1;
        if !is_done || self.still_reads(unit, street) {
            return false;
        }
        self.drop_the_draw(unit);
        true
    }

    fn draw(
        &mut self,
        unit: UnitId,
        on: &mut GroundAndPlans<'_>,
        book: &mut dyn PlaceBook,
    ) -> Vec<PlanId> {
        let mut placed = Vec::new();
        while !self.units.unit(unit).is_drawn() {
            let next = self.next_towards(unit);
            placed.extend(self.draw_alone(next, on, book));
        }
        placed
    }

    fn draw_them_all(
        &mut self,
        city: CityNow<'_>,
        among: &[&EventPlan],
        first: PlanId,
        book: &mut dyn PlaceBook,
    ) -> Vec<EventPlan> {
        let mut before: Vec<Rc<EventPlan>> = among
            .iter()
            .filter(|plan| plan.is_placed())
            .map(|plan| Rc::new((*plan).clone()))
            .collect();
        let mut placed: Vec<EventPlan> = Vec::new();
        for id in (0..self.units.len()).map(UnitId) {
            if self.units.unit(id).is_drawn() {
                continue;
            }
            self.forget(id.0);
            let bag = self.bags.bag_for(self.units.unit(id));
            let mut job = Job::new(self.units.unit(id), bag, before.clone(), book);
            job.finish(&mut Asked {
                city,
                book,
                judge: self.judge.as_mut(),
                settings: &self.settings,
            });
            let draw = job.finished().expect("finished above");
            let plans: Vec<PlanId> = (0u32..)
                .zip(&draw.placed)
                .map(|(at, _)| PlanId(first.0 + placed.len() as u32 + at))
                .collect();
            self.record(id, draw, &plans, book);
            self.generations += 1;
            self.units.unit_mut(id).drawn = Some(Drawn {
                plans,
                generation: self.generations,
            });
            for plan in &draw.placed {
                if !plan.is_handed_to_her_walk() {
                    before.push(Rc::clone(plan));
                }
                placed.push(EventPlan::clone(plan));
            }
        }
        placed
    }
}

#[cfg(test)]
mod tests;
