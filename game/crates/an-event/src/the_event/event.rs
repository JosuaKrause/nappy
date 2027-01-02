//! A live event as its manager holds it: [`LiveEvent`] over the core and its abilities, and the kit that makes one.
//!
//! Replaces `src/events/simulation/event_instance.gd`.

use super::charge_record::ChargeRecord;
use super::compose::{MakesTheOthers, compose};
use super::core::Core;
use super::figure::Figure;
use super::landed::Ledger;
use super::noise::{self, Reading};
use super::turn::{Changing, Slot, Turn};
use base::{OrderedMap, Rect, Vec2, tuning};
use facts::{BodyStance, EventId, EventSave, GateId, MoveProposal, WorldMap};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, Caret, ChargeEnd, CrowdAtHand,
    EventCore, EventNow, EventPhase, EventReach, EventSeen, EventState, EventWord, Fronts, Gives,
    GroundAndPlans, GuardNow, HerNow, Landed, LiveEvent, MakesEvents, Spawn, Told, VehicleNow,
    WarningClock, WayFinder, expected_impact, mover_for, sees_along,
};
use rows::event_def::Look;
use rows::route_spec::Kind;
use rows::{EventDef, PictureSizes, barrier_kit};
use std::rc::Rc;

/// What a pelican is called in every line of the log and every count, in place of its row.
const PELICAN: &str = "pelican";
/// Half the dash of what crosses an alley where there is none, in px.
const DASH: f64 = 32.0;
/// How far outside her picture an event may stand and have its caret in it all the same, in px: the mark's own height over
/// its head, and what the camera goes in a step.
const ROOM_FOR_A_CARET: f64 = 96.0;
/// How often the seconds ahead of a deadly thing are looked at, in seconds.
const LOOKS_AHEAD_EVERY: f64 = 0.25;

/// One event in the world.
pub struct Event {
    core: Core,
    /// What others read, written anew after every change where it stands, so that no name in it is made twice.
    now: EventNow,
    slots: Vec<Slot>,
}

/// Makes events: the pictures' sizes, and who makes the abilities that chase, drive and leave.
pub struct Kit {
    sizes: Rc<PictureSizes>,
    others: Box<dyn MakesTheOthers>,
}

impl Kit {
    pub fn new(sizes: Rc<PictureSizes>, others: Box<dyn MakesTheOthers>) -> Self {
        Self { sizes, others }
    }
}

impl MakesEvents for Kit {
    fn make(
        &self,
        id: EventId,
        asked: &Spawn,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> Box<dyn LiveEvent> {
        Box::new(Event::new(
            id,
            asked,
            her,
            on,
            &self.sizes,
            compose(&asked.row, &*self.others),
        ))
    }
}

impl Event {
    /// An event with these abilities, in the world.
    pub fn new(
        id: EventId,
        asked: &Spawn,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
        sizes: &Rc<PictureSizes>,
        abilities: Vec<Box<dyn Ability>>,
    ) -> Self {
        let row = &asked.row;
        let world: &dyn WorldMap = &*on.ground;
        let dash = if row.route().kind() == Kind::AcrossItsAlley {
            let dash = across_its_alley(world, asked.at);
            on.ways.trim(world, &dash, mover_for(row))
        } else {
            Vec::new()
        };
        // What dashes across an alley waits where its dash begins, at the wall, and never steps back to it.
        let at = dash.first().copied().unwrap_or(asked.at);
        let stance = BodyStance::of(world, row, at, asked.facing);
        let mut now = EventNow::standing(row, stance.center());
        now.id = id;
        let seen = EventSeen::of(&now);
        let mut the_move = MoveProposal::new(false);
        the_move.use_body_radius(mover_for(row).body_reach());
        the_move.be_walked_round(row.body().is_walked_round());
        let mut core = Core {
            id,
            row: Rc::clone(row),
            sizes: Rc::clone(sizes),
            seen,
            place: stance.center(),
            heading: asked.facing,
            path: asked.route.clone(),
            travelled: 0.0,
            phase: EventPhase::Telegraphing,
            notice_has_run: false,
            age: 0.0,
            clock: 0.0,
            last_step: 0.0,
            notice: WarningClock::default(),
            notice_length: None,
            was_set_on_her: false,
            stands_for_this_notice: false,
            charge: ChargeRecord::default(),
            gave_up: false,
            stride: 0.0,
            covered_last: 0.0,
            is_inside: false,
            is_silenced: false,
            was_warned_of: asked.was_warned,
            is_the_pelican: asked.is_the_pelican,
            is_outranked: false,
            activation_told: false,
            left_what_it_leaves: false,
            warns_with_his_hand: false,
            ends_its_route: false,
            waits_to_begin: Vec::new(),
            man: None,
            gate: asked.gate,
            arm_is_up: asked
                .gate
                .is_some_and(|gate| on.gates.gate(gate).is_boom_up()),
            arm_moved_at: f64::NEG_INFINITY,
            its_move: on.moves.proposed.join(the_move, stance.center()),
            ledger: Ledger::default(),
            her: her.cloned(),
            lands: None,
            stance: stance.clone(),
            body_is_down: false,
            body_pinned_at: None,
            drawn_box: Rect::default(),
            own_tiles: Vec::new(),
            guard_from_here: Vec2::ZERO,
            figure: Figure::default(),
            door_opened_at: f64::NEG_INFINITY,
            has_looked_for_a_front: false,
        };
        core.figure.face(asked.facing);
        core.land_at(world, stance);
        if row.waits_for_her() {
            core.phase = EventPhase::Waiting;
        } else {
            core.notice.start(0.0, f64::INFINITY);
        }
        if row.route().kind() == Kind::AcrossItsAlley {
            core.path = dash;
        }
        core.body_is_down = row.body().has_a_body() && !core.waits_to_come_down();
        let mut event = Self {
            core,
            now,
            slots: abilities.into_iter().map(Some).collect(),
        };
        let mut set_down = event.changing(her);
        set_down.each(on, |ability, core, _| ability.is_set_down(core));
        set_down.let_a_cars_body_down();
        event.settle();
        if asked.aged > 0.0 {
            event.come_back_at(asked.aged, 0.0, f64::INFINITY, on);
        }
        event
            .changing(her)
            .begin(Begin::GoingOnBy(asked.goes_on_by), on);
        on.told.push(Told::EventTelegraphed(id, row.id()));
        event.write_what_is_seen(on);
        event.core.seen.place_before = event.core.place;
        event
    }

    fn changing<'a>(&'a mut self, her: Option<&'a HerNow>) -> Changing<'a> {
        Turn::new(&mut self.core, &mut self.slots, her)
    }
    fn reading(&self) -> Reading<'_> {
        Turn::new(&self.core, &self.slots, self.core.her.as_ref())
    }

    fn settle(&mut self) {
        let is_over = self
            .reading()
            .abilities()
            .find_map(|ability| ability.is_its_warning_over());
        self.core.settle_the_notice(is_over);
    }

    /// It is as old as it was, has come as far, and noticed her then: neither its warning nor its beat begins again, or a
    /// thing would never end that is visited twice. An age of nothing is no moment and brings none back.
    fn come_back_at(
        &mut self,
        age: f64,
        travelled: f64,
        noticed_at: f64,
        on: &mut GroundAndPlans<'_>,
    ) {
        if age <= 0.0 {
            return;
        }
        self.core.age = age;
        self.settle();
        self.core.travelled = travelled;
        let had_noticed_her = noticed_at != f64::INFINITY;
        if self.core.row.waits_for_her() && had_noticed_her {
            self.core.notice.start(noticed_at, f64::INFINITY);
            self.core.go_to(EventPhase::Telegraphing);
            self.settle();
        }
        // One that was made where a warning pointed has not been here before: it goes off now.
        let was_here = !self.core.was_warned_of;
        self.core
            .charge
            .was(had_noticed_her, was_here && !self.core.is_waiting());
        self.core.left_what_it_leaves = was_here && !self.core.is_telegraphing();
        self.core.stride = 0.0;
        self.core.covered_last = 0.0;
        if self.core.row.moves() && self.core.path.len() > 1 {
            let her = self.core.her.clone();
            self.changing(her.as_ref())
                .each(on, |ability, core, on| ability.stand_on_its_route(core, on));
        }
    }

    /// The clock of its notice stands still while its charge would need a line it has not: at the last moment of a warning
    /// by nearness a wall between them holds it, until the line is clear or she has left.
    fn mind_the_notice(&mut self, around: &mut AroundAnEvent<'_>, delta: f64) {
        if self.core.notice_has_run || self.core.is_waiting() {
            return;
        }
        let mut event = self.changing(around.her);
        let is_kept = event.first(around, |ability, core, around| {
            ability
                .keeps_the_notice()
                .then(|| ability.mind_the_notice(core, around, delta))
        });
        if is_kept.is_some() {
            return;
        }
        let (ran, runs) = (event.core().chase_age(), event.core().notice_time());
        let is_its_last_moment =
            event.core().warns_by_radius() && ran >= runs && ran - delta < runs;
        if let Some(her) = around.her.filter(|_| is_its_last_moment)
            && !event.clear_line_to(&*around.on.ground, around.ways, her.place)
        {
            event.core_mut().notice.hold(delta);
            return;
        }
        event.each(around, |ability, core, around| {
            ability.mind_the_notice(core, around, delta);
        });
    }

    /// What it does in a step, between the opening of its move and the closing.
    fn tick(&mut self, around: &mut AroundAnEvent<'_>, delta: f64) {
        self.core.last_step = delta;
        self.core.clock += delta;
        self.core.age += delta;
        self.mind_the_notice(around, delta);
        self.settle();
        let mut event = self.changing(around.her);
        event.each(around, |ability, core, around| {
            ability.go_on_beside_it(core, around, delta);
        });
        let before = event.core().travelled;
        if !event.core().activation_told && !event.core().is_telegraphing() {
            event.core_mut().activation_told = true;
            around
                .on
                .told
                .push(Told::EventActivated(event.core().id, event.core().row.id()));
        }
        if event.core().is_leaving() {
            event.each(around, |ability, core, around| {
                ability.step_leaving(core, around, delta);
            });
            let covered = event.core().travelled - before;
            event.core_mut().advance_the_stride(covered);
            return;
        }
        if event.says(AbilityAsk::IsChatting) {
            event.first(around, |ability, core, around| {
                (ability.kind() == AbilityKind::Hold).then(|| ability.step(core, around, delta))
            });
            event.core_mut().advance_the_stride(0.0);
            return;
        }
        event.each(around, |ability, core, around| {
            if ability.is_stepped() {
                ability.step(core, around, delta);
            }
        });
        // **What stands still is solid at the width it is drawn, and nothing else is**: a body that comes after her would
        // pin her against a wall. A barrier's stays where it was built, whoever leaves it; a car keeps its own.
        let row = Rc::clone(&event.core().row);
        if event.core().body_is_down
            && row.pursues()
            && !row.drives()
            && !event.core().is_waiting()
            && !event.begin(Begin::TheGuardsChase, &mut around.on)
        {
            event.core_mut().body_is_down = false;
        }
        event.let_a_cars_body_down();
        event
            .core_mut()
            .come_down_clear_of_her(around.her.map(|her| her.place));
        if let Some(gate) = event.core().gate {
            let is_up = around.on.gates.gate(gate).is_boom_up();
            if is_up != event.core().arm_is_up {
                event.core_mut().arm_is_up = is_up;
                event.core_mut().arm_moved_at = event.core().clock;
            }
        }
        let covered = event.core().travelled - before;
        event.core_mut().advance_the_stride(covered);
        let lasts = row.lasts_for();
        let is_over = lasts > 0.0
            && !event.core().is_waiting()
            && event.core().chase_age() >= event.core().notice_time() + lasts
            && !event.says(AbilityAsk::MenAreOut);
        if is_over {
            event.be_done(true, &mut around.on);
        }
    }

    /// Its move is where it stands, outside of a step as at the end of one.
    fn stand_in_the_list(&mut self, on: &mut GroundAndPlans<'_>) {
        let parked = self.core.has_parked_for_a_car();
        if let Some(the_move) = on.moves.proposed.the_move_mut(self.core.its_move) {
            the_move.place(self.core.place);
            the_move.be_parked(parked);
        }
    }

    /// Whether its own way brings its deadly reach over her where she stands, before the seconds ahead are over. **No clear
    /// line is asked and no telegraph counts**, or the doubled caret of one that rides at her would come in its last moment.
    fn comes_over(&self, world: &dyn WorldMap, her: &HerNow) -> bool {
        let (core, event) = (&self.core, self.reading());
        if core.row.drives() {
            return event
                .abilities()
                .any(|ability| ability.will_strike(&event, world, her));
        }
        let is_on_no_way = core.phase >= EventPhase::Leaving || core.is_waiting();
        if core.warns_by_his_hand_alone() || is_on_no_way || !core.row.ends_the_day() {
            return false;
        }
        let (velocity, reach) = (core.velocity_ahead(), core.row.lethal_reach());
        if velocity.is_zero_approx() {
            return core.place.distance_to(her.place) <= reach;
        }
        let looks = base::floats::roundi(tuning::EXPECTED_IMPACT_HORIZON / LOOKS_AHEAD_EVERY);
        (0..=looks).any(|look| {
            let at = core.place + velocity * (look as f64 * LOOKS_AHEAD_EVERY);
            at.distance_to(her.place) <= reach
        })
    }

    /// The caret over it. What is on its way out or stands from dawn as part of the city has none.
    fn caret(&self, world: &dyn WorldMap) -> Option<Caret> {
        let core = &self.core;
        let her = core.her.as_ref()?;
        if core.phase >= EventPhase::Leaving || core.row.is_ambient() {
            return None;
        }
        let is_lethal = self.comes_over(world, her);
        let costs = || expected_impact(self, her.place, core.lands.as_ref(), world);
        if !is_lethal && costs() < tuning::EXPECTED_IMPACT_POINTS {
            return None;
        }
        Some(Caret {
            is_lethal,
            is_hollow: core.is_telegraphing(),
            strength: noise::share_of_its_most(&self.reading()),
        })
    }

    /// What a street fire burns on: the front of the house right north of it, asked once. The stairs' fire has a body
    /// and burns where it is.
    fn look_for_its_front(&mut self, fronts: &dyn Fronts) {
        let core = &mut self.core;
        let burns = core.row.look().picture() == Look::BurningBuilding && !core.row.has_a_body();
        if !burns || core.has_looked_for_a_front {
            return;
        }
        core.has_looked_for_a_front = true;
        let front = fronts.front_behind(core.place, tuning::TILE_SIZE as f64);
        core.seen.front = front.map(|front| Rc::new(fronts.parts(&front)));
    }

    /// Writes what others and the look read, but for what only a step knows.
    fn write_what_is_seen(&mut self, on: &GroundAndPlans<'_>) {
        self.write();
        let caret = self.caret(&*on.ground);
        self.core.seen.caret = caret;
    }

    fn write(&mut self) {
        let Self { core, now, slots } = self;
        let event = Reading::new(&*core, &**slots, core.her.as_ref());
        let (chats, has_chatted) = (
            event.says(AbilityAsk::IsChatting),
            event.says(AbilityAsk::HasChatted),
        );
        let stops_her = event.says(AbilityAsk::HasStoppedHer);
        let faces_her = event.says(AbilityAsk::IsFacingHer);
        let stands_for_her = event.says(AbilityAsk::StandsForHer);
        let has_left_it = event.says(AbilityAsk::HasLeftItsBody);
        let intensity = noise::share_of_its_most(&event);
        let row = Rc::clone(&core.row);
        let is_over = core.phase >= EventPhase::Leaving;
        let (solid, solid_box) = if core.is_solid() {
            (
                core.ground().map(|shape| (shape, core.body_place())),
                Some(core.solid_box()),
            )
        } else {
            (None, None)
        };
        let named = if core.is_the_pelican {
            PELICAN
        } else {
            row.id()
        };
        let lost_to = if row.loss_named_as() == row.id() {
            named
        } else {
            row.loss_named_as()
        };
        let (is_waiting, is_telegraphing) = (core.is_waiting(), core.is_telegraphing());
        let is_standing = core.is_standing_for_its_notice();

        write_text(&mut now.logged_name, named);
        write_text(&mut now.loss_name, lost_to);
        now.place = core.place;
        now.body_place = core.body_place();
        now.facing = core.heading;
        now.velocity = core.velocity();
        now.phase = core.phase;
        now.age = core.age;
        now.reach = EventReach {
            heard: row.heard_within(),
            core: if row.ends_the_day() {
                row.lethal_reach()
            } else {
                row.core_within()
            },
            solid: row.solid_reach(),
            out_of_sight: row.out_of_sight_beyond(),
        };
        now.is.ending_the_day = row.ends_the_day();
        now.is.pursuing = row.pursues();
        now.is.waiting = is_waiting;
        now.is.telegraphing = is_telegraphing;
        now.is.past_its_warning = core.is_past_its_warning();
        now.is.standing_for_its_notice = is_standing;
        now.is.warning_by_radius = core.warns_by_radius();
        now.is.warning_by_his_hand_alone = core.warns_by_his_hand_alone();
        now.is.chasing = row.pursues() && core.charge.has_begun() && !is_over && !is_waiting;
        now.is.at_her = false;
        now.is.stopping_her = stops_her;
        now.is.on_a_call = !is_over && row.answers_a_call(stands_for_her);
        now.is.facing_her_shut_off = core.is_leaving() && faces_her;
        now.is.inside = core.is_inside;
        now.is.driving = row.drives();
        now.is.moving = row.moves();
        now.is.ambient = row.is_ambient();
        now.is.silenced = core.is_silenced;
        now.is.warned_of = core.was_warned_of;
        now.is.sent_at_her = row.was_sent_at_her();
        now.is.after_a_passer_by = row.is_after_a_passer_by();
        now.is.holding_somebody = false;
        now.is.given_up = core.gave_up;
        now.is.drawn_as_the_pelican = core.is_the_pelican;
        now.is.counted_as_one_barrier = row.counts_as_one_barrier();
        now.solid = solid;
        now.solid_box = solid_box;
        now.drawn = core.drawn();
        if now.ways != core.path {
            now.ways.clone_from(&core.path);
        }
        now.guard =
            (row.detains_her() || row.is_a_boom() || row.leaves_its_body()).then(|| GuardNow {
                is_a_boom: row.is_a_boom(),
                is_raised: core.arm_is_up,
                moved_at: core.arm_moved_at,
                detains_her: row.detains_her(),
                detains_again: row.detains_again(),
                inspects_her: row.detains_again(),
                is_chatting: chats,
                has_chatted,
                is_warning: core.warns_with_his_hand,
                is_gone: core.phase == EventPhase::BarrierAlone
                    || (core.is_leaving() && has_left_it),
                detain_distance: row.detain_distance(),
                detains_for: row.detains_for(),
                feet: core.place + core.guard_from_here,
            });

        let seen = &mut core.seen;
        seen.place = core.place;
        seen.body_place = now.body_place;
        seen.facing = core.heading;
        seen.phase = core.phase;
        seen.is_waiting = is_waiting;
        seen.is_telegraphing = is_telegraphing;
        seen.is_standing_for_its_notice = is_standing;
        seen.has_a_way = core.path.len() > 1;
        seen.clock = core.clock;
        seen.age = core.age;
        seen.travelled = core.travelled;
        seen.covered_last_step = core.covered_last;
        seen.is_walking = core.covered_last > 0.0;
        seen.intensity = intensity;
        seen.is_the_pelican = core.is_the_pelican;
        seen.is_silenced = core.is_silenced;
        seen.is_on_a_call = now.is.on_a_call;
        seen.axis = core.stance.spine_along(core.heading);
        seen.is_its_door_open = core.clock - core.door_opened_at < barrier_kit::DOOR_OPEN_SECONDS;
        now.vehicle = row.investigates().then(|| VehicleNow {
            has_parked: core.phase == EventPhase::Parked,
            officers_owed: 0,
            lets_out: core.man.clone(),
            officers: Vec::new(),
            doors: Vec::new(),
        });
        for ability in slots.iter().filter_map(|slot| slot.as_deref()) {
            ability.shows(now, &mut core.seen);
        }
        core.seen.is = now.is;
        core.seen.guard = now.guard;
        core.figure.go_on(now, &mut core.seen);
        // The core counts the stride once a step, and this is written more often than that.
        core.seen.carried.gait_phase = core.stride;
        if let Some(vehicle) = &mut now.vehicle {
            vehicle.doors = Reading::new(&*core, &**slots, core.her.as_ref())
                .places_of_its_men(i64::from(vehicle.officers_owed));
        }
    }

    /// It is set on her by what she did and not by what it saw, from wherever it stands: a warning of its own that was up
    /// gives way to this one. A man walking off is never turned back into a warning.
    fn notice_her_at(
        &mut self,
        her: Vec2,
        notice: Option<f64>,
        stand: bool,
        lent: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) {
        let mut event = self.changing(lent);
        let may_be = event.core().is_waiting()
            || (event.core().is_telegraphing() && event.core().warns_by_radius());
        if !event.core().row.pursues() || !may_be || event.core().phase >= EventPhase::Leaving {
            return;
        }
        if stand {
            event.core_mut().charge.take_back_its_warning();
        }
        event.core_mut().was_set_on_her = true;
        event.core_mut().notice_length = notice;
        event.core_mut().stands_for_this_notice = stand;
        event.notice_her();
        let toward = her - event.core().place;
        if toward.length() >= 1.0 {
            event.core_mut().heading = toward.normalized();
        }
        event.begin(Begin::TheChase { her, notice, stand }, on);
    }
}

/// Writes a text only where it is another one: the names of an event hardly ever change.
fn write_text(text: &mut String, new: &str) {
    if text != new {
        new.clone_into(text);
    }
}

/// The dash across the short side of the alley that `at` lies in: she walks along it, so that crosses her way. A short one
/// to either side where there is no alley.
fn across_its_alley(world: &dyn WorldMap, at: Vec2) -> [Vec2; 2] {
    let alley = world.alley_at(world.grid().tile_at(at));
    if !alley.has_area() {
        return [at - Vec2::new(DASH, 0.0), at + Vec2::new(DASH, 0.0)];
    }
    let (first, end) = (
        world.grid().start_of(alley.position),
        world.grid().start_of(alley.end()),
    );
    let size = end - first;
    if size.y() > size.x() {
        [
            Vec2::new(first.x(), at.y()),
            Vec2::new(first.x() + size.x(), at.y()),
        ]
    } else {
        [
            Vec2::new(at.x(), first.y()),
            Vec2::new(at.x(), first.y() + size.y()),
        ]
    }
}

impl Event {
    /// Does what a word says, lent the crowd where the one who says it lends it.
    fn do_as_told(
        &mut self,
        word: &EventWord,
        her: Option<&HerNow>,
        crowd: Option<&CrowdAtHand<'_>>,
        on: &mut GroundAndPlans<'_>,
    ) {
        let mut event = self.changing(her);
        match word {
            EventWord::Retire => event.be_done(true, on),
            EventWord::TakeAway => event.core_mut().go_to(EventPhase::Gone),
            EventWord::Silence => event.core_mut().is_silenced = true,
            EventWord::GoOnBy(rule) => {
                event.begin(Begin::GoingOnBy(*rule), on);
            }
            EventWord::HoldStill(seconds) => {
                if *seconds > 0.0 && event.core().row.holds_still() {
                    event.core_mut().notice_length = Some(event.core().notice_time() + seconds);
                }
            }
            EventWord::LetOut(man) => {
                event.begin(Begin::LettingOut(*man), on);
            }
            EventWord::GotOutOf { vehicle, at } => {
                let is_on_foot = event.core().row.pursues();
                if is_on_foot && event.core().place != *at {
                    event.core_mut().heading = at.direction_to(event.core().place);
                }
                event.begin(Begin::ComingOutOf(*vehicle), on);
                if let Some(crowd) = crowd {
                    event.each(on, |ability, core, on| {
                        ability.look_as_put_down(core, crowd, on)
                    });
                }
                if is_on_foot {
                    // His first picture is of him looking so, with no turn before it.
                    let heading = event.core().heading;
                    event.core_mut().figure.face(heading);
                }
            }
            EventWord::LetsOutAs(row) => event.core_mut().man = Some(Rc::clone(row)),
            EventWord::NoticeHer {
                her: at,
                notice,
                stand,
            } => self.notice_her_at(*at, *notice, *stand, her, on),
            EventWord::LeaveForACompletedTask => {
                if event.core().phase < EventPhase::Parked {
                    event.be_done(false, on);
                    if event.core().is_leaving() {
                        event.begin(Begin::LeavingACompletedTask, on);
                    }
                }
            }
            EventWord::LeaveAlong {
                way,
                speed,
                keep_off,
            } => event.leave_along(way.clone(), *speed, *keep_off, on),
            EventWord::GoInAt(door) => {
                event.begin(Begin::GoingIn(*door), on);
            }
            EventWord::MoveTo(at) => {
                let world: &dyn WorldMap = &*on.ground;
                let stance = BodyStance::of(world, &event.core().row, *at, event.core().heading);
                event.core_mut().land_at(world, stance);
                event.appear_where_it_stands();
            }
            EventWord::StartTheChat => {
                event.begin(Begin::TheChat, on);
            }
            EventWord::GiveUpTheChase => {
                if event.core().phase < EventPhase::Leaving {
                    event.give_up(on);
                }
            }
            EventWord::RaiseTheGuardsHand(is_up) => event.core_mut().warns_with_his_hand = *is_up,
            EventWord::OpenTheDoor => {
                event.core_mut().door_opened_at = event.core().clock;
            }
            // The manager steps no event it holds by hand, so there is nothing to keep here.
            EventWord::HoldByHand => {}
            EventWord::WalkOnByHand(seconds) => {
                let px = event.leaves_at() * seconds;
                let way = event.core().heading * px;
                event.core_mut().place += way;
                event.core_mut().travelled += px;
                event.core_mut().last_step = *seconds;
                event.core_mut().advance_the_stride(px);
            }
            EventWord::ForgetHerRun => {
                event.begin(Begin::ForgettingHerRun, on);
            }
        }
        self.stand_in_the_list(on);
        self.write();
        if self.core.seen.caret.is_some() {
            // What it said of her is worked out anew: silenced, set on her or moved it may say something else, and it goes
            // with an event that is over, since one that is gone is never stepped again.
            self.core.seen.caret = self.caret(&*on.ground);
        }
    }
}

impl Gives for Event {
    fn gives_at(&self, world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        noise::gives_at(&self.reading(), world, at, after)
    }
    fn horizon(&self) -> f64 {
        f64::INFINITY
    }
    fn strikes(&self, world: &dyn WorldMap, her: &base::HerGround) -> bool {
        self.core.her.as_ref().is_some_and(|told| {
            let there = HerNow {
                place: her.middle(),
                ground: *her,
                ..told.clone()
            };
            self.comes_over(world, &there)
        })
    }
    fn goes_at(&self) -> Vec2 {
        self.core.velocity_ahead()
    }
    fn is_reckoned_ahead(&self) -> bool {
        self.core.phase < EventPhase::Leaving && !self.core.is_outranked
    }
    fn costs_if_it_catches(&self, at: Vec2) -> f64 {
        noise::costs_if_it_catches(&self.reading(), at)
    }
}

impl LiveEvent for Event {
    fn now(&self) -> &EventNow {
        &self.now
    }
    fn seen(&self) -> &EventSeen {
        &self.core.seen
    }
    fn stance(&self) -> Option<&BodyStance> {
        self.core
            .row
            .stands_as_a_fixed_body()
            .then_some(&self.core.stance)
    }
    fn loudest_at(&self, place: Vec2) -> f64 {
        noise::loudest_at(&self.reading(), place)
    }
    fn mean_at(&self, place: Vec2) -> f64 {
        noise::mean_at(&self.reading(), place)
    }
    fn landed(&self) -> Landed {
        self.core.ledger.at(self.core.clock)
    }
    /// **One that chases her catches her only by touching her**, so nothing may stand between them: within reach round the
    /// corner of a house is no catch.
    fn ends_her_day_at(&self, world: &dyn WorldMap, ways: &dyn WayFinder, her: &HerNow) -> bool {
        let (core, event) = (&self.core, self.reading());
        if let Some(strikes) = event
            .abilities()
            .find_map(|ability| ability.strikes(&event, world, her))
        {
            return strikes;
        }
        core.row.ends_the_day()
            && core.is_past_its_warning()
            && core.place.distance_to(her.place) <= core.row.lethal_reach()
            && (!core.row.pursues()
                || ways.clear_line(world, core.place, her.place, sees_along(&core.row), &[]))
    }
    fn will_strike(&self, world: &dyn WorldMap, her: &HerNow) -> bool {
        self.comes_over(world, her)
    }
    fn closes_on(&self, world: &dyn WorldMap, her: &HerNow) -> bool {
        let event = self.reading();
        event
            .abilities()
            .any(|ability| ability.closes_on(&event, world, her))
    }
    fn field_reaches(&self, at: Vec2) -> bool {
        noise::reaches(&self.reading(), at)
    }
    fn mind_her(&mut self, her: &HerNow) {
        self.core.her = Some(her.clone());
        self.write();
    }

    fn step(&mut self, around: &mut AroundAnEvent<'_>, delta: f64) {
        if self.core.is_gone() {
            return;
        }
        let its_move = self.core.its_move;
        self.core.ends_its_route = false;
        self.core.seen.place_before = self.core.place;
        self.core.lands = around.lands.copied();
        if let Some(the_move) = around.on.moves.proposed.the_move_mut(its_move) {
            the_move.propose(self.core.place);
        }
        self.changing(around.her)
            .each(around, |ability, core, around| {
                ability.before_its_step(core, around, delta);
            });
        self.tick(around, delta);

        let to = self.core.place;
        if let Some(the_move) = around.on.moves.proposed.the_move_mut(its_move) {
            the_move.step_to(to);
        }
        let mut ends = std::mem::take(&mut self.core.ends_its_route);
        let mut event = self.changing(around.her);
        event.each(around, |ability, core, around| {
            ends = ability.check_its_step(core, around, ends);
        });
        if let Some(the_move) = around.on.moves.proposed.the_move_mut(its_move) {
            event.core_mut().place = the_move.commit();
        }
        if !event.core().is_gone() {
            if ends {
                event.be_done(true, &mut around.on);
            }
            event.each(around, |ability, core, around| {
                ability.after_its_step(core, around);
            });
        }
        self.stand_in_the_list(&mut around.on);

        self.core.seen.has_power = around.lamps.has_power;
        self.look_for_its_front(around.fronts);
        self.core.seen.placards_point_at = around.placards_point_at.copied();
        // Only one that waits to go for her looks at her before he has noticed her, and only where he can see her.
        self.core.seen.looks_at_her = around.her.and_then(|her| {
            let toward = her.place - self.core.place;
            let world: &dyn WorldMap = &*around.on.ground;
            let looks = self.core.row.pursues()
                && self.core.is_waiting()
                && toward.length_squared() > 0.0001
                && self.reading().clear_line_to(world, around.ways, her.place);
            looks.then_some(toward)
        });
        self.write();
        let picture = around.view.picture();
        // Its sums are twenty looks ahead, so they are done for what the picture can show and for nothing else.
        let may_show =
            !picture.has_area() || picture.grow(ROOM_FOR_A_CARET).intersects(self.core.drawn());
        let caret = if may_show {
            self.caret(&*around.on.ground)
        } else {
            None
        };
        self.core.seen.caret = caret;
    }

    fn meet_her(&mut self, around: &mut AroundAnEvent<'_>) -> Vec2 {
        let mut event = self.changing(around.her);
        let stops_her_first = event.core().row.detains_her() && !event.says(AbilityAsk::HasChatted);
        let is_not_met = event.core().is_gone()
            || event.core().is_inside
            || event.says(AbilityAsk::IsChatting)
            || stops_her_first;
        if is_not_met {
            return Vec2::ZERO;
        }
        let push = event
            .first(around, |ability, core, around| {
                ability.meet_her(core, around)
            })
            .unwrap_or_default();
        self.stand_in_the_list(&mut around.on);
        self.write();
        push
    }

    fn hear(&mut self, word: &EventWord, her: Option<&HerNow>, on: &mut GroundAndPlans<'_>) {
        self.do_as_told(word, her, None, on);
    }

    fn hear_in_the_crowd(
        &mut self,
        word: &EventWord,
        her: Option<&HerNow>,
        crowd: &CrowdAtHand<'_>,
        on: &mut GroundAndPlans<'_>,
    ) {
        self.do_as_told(word, her, Some(crowd), on);
    }

    fn be_outranked(&mut self, is_outranked: bool) {
        self.core.is_outranked = is_outranked;
    }
    fn take_what_landed(&mut self, points: f64) {
        self.core.ledger.take(self.core.clock, points);
    }
    fn charge_ends(&mut self, how: ChargeEnd, told: &mut Vec<Told>) {
        let row = self.core.charger_name();
        if how == ChargeEnd::CutShort && self.core.is_gone() {
            return;
        }
        let how = match how {
            ChargeEnd::Caught => Told::PursuitCaught(row),
            ChargeEnd::CutShort => Told::PursuitCutShort(row),
            ChargeEnd::Outlasted => Told::PursuitEnded {
                row,
                shaken_off: false,
            },
        };
        self.core.end_the_charge(how, told);
    }
    fn leaves_behind(&mut self) -> Option<Rc<EventDef>> {
        if self.core.left_what_it_leaves || self.core.is_telegraphing() {
            return None;
        }
        let left = self.core.row.left_behind()?;
        self.core.left_what_it_leaves = true;
        Some(left)
    }

    fn save(&self) -> EventSave {
        let event = self.reading();
        let mut states = OrderedMap::default();
        for ability in event.abilities() {
            if let Some(state) = ability.save(&event) {
                states.insert(ability.kind().saved_as().to_owned(), state);
            }
        }
        EventSave::new(
            self.core.age,
            self.core.travelled,
            self.core.noticed_at(),
            states,
        )
    }
    fn restore(&mut self, from: &EventSave, on: &mut GroundAndPlans<'_>) {
        self.come_back_at(from.age(), from.travelled(), from.noticed_at(), on);
        let her = self.core.her.clone();
        self.changing(her.as_ref()).each(on, |ability, core, on| {
            if let Some(state) = from.state_of(ability.kind().saved_as()) {
                ability.restore(state, core, on);
            }
        });
        self.core.seen.place_before = self.core.place;
        self.stand_in_the_list(on);
        self.write();
    }
    fn leave_the_world(&mut self, on: &mut GroundAndPlans<'_>) -> Option<GateId> {
        on.moves.proposed.leave(self.core.its_move);
        self.slots
            .iter_mut()
            .flatten()
            .find_map(|ability| ability.leave_the_world())
    }
}

#[cfg(test)]
mod tests;
