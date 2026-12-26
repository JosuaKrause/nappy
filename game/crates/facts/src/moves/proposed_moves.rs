//! Who stands where and where each means to step: the one list the crowd and the driving events meet in.
//!
//! Replaces `src/world/move_proposal.gd`, `src/world/proposed_moves.gd`.

use crate::below::*;

/// One mover's move for one tick: proposed, checked, then committed. Every mover that walks or drives a world — an
/// event's figure or car (`EventInstance`), a crowd walker or car (`LaneMover`), day 12's cordon officers
/// (`ParkCordon`) — keeps one of its own, and puts it on its map's list of moves (`WorldMap.list_move()`, a
/// `ProposedMoves`) for as long as it stands in that world. Each tick it steps in three parts:  1.
#[derive(Clone, Debug, PartialEq)]
pub struct MoveProposal {
    /// The pose the move was opened at: where the mover stood when it was proposed, and once committed, where it
    /// stands.
    comes_from: Vec2,
    /// Where the mover would go, then where its check let it go.
    to: Vec2,
    /// Whether the move is open: proposed and not yet committed.
    open: bool,
    /// How far its mover's body reaches round its centre, in px: the circle that holds the whole body
    /// (`GroundShape.reach()` for a crowd body, the radius an event walks or drives through the navigator at, a
    /// cordon officer's figure), or round each of the places its body is made up of (`_places`).
    radius: f64,
    /// Where from its centre the circles of that radius lie that make up its body: the one round its centre for all
    /// but a vehicle at its real size, which is much longer than it is wide.
    places: Vec<Vec2>,
    /// Whether its mover gives way to the others — a crowd walker or car — rather than keeping its own course and
    /// timing, as an event figure, an event car and a cordon officer do.
    yields: bool,
    /// Whether a walker goes round it while it stands still, not only while it moves: true for an object or a
    /// vehicle, false for a person or an animal, whom a walker may walk through while they stand.
    stood_round: bool,
    /// Whether it has parked: stands where it is for good.
    parked: bool,
    /// Whether it is on a world's list of moves (`ProposedMoves`) now: set when it joins, cleared when it leaves,
    /// so a pass over a copy of the list can tell a move whose mover has since gone.
    on_the_list: bool,
}

impl MoveProposal {
    /// The old default of `gives_way`: `false`.
    pub fn new(gives_way: bool) -> Self {
        todo!()
    }

    /// Opens a move at `at`, proposing to stay there until the mover says where it would go.
    pub fn propose(&mut self, at: Vec2) {
        todo!()
    }

    /// Opens a move at `at`, proposing the step to `to`: `propose()` and `step_to()` in one call, for a mover that
    /// has worked out its step before it opens its move.
    pub fn propose_to(&mut self, at: Vec2, to: Vec2) {
        todo!()
    }

    /// Commits the move: the pose the mover stands at from now.
    pub fn commit(&mut self) -> Vec2 {
        todo!()
    }

    /// The pose the mover stands at now: where the step began.
    pub fn stands_at(&self) -> Vec2 {
        todo!()
    }

    /// Where the step proposed would put the mover.
    pub fn steps_to(&self) -> Vec2 {
        todo!()
    }

    /// Proposes the step to `at`, in place of the one proposed so far.
    pub fn step_to(&mut self, at: Vec2) {
        todo!()
    }

    /// The mover's body radius, which keeps it clear of the other bodies; zero for a mover with none.
    pub fn body_radius(&self) -> f64 {
        todo!()
    }

    /// Gives the mover its body radius.
    pub fn use_body_radius(&mut self, reach: f64) {
        todo!()
    }

    /// Where from the mover's centre the circles of its body radius lie that make up its body.
    pub fn body_places(&self) -> &[Vec2] {
        todo!()
    }

    /// Gives the mover the body of a vehicle that reaches `half.x` from its middle to its bumper and `half.y` to
    /// its side, facing `heading`: circles as wide as it is, from its nose to its tail.
    pub fn use_a_long_body(&mut self, half: Vec2, heading: Vec2) {
        todo!()
    }

    /// Whether the mover gives way to every other body instead of being kept clear of.
    pub fn gives_way(&self) -> bool {
        todo!()
    }

    /// Whether the move stands on a world's list of moves.
    pub fn is_on_the_list(&self) -> bool {
        todo!()
    }

    /// Puts the move on a world's list or takes it off, as that list does.
    pub fn stand_on_the_list(&mut self, now: bool) {
        todo!()
    }

    /// Whether a walker goes round the mover while it stands still: an object or a vehicle, not a person or an
    /// animal.
    pub fn is_walked_round(&self) -> bool {
        todo!()
    }

    /// Says whether a walker goes round the mover while it stands still: an object or a vehicle, not a person or an
    /// animal.
    pub fn be_walked_round(&mut self, now: bool) {
        todo!()
    }

    /// Whether the mover has parked: stands where it is for good.
    pub fn has_parked(&self) -> bool {
        todo!()
    }

    /// Says whether the mover has parked: stands where it is for good.
    pub fn be_parked(&mut self, now: bool) {
        todo!()
    }

    /// Whether the step is open: proposed and not yet committed.
    pub fn is_mid_step(&self) -> bool {
        todo!()
    }

    /// The mover stands at `at`, moved outside its own step: joining a world, recycled, pushed, or carried along a
    /// turn. Both ends of the move are there, and an open move stays open.
    pub fn place(&mut self, at: Vec2) {
        todo!()
    }
}

/// One map's list of every mover's move (`WorldMap.list_move()`): each mover that walks or drives the world joins
/// its `MoveProposal` while it stands there and leaves when it goes, so a pass over every mover — changing a crowd
/// body's proposal before its check, against everyone else's committed pose (`MoveProposal`'s doc says which moves
/// can be changed) — has one list to pass over, in the order the movers joined.
#[derive(Clone, Debug, Default)]
pub struct ProposedMoves {
    moves: Vec<(MoveId, MoveProposal)>,
    /// The same list's moves that do not give way (`MoveProposal.gives_way()` false), in the order they joined, so
    /// a pass that cares only for the figures does not walk the whole crowd.
    keepers: Vec<MoveId>,
}

impl ProposedMoves {
    /// The move numbered `the_move`; none once its mover has left.
    pub fn the_move(&self, the_move: MoveId) -> Option<&MoveProposal> {
        todo!()
    }

    /// The same, to be changed: every mover proposes, steps and settles here, on the list's own record, since that is
    /// the one the others read.
    pub fn the_move_mut(&mut self, the_move: MoveId) -> Option<&mut MoveProposal> {
        todo!()
    }

    /// Puts a mover's own move on the list at `at`, the pose it stands at: it stands in this world from now, until
    /// it `leave()`s. A move already on it is not put on twice, and is placed at `at` all the same.
    pub fn join(&mut self, the_move: MoveProposal, at: Vec2) -> MoveId {
        todo!()
    }

    /// Takes a mover's move off the list: it no longer stands in this world.
    pub fn leave(&mut self, the_move: MoveId) {
        todo!()
    }

    /// How many moves stand on the list.
    pub fn size(&self) -> i64 {
        todo!()
    }

    /// Whether `move` stands on this list.
    pub fn has(&self, the_move: MoveId) -> bool {
        todo!()
    }

    /// Every mover's move standing in this world, in the order they joined of the list, so a pass over
    /// it is safe against the list changing under its own loop: a mover freed or streamed out mid-pass leaves the
    /// list and not the copy, whose move then says it is not on the list (`is_on_the_list()`), and a mover that
    /// joins mid-pass waits for the next pass.
    pub fn all(&self) -> &[(MoveId, MoveProposal)] {
        todo!()
    }

    /// The moves on the list that keep their course (`MoveProposal.gives_way()` false), in the order they joined,
    /// as a copy under the same rule as `all()`: the event figures and the cordon's officers, a handful against the
    /// crowd's hundreds.
    pub fn keeping_their_course(&self) -> &[MoveId] {
        todo!()
    }
}
