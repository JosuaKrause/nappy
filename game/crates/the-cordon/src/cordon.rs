//! The cordon as one value: what it keeps from step to step, and the order of its step.
//!
//! Replaces `src/resistance/park_cordon.gd`.

use crate::kept::KeptWalkField;
use crate::leaving::Leaver;
use crate::line::{Line, Stretch};
use crate::officer::{Job, Officer, Phase};
use crate::strung::Poles;
use crate::walks::Read;
use base::{Cell, CellRect, OrderedSet, Rect, RunTrace, Vec2};
use facts::{BodyOwner, CityNow, EventId, Moves, ParkFence, PlanId, Today, WorldMap};
use ports::{
    AroundHer, Cordon, CordonFall, CordonOfficerSeen, CordonPoleSeen, CordonRibbonEnd,
    CordonRibbonSeen, CordonSeen, HoldsGround, ParkFolk, Solid, SolidNearHer, SolidOf, SolidShape,
    SolidThings,
};

/// The row whose drawing an officer is, the policeman on foot's.
const OFFICER_ROW: &str = "policeman_giving_chase";
/// The hard fail being shut in the park tells.
pub(crate) const TRAPPED: &str = "park_cordon";

/// Day 12's park closed by police walking in from out of sight. **Deterministic from the moment she touched the
/// swing**: nothing here draws a random number but for an officer's way of standing.
#[derive(Clone, Debug, Default)]
pub struct ParkCordon {
    /// The park's block, none while no cordon is up.
    pub(crate) block: Option<Cell>,
    pub(crate) park: CellRect,
    pub(crate) area: Rect,
    pub(crate) line: Line,
    /// The day's obstruction as it went up, which the last gap is checked under.
    pub(crate) blocked: OrderedSet<Cell>,
    pub(crate) officers: Vec<Officer>,
    pub(crate) poles: Poles,
    /// Seconds since she touched the swing, and when the last gap is to close.
    pub(crate) elapsed: f64,
    pub(crate) deadline: f64,
    pub(crate) closed_at: Option<f64>,
    /// Where the last gap closes, and the stretches it is.
    pub(crate) last_gap: Vec2,
    pub(crate) gap: Vec<usize>,
    /// The way out for the park's people and their escorts, and the tiles it steps on crossing the edge.
    pub(crate) exit: Vec<Vec2>,
    pub(crate) exit_crossing: Vec<Cell>,
    /// The people of the events sent off down the way out, still walking.
    pub(crate) leaving: Vec<EventId>,
    /// The park's own people walking out.
    pub(crate) people: Vec<Leaver>,
    pub(crate) started: bool,
    /// Nobody being walked out had still to come through the gap at the end of the last step.
    is_emptied: bool,
    /// How far an officer's body reaches round his feet, for his move.
    pub(crate) officer_reach: f64,
    pub(crate) drawing: Rect,
    /// The walk home outside the park, swept once and made over.
    pub(crate) kept: KeptWalkField,
    /// Lines for the run's log not yet written.
    pub(crate) notes: Vec<String>,
    /// Plans a unit drew for her walk as the park's ground was cleared, for who sends things to her.
    owed: Vec<PlanId>,
    seen: CordonSeen,
}

/// The ground, the picture and the ways of this moment, as walks and places are asked of them.
pub(crate) fn read<'a>(block: Cell, drawing: Rect, around: &'a AroundHer<'_>) -> Read<'a> {
    let ground: &'a dyn HoldsGround = &*around.on.ground;
    Read {
        world: ground,
        city: ground.city().expect("the cordon stands in a city"),
        ways: around.ways,
        starts: around.starts,
        view: around.view,
        drawing,
        block,
    }
}

impl ParkCordon {
    pub fn new() -> Self {
        Self::default()
    }

    /// Whether one stands round a park, or is on its way there.
    pub fn is_up(&self) -> bool {
        self.block.is_some()
    }

    pub(crate) fn read<'a>(&self, around: &'a AroundHer<'_>) -> Read<'a> {
        let block = self.block.unwrap_or_default();
        read(block, self.drawing, around)
    }

    pub(crate) fn say(&mut self, trace: &mut RunTrace) {
        for line in self.notes.drain(..) {
            trace.note("contact", line);
        }
    }

    /// Takes over the walk home already swept outside the park, so that the first step sweeps no city: the field the
    /// root keeps as `ports::KeptWalk` for the resistance, handed over once the cordon has gone up.
    pub fn use_ground(&mut self, ground: &KeptWalkField) {
        self.kept = ground.clone();
    }

    /// The plans drawn for her walk while the park's ground was cleared, which have no place yet: whoever sends things
    /// to her lays them on her way ([`ports::SendAsk::OnHerWay`]). Taken after each step.
    pub fn take_what_her_walk_is_owed(&mut self) -> Vec<PlanId> {
        std::mem::take(&mut self.owed)
    }

    /// The units over the park drawn before it is cleared of its rows, so that no unit draws a row there afterwards.
    pub(crate) fn draw_the_ground_over(&mut self, around: &mut AroundHer<'_>) {
        let (at, reach) = (self.area.center(), self.area.size.length() * 0.5);
        for unit in around.draw.undrawn_within(at, reach) {
            let ids = around.draw.draw(unit, &mut around.on, around.book);
            if ids.is_empty() {
                continue;
            }
            let ground: &dyn HoldsGround = &*around.on.ground;
            let plans: Vec<_> = ids.iter().map(|id| around.on.plans.plan(*id)).collect();
            self.owed.extend(ids.iter().copied().filter(|id| {
                let plan = around.on.plans.plan(*id);
                !plan.is_placed() && plan.is_handed_to_her_walk()
            }));
            if let Some(city) = ground.city() {
                around.reach.shut_more(city, &plans);
            }
        }
    }

    /// Whether a taper stands inside the park's ground: the last gap does not close on one.
    fn a_taper_inside(&self, world: &dyn WorldMap) -> bool {
        self.officers.iter().any(|officer| {
            officer.job == Job::Tape
                && officer.phase != Phase::Gone
                && self.park.has_cell(world.world_to_tile(officer.at))
        })
    }

    /// Takes an officer on: one of the cordon's from now, his move on the day's list.
    pub(crate) fn take_on(&mut self, mut officer: Officer, around: &mut AroundHer<'_>) {
        let mut the_move = facts::MoveProposal::new(false);
        the_move.use_body_radius(self.officer_reach);
        officer.trail = crate::trail::Trail::new(officer.at);
        officer.figure = crate::officer::Figure::new(officer.at, officer.job == Job::Tape);
        officer.on_the_list = Some(around.on.moves.proposed.join(the_move, officer.at));
        self.officers.push(officer);
    }

    /// An officer's step: his move opened where he stands, walked, then committed where he ended.
    fn move_officer(&mut self, i: usize, delta: f64, around: &mut AroundHer<'_>) {
        let from = self.officers[i].trail.stands_at();
        let id = self.officers[i].on_the_list;
        if let Some(the_move) = id.and_then(|id| around.on.moves.proposed.the_move_mut(id)) {
            the_move.propose(from);
        }
        match self.officers[i].phase {
            Phase::Waiting => {
                let officer = &mut self.officers[i];
                officer.wait -= delta;
                if officer.wait <= 0.0 {
                    officer.phase = Phase::Approach;
                }
            }
            Phase::Approach => {
                if self.officers[i].job == Job::Escort {
                    self.approach_the_person(i, delta, around);
                } else {
                    let read = read(self.block.unwrap_or_default(), self.drawing, around);
                    let officer = &mut self.officers[i];
                    let step = crate::officer::SPEED * delta;
                    if officer.walk_path(step, &read, &mut self.notes).is_some() {
                        self.reach_the_edge(i);
                    }
                }
            }
            Phase::Taping => self.tape(i, delta, around),
            Phase::Escorting => self.escort(i, delta, around),
            Phase::Leaving => {
                let read = self.read(around);
                let step = crate::officer::SPEED * delta;
                self.officers[i].walk_path(step, &read, &mut self.notes);
                self.maybe_gone(i, around);
            }
            Phase::Gone => {}
        }
        self.stand(i, delta, around);
        let stands = self.officers[i].trail.stands_at();
        if let Some(the_move) = id.and_then(|id| around.on.moves.proposed.the_move_mut(id)) {
            the_move.step_to(stands);
            the_move.commit();
        }
        let officer = &mut self.officers[i];
        if officer.phase != Phase::Gone {
            officer.figure.walk(stands, officer.trail.heading(), delta);
        }
        self.string(i, around);
    }

    /// Lets an officer go: his move off the day's list, his loose tape with him.
    pub(crate) fn let_go(&mut self, i: usize, around: &mut AroundHer<'_>) {
        let officer = &mut self.officers[i];
        officer.ribbons = Default::default();
        if let Some(id) = officer.on_the_list.take() {
            around.on.moves.proposed.leave(id);
        }
    }

    /// The body of each taped stretch, its middle and its size: the one answer for what stops her and what is shut.
    fn tapes(&self) -> impl Iterator<Item = (Vec2, Vec2)> {
        let taped = self.line.stretches.iter().filter(|stretch| stretch.taped);
        taped.map(Stretch::body)
    }

    fn keep_what_is_seen(&mut self) {
        let seen = &mut self.seen;
        seen.tapes = self
            .line
            .stretches
            .iter()
            .filter(|stretch| stretch.taped)
            .map(|stretch| (stretch.a, stretch.b))
            .collect();
        seen.poles.clear();
        seen.poles.extend(self.poles.0.iter().map(|pole| {
            CordonPoleSeen {
                place: pole.place,
                falls: pole
                    .from
                    .filter(|_| pole.is_falling())
                    .map(|from| CordonFall {
                        lasts: pole.falls_for,
                        since: pole.fallen,
                        from,
                    }),
            }
        }));
        seen.ribbons.clear();
        seen.officers.clear();
        for officer in &self.officers {
            if officer.phase == Phase::Gone {
                continue;
            }
            let figure = &officer.figure;
            let number = seen.officers.len();
            for ribbon in [&officer.ribbons.loose, &officer.ribbons.pulled] {
                let Some(from) = ribbon.from.filter(|_| ribbon.is_shown()) else {
                    continue;
                };
                seen.ribbons.push(CordonRibbonSeen {
                    from,
                    to: match ribbon.to {
                        crate::strung::End::Pole(to) => CordonRibbonEnd::Pole(to),
                        _ => CordonRibbonEnd::Hand(number),
                    },
                    out: ribbon.out,
                    sunk: ribbon.sunk,
                    lies: ribbon.lies,
                    is_across: ribbon.is_across,
                });
            }
            seen.officers.push(CordonOfficerSeen {
                place_before: figure.stood_at,
                place: figure.stands_at,
                way: u8::try_from(figure.sector).expect("one of eight"),
                travelled: figure.step.at_the_tick(),
                covered_last_step: figure.stood_at.distance_to(figure.stands_at),
                stands: (!figure.moving).then(|| figure.motion.now()),
                carries: figure.hand(officer.forward).map(|hand| hand.carries),
            });
        }
        seen.leavers = self.people.iter().filter_map(Leaver::seen).collect();
    }
}

impl Cordon for ParkCordon {
    fn go_up(&mut self, city: CityNow<'_>, park: Cell, day_shut: &[Cell]) {
        let kept = std::mem::take(&mut self.kept);
        debug_assert!(
            self.block.is_none(),
            "a cordon goes up after the one before came down"
        );
        let tiles = city.map.calm_area_rect(park);
        let area = city.tile_rect_to_world(tiles);
        let runs = ParkFence::fence(city.map, park);
        *self = Self {
            block: Some(park),
            park: tiles,
            area,
            line: Line::cut(&city, tiles, area, &runs),
            blocked: day_shut.iter().copied().collect(),
            deadline: crate::plan::CLOSING_SECONDS,
            last_gap: Vec2::INF,
            kept,
            ..Self::default()
        };
    }

    fn step(&mut self, delta: f64, around: &mut AroundHer<'_>, folk: &mut dyn ParkFolk) {
        if self.block.is_none() {
            return;
        }
        self.elapsed += delta;
        if !self.started {
            self.started = true;
            if let Some(officer) = around.rows.by_id(OFFICER_ROW) {
                self.officer_reach = ports::mover_for(&officer).body_reach();
                self.drawing = rows::event_boxes::footprint_of(around.sizes, &officer);
            }
            self.set_out(around, folk);
            self.say(around.trace);
        }
        for i in 0..self.officers.len() {
            self.move_officer(i, delta, around);
            self.say(around.trace);
        }
        for i in 0..self.people.len() {
            self.walk_out(i, delta, around, folk);
        }
        for pole in &mut self.poles.0 {
            pole.step(delta);
        }
        for officer in &mut self.officers {
            officer.ribbons.loose.step(delta);
            officer.ribbons.pulled.step(delta);
        }
        if !self.is_closed()
            && self.line.every_needed_is_taped()
            && !self.a_taper_inside(&*around.on.ground)
        {
            self.close(around);
            self.say(around.trace);
        }
        self.is_emptied = !self.still_to_come_out(&*around.events);
        self.keep_what_is_seen();
    }

    fn come_down(&mut self, today: &mut Today, moves: &mut Moves) {
        for (number, stretch) in (0..).zip(&self.line.stretches) {
            if stretch.taped {
                today.release_obstruction(BodyOwner::Cordon(number));
            }
        }
        for officer in &mut self.officers {
            if let Some(id) = officer.on_the_list.take() {
                moves.proposed.leave(id);
            }
        }
        let kept = std::mem::take(&mut self.kept);
        *self = Self {
            kept,
            ..Self::default()
        };
        self.kept.forget();
    }

    fn is_closed(&self) -> bool {
        self.closed_at.is_some()
    }

    fn seen(&self) -> &CordonSeen {
        &self.seen
    }

    fn shuts(&self, at: Vec2) -> bool {
        self.tapes()
            .any(|(middle, size)| Rect::at(middle - size * 0.5, size).has_point(at))
    }

    fn is_empty_of_people(&self) -> bool {
        self.is_emptied
    }
}

/// What of the cordon stops her: the tape of each closed stretch. Its poles and its officers have no body.
impl SolidThings for ParkCordon {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        out.extend(
            self.tapes()
                .filter(|&(middle, size)| Rect::at(middle - size * 0.5, size).intersects(within))
                .map(|(at, size)| Solid {
                    at,
                    axis: Vec2::RIGHT,
                    shape: SolidShape::Rectangle(size * 0.5),
                    of: SolidOf::Cordon,
                }),
        );
    }
}

#[cfg(test)]
mod tests;
