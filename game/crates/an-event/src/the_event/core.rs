//! What an event is by itself: its place, its phase and clocks, its charge, its body, and what was last said of it.
//!
//! Replaces the state of `src/events/simulation/event_instance.gd` and `src/events/simulation/event_body.gd`. Every
//! question that needs an ability as well is [`super::turn::Turn`]'s.

use super::charge_record::ChargeRecord;
use super::drawn_box::drawn_box;
use super::figure::Figure;
use super::landed::Ledger;
use base::angles::TAU;
use base::floats::{ceili, wrapf};
use base::{Cell, GroundShape, Rect, Vec2, tuning};
use facts::{BodyStance, EventId, MoveId, WorldMap, hut_doorway};
use ports::{AllThatLands, Begin, EventPhase, EventSeen, HerNow, Told, WarningClock};
use rows::body_spec::SolidWhen;
use rows::pursuit_spec::Start;
use rows::{EventDef, PictureSizes, event_boxes};
use std::rc::Rc;

/// One cycle of two steps in about 70 px of ground.
const STRIDE_RATE: f64 = 0.09;

#[derive(Clone)]
pub(super) struct Core {
    pub id: EventId,
    pub row: Rc<EventDef>,
    pub sizes: Rc<PictureSizes>,
    /// What the look reads, written anew after every change.
    pub seen: EventSeen,
    pub place: Vec2,
    pub heading: Vec2,
    pub path: Vec<Vec2>,
    pub travelled: f64,
    pub phase: EventPhase,
    /// Its telegraph or notice ended into [`EventPhase::Running`], run out or cut short.
    pub notice_has_run: bool,
    /// Seconds it has existed, kept over a stay out of the world; and seconds it was stepped since it was made, by which
    /// what landed is counted and which stand still once it is gone.
    pub age: f64,
    pub clock: f64,
    pub last_step: f64,
    pub notice: WarningClock,
    /// Its notice in place of the row's, where something else than its sight set it on her.
    pub notice_length: Option<f64>,
    pub was_set_on_her: bool,
    pub stands_for_this_notice: bool,
    pub charge: ChargeRecord,
    pub gave_up: bool,
    pub stride: f64,
    pub covered_last: f64,
    pub is_inside: bool,
    pub is_silenced: bool,
    pub was_warned_of: bool,
    pub is_the_pelican: bool,
    pub is_outranked: bool,
    pub activation_told: bool,
    pub left_what_it_leaves: bool,
    pub warns_with_his_hand: bool,
    pub ends_its_route: bool,
    /// What an ability left for another to begin once its own turn is over, in order.
    pub waits_to_begin: Vec<Begin>,
    /// The row of the men it lets out, once it was told.
    pub man: Option<Rc<EventDef>>,
    pub gate: Option<facts::GateId>,
    pub arm_is_up: bool,
    pub arm_moved_at: f64,
    pub its_move: MoveId,
    pub ledger: Ledger,
    /// What it was told of her last.
    pub her: Option<HerNow>,
    pub lands: Option<AllThatLands>,

    pub stance: BodyStance,
    pub body_is_down: bool,
    pub body_pinned_at: Option<Vec2>,
    pub drawn_box: Rect,
    pub own_tiles: Vec<Cell>,
    /// Where the guard of a hut stands from its middle.
    pub guard_from_here: Vec2,
    pub figure: Figure,
    /// When its hut's door was opened for a guard, on its own clock.
    pub door_opened_at: f64,
    /// The front behind a street fire has been asked for, so it is asked once.
    pub has_looked_for_a_front: bool,
}

impl Core {
    /// It stands where `stance` says. What hangs on the ground there is worked out here and nowhere else.
    pub fn land_at(&mut self, world: &dyn WorldMap, stance: BodyStance) {
        self.place = stance.center();
        self.drawn_box = drawn_box(&self.sizes, &stance);
        self.own_tiles.clear();
        if self.row.stands_as_a_fixed_body() {
            for piece in stance.pieces() {
                for tile in piece.tiles(world.grid()) {
                    if !self.own_tiles.contains(&tile) {
                        self.own_tiles.push(tile);
                    }
                }
            }
        }
        let tile = world.grid().tile_at(self.place);
        self.seen.variant = u32::try_from(self.row.look().variant_at(tile)).unwrap_or(0);
        let doorway = hut_doorway(Some(world), self.place);
        self.guard_from_here = event_boxes::hut_guard_beside(doorway);
        self.seen.doorway = doorway;
        self.seen.footprint = stance.footprint();
        self.seen.stance = Some(Rc::new(stance.clone()));
        self.stance = stance;
        self.figure.stand_at(self.place);
    }

    pub fn is_waiting(&self) -> bool {
        self.row.waits_for_her() && !self.notice.is_running()
    }
    /// **A promise about the encounter's clock and no phase**: one that leaves, parks or stops before its notice is over
    /// answers yes until the clock has run.
    pub fn is_telegraphing(&self) -> bool {
        match self.phase {
            EventPhase::Telegraphing => true,
            EventPhase::Running | EventPhase::Waiting => false,
            EventPhase::Stopped
            | EventPhase::Parked
            | EventPhase::BarrierAlone
            | EventPhase::Leaving
            | EventPhase::Gone => {
                !self.notice_has_run && !self.is_waiting() && self.chase_age() < self.notice_time()
            }
        }
    }
    pub fn is_past_its_warning(&self) -> bool {
        self.phase < EventPhase::Leaving && !self.is_waiting() && !self.is_telegraphing()
    }
    pub fn is_leaving(&self) -> bool {
        self.phase == EventPhase::Leaving
    }
    pub fn is_gone(&self) -> bool {
        self.phase == EventPhase::Gone
    }
    /// Seconds it has been happening: since it noticed her for one that waits, else since it began.
    pub fn chase_age(&self) -> f64 {
        self.notice.elapsed(self.age)
    }
    pub fn notice_time(&self) -> f64 {
        if let Some(seconds) = self.notice_length {
            return seconds;
        }
        let by_radius = self.row.pursuit().map_or(0.0, |chase| chase.warns_for());
        if self.warns_by_radius() && by_radius > 0.0 {
            by_radius
        } else {
            self.row.telegraphs_for()
        }
    }
    /// One that waited for her and saw her warns while she is inside its radius; one that was set on her has a clock.
    pub fn warns_by_radius(&self) -> bool {
        self.row.waits_for_her()
            && self.row.pursues()
            && !self.row.starts_by(Start::SetsOffBesideHer)
            && !self.was_set_on_her
    }
    pub fn notice_is_a_warning(&self) -> bool {
        self.warns_by_radius()
            || self.row.starts_by(Start::SetsOffBesideHer)
            || self.stands_for_this_notice
    }
    pub fn is_standing_for_its_notice(&self) -> bool {
        let stands = self
            .row
            .pursuit()
            .is_some_and(|chase| chase.stands_for_its_notice());
        (stands || self.stands_for_this_notice)
            && self.is_telegraphing()
            && (self.row.waits_for_her() || self.row.starts_by(Start::SetsOffBesideHer))
    }
    pub fn warns_by_his_hand_alone(&self) -> bool {
        self.row.warns_by_the_raised_hand_alone() && self.is_standing_for_its_notice()
    }
    pub fn charge_radius(&self) -> f64 {
        base::pursuit::standoff(self.row.chase_speed(), self.row.standoff_reach())
    }

    /// Whether a car behind it in its lane takes it for parked: a figure that never moves has from the start, one that
    /// drives to its place once it is there.
    pub fn has_parked_for_a_car(&self) -> bool {
        let parks = self.row.body().parks();
        match self.phase {
            EventPhase::Parked => parks,
            EventPhase::Leaving | EventPhase::Gone => false,
            EventPhase::Waiting
            | EventPhase::Telegraphing
            | EventPhase::Running
            | EventPhase::Stopped
            | EventPhase::BarrierAlone => parks && !self.row.moves(),
        }
    }

    /// The one place its phase changes.
    pub fn go_to(&mut self, phase: EventPhase) {
        if self.phase == EventPhase::Telegraphing && phase == EventPhase::Running {
            self.notice_has_run = true;
        }
        self.phase = phase;
    }
    /// A notice that has run its time is over: asked wherever its clock moves, so the phase is never behind it. A warning
    /// she had to see (`is_over` is its ability's word) ends with the noise at its loudest, so that nobody is let past
    /// between two barks.
    pub fn settle_the_notice(&mut self, is_over: Option<bool>) {
        if self.phase != EventPhase::Telegraphing {
            return;
        }
        if is_over.unwrap_or_else(|| self.chase_age() >= self.notice_time()) {
            self.go_to(EventPhase::Running);
            let beat = self.row.pulses_every();
            if is_over.is_some() && beat > 0.0 {
                self.age = (ceili(self.age / beat - 0.5) as f64 + 0.5) * beat;
            }
        }
    }
    pub fn notice_her(&mut self) {
        self.notice.start(self.age, f64::INFINITY);
        self.go_to(EventPhase::Telegraphing);
    }
    /// The first moment the clock of its notice counts, held time counted in; as far off as can be for one that waits.
    pub fn noticed_at(&self) -> f64 {
        if self.row.waits_for_her() && self.notice.is_running() {
            0.0 - self.notice.elapsed(0.0)
        } else {
            f64::INFINITY
        }
    }

    pub fn counts_a_charge(&self) -> bool {
        self.row.pursues() || self.row.is_set_off_by_a_place()
    }
    pub fn charger_name(&self) -> &'static str {
        match self.row.charges_counted_as() {
            "" => self.row.id(),
            name => name,
        }
    }
    pub fn end_the_charge(&mut self, how: Told, told: &mut Vec<Told>) {
        if self.counts_a_charge() {
            self.charge.end(how, told);
        }
    }

    /// Where it goes and how fast, zero for one that stands, waits or holds its distance: what a mark over her head reads
    /// as closing.
    pub fn velocity(&self) -> Vec2 {
        if self.phase >= EventPhase::Parked {
            return Vec2::ZERO;
        }
        if self.row.pursues() {
            if self.is_waiting() || self.is_telegraphing() {
                return Vec2::ZERO;
            }
            return self.heading * self.row.chase_speed();
        }
        let holds_still = self.row.holds_still() && self.is_telegraphing();
        if self.row.moves() && self.row.speed() > 0.0 && self.path.len() > 1 && !holds_still {
            return self.heading * self.row.speed();
        }
        Vec2::ZERO
    }
    /// The same for what lies ahead: a pursuer that noticed her is on its way already, though it holds its distance.
    pub fn velocity_ahead(&self) -> Vec2 {
        if self.phase >= EventPhase::Leaving {
            return Vec2::ZERO;
        }
        if self.row.pursues() {
            if self.is_waiting() {
                return Vec2::ZERO;
            }
            return self.heading * self.row.chase_speed();
        }
        self.velocity()
    }

    pub fn advance_the_stride(&mut self, moved: f64) {
        self.covered_last = moved;
        self.stride = wrapf(self.stride + moved * STRIDE_RATE, 0.0, TAU);
    }

    pub fn axis(&self) -> Vec2 {
        self.stance.spine_along(self.heading)
    }
    pub fn body_place(&self) -> Vec2 {
        self.body_pinned_at.unwrap_or(self.place)
    }
    pub fn ground(&self) -> Option<GroundShape> {
        self.row.ground_shape_along(self.axis())
    }
    /// A boom is solid while its arm is down.
    pub fn is_solid(&self) -> bool {
        self.body_is_down && !(self.row.is_a_boom() && self.arm_is_up)
    }
    pub fn solid_box(&self) -> Rect {
        if self.row.body().stands_on_its_ground() {
            self.stance.parked_ground()
        } else {
            Rect::at(self.body_place(), Vec2::ZERO).grow(self.row.solid_reach())
        }
    }
    pub fn drawn(&self) -> Rect {
        Rect::at(self.place + self.drawn_box.position, self.drawn_box.size)
    }
    pub fn waits_to_come_down(&self) -> bool {
        !self.body_is_down && self.row.body().solid_from() == SolidWhen::OnceItStarts
    }
    /// The body of one that is solid once it starts goes down as its notice ends, **unless she stands in it**: closing round
    /// her would put a wall round her and not in front of her, so it waits until she is out of it.
    pub fn come_down_clear_of_her(&mut self, her: Option<Vec2>) {
        if !self.waits_to_come_down() || !self.is_past_its_warning() {
            return;
        }
        let keeps_her_off = self.row.body().solid_reach() + tuning::PLAYER_BODY_RADIUS;
        if her.is_none_or(|her| self.place.distance_to(her) > keeps_her_off) {
            self.body_is_down = true;
        }
    }
}

#[cfg(test)]
mod tests;
