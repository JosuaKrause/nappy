//! What is carved into a block, what it becomes over the run, and how far each block has come.
//!
//! Every step a block takes is told to the `RunTrace` a call is handed, as the kind `arc`, in the old file's words.
//!
//! Replaces `src/city/block_layout.gd`, `src/city/block_plan.gd`, `src/city/city_state.gd`.

use crate::below::*;

/// What stands at a quiet square's centre (`BlockLayout::monument()`): nothing, a statue or a fountain.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, Default)]
pub enum Monument {
    #[default]
    None,
    Statue,
    Fountain,
}

/// The fixed geometry of one block: which rects were carved out of it at generation. Separating this from
/// `BlockPurpose` is what lets a block change what it *is* without changing what it *looks like the shape of*. The
/// layout is decided once, from the run seed; the purpose decides only which ground goes in the open rect.
#[derive(Clone, Debug, PartialEq, Default)]
pub struct BlockLayout {
    /// The block's open ground: the whole lot for a park, a forest or a quiet square; the court for a courtyard
    /// block; empty for a plain built one.
    open_rect: CellRect,
    /// The playground inside a park.
    playground: CellRect,
    /// The market plaza carved out of a commercial block.
    square: CellRect,
    /// The through-alley, if this block has one.
    alley: CellRect,
    /// The archways from a courtyard out to the streets, in the order they were cut (the first is the one every
    /// court has).
    passages: Vec<CellRect>,
    /// The footing of the statue or the fountain at a quiet square's centre: the tiles its base stands on, solid
    /// for the whole run (the city map records them with the precincts' posts).
    monument: CellRect,
    /// Which of the two stands on the footing; `Monument::None` where the block has no footing.
    monument_kind: Monument,
}

impl BlockLayout {
    /// A block with nothing carved into it.
    pub fn new() -> Self {
        Self::default()
    }

    /// The same carves as a layout of its own (`CityMap::copy()`).
    pub fn copy(&self) -> Self {
        self.clone()
    }

    /// The block's open ground, empty for a plain built block.
    pub fn open_ground(&self) -> CellRect {
        self.open_rect
    }

    /// Whether the block has open ground.
    pub fn has_open_ground(&self) -> bool {
        has_ground(self.open_rect)
    }

    /// Carves the block's open ground out of it at generation.
    pub fn carve_open_ground(&mut self, rect: CellRect) {
        self.open_rect = rect;
    }

    /// The playground inside a park, empty on any other block.
    pub fn playground_rect(&self) -> CellRect {
        self.playground
    }

    /// Whether the block has a playground.
    pub fn has_playground(&self) -> bool {
        has_ground(self.playground)
    }

    /// Carves the playground out of the park at generation.
    pub fn carve_playground(&mut self, rect: CellRect) {
        self.playground = rect;
    }

    /// The market plaza of a commercial block, empty on any other block.
    pub fn square_rect(&self) -> CellRect {
        self.square
    }

    /// Whether the block has a plaza.
    pub fn has_square(&self) -> bool {
        has_ground(self.square)
    }

    /// Carves the plaza out of the block at generation.
    pub fn carve_square(&mut self, rect: CellRect) {
        self.square = rect;
    }

    /// The through-alley, empty on a block with none.
    pub fn alley_rect(&self) -> CellRect {
        self.alley
    }

    /// Whether the block has a through-alley.
    pub fn has_alley(&self) -> bool {
        has_ground(self.alley)
    }

    /// Carves the through-alley out of the block at generation.
    pub fn carve_alley(&mut self, rect: CellRect) {
        self.alley = rect;
    }

    /// The archways from a courtyard to the streets, in the order they were cut: empty on a block
    /// with none, one rect on a court with one way in and two on a court with two. Every reader of a court's ways
    /// in asks this list, never for "the" archway.
    pub fn passage_rects(&self) -> Vec<CellRect> {
        self.passages.clone()
    }

    /// Carves one more archway out of the block at generation.
    pub fn carve_passage(&mut self, rect: CellRect) {
        self.passages.push(rect);
    }

    /// The footing of the statue or the fountain at a quiet square's centre, empty on any other
    /// block.
    pub fn monument_rect(&self) -> CellRect {
        self.monument
    }

    /// Whether the block has a statue or a fountain.
    pub fn has_monument(&self) -> bool {
        has_ground(self.monument)
    }

    /// Which of the two stands on the footing, `Monument::None` where there is none.
    pub fn monument(&self) -> Monument {
        self.monument_kind
    }

    /// Carves the footing of `kind` out of the quiet square at generation.
    pub fn carve_monument(&mut self, rect: CellRect, kind: Monument) {
        self.monument = rect;
        self.monument_kind = kind;
    }
}

/// One block's arc: the ordered list of purposes it may pass through, planned at generation. The point of planning
/// it up front is that a block never has to invent a plausible next state at runtime. A park that is going to be
/// requisitioned was always going to be requisitioned, on a day the generator chose, and the generator could
/// therefore check — once, for the whole run — that enough calm ground survives to the end.
#[derive(Clone, Debug, PartialEq)]
pub struct BlockPlan {
    /// PlanStep 0 is what the block starts as, and is always reached on day 1.
    steps: Vec<PlanStep>,
    /// The day this park is the one day 12's task sends her to (`ResistanceSteps`, the swing), 0 on every other
    /// block.
    forced_open_on: i64,
}

impl BlockPlan {
    /// The same arc as a plan of its own: its own steps, so a step written on one plan is not written on the other
    /// (`CityMap::copy()`).
    pub fn copy(&self) -> Self {
        self.clone()
    }

    pub fn of(start: BlockPurpose) -> Self {
        Self {
            steps: vec![PlanStep::new(start, 1, BlockCause::Scheduled)],
            forced_open_on: 0,
        }
    }

    /// This arc with a step added: a new plan, and this one stays as it is, so a whole arc reads as one expression
    /// at the call site and a caller who drops the answer loses the step. The day is pushed forward to at least the
    /// previous step's, here rather than at the call sites, because "an arc never goes backwards in time" is a
    /// property of arcs and not a rule each caller should have to remember.
    #[must_use]
    pub fn then(&self, purpose: BlockPurpose, from_day: i64, cause: BlockCause) -> Self {
        let earliest = self
            .steps
            .last()
            .map_or(from_day, |last| from_day.max(last.from_day));
        let mut plan = self.clone();
        plan.steps.push(PlanStep::new(purpose, earliest, cause));
        plan
    }

    pub fn starting_purpose(&self) -> BlockPurpose {
        self.steps[0].purpose
    }

    /// How many steps the arc has, the starting purpose's included.
    pub fn step_count(&self) -> i64 {
        self.steps.len() as i64
    }

    /// The step at `index` of the arc, 0 being what the block starts as. An index of the arc only.
    pub fn step_at(&self, index: i64) -> PlanStep {
        self.step_if_any(index)
            .expect("an index of this arc")
            .clone()
    }

    /// The step at `index`, a negative one counted from the end as the old array counts it; none past either end.
    fn step_if_any(&self, index: i64) -> Option<&PlanStep> {
        let at = if index < 0 {
            index + self.step_count()
        } else {
            index
        };
        usize::try_from(at).ok().and_then(|at| self.steps.get(at))
    }

    /// The arc's steps in order, as a list of its own: adding to it adds nothing to the arc.
    pub fn steps_in_order(&self) -> Vec<PlanStep> {
        self.steps.clone()
    }

    /// Appends a step as it is, with no pushing of its day forward (`then()` does that): what a stored arc is read
    /// back with, whose days were already put in order when it was planned.
    pub fn append_step(&mut self, step: &PlanStep) {
        self.steps.push(step.clone());
    }

    /// The day this park is the swing park's, or 0 on a block that is not.
    pub fn forced_open_day(&self) -> i64 {
        self.forced_open_on
    }

    /// Makes this park the one the day's task sends her to, on `day`.
    pub fn force_open_on(&mut self, day: i64) {
        self.forced_open_on = day;
    }

    /// Whether this park is the swing park, whatever day it is forced open on.
    pub fn is_swing_park(&self) -> bool {
        self.forced_open_on > 0
    }

    /// Whether this park is forced open on `day`.
    pub fn is_forced_open_on(&self, day: i64) -> bool {
        self.forced_open_on == day
    }

    /// True if this block is calm ground at every step of its arc — a piece of the city that can be relied on for
    /// the whole run.
    pub fn stays_calm(&self) -> bool {
        self.steps.iter().all(|step| Self::is_calm(step.purpose))
    }

    /// Whether a purpose is ground a day can be won on. The four calm purposes and nothing else — a requisitioned
    /// park is the same grass and is not calm.
    pub fn is_calm(purpose: BlockPurpose) -> bool {
        matches!(
            purpose,
            BlockPurpose::Park
                | BlockPurpose::Forest
                | BlockPurpose::QuietSquare
                | BlockPurpose::Courtyard
        )
    }
}

/// One step of a block's arc: what it becomes, from which day on, and what has to happen for it.
#[derive(Clone, Debug, PartialEq)]
pub struct PlanStep {
    /// What the block becomes.
    purpose: BlockPurpose,
    /// The earliest day this step may be taken.
    from_day: i64,
    /// What has to happen for the step to be taken.
    cause: BlockCause,
}

impl PlanStep {
    pub fn new(step_purpose: BlockPurpose, day: i64, step_cause: BlockCause) -> Self {
        Self {
            purpose: step_purpose,
            from_day: day,
            cause: step_cause,
        }
    }

    /// What the block becomes (`purpose`).
    pub fn becomes(&self) -> BlockPurpose {
        self.purpose
    }

    /// The earliest day this step may be taken (`from_day`).
    pub fn earliest_day(&self) -> i64 {
        self.from_day
    }

    /// What has to happen for the step to be taken (`cause`).
    pub fn needs(&self) -> BlockCause {
        self.cause
    }
}

/// Where every block currently is along its arc, for one run. This is the thing that replaces the old "the
/// `CityMap` is immutable for the run" invariant. The replacement is weaker and still load-bearing: the street
/// lattice and the block boundaries are fixed for the run; what a block *is* may change, and only ever along the
/// arc the generator planned for it. The geometry the player learns stays true.
#[derive(Clone, Debug, PartialEq, Default)]
pub struct CityState {
    /// Block -> index into that block's arc (`BlockPlan.step_at()`).
    stage: OrderedMap<Cell, i64>,
    /// Block -> the day it last moved.
    changed_on: OrderedMap<Cell, i64>,
    /// The park that is open today whatever its arc has reached — day 12's, the one its task sends her to
    /// (`BlockPlan.forced_open_day()`) — as `block -> true`, until she takes it.
    open_today: CellSet,
}

impl CityState {
    /// The blocks of a run that has not begun: each at the first step of its arc.
    pub fn new() -> Self {
        Self::default()
    }

    /// How far each block has come, for the save: what the run's history decides and no plan can say. Old name:
    /// `snapshot`, whose keys and texts the save keeps.
    pub fn to_data(&self) -> Json {
        let entries = |map: &OrderedMap<Cell, i64>| {
            Json::List(
                map.iter()
                    .map(|(block, value)| {
                        Json::Record(
                            [
                                ("x".to_string(), Json::Whole(i64::from(block.x))),
                                ("y".to_string(), Json::Whole(i64::from(block.y))),
                                ("v".to_string(), Json::Whole(*value)),
                            ]
                            .into_iter()
                            .collect(),
                        )
                    })
                    .collect(),
            )
        };
        Json::Record(
            [
                ("stage".to_string(), entries(&self.stage)),
                ("changed_on".to_string(), entries(&self.changed_on)),
            ]
            .into_iter()
            .collect(),
        )
    }

    /// Reads what `to_data()` gives, an old save's as well. A number may come with a point, and one no whole number
    /// holds (`1e30`) is read as the least one, as the old game's `int()` answers it.
    ///
    /// A stage from before the start of its arc, which only a broken save holds, is kept as it is: -1 and on count
    /// from the end of the arc, as the old array does; further back there is no step, the block reads as
    /// [`BlockPurpose::Park`] (the answer the old game gives after it reports the error) and takes none.
    pub fn restore(&mut self, data: &Json) {
        let read = |key: &str| {
            let mut map = OrderedMap::new();
            for raw in data.get(key).and_then(Json::as_list).unwrap_or_default() {
                let number = |name: &str| raw.get(name).and_then(whole_of);
                // An entry without all three is left out; the old script stops on it.
                if let (Some(x), Some(y), Some(value)) = (number("x"), number("y"), number("v")) {
                    map.insert(Cell::new(x as i32, y as i32), value);
                }
            }
            map
        };
        self.stage = read("stage");
        self.changed_on = read("changed_on");
    }

    /// Back to day 1 with every block at the start of its arc.
    pub fn reset(&mut self) {
        self.stage.clear();
        self.changed_on.clear();
        self.open_today.clear();
    }

    /// What `block` is now: the step of its arc the run has reached. A recorded stage past the end of the arc reads
    /// as the arc's last step. The stage comes from a save, and a save holds the run seed rather than the city, so
    /// a save written by a build whose generator made a different city is restored onto arcs that are not the ones
    /// it advanced.
    pub fn purpose_of(&self, plans: &BlockPlans, block: Cell) -> BlockPurpose {
        let Some(plan) = plans.get(&block) else {
            return BlockPurpose::Residential;
        };
        if self.open_today.has(&block) {
            return BlockPurpose::Park;
        }
        purpose_at(plan, self.index_of(block).min(plan.step_count() - 1))
    }

    /// Advances every block as far as its scheduled steps allow. Called once at the start of a day, before anything
    /// is placed, so events are placed into the city the day actually has. Advancing is a loop rather than a single
    /// step because a run can be resumed on a later day (`--day 9`), and a block two scheduled steps behind has to
    /// arrive where it would have been rather than lag by however many days were skipped.
    pub fn begin_day(&mut self, plans: &BlockPlans, day: i64, trace: &mut RunTrace) {
        self.open_today.clear();
        for (&block, plan) in plans.iter() {
            while self.can_advance(plan, block, day, BlockCause::Scheduled) {
                self.advance(plans, block, day, BlockCause::Scheduled, trace);
            }
            if plan.is_forced_open_on(day) {
                self.open_today.insert(block);
            }
        }
    }

    /// Whether `block` is the park forced open today, and not yet taken.
    pub fn is_forced_open(&self, block: Cell) -> bool {
        self.open_today.has(&block)
    }

    /// The park day 12 sent her to is taken, now — she has reached its swing. It stops being forced open, and its
    /// arc takes its `REQUISITIONED` step if that is the step it is waiting on, whatever the step's own cause or
    /// day: a step scheduled for day 13 is taken a day early, and the step the old generator's `_plan_the_swing_park()`
    /// gave a park whose arc had none waits for exactly this (`BlockCause.TAKEN`).
    pub fn take(
        &mut self,
        plans: &BlockPlans,
        block: Cell,
        day: i64,
        trace: &mut RunTrace,
    ) -> bool {
        if !self.open_today.erase(&block) {
            return false;
        }
        self.advance_now(
            plans,
            block,
            day,
            BlockPurpose::Requisitioned,
            BlockCause::Taken,
            trace,
        );
        true
    }

    /// A once-only happening takes a step its arc already has, today rather than on the step's own day or cause —
    /// day 11's market boarded up ahead of her, day 12's park taken once she has reached its swing. Only the step
    /// the arc is waiting on, and only if it becomes `purpose`: the arc is still a line walked forward one step at
    /// a time, and what moves is when, never what. `cause` is what the run log says did it.
    pub fn advance_now(
        &mut self,
        plans: &BlockPlans,
        block: Cell,
        day: i64,
        purpose: BlockPurpose,
        cause: BlockCause,
        trace: &mut RunTrace,
    ) -> bool {
        let Some(plan) = plans.get(&block) else {
            return false;
        };
        let next = self.next_index(block);
        if next >= plan.step_count()
            || plan
                .step_if_any(next)
                .is_none_or(|step| step.purpose != purpose)
        {
            return false;
        }
        self.advance(plans, block, day, cause, trace);
        true
    }

    /// The purpose `block`'s arc is waiting to become next, `None` at the end of its arc.
    pub fn next_purpose(&self, plans: &BlockPlans, block: Cell) -> Option<BlockPurpose> {
        let plan = plans.get(&block)?;
        let next = self.next_index(block);
        (next < plan.step_count()).then(|| purpose_at(plan, next))
    }

    /// A cause fired at a block. Advances its arc if the next step was waiting for exactly that cause and the day
    /// has come; otherwise nothing happens, which is the point — a fire in a block whose arc has no fire in it
    /// leaves a scar and changes nothing about the block. Returns true if the block moved.
    pub fn apply_cause(
        &mut self,
        plans: &BlockPlans,
        block: Cell,
        cause: BlockCause,
        day: i64,
        trace: &mut RunTrace,
    ) -> bool {
        let Some(plan) = plans.get(&block) else {
            return false;
        };
        if !self.can_advance(plan, block, day, cause) {
            return false;
        }
        self.advance(plans, block, day, cause, trace);
        true
    }

    /// Blocks that are calm ground right now. A day can only be won on calm ground, so this is the list the
    /// scheduler and anything drawing the city both care about.
    pub fn calm_blocks(&self, plans: &BlockPlans) -> Vec<Cell> {
        let mut calm: Vec<Cell> = plans
            .keys()
            .copied()
            .filter(|&block| BlockPlan::is_calm(self.purpose_of(plans, block)))
            .collect();
        // Every block is in the list once, so no order of ties matters.
        calm.sort_unstable();
        calm
    }
}

/// The old `int()` of a number of the save: cut toward zero, and the least whole number for one that no whole
/// number holds, which `as` would read as the largest.
fn whole_of(value: &Json) -> Option<i64> {
    if let Json::Whole(whole) = value {
        return Some(*whole);
    }
    let number = value.as_f64()?;
    let holds = number >= i64::MIN as f64 && number < i64::MAX as f64;
    Some(if holds { number as i64 } else { i64::MIN })
}

/// The purpose of the step at `index`, and the park where there is none: the first of the purposes, which the old
/// function answered after its error.
fn purpose_at(plan: &BlockPlan, index: i64) -> BlockPurpose {
    plan.step_if_any(index)
        .map_or(BlockPurpose::Park, |step| step.purpose)
}

/// Whether a carve is there: a rect with ground both ways.
fn has_ground(rect: CellRect) -> bool {
    rect.size.x > 0 && rect.size.y > 0
}

/// What the run log calls a cause: the old enum's name in small letters.
fn cause_name(cause: BlockCause) -> &'static str {
    match cause {
        BlockCause::Scheduled => "scheduled",
        BlockCause::Fire => "fire",
        BlockCause::Military => "military",
        BlockCause::Taken => "taken",
    }
}

impl CityState {
    fn index_of(&self, block: Cell) -> i64 {
        self.stage.get(&block).copied().unwrap_or(0)
    }

    /// The index of the step after the one `block` has reached; a whole number wraps here as the old one does.
    fn next_index(&self, block: Cell) -> i64 {
        self.index_of(block).wrapping_add(1)
    }

    fn can_advance(&self, plan: &BlockPlan, block: Cell, day: i64, cause: BlockCause) -> bool {
        let next = self.next_index(block);
        next < plan.step_count()
            && plan
                .step_if_any(next)
                .is_some_and(|step| step.cause == cause && day >= step.from_day)
    }

    fn advance(
        &mut self,
        plans: &BlockPlans,
        block: Cell,
        day: i64,
        cause: BlockCause,
        trace: &mut RunTrace,
    ) {
        let was = self.purpose_of(plans, block);
        self.stage.insert(block, self.next_index(block));
        self.changed_on.insert(block, day);
        trace.note(
            "arc",
            format!(
                "block {} {} -> {} ({})",
                base::run_trace::tile(block),
                base::run_trace::purpose(was),
                base::run_trace::purpose(self.purpose_of(plans, block)),
                cause_name(cause)
            ),
        );
    }
}

#[cfg(test)]
mod tests;
