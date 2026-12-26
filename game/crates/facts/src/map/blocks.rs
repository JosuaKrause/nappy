//! What is carved into a block, what it becomes over the run, and how far each block has come.
//!
//! Every step a block takes is told to the `RunTrace` a call is handed, as the kind `arc`, in the old file's words.
//!
//! Replaces `src/city/block_layout.gd`, `src/city/block_plan.gd`, `src/city/city_state.gd`.

use crate::below::*;

/// What stands at a quiet square's centre (`_monument_kind`): nothing, a statue or a fountain.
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
    /// for the whole run (`CityMap.index_posts()` records them with the precincts' posts).
    monument: CellRect,
    /// Which of the two stands on `_monument`; `Monument.NONE` where the block has no footing.
    monument_kind: Monument,
}

impl BlockLayout {
    /// A block with nothing carved into it.
    pub fn new() -> Self {
        Self::default()
    }

    /// The same carves as a layout of its own (`CityMap.copy()`).
    pub fn copy(&self) -> Self {
        todo!()
    }

    /// The block's open ground (`_open_rect`), empty for a plain built block.
    pub fn open_ground(&self) -> CellRect {
        todo!()
    }

    /// Whether the block has open ground.
    pub fn has_open_ground(&self) -> bool {
        todo!()
    }

    /// Carves the block's open ground out of it at generation.
    pub fn carve_open_ground(&mut self, rect: CellRect) {
        todo!()
    }

    /// The playground inside a park (`_playground`), empty on any other block.
    pub fn playground_rect(&self) -> CellRect {
        todo!()
    }

    /// Whether the block has a playground.
    pub fn has_playground(&self) -> bool {
        todo!()
    }

    /// Carves the playground out of the park at generation.
    pub fn carve_playground(&mut self, rect: CellRect) {
        todo!()
    }

    /// The market plaza of a commercial block (`_square`), empty on any other block.
    pub fn square_rect(&self) -> CellRect {
        todo!()
    }

    /// Whether the block has a plaza.
    pub fn has_square(&self) -> bool {
        todo!()
    }

    /// Carves the plaza out of the block at generation.
    pub fn carve_square(&mut self, rect: CellRect) {
        todo!()
    }

    /// The through-alley (`_alley`), empty on a block with none.
    pub fn alley_rect(&self) -> CellRect {
        todo!()
    }

    /// Whether the block has a through-alley.
    pub fn has_alley(&self) -> bool {
        todo!()
    }

    /// Carves the through-alley out of the block at generation.
    pub fn carve_alley(&mut self, rect: CellRect) {
        todo!()
    }

    /// The archways from a courtyard to the streets (`_passages`), in the order they were cut: empty on a block
    /// with none, one rect on a court with one way in and two on a court with two. Every reader of a court's ways
    /// in asks this list, never for "the" archway.
    pub fn passage_rects(&self) -> Vec<CellRect> {
        todo!()
    }

    /// Carves one more archway out of the block at generation.
    pub fn carve_passage(&mut self, rect: CellRect) {
        todo!()
    }

    /// The footing of the statue or the fountain at a quiet square's centre (`_monument`), empty on any other
    /// block.
    pub fn monument_rect(&self) -> CellRect {
        todo!()
    }

    /// Whether the block has a statue or a fountain.
    pub fn has_monument(&self) -> bool {
        todo!()
    }

    /// Which of the two stands on the footing (`_monument_kind`), `Monument.NONE` where there is none.
    pub fn monument(&self) -> Monument {
        todo!()
    }

    /// Carves the footing of `kind` out of the quiet square at generation.
    pub fn carve_monument(&mut self, rect: CellRect, kind: Monument) {
        todo!()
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
    /// (`CityMap.copy()`).
    pub fn copy(&self) -> Self {
        todo!()
    }

    pub fn of(start: BlockPurpose) -> Self {
        todo!()
    }

    /// Appends a step. Returns self so a whole arc reads as one expression at the call site. The day is pushed
    /// forward to at least the previous step's, here rather than at the call sites, because "an arc never goes
    /// backwards in time" is a property of arcs and not a rule each caller should have to remember.
    pub fn then(&self, purpose: BlockPurpose, from_day: i64, cause: BlockCause) -> Self {
        todo!()
    }

    pub fn starting_purpose(&self) -> BlockPurpose {
        todo!()
    }

    /// How many steps the arc has, the starting purpose's included.
    pub fn step_count(&self) -> i64 {
        todo!()
    }

    /// The step at `index` of the arc, 0 being what the block starts as.
    pub fn step_at(&self, index: i64) -> PlanStep {
        todo!()
    }

    /// The arc's steps in order, as a list of its own: adding to it adds nothing to the arc.
    pub fn steps_in_order(&self) -> Vec<PlanStep> {
        todo!()
    }

    /// Appends a step as it is, with no pushing of its day forward (`then()` does that): what a stored arc is read
    /// back with, whose days were already put in order when it was planned.
    pub fn append_step(&mut self, step: &PlanStep) {
        todo!()
    }

    /// The day this park is the swing park's, or 0 on a block that is not (see `_forced_open_on`).
    pub fn forced_open_day(&self) -> i64 {
        todo!()
    }

    /// Makes this park the one the day's task sends her to, on `day`.
    pub fn force_open_on(&mut self, day: i64) {
        todo!()
    }

    /// Whether this park is the swing park, whatever day it is forced open on.
    pub fn is_swing_park(&self) -> bool {
        todo!()
    }

    /// Whether this park is forced open on `day`.
    pub fn is_forced_open_on(&self, day: i64) -> bool {
        todo!()
    }

    /// True if this block is calm ground at every step of its arc — a piece of the city that can be relied on for
    /// the whole run.
    pub fn stays_calm(&self) -> bool {
        todo!()
    }

    /// Whether a purpose is ground a day can be won on. The four calm purposes and nothing else — a requisitioned
    /// park is the same grass and is not calm.
    pub fn is_calm(purpose: BlockPurpose) -> bool {
        todo!()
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
        todo!()
    }

    /// What the block becomes (`purpose`).
    pub fn becomes(&self) -> BlockPurpose {
        todo!()
    }

    /// The earliest day this step may be taken (`from_day`).
    pub fn earliest_day(&self) -> i64 {
        todo!()
    }

    /// What has to happen for the step to be taken (`cause`).
    pub fn needs(&self) -> BlockCause {
        todo!()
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
        todo!()
    }

    /// Reads what `to_data()` gives, an old save's as well. A number may come with a point.
    pub fn restore(&mut self, data: &Json) {
        todo!()
    }

    /// Back to day 1 with every block at the start of its arc.
    pub fn reset(&mut self) {
        todo!()
    }

    /// What `block` is now: the step of its arc the run has reached. A recorded stage past the end of the arc reads
    /// as the arc's last step. The stage comes from a save, and a save holds the run seed rather than the city, so
    /// a save written by a build whose generator made a different city is restored onto arcs that are not the ones
    /// it advanced.
    pub fn purpose_of(&self, plans: &BlockPlans, block: Cell) -> BlockPurpose {
        todo!()
    }

    /// Advances every block as far as its scheduled steps allow. Called once at the start of a day, before anything
    /// is placed, so events are placed into the city the day actually has. Advancing is a loop rather than a single
    /// step because a run can be resumed on a later day (`--day 9`), and a block two scheduled steps behind has to
    /// arrive where it would have been rather than lag by however many days were skipped.
    pub fn begin_day(&mut self, plans: &BlockPlans, day: i64, trace: &mut RunTrace) {
        todo!()
    }

    /// Whether `block` is the park forced open today, and not yet taken.
    pub fn is_forced_open(&self, block: Cell) -> bool {
        todo!()
    }

    /// The park day 12 sent her to is taken, now — she has reached its swing. It stops being forced open, and its
    /// arc takes its `REQUISITIONED` step if that is the step it is waiting on, whatever the step's own cause or
    /// day: a step scheduled for day 13 is taken a day early, and the step `CityGenerator._plan_the_swing_park()`
    /// gave a park whose arc had none waits for exactly this (`BlockCause.TAKEN`).
    pub fn take(
        &mut self,
        plans: &BlockPlans,
        block: Cell,
        day: i64,
        trace: &mut RunTrace,
    ) -> bool {
        todo!()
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
        todo!()
    }

    /// The purpose `block`'s arc is waiting to become next, or `-1` at the end of its arc.
    pub fn next_purpose(&self, plans: &BlockPlans, block: Cell) -> Option<BlockPurpose> {
        todo!()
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
        todo!()
    }

    /// Blocks that are calm ground right now. A day can only be won on calm ground, so this is the list the
    /// scheduler and anything drawing the city both care about.
    pub fn calm_blocks(&self, plans: &BlockPlans) -> Vec<Cell> {
        todo!()
    }
}
