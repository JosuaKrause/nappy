//! Keeping the crowd off what keeps its course: who is near, and how far a step may go before two bodies touch.
//!
//! Replaces `src/world/separation_pass.gd`.

use crate::below::*;

/// The crowd gives way to the movers that keep their course: when an event figure, an event car or a cordon officer
/// and the crowd meet, a walker steps aside or is pushed and a crowd car stands, while the figure keeps its course
/// and its timing.
#[derive(Clone, Debug, Default)]
pub struct SeparationPass {
    /// Every move this pass has seen that could be a keeper, by move, as the keepers its body is made up of, so its
    /// pose and stillness carry from one gathering to the next; one that leaves the list is dropped at the next
    /// gathering.
    seen: OrderedMap<MoveId, CourseKeeper>,
    /// This tick's keepers a walker gives way to, in the order their moves joined the list.
    for_walkers: Vec<CourseKeeper>,
    /// This tick's keepers a crowd car gives way to, in the order their moves joined the list.
    for_cars: Vec<CourseKeeper>,
    /// Those of `_for_cars` that have parked and stood still since the last gathering, in the same order: what a
    /// car turns round behind.
    parked: Vec<CourseKeeper>,
    /// The walkers' keepers by the cell of the grid they may be noticed from (`walker_keepers_near()`), each cell's
    /// list in the order the keepers joined: built by `gather()`, so a walker asks the one cell it stands in and
    /// never every keeper there is.
    walker_cells: OrderedMap<Cell, Vec<usize>>,
    /// Those of them that changed since the last gathering (`Keeper.has_changed`), in the same cells: empty for
    /// nearly every walker, who then need not ask about any (`has_a_changed_one_near()`).
    changed_cells: CellSet,
    /// The same rectangle round every keeper a crowd car gives way to (`edge_ahead()`, `room_ahead()`).
    car_bounds: Rect,
}

impl SeparationPass {
    /// From how far a walker notices one that keeps its course, in px.
    pub const NOTICE_REACH: f64 = tuning::CROWD_YIELD_DISTANCE;

    /// How much further than its body a keeper is taken to reach by whoever counts the steps to it, in px: more
    /// than a sum of many steps is off by its rounding.
    pub const A_HAIR: f64 = 0.05;

    /// Takes this tick's keepers off the list (see the class doc), with how far each moved since the last
    /// gathering, into the walkers' and the cars' lists. Once a crowd tick, at its start
    /// (`Crowd._advance_the_world()`).
    pub fn gather(&mut self, moves: &ProposedMoves) {
        todo!()
    }

    /// Every keeper a walker standing at `at` may notice, and more: the keepers this tick that a walker gives way
    /// to and that lie within `NOTICE_REACH` of `at`, with the others of the same cell, in the order their moves
    /// joined the list.
    pub fn walker_keepers_near(&self, at: Vec2) -> Vec<CourseKeeper> {
        todo!()
    }

    /// Whether a keeper within a walker's notice of `at` changed since the last gathering: it is new, stands
    /// elsewhere, reaches further or less far, or is one to go round now and was not. Somebody whose way was clear
    /// of every keeper has nothing to ask about them until this says so. One set down on other ground counts,
    /// though it did not walk there.
    pub fn has_a_changed_one_near(&self, at: Vec2) -> bool {
        todo!()
    }

    /// How many steps of `step` a walker at `at`, `radius` round, takes before one of them touches a keeper, `most`
    /// at the most, and never so many that he comes where a keeper he cannot notice from `at` might stand. 0 for
    /// one who touches one already. Every keeper counts as standing where it is, one under way too: it may stop
    /// there on the next tick, and then it has not changed and nobody is told of it.
    pub fn steps_before_a_touch(&self, at: Vec2, step: Vec2, radius: f64, most: i64) -> i64 {
        todo!()
    }

    /// Whether any keeper at all stands on this tick's lists, for a body that gives way: false only where no figure
    /// stands at all (the crowd probes and the rigs without figures; in the game about 44 stand on every tick of
    /// day 1), and then the body's own step skips the strategy's call.
    pub fn has_any(&self) -> bool {
        todo!()
    }

    /// Whether there is anybody a crowd car gives way to this tick: the moved figures only, about three a tick on
    /// day 1, and false where none has moved (a car then asks nothing more).
    pub fn has_keepers_for_cars(&self) -> bool {
        todo!()
    }

    /// Whether a walker's proposed step (`move.steps_to()`) would overlap the body of one of `among`: the first
    /// thing `clear_of_the_keepers()` finds, since it moves a step only for a keeper whose body the step is inside,
    /// and so is the whole of its answer for a step that overlaps none.
    pub fn touches_one_of(
        &self,
        moves: &ProposedMoves,
        among: &[CourseKeeper],
        the_move: MoveId,
    ) -> bool {
        todo!()
    }

    /// Where a walker's proposed step (`move.steps_to()`) stands clear of every keeper's body it gives way to:
    /// moved straight out from each keeper it would overlap to where the two bodies touch (`move.body_radius()`
    /// plus the keeper's), the keepers taken in turn; `move.steps_to()` itself when it overlaps none. A body
    /// exactly on a keeper's centre goes out along `side`.
    pub fn clear_of_the_keepers(
        &self,
        moves: &ProposedMoves,
        the_move: MoveId,
        side: Vec2,
    ) -> Vec2 {
        todo!()
    }

    /// Where a walker's proposed step stands clear of every keeper's body it gives way to, moved along `axis` only:
    /// as `clear_of_the_keepers()`, but each keeper is cleared by moving ahead of it or back behind it along
    /// `axis`, whichever side of it the body is on, the coordinate across `axis` kept. For a body that cannot move
    /// across: one a figure squeezes against a wall.
    pub fn clear_along(&self, moves: &ProposedMoves, the_move: MoveId, axis: Vec2) -> Vec2 {
        todo!()
    }

    /// Whether a walker's proposed step (`move.steps_to()`) would overlap a keeper standing still: an object or a
    /// vehicle, the only standing keepers a walker gives way to. What tells a walker squeezed against a wall to
    /// wait behind it rather than walk on through it.
    pub fn overlaps_one_standing(&self, moves: &ProposedMoves, the_move: MoveId) -> bool {
        todo!()
    }

    /// How far down a lane a body at `at` has before a keeper's body, travelling `forward`: the distance along
    /// `forward` from `at` to the near edge of the first keeper whose body lies in, or within `lead_ticks` of its
    /// own travel comes into, the band `half_width` either side of the line, ahead of `at` and within `reach` of
    /// it; `INF` for none.
    /// The old default of `parked_only`: `false`.
    pub fn edge_ahead(
        &self,
        at: Vec2,
        forward: Vec2,
        half_width: f64,
        widest: f64,
        reach: f64,
        lead_ticks: f64,
        parked_only: bool,
    ) -> f64 {
        todo!()
    }

    /// How far a vehicle may move along `forward` from `at` before it touches a keeper ahead of its centre: a body
    /// `half.x` from its middle to its bumper and `half.y` from its line to its side, against every keeper a car
    /// gives way to, moving or standing, whose centre is ahead of `at` and nearer the line than the body's side and
    /// at most as much again of its own (as in `edge_ahead()`);
    pub fn room_ahead(&self, at: Vec2, forward: Vec2, half: Vec2) -> f64 {
        todo!()
    }
}

/// One mover that keeps its course, or one part of it, as this pass sees it: its move, the pose it stood at when
/// last gathered, how far it moved since the gathering before, how many gatherings in a row it has stood still, and
/// whether a walker goes round it while it stands.
#[derive(Clone, Debug, PartialEq)]
pub struct CourseKeeper {
    /// Its move on the map's list, read for its pose and reach.
    the_move: MoveId,
    /// Where it stands this tick: its committed pose when last gathered.
    at: Vec2,
    /// How far it moved between the last two gatherings, one tick apart in the game: its heading and its speed per
    /// tick.
    step: Vec2,
    /// How many gatherings in a row it has stood still, or `NEVER_MOVED` while it has not moved since this pass
    /// first saw it.
    ticks_still: i64,
    /// How far its body reaches round its centre (`MoveProposal.body_radius()`).
    radius: f64,
    /// Whether a walker goes round it while it stands (`MoveProposal.is_walked_round()`): an object or a vehicle.
    stood_round: bool,
    /// Whether it is new, or anything a walker gives way to it by is another since the last look.
    has_changed: bool,
    /// Which of the places its body is made up of it is.
    which: i64,
}

impl CourseKeeper {
    /// Where its part of the body stood when last gathered: a walker that gives way to it goes round this place.
    pub fn at(&self) -> Vec2 {
        self.at
    }

    /// How far it moved between the last two gatherings, one tick apart: its heading and speed per tick.
    pub fn step(&self) -> Vec2 {
        self.step
    }

    pub fn new(of: &MoveProposal, which: i64) -> Self {
        todo!()
    }
}
