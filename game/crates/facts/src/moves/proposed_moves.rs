//! Who stands where and where each means to step: the one list the crowd and the driving events meet in.
//!
//! Replaces `src/world/move_proposal.gd`, `src/world/proposed_moves.gd`.

use base::floats::{ceili, maxf};

use crate::below::*;

/// One mover's move for one tick: proposed, checked, then committed. Every mover that walks or drives a world — an
/// event's figure or car (`EventInstance`), a crowd walker or car (`LaneMover`), day 12's cordon officers
/// (`ParkCordon`) — keeps one of its own, and puts it on its map's list of moves (`WorldMap.list_move()`, a
/// `ProposedMoves`) for as long as it stands in that world. Each tick it steps in three parts:
///
/// 1. **Propose** (`propose()`): the move is opened at the pose the mover stands at, and says where it would go.
/// 2. **Check**: the mover's own checker passes the proposal or changes it: the navigator's swept step for a
///    figure, a car's own checks for an event's car, the crowd's hold on a step into a tile its body may not stand
///    on.
/// 3. **Commit** (`commit()`): the pose the mover stands at from now, which it acts on only once it is committed.
///
/// Only a crowd body's move is changed between its proposal and its check, by the pass that keeps it off whoever
/// keeps its course (`SeparationPass`): the crowd gives way, and an event's figure keeps its course and its timing.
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
    /// cordon officer's figure), or round each of the places its body is made up of (`places`).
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
        Self {
            comes_from: Vec2::ZERO,
            to: Vec2::ZERO,
            open: false,
            radius: 0.0,
            places: vec![Vec2::ZERO],
            yields: gives_way,
            stood_round: false,
            parked: false,
            on_the_list: false,
        }
    }

    /// Opens a move at `at`, proposing to stay there until the mover says where it would go.
    pub fn propose(&mut self, at: Vec2) {
        self.comes_from = at;
        self.to = at;
        self.open = true;
    }

    /// Opens a move at `at`, proposing the step to `to`: `propose()` and `step_to()` in one call, for a mover that
    /// has worked out its step before it opens its move.
    pub fn propose_to(&mut self, at: Vec2, to: Vec2) {
        self.comes_from = at;
        self.to = to;
        self.open = true;
    }

    /// Commits the move: the pose the mover stands at from now.
    pub fn commit(&mut self) -> Vec2 {
        self.open = false;
        self.comes_from = self.to;
        self.to
    }

    /// The pose the mover stands at now: where the step began.
    pub fn stands_at(&self) -> Vec2 {
        self.comes_from
    }

    /// Where the step proposed would put the mover.
    pub fn steps_to(&self) -> Vec2 {
        self.to
    }

    /// Proposes the step to `at`, in place of the one proposed so far.
    pub fn step_to(&mut self, at: Vec2) {
        self.to = at;
    }

    /// The mover's body radius, which keeps it clear of the other bodies; zero for a mover with none.
    pub fn body_radius(&self) -> f64 {
        self.radius
    }

    /// Gives the mover its body radius.
    pub fn use_body_radius(&mut self, reach: f64) {
        self.radius = reach;
    }

    /// Where from the mover's centre the circles of its body radius lie that make up its body.
    pub fn body_places(&self) -> &[Vec2] {
        &self.places
    }

    /// Gives the mover the body of a vehicle that reaches `half.x` from its middle to its bumper and `half.y` to
    /// its side, facing `heading`: circles as wide as it is, from its nose to its tail.
    pub fn use_a_long_body(&mut self, half: Vec2, heading: Vec2) {
        self.radius = half.y();
        let ends = maxf(0.0, half.x() - half.y());
        let parts = ceili(2.0 * ends / half.y());
        self.places.clear();
        for i in 0..=parts {
            let along = if parts > 0 {
                ends * (2.0 * i as f64 / parts as f64 - 1.0)
            } else {
                0.0
            };
            self.places.push(heading * along);
        }
    }

    /// Whether the mover gives way to every other body instead of being kept clear of.
    pub fn gives_way(&self) -> bool {
        self.yields
    }

    /// Whether the move stands on a world's list of moves.
    pub fn is_on_the_list(&self) -> bool {
        self.on_the_list
    }

    /// Puts the move on a world's list or takes it off, as that list does.
    pub fn stand_on_the_list(&mut self, now: bool) {
        self.on_the_list = now;
    }

    /// Whether a walker goes round the mover while it stands still: an object or a vehicle, not a person or an
    /// animal.
    pub fn is_walked_round(&self) -> bool {
        self.stood_round
    }

    /// Says whether a walker goes round the mover while it stands still: an object or a vehicle, not a person or an
    /// animal.
    pub fn be_walked_round(&mut self, now: bool) {
        self.stood_round = now;
    }

    /// Whether the mover has parked: stands where it is for good.
    pub fn has_parked(&self) -> bool {
        self.parked
    }

    /// Says whether the mover has parked: stands where it is for good.
    pub fn be_parked(&mut self, now: bool) {
        self.parked = now;
    }

    /// Whether the step is open: proposed and not yet committed.
    pub fn is_mid_step(&self) -> bool {
        self.open
    }

    /// The mover stands at `at`, moved outside its own step: joining a world, recycled, pushed, or carried along a
    /// turn. Both ends of the move are there, and an open move stays open.
    pub fn place(&mut self, at: Vec2) {
        self.comes_from = at;
        self.to = at;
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
    /// The number the next move to join is given. Numbers only ever grow, so the list stays sorted by them.
    next: u32,
}

impl ProposedMoves {
    /// Where the move numbered `the_move` lies in `moves`, which is sorted by number.
    ///
    /// The numbers are given out in a row, so it lies as many places before its number as have left before it: the
    /// search is over the places between that all left before it and that none did, which is one place on most days. Every
    /// walker asks several times a step.
    fn index_of(&self, the_move: MoveId) -> Option<usize> {
        let end = self.moves.len();
        let number = usize::try_from(the_move.0).ok()?;
        let gone = usize::try_from(self.next).ok()? - end;
        let from = number.saturating_sub(gone).min(end);
        let to = number.saturating_add(1).min(end).max(from);
        self.moves[from..to]
            .binary_search_by_key(&the_move, |&(id, _)| id)
            .ok()
            .map(|index| from + index)
    }

    /// The move numbered `the_move`; none once its mover has left.
    pub fn the_move(&self, the_move: MoveId) -> Option<&MoveProposal> {
        self.index_of(the_move).map(|index| &self.moves[index].1)
    }

    /// The same, to be changed: every mover proposes, steps and settles here, on the list's own record, since that is
    /// the one the others read.
    pub fn the_move_mut(&mut self, the_move: MoveId) -> Option<&mut MoveProposal> {
        let index = self.index_of(the_move)?;
        Some(&mut self.moves[index].1)
    }

    /// Puts a mover's own move on the list at `at`, the pose it stands at: it stands in this world from now, until
    /// it `leave()`s. The list takes the move and gives out its number, so a mover that stands on it already keeps that
    /// number and places its move (`the_move_mut()`) rather than joining again.
    pub fn join(&mut self, the_move: MoveProposal, at: Vec2) -> MoveId {
        let mut the_move = the_move;
        the_move.place(at);
        the_move.stand_on_the_list(true);
        let id = MoveId(self.next);
        self.next += 1;
        if !the_move.gives_way() {
            self.keepers.push(id);
        }
        self.moves.push((id, the_move));
        id
    }

    /// Takes a mover's move off the list: it no longer stands in this world.
    pub fn leave(&mut self, the_move: MoveId) {
        let Some(index) = self.index_of(the_move) else {
            return;
        };
        let (_, gone) = self.moves.remove(index);
        if !gone.gives_way() {
            self.keepers.retain(|&other| other != the_move);
        }
    }

    /// How many moves stand on the list.
    pub fn size(&self) -> i64 {
        self.moves.len() as i64
    }

    /// Whether `move` stands on this list.
    pub fn has(&self, the_move: MoveId) -> bool {
        self.index_of(the_move).is_some()
    }

    /// Every move on the list with its number, in the order they joined. It is the list itself, borrowed, so nobody
    /// joins or leaves while it is read. A pass that changes moves as it goes keeps the numbers and asks `the_move()`
    /// for each: one that left on the way finds nothing, and one that joined waits for the next pass.
    pub fn all(&self) -> &[(MoveId, MoveProposal)] {
        &self.moves
    }

    /// The moves on the list that keep their course (`MoveProposal.gives_way()` false), in the order they joined:
    /// the event figures and the cordon's officers, a handful against the
    /// crowd's hundreds.
    pub fn keeping_their_course(&self) -> &[MoveId] {
        &self.keepers
    }
}

#[cfg(test)]
mod tests;
