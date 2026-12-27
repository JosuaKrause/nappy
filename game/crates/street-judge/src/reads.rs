//! What the rules have read of the plans that stand, each read once.
//!
//! Replaces `src/events/model/plan_boxes.gd` and what each street rule of the old game kept for itself by plan and list.
//! The old game knew a plan again by the object it was. Here a plan is known by what it is ([`Read::is_of`]): its row,
//! its place, its way, its role and its version, so a judge may be lent the day's plans anew at each question.

use base::{OrderedMap, Rect, tuning};
use facts::{DrawnBox, EventPlan, ShutGround};
use std::cell::OnceCell;
use std::rc::Rc;

/// The most plans remembered at once: those a draw tries and drops pass through as well.
const MOST_READ: usize = 4096;

/// Slack on every comparison against a reach, in px, so that a rounding never leaves out a plan that counts.
const SLACK: f64 = 0.5;

/// One plan and what has been read of it. Each reading is made by the one rule that asks for it.
#[derive(Debug)]
pub(crate) struct Read {
    /// Its own number, which no other plan is ever given.
    pub(crate) number: u64,
    pub(crate) plan: EventPlan,
    pub(crate) bounds: OnceCell<Rect>,
    /// The boxes of her routes it counts against her line at, by index.
    pub(crate) pieces: OnceCell<Vec<usize>>,
    /// The walked sidewalks it counts against, by index.
    pub(crate) sidewalks: OnceCell<Vec<usize>>,
    /// What it blocks the way with, and the box round what of that keeps her middle off.
    pub(crate) blocks: OnceCell<Option<(ShutGround, Rect)>>,
    pub(crate) vehicle: OnceCell<Option<DrawnBox>>,
    pub(crate) people_reach: OnceCell<Rect>,
    pub(crate) people: OnceCell<Vec<DrawnBox>>,
}

impl Read {
    fn new(number: u64, plan: &EventPlan) -> Self {
        Self {
            number,
            plan: plan.clone(),
            bounds: OnceCell::new(),
            pieces: OnceCell::new(),
            sidewalks: OnceCell::new(),
            blocks: OnceCell::new(),
            vehicle: OnceCell::new(),
            people_reach: OnceCell::new(),
            people: OnceCell::new(),
        }
    }

    /// Whether everything a rule reads of `plan` is what it was when this was read.
    fn is_of(&self, plan: &EventPlan) -> bool {
        let kept = &self.plan;
        Rc::ptr_eq(kept.row(), plan.row())
            && kept.placed_at() == plan.placed_at()
            && kept.version() == plan.version()
            && kept.role() == plan.role()
            && kept.faces() == plan.faces()
            && kept.walks() == plan.walks()
            && kept.is_door() == plan.is_door()
            && kept.is_a_fixed_part() == plan.is_a_fixed_part()
            && kept.mast_id() == plan.mast_id()
    }

    pub(crate) fn bounds(&self) -> Rect {
        *self.bounds.get_or_init(|| self.plan.bounds())
    }

    /// Whether the plan stands beside the rows the day places: a seal, or a body of the region wall or of its doors. A mast
    /// and what is there every day (a playground) are the day's own placements.
    pub(crate) fn stands_beside_the_rows(&self) -> bool {
        self.plan.is_a_fixed_part()
            && self.plan.mast_id().is_empty()
            && !(self.plan.is_ambient() && !self.plan.is_door() && !self.plan.is_in_the_wall())
    }

    /// Whether a question about the ground in `area` that looks as far as `spacing` could turn on this plan.
    pub(crate) fn may_matter_to(&self, area: Rect, spacing: f64) -> bool {
        if !self.plan.is_placed() {
            return false;
        }
        let bounds = self.bounds();
        let reach = spacing.max(self.plan.field_reach()) + SLACK;
        let (end, own_end) = (area.end(), bounds.end());
        let across = (bounds.position.x() - end.x())
            .max(area.position.x() - own_end.x())
            .max(0.0);
        let down = (bounds.position.y() - end.y())
            .max(area.position.y() - own_end.y())
            .max(0.0);
        across * across + down * down < reach * reach
    }

    /// How far her middle is kept off, over the ground of a body.
    pub(crate) fn box_of(ground: &ShutGround) -> Rect {
        ground.bounds(tuning::PLAYER_BODY_RADIUS)
    }
}

/// What a plan is looked up by: its row's place in memory, held for as long as the reading is, and its numbers.
type PlanKey = (usize, Vec<u64>);

fn key_of(plan: &EventPlan) -> PlanKey {
    let place = |at: base::Vec2| (u64::from(at.x.to_bits()) << 32) | u64::from(at.y.to_bits());
    let mut numbers = vec![
        place(plan.placed_at()),
        place(plan.faces()),
        plan.version() as u64,
    ];
    numbers.extend(plan.walks().iter().map(|at| place(*at)));
    (Rc::as_ptr(plan.row()) as usize, numbers)
}

/// The plans a question is asked among, as they were read, in the order they were handed in.
#[derive(Debug, Default)]
pub(crate) struct Among {
    pub(crate) reads: Vec<Rc<Read>>,
    /// Which list this is: another as soon as one plan of it is.
    pub(crate) list: u64,
}

/// Every plan read so far, and the list they were asked among last.
#[derive(Debug, Default)]
pub(crate) struct Reads {
    known: OrderedMap<PlanKey, Rc<Read>>,
    among: Among,
    next: u64,
}

impl Reads {
    pub(crate) fn among(&self) -> &Among {
        &self.among
    }

    /// Reads `plan` whether or not it is known: a candidate, which is asked about once.
    pub(crate) fn read_anew(&mut self, plan: &EventPlan) -> Rc<Read> {
        self.next += 1;
        Rc::new(Read::new(self.next, plan))
    }

    /// Takes `among` as the list of the next question, `candidate` itself left out where it is in it.
    pub(crate) fn ask_among(&mut self, candidate: Option<&EventPlan>, among: &[&EventPlan]) {
        let others = among
            .iter()
            .filter(|plan| !candidate.is_some_and(|own| std::ptr::eq(own, **plan)));
        let mut count = 0;
        let mut is_another = false;
        for plan in others {
            let is_kept = self
                .among
                .reads
                .get(count)
                .is_some_and(|read| read.is_of(plan));
            if !is_kept {
                let read = self.read(plan);
                if count < self.among.reads.len() {
                    self.among.reads[count] = read;
                } else {
                    self.among.reads.push(read);
                }
                is_another = true;
            }
            count += 1;
        }
        if count < self.among.reads.len() {
            self.among.reads.truncate(count);
            is_another = true;
        }
        if is_another {
            self.next += 1;
            self.among.list = self.next;
        }
    }

    fn read(&mut self, plan: &EventPlan) -> Rc<Read> {
        let key = key_of(plan);
        if let Some(read) = self.known.get(&key).filter(|read| read.is_of(plan)) {
            return Rc::clone(read);
        }
        if self.known.len() >= MOST_READ {
            self.known.clear();
        }
        self.next += 1;
        let read = Rc::new(Read::new(self.next, plan));
        self.known.insert(key, Rc::clone(&read));
        read
    }
}

#[cfg(test)]
mod tests;
