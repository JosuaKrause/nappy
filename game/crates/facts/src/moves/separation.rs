//! Keeping the crowd off what keeps its course: who is near, and how far a step may go before two bodies touch.
//!
//! Replaces `src/world/separation_pass.gd`.

use base::floats::{floori, maxf, minf, signf};

use crate::below::*;

/// The crowd gives way to the movers that keep their course: when an event figure, an event car or a cordon officer
/// and the crowd meet, a walker steps aside or is pushed and a crowd car stands, while the figure keeps its course
/// and its timing.
#[derive(Clone, Debug, Default)]
pub struct SeparationPass {
    /// Every move this pass has seen that could be a keeper, by move, as the keepers its body is made up of, so its
    /// pose and stillness carry from one gathering to the next; one that leaves the list is dropped at the next
    /// gathering.
    seen: OrderedMap<MoveId, Vec<CourseKeeper>>,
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
    changed_cells: OrderedMap<Cell, Vec<usize>>,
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
        self.for_walkers.clear();
        self.for_cars.clear();
        self.parked.clear();
        self.walker_cells.clear();
        self.changed_cells.clear();
        let mut still_here = OrderedMap::new();
        for &id in moves.keeping_their_course() {
            let Some(mover) = moves.the_move(id) else {
                continue;
            };
            if mover.body_radius() <= 0.0 {
                continue;
            }
            let places = mover.body_places().len();
            let mut parts = self
                .seen
                .erase(&id)
                .filter(|parts| parts.len() == places)
                .unwrap_or_else(|| {
                    (0..places)
                        .map(|which| CourseKeeper::new(id, mover, which as i64))
                        .collect()
                });
            for keeper in &mut parts {
                keeper.look(mover);
                if keeper.ticks_still <= UNDER_WAY_TICKS || keeper.stood_round {
                    let index = self.for_walkers.len();
                    self.for_walkers.push(keeper.clone());
                    file_in_the_grid(index, keeper.at, &mut self.walker_cells);
                    if keeper.has_changed {
                        file_in_the_grid(index, keeper.at, &mut self.changed_cells);
                    }
                }
                // A vehicle comes into the world standing, and may stand from its first tick on: no queue drives into
                // it for that.
                if keeper.ticks_still != NEVER_MOVED || places > 1 {
                    self.car_bounds = if self.for_cars.is_empty() {
                        Rect {
                            position: keeper.at,
                            size: Vec2::ZERO,
                        }
                    } else {
                        self.car_bounds.expand(keeper.at)
                    };
                    self.for_cars.push(keeper.clone());
                    if mover.has_parked() && keeper.step == Vec2::ZERO {
                        self.parked.push(keeper.clone());
                    }
                }
            }
            still_here.insert(id, parts);
        }
        self.seen = still_here;
    }

    /// Every keeper a walker standing at `at` may notice, and more: the keepers this tick that a walker gives way
    /// to and that lie within `NOTICE_REACH` of `at`, with the others of the same cell, in the order their moves
    /// joined the list.
    pub fn walker_keepers_near(&self, at: Vec2) -> Vec<CourseKeeper> {
        self.walker_cells
            .get(&cell_of(at))
            .map(|filed| {
                filed
                    .iter()
                    .map(|&index| self.for_walkers[index].clone())
                    .collect()
            })
            .unwrap_or_default()
    }

    /// Whether a keeper within a walker's notice of `at` changed since the last gathering: it is new, stands
    /// elsewhere, reaches further or less far, or is one to go round now and was not. Somebody whose way was clear
    /// of every keeper has nothing to ask about them until this says so. One set down on other ground counts,
    /// though it did not walk there.
    pub fn has_a_changed_one_near(&self, at: Vec2) -> bool {
        self.changed_cells.get(&cell_of(at)).is_some_and(|changed| {
            changed.iter().any(|&index| {
                self.for_walkers[index].at.distance_squared_to(at)
                    <= Self::NOTICE_REACH * Self::NOTICE_REACH
            })
        })
    }

    /// How many steps of `step` a walker at `at`, `radius` round, takes before one of them touches a keeper, `most`
    /// at the most, and never so many that he comes where a keeper he cannot notice from `at` might stand. 0 for
    /// one who touches one already. Every keeper counts as standing where it is, one under way too: it may stop
    /// there on the next tick, and then it has not changed and nobody is told of it.
    pub fn steps_before_a_touch(&self, at: Vec2, step: Vec2, radius: f64, most: i64) -> i64 {
        let mut steps = most;
        let pace_squared = step.length_squared();
        if pace_squared > 0.0 {
            steps = steps.min(floori(
                (Self::NOTICE_REACH - WIDEST_REACH - radius) / pace_squared.sqrt(),
            ));
        }
        for &index in self.walker_cells.get(&cell_of(at)).into_iter().flatten() {
            let keeper = &self.for_walkers[index];
            let reach = radius + keeper.radius + Self::A_HAIR;
            let offset = at - keeper.at;
            let room = offset.length_squared() - reach * reach;
            if room < 0.0 {
                return 0;
            }
            // Where along the steps the two circles first meet, if he comes nearer to it at all.
            let nearing = -offset.dot(step);
            if nearing <= 0.0 {
                continue;
            }
            let beside = nearing * nearing - pace_squared * room;
            if beside >= 0.0 {
                steps = steps.min(floori((nearing - beside.sqrt()) / pace_squared));
            }
        }
        steps
    }

    /// Whether any keeper at all stands on this tick's lists, for a body that gives way: false only where no figure
    /// stands at all (the crowd probes and the rigs without figures; in the game about 44 stand on every tick of
    /// day 1), and then the body's own step skips the strategy's call.
    pub fn has_any(&self) -> bool {
        !(self.for_walkers.is_empty() && self.for_cars.is_empty())
    }

    /// Whether there is anybody a crowd car gives way to this tick: the moved figures only, about three a tick on
    /// day 1, and false where none has moved (a car then asks nothing more).
    pub fn has_keepers_for_cars(&self) -> bool {
        !self.for_cars.is_empty()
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
        let mover = the_walker(moves, the_move);
        let at = mover.steps_to();
        among.iter().any(|keeper| {
            let reach = mover.body_radius() + keeper.radius;
            (at - keeper.at).length_squared() < reach * reach
        })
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
        let mover = the_walker(moves, the_move);
        let mut at = mover.steps_to();
        for keeper in &self.for_walkers {
            let reach = mover.body_radius() + keeper.radius;
            let offset = at - keeper.at;
            let distance_squared = offset.length_squared();
            if distance_squared >= reach * reach {
                continue;
            }
            let distance = distance_squared.sqrt();
            let outward = if distance > 0.01 {
                offset / distance
            } else {
                side
            };
            at = keeper.at + outward * reach;
        }
        at
    }

    /// Where a walker's proposed step stands clear of every keeper's body it gives way to, moved along `axis` only:
    /// as `clear_of_the_keepers()`, but each keeper is cleared by moving ahead of it or back behind it along
    /// `axis`, whichever side of it the body is on, the coordinate across `axis` kept. For a body that cannot move
    /// across: one a figure squeezes against a wall.
    pub fn clear_along(&self, moves: &ProposedMoves, the_move: MoveId, axis: Vec2) -> Vec2 {
        let mover = the_walker(moves, the_move);
        let mut at = mover.steps_to();
        for keeper in &self.for_walkers {
            let reach = mover.body_radius() + keeper.radius;
            let offset = at - keeper.at;
            if offset.length_squared() >= reach * reach {
                continue;
            }
            let along = offset.dot(axis);
            let across = offset - axis * along;
            let needed = maxf(0.0, reach * reach - across.length_squared()).sqrt();
            at = keeper.at + across + axis * if along >= 0.0 { needed } else { -needed };
        }
        at
    }

    /// Whether a walker's proposed step (`move.steps_to()`) would overlap a keeper standing still: an object or a
    /// vehicle, the only standing keepers a walker gives way to. What tells a walker squeezed against a wall to
    /// wait behind it rather than walk on through it.
    pub fn overlaps_one_standing(&self, moves: &ProposedMoves, the_move: MoveId) -> bool {
        let mover = the_walker(moves, the_move);
        self.for_walkers.iter().any(|keeper| {
            if keeper.ticks_still <= UNDER_WAY_TICKS {
                return false;
            }
            let reach = mover.body_radius() + keeper.radius;
            mover.steps_to().distance_squared_to(keeper.at) < reach * reach
        })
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
        let among = if parked_only {
            &self.parked
        } else {
            &self.for_cars
        };
        if among.is_empty() || !self.car_bounds.grow(reach + WIDEST_REACH).has_point(at) {
            return f64::INFINITY;
        }
        let side = Vec2::new(-forward.y(), forward.x());
        let mut nearest = f64::INFINITY;
        for keeper in among {
            let offset = keeper.at - at;
            let mut along = offset.dot(forward);
            if along <= 0.0
                || along - keeper.radius > reach
                || keeper.has_its_middle_behind(&self.seen, at, forward, half_width)
            {
                continue;
            }
            let width = half_width + minf(keeper.radius, widest);
            let lateral = offset.dot(side);
            if lateral.abs() > width {
                // Coming into the band within the lead, along its last step: where its line of travel crosses the
                // band's edge, if it does.
                let drift = keeper.step * lead_ticks;
                let lateral_then = lateral + drift.dot(side);
                if signf(lateral_then) == signf(lateral) && lateral_then.abs() > width {
                    continue;
                }
                along +=
                    drift.dot(forward) * (lateral.abs() - width) / (lateral - lateral_then).abs();
                if along <= 0.0 {
                    continue;
                }
            }
            nearest = minf(nearest, along - keeper.radius);
        }
        nearest
    }

    /// How far a vehicle may move along `forward` from `at` before it touches a keeper ahead of its centre: a body
    /// `half.x` from its middle to its bumper and `half.y` from its line to its side, against every keeper a car
    /// gives way to, moving or standing, whose centre is ahead of `at` and nearer the line than the body's side and
    /// at most as much again of its own (as in `edge_ahead()`);
    pub fn room_ahead(&self, at: Vec2, forward: Vec2, half: Vec2) -> f64 {
        if self.for_cars.is_empty()
            || !self
                .car_bounds
                .grow(half.length() + WIDEST_REACH)
                .has_point(at)
        {
            return f64::INFINITY;
        }
        let side = Vec2::new(-forward.y(), forward.x());
        let mut room = f64::INFINITY;
        for keeper in &self.for_cars {
            let offset = keeper.at - at;
            let along = offset.dot(forward);
            if along <= 0.0 || keeper.has_its_middle_behind(&self.seen, at, forward, half.y()) {
                continue;
            }
            let lateral = offset.dot(side).abs();
            if lateral >= half.y() + minf(keeper.radius, half.y()) {
                continue;
            }
            let beside = maxf(0.0, lateral - half.y());
            room = minf(
                room,
                maxf(
                    0.0,
                    along
                        - half.x()
                        - maxf(0.0, keeper.radius * keeper.radius - beside * beside).sqrt(),
                ),
            );
        }
        room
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
    /// Where that place lies from the body's middle, as its move gave it at the last look.
    place_in_the_body: Vec2,
}

impl CourseKeeper {
    pub fn new(the_move: MoveId, of: &MoveProposal, which: i64) -> Self {
        let mut keeper = Self {
            the_move,
            at: Vec2::ZERO,
            step: Vec2::ZERO,
            ticks_still: NEVER_MOVED,
            radius: 0.0,
            stood_round: false,
            has_changed: false,
            which,
            place_in_the_body: of.body_places()[which as usize],
        };
        keeper.at = keeper.place_of(of);
        keeper
    }

    /// Where its part of the body stood when last gathered: a walker that gives way to it goes round this place.
    pub fn at(&self) -> Vec2 {
        self.at
    }

    /// How far it moved between the last two gatherings, one tick apart: its heading and speed per tick.
    pub fn step(&self) -> Vec2 {
        self.step
    }

    /// Where its part of the body stands, by its move's committed pose.
    fn place_of(&self, the_move: &MoveProposal) -> Vec2 {
        the_move.stands_at() + the_move.body_places()[self.which as usize]
    }

    /// Reads its pose off its move: how far it went since the last look, and whether it stood.
    fn look(&mut self, the_move: &MoveProposal) {
        let place = self.place_of(the_move);
        self.place_in_the_body = the_move.body_places()[self.which as usize];
        // One not looked at yet has no radius, and a body has.
        self.has_changed = the_move.body_radius() != self.radius
            || the_move.is_walked_round() != self.stood_round
            || place != self.at;
        self.radius = the_move.body_radius();
        self.stood_round = the_move.is_walked_round();
        self.step = place - self.at;
        self.at = place;
        if self.step.length() > PLACEMENT_STEP {
            self.step = Vec2::ZERO;
        }
        if self.step != Vec2::ZERO {
            self.ticks_still = 0;
        } else if self.ticks_still < NEVER_MOVED {
            self.ticks_still += 1;
        }
    }

    /// Whether it is the front part of a vehicle whose middle is behind `from`, on the line driven along `forward`,
    /// `half_width` to each side: a car a long vehicle came into the world on drives out before it, and that one waits
    /// for it to. `parts` is what the pass has seen of the vehicle, whose move says how many it is made of.
    fn has_its_middle_behind(
        &self,
        parts: &OrderedMap<MoveId, Vec<CourseKeeper>>,
        from: Vec2,
        forward: Vec2,
        half_width: f64,
    ) -> bool {
        if parts.get(&self.the_move).is_none_or(|all| all.len() < 2) {
            return false;
        }
        let middle = self.at - self.place_in_the_body - from;
        middle.dot(forward) <= 0.0 && middle.dot(forward.orthogonal()).abs() < half_width
    }
}

/// `Keeper.ticks_still` for one that has not moved since this pass first saw it.
const NEVER_MOVED: i64 = 1 << 30;

/// How many gatherings a keeper may stand still and still be under way to a walker: a third of a second at the 30Hz
/// tick, so a figure that pauses mid-stride, or turns at the end of its beat, is not walked into for that moment,
/// while one that has stopped soon reads as standing.
const UNDER_WAY_TICKS: i64 = 10;

/// How far a keeper may go between two gatherings and still have walked there: a longer step is a placement, so it is
/// not under way and has no velocity for a walker to give way to or a car to project ahead.
const PLACEMENT_STEP: f64 = 32.0;

/// A margin for the rectangle test in `edge_ahead()` and `room_ahead()` that covers the reach of every keeper's body:
/// the column's trucks are the widest, 26px round their centres.
const WIDEST_REACH: f64 = 64.0;

/// The side of a cell of the walkers' grid: twice the notice reach, so a keeper's notice square covers at most two
/// cells across.
const GRID_CELL: f64 = 2.0 * SeparationPass::NOTICE_REACH;

fn cell_of(at: Vec2) -> Cell {
    Cell::new(
        floori(at.x() / GRID_CELL) as i32,
        floori(at.y() / GRID_CELL) as i32,
    )
}

/// Puts the keeper numbered `index` on the list of every cell of `cells` its notice square (`NOTICE_REACH` each way
/// from its centre `at`) touches, after the keepers that joined before it.
fn file_in_the_grid(index: usize, at: Vec2, cells: &mut OrderedMap<Cell, Vec<usize>>) {
    let reach = Vec2::new(SeparationPass::NOTICE_REACH, SeparationPass::NOTICE_REACH);
    let low = cell_of(at - reach);
    let high = cell_of(at + reach);
    for x in low.x..=high.x {
        for y in low.y..=high.y {
            cells
                .get_or_insert_with(Cell::new(x, y), Vec::new)
                .push(index);
        }
    }
}

/// The move of a walker who asks about its own step, which is on the list while it walks the world.
fn the_walker(moves: &ProposedMoves, the_move: MoveId) -> &MoveProposal {
    moves
        .the_move(the_move)
        .expect("a walker asks about its own move, which is on the list it walks")
}

#[cfg(test)]
mod tests;
