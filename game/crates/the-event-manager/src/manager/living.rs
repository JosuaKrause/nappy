//! The list of the living: who is in the world, in the order they came, which plan each is of, and every way in and out of
//! it. Replaces `src/events/simulation/event_world.gd` and of `src/events/simulation/event_spawner.gd` what makes an event.
//!
//! **Every event of the day comes in through [`Living::create`]**, so that neither its bang, its ground nor its scar can be
//! missed by the path that made it, and goes out through [`Living::take_out`], so that its ground, its line at a hut and
//! its way round to her are given back.

use super::around::AroundTheEvents;
use super::source;
use super::streaming::{Reach, Streamed, StreamsBy};
use base::hash::hash_text;
use base::{MarbleBag, OrderedMap, Rect, Vec2, tuning};
use facts::{BodyOwner, EventId, EventPlan, EventSave, GateId, PlanId, Standing, WorldMap};
use ports::{
    ChargeEnd, ChaseWays, CrowdAtHand, EventNow, EventPhase, EventSeen, EventWord, EventsAtHand,
    GroundAndPlans, HerNow, HutLines, InLine, InView, Landed, LiveEvent, LiveEvents, MakesEvents,
    Seats, SendsToHer, Spawn, Told, WhatComesToStand, obstruct_with,
};
use rows::EventDef;
use rows::pursuit_spec::Start;
use std::rc::Rc;

/// The pelican's bag: one marble in so many is his.
const CYCLISTS_IN_THE_BAG: usize = 399;
const PELICAN_STREAM: &str = "pelican-bag";

/// The live events of a day.
pub struct Living {
    pub(super) live: Seats<Box<dyn LiveEvent>>,
    makes: Box<dyn MakesEvents>,
    makes_a_way: fn() -> Box<dyn ChaseWays>,
    /// The way round to her of each who chases, made as he is first stepped and gone with him.
    chases: OrderedMap<EventId, Box<dyn ChaseWays>>,
    /// What one who chases nobody is lent, and never asks.
    nobodys_way: Box<dyn ChaseWays>,
    /// What everybody was told of her last, for whoever is made before the next word.
    last_word_of_her: Option<HerNow>,
    /// Lines at huts of those who left in the last step, given back at the beginning of the next.
    huts_to_leave: Vec<(GateId, EventId)>,
    /// What one event says to others in its step; empty between two events, and kept for its room.
    words: Vec<(EventId, EventWord)>,
    /// The list as a walk over it began, for what changes the list as it goes; kept for its room.
    walked: Vec<EventId>,
    /// Those a scene's recipe took into its hand: they step only as it walks them on.
    held_by_hand: Vec<EventId>,
    pub(super) streamed: OrderedMap<PlanId, Streamed>,
    /// Whose plan a live event is of. A plan may have let go of one that stays.
    pub(super) plan_of: OrderedMap<EventId, PlanId>,
    pub(super) reach: Reach,
    pub(super) repeating: Vec<PlanId>,
    /// The seconds of the day, which every mast reads in place of an age of its own, so that all speak at once.
    pub(super) broadcast: f64,
    pub(super) streams_by: StreamsBy,
    pelican_bag: MarbleBag<bool>,
    unseen_pelicans: Vec<EventId>,
    /// Barriers of which a stronger one of the same boundary charges her.
    pub(super) outranked: Vec<EventId>,
    /// Huts she was let out beside, each until she has once left its reach.
    pub(super) latches: OrderedMap<EventId, ports::ReleaseLatch>,
}

impl Living {
    pub fn new(makes: Box<dyn MakesEvents>, makes_a_way: fn() -> Box<dyn ChaseWays>) -> Self {
        Self {
            live: Seats::default(),
            makes,
            makes_a_way,
            chases: OrderedMap::new(),
            nobodys_way: makes_a_way(),
            last_word_of_her: None,
            huts_to_leave: Vec::new(),
            words: Vec::new(),
            walked: Vec::new(),
            held_by_hand: Vec::new(),
            streamed: OrderedMap::new(),
            plan_of: OrderedMap::new(),
            reach: Reach::default(),
            repeating: Vec::new(),
            broadcast: 0.0,
            streams_by: StreamsBy::HowNearSheIs(tuning::EVENT_STREAM_RADIUS),
            pelican_bag: MarbleBag::new(&[], &[false], 0),
            unseen_pelicans: Vec::new(),
            outranked: Vec::new(),
            latches: OrderedMap::new(),
        }
    }

    /// The pelican's bag of a run of this seed, from which so many marbles were drawn already: he comes at the same rider
    /// after a lost day or a save taken up again.
    pub fn use_the_pelicans_bag(&mut self, run_seed: i64, draws: i64) {
        let mut marbles = vec![false; CYCLISTS_IN_THE_BAG];
        marbles.push(true);
        let seed = hash_text(&format!("{run_seed}:{PELICAN_STREAM}"));
        self.pelican_bag = MarbleBag::new(&[], &marbles, seed);
        self.pelican_bag.skip(draws);
    }

    /// Makes an event and puts it at the end of the list. The bang of what comes from outside the walls goes off first.
    pub(super) fn create(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        asked: &Spawn,
        records_its_scar: bool,
    ) -> EventId {
        self.show_the_bang(&asked.row, on.told);
        let Self {
            live,
            makes,
            last_word_of_her,
            ..
        } = self;
        let id = live.seat_made(|id| makes.make(id, asked, last_word_of_her.as_ref(), on));
        let event = self.live.get(id).expect("it was just seated");
        if let Some(stance) = event.stance() {
            obstruct_with(on.ground, BodyOwner::Live(id), stance);
        }
        let scar = asked.row.scar_id();
        if records_its_scar && !scar.is_empty() {
            on.told.push(Told::ScarLeft(scar, event.now().place));
        }
        id
    }

    /// Makes a figure for show, as old as `save` says: it stands on its ground as any other and is in no list, so nobody
    /// meets it and nothing of it charges her. It is told nothing of her.
    pub(super) fn create_for_show(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        asked: &Spawn,
        save: &EventSave,
    ) -> EventId {
        let Self { live, makes, .. } = self;
        let id = live.seat_beside(|id| makes.make(id, asked, None, on));
        let event = live.get_mut(id).expect("it was just seated");
        event.restore(save, on);
        if let Some(stance) = event.stance() {
            let tiles = obstruct_with(on.ground, BodyOwner::Live(id), stance);
            on.ground.clear_of_cars(&tiles);
        }
        id
    }

    pub(super) fn show_the_bang(&self, row: &EventDef, told: &mut Vec<Told>) {
        if row.passes_walls() {
            told.push(Told::BangOutside);
        }
    }

    /// What it leaves behind as its time for it comes, made on its place.
    pub(super) fn successor_of(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        id: EventId,
    ) -> Option<EventId> {
        let event = self.live.get_mut(id)?;
        let row = event.leaves_behind()?;
        let at = event.now().place;
        // It faces the way a thing that nobody turned does.
        let left = Spawn::at(&row, at, Vec2::new(1.0, 0.0));
        Some(self.create(on, &left, true))
    }

    /// It leaves the list, and everything it held is given back.
    pub(super) fn take_out(&mut self, on: &mut GroundAndPlans<'_>, id: EventId) {
        let Some(mut event) = self.live.take(id) else {
            return;
        };
        on.ground.release(BodyOwner::Live(id));
        if let Some(hut) = event.leave_the_world(on) {
            self.huts_to_leave.push((hut, id));
        }
        self.chases.erase(&id);
        self.plan_of.erase(&id);
        self.held_by_hand.retain(|held| *held != id);
    }

    pub(super) fn give_back_the_huts(&mut self, huts: &mut dyn HutLines) {
        for (hut, id) in self.huts_to_leave.drain(..) {
            huts.leave(hut, InLine::Event(id));
        }
    }

    pub(super) fn clear(&mut self, on: &mut GroundAndPlans<'_>) {
        self.last_word_of_her = None;
        for id in LiveEvents::ids(&self.live).to_vec() {
            self.take_out(on, id);
        }
        self.forget_the_plans(on.plans);
        self.unseen_pelicans.clear();
        self.outranked.clear();
        self.latches.clear();
    }

    /// The list as it stands now, to be walked while it changes, and given back by [`Living::has_walked`].
    pub(super) fn begin_a_walk(&mut self) -> Vec<EventId> {
        let mut walked = std::mem::take(&mut self.walked);
        walked.clear();
        walked.extend_from_slice(LiveEvents::ids(&self.live));
        walked
    }

    pub(super) fn has_walked(&mut self, walked: Vec<EventId>) {
        self.walked = walked;
    }

    /// Everybody hears where she is; of the barriers that count as one, all but `strongest` hear that they are outranked.
    pub(super) fn tell_of_her(&mut self, her: &HerNow, strongest: Option<EventId>) {
        self.last_word_of_her = Some(her.clone());
        self.outranked.clear();
        for line in 0..LiveEvents::ids(&self.live).len() {
            let id = LiveEvents::ids(&self.live)[line];
            if let Some(event) = self.live.get_mut(id) {
                event.mind_her(her);
                let counts_as_one = event.now().is.counted_as_one_barrier;
                let is_outranked = counts_as_one && strongest != Some(id);
                event.be_outranked(is_outranked);
                if is_outranked {
                    self.outranked.push(id);
                }
            }
        }
    }

    /// Every live event takes its step, over the list as it was when this began. What one says the others hear before the
    /// next one steps, and its plan is told where it came to.
    pub(super) fn every_event(
        &mut self,
        delta: f64,
        sender: &dyn SendsToHer,
        around: &mut AroundTheEvents<'_>,
    ) {
        let walked = self.begin_a_walk();
        for &id in &walked {
            if self.held_by_hand.contains(&id) {
                continue;
            }
            let mut words = std::mem::take(&mut self.words);
            self.lend(id, |event, chase, others| {
                event.step(
                    &mut around.an_event(sender, chase, others, &mut words),
                    delta,
                );
            });
            self.note_where_it_came_to(id, &mut *around.plans);
            let she_is_here = *around.she_is_here;
            for (to, word) in words.drain(..) {
                // `on` borrows all of what is lent but her.
                let her = she_is_here.then(|| around.her.clone());
                self.tell(&mut around.on(), her.as_ref(), to, word);
            }
            self.words = words;
        }
        self.has_walked(walked);
    }

    /// The pushes of all who meet her, added up in the list's order.
    pub(super) fn meet_her(
        &mut self,
        sender: &dyn SendsToHer,
        around: &mut AroundTheEvents<'_>,
    ) -> Vec2 {
        let mut push = Vec2::ZERO;
        let mut words = std::mem::take(&mut self.words);
        let walked = self.begin_a_walk();
        for &id in &walked {
            let met = self.lend(id, |event, chase, others| {
                event.meet_her(&mut around.an_event(sender, chase, others, &mut words))
            });
            push += met.unwrap_or_default();
            self.note_where_it_came_to(id, &mut *around.plans);
        }
        self.has_walked(walked);
        words.clear();
        self.words = words;
        push
    }

    /// Lends one event out with its own way round to her.
    pub(super) fn lend<R>(
        &mut self,
        id: EventId,
        with: impl FnOnce(&mut Box<dyn LiveEvent>, &mut dyn ChaseWays, &dyn LiveEvents) -> R,
    ) -> Option<R> {
        let Self {
            live,
            chases,
            nobodys_way,
            makes_a_way,
            ..
        } = self;
        let chases_her = live.get(id)?.now().row.pursues();
        let chase = if chases_her {
            chases.get_or_insert_with(id, || makes_a_way())
        } else {
            nobodys_way
        };
        live.lend(id, |event, others| with(event, &mut **chase, others))
    }

    /// The plan of an event is told where it stands now, and that it is over in the step it is.
    fn note_where_it_came_to(&self, id: EventId, plans: &mut dyn ports::DaysPlans) {
        let (Some(plan), Some(event)) = (self.plan_of.get(&id), self.live.get(id)) else {
            return;
        };
        let now = event.now();
        let today = plans.today_mut(*plan);
        today.moved_to(Standing {
            at: now.place,
            facing: now.facing,
        });
        if now.phase >= EventPhase::Leaving {
            today.its_event_ended();
        }
    }

    pub(super) fn charge_ends(&mut self, id: EventId, how: ChargeEnd, told: &mut Vec<Told>) {
        if let Some(event) = self.live.get_mut(id) {
            event.charge_ends(how, told);
        }
    }

    /// What charged her in this step by so much; the first point of a pelican is told.
    pub(super) fn landed_on_her(&mut self, id: EventId, points: f64, told: &mut Vec<Told>) {
        let Some(event) = self.live.get_mut(id) else {
            return;
        };
        let is_the_first = event.landed().ever <= 0.0;
        event.take_what_landed(points);
        let now = event.now();
        if is_the_first && event.landed().ever > 0.0 && now.is.drawn_as_the_pelican {
            told.push(Told::PelicanExcitedHer(id, now.row.id()));
        }
    }

    /// Each pelican she has not seen yet is told of in the step most of him is in the picture.
    pub(super) fn report_the_pelicans_in_view(&mut self, view: &dyn InView, told: &mut Vec<Told>) {
        let live = &self.live;
        self.unseen_pelicans.retain(|id| {
            let Some(now) = LiveEvents::now(live, *id) else {
                return false;
            };
            if now.phase == EventPhase::Gone {
                return false;
            }
            let is_seen = view.share_seen(now.drawn) >= tuning::ENCOUNTER_SEEN_SHARE;
            if is_seen {
                told.push(Told::PelicanSighted(*id, now.row.id()));
            }
            !is_seen
        });
    }

    /// The doors' own bodies, in the list's order: huts, whoever stops her to talk, and booms.
    pub(super) fn door_parts(&self) -> impl Iterator<Item = (&EventNow, ports::GuardNow)> {
        LiveEvents::ids(&self.live).iter().filter_map(|id| {
            let now = LiveEvents::now(&self.live, *id)?;
            let guard = now.guard?;
            (guard.detains_her || guard.detains_again || guard.is_a_boom).then_some((now, guard))
        })
    }

    /// The hut whose hold runs and which she stands within: nothing but its toll reaches her there.
    pub(super) fn door_holding_her_at(&self, at: Vec2) -> Option<EventId> {
        self.door_parts()
            .find(|(now, guard)| {
                guard.detains_again
                    && guard.is_chatting
                    && now.place.distance_to(at) <= guard.detain_distance
            })
            .map(|(now, _)| now.id)
    }

    /// The one barrier of those that count as one which gives the most at `at`; the first of equals.
    pub(super) fn strongest_barrier_at(&self, world: &dyn WorldMap, at: Vec2) -> Option<EventId> {
        let mut strongest = None;
        let mut most = 0.0;
        for id in LiveEvents::ids(&self.live) {
            let Some(event) = self.live.get(*id) else {
                continue;
            };
            if !event.now().is.counted_as_one_barrier {
                continue;
            }
            let gives = event.gives_at(world, at, 0.0);
            if gives > most {
                most = gives;
                strongest = Some(*id);
            }
        }
        strongest
    }

    /// The live events of `ids`' own numbers as sources, in the list's order.
    pub(super) fn all_sources(&self) -> Vec<ports::SourceId> {
        LiveEvents::ids(&self.live)
            .iter()
            .copied()
            .map(source)
            .collect()
    }
}

impl LiveEvents for Living {
    fn ids(&self) -> &[EventId] {
        LiveEvents::ids(&self.live)
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        LiveEvents::now(&self.live, id)
    }
    fn seen(&self, id: EventId) -> Option<&EventSeen> {
        LiveEvents::seen(&self.live, id)
    }
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId> {
        self.live.bodies_on(stretch)
    }
    fn loudest_at(&self, id: EventId, place: Vec2) -> f64 {
        self.live.loudest_at(id, place)
    }
    fn mean_at(&self, id: EventId, place: Vec2) -> f64 {
        self.live.mean_at(id, place)
    }
    fn landed(&self, id: EventId) -> Landed {
        LiveEvents::landed(&self.live, id)
    }
    fn stance(&self, id: EventId) -> Option<&facts::BodyStance> {
        LiveEvents::stance(&self.live, id)
    }
    fn ends_her_day_at(
        &self,
        id: EventId,
        world: &dyn WorldMap,
        ways: &dyn ports::WayFinder,
        her: &HerNow,
    ) -> bool {
        self.live.ends_her_day_at(id, world, ways, her)
    }
    fn closes_on(&self, id: EventId, world: &dyn WorldMap, her: &HerNow) -> bool {
        self.live.closes_on(id, world, her)
    }
    fn field_reaches(&self, id: EventId, at: Vec2) -> bool {
        self.live.field_reaches(id, at)
    }
    fn would_hold_her(&self, at: Vec2) -> Option<EventId> {
        self.hold_that_would_begin(at)
    }
}

impl Living {
    /// What [`EventsAtHand::tell`] and [`EventsAtHand::tell_in_the_crowd`] say: the crowd reaches the man a vehicle lets
    /// out, who looks at whom he is after as he is put down.
    fn say(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        her: Option<&HerNow>,
        crowd: Option<&CrowdAtHand<'_>>,
        id: EventId,
        word: EventWord,
    ) {
        let Some(event) = self.live.get_mut(id) else {
            return;
        };
        match &word {
            EventWord::HoldByHand => {
                self.held_by_hand.push(id);
                event.hear(&word, her, on);
            }
            EventWord::MoveTo(to) => {
                let row = Rc::clone(&event.now().row);
                on.ground.release(BodyOwner::Live(id));
                let facing = facts::unplanned_heading(&*on.ground, &row, *to);
                let stands = EventPlan::as_it_stands(&row, *to, facing);
                on.ground
                    .make_way_for(WhatComesToStand::WithNoPlan(&stands), &*on.plans);
                event.hear(&word, her, on);
                if let Some(stance) = event.stance() {
                    obstruct_with(on.ground, BodyOwner::Live(id), stance);
                }
            }
            EventWord::LetOut(man) => {
                event.hear(&word, her, on);
                let got_out = EventWord::GotOutOf {
                    vehicle: id,
                    at: event.now().place,
                };
                if let Some(man) = self.live.get_mut(*man) {
                    match crowd {
                        Some(crowd) => man.hear_in_the_crowd(&got_out, her, crowd, on),
                        None => man.hear(&got_out, her, on),
                    }
                }
            }
            _ => match crowd {
                Some(crowd) => event.hear_in_the_crowd(&word, her, crowd, on),
                None => event.hear(&word, her, on),
            },
        }
        self.note_where_it_came_to(id, on.plans);
    }
}

impl EventsAtHand for Living {
    fn spawn(&mut self, on: &mut GroundAndPlans<'_>, asked: &Spawn) -> EventId {
        let stands = EventPlan::as_it_stands(&asked.row, asked.at, asked.facing);
        on.ground
            .make_way_for(WhatComesToStand::WithNoPlan(&stands), &*on.plans);
        let id = self.create(on, asked, true);
        if asked.is_the_pelican {
            self.unseen_pelicans.push(id);
            on.told.push(Told::PelicanSpawned(id, asked.row.id()));
        }
        id
    }

    fn rolls_a_pelican(&mut self, on: &mut GroundAndPlans<'_>, row: &Rc<EventDef>) -> bool {
        if !row.look().may_be_drawn_as_a_pelican() {
            return false;
        }
        on.told.push(Told::PelicanDrawn);
        self.pelican_bag.draw().unwrap_or(false)
    }

    fn tell(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        her: Option<&HerNow>,
        id: EventId,
        word: EventWord,
    ) {
        self.say(on, her, None, id, word);
    }

    fn tell_in_the_crowd(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        her: Option<&HerNow>,
        crowd: &CrowdAtHand<'_>,
        id: EventId,
        word: EventWord,
    ) {
        self.say(on, her, Some(crowd), id, word);
    }

    fn stream(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        plan: PlanId,
        into_the_world: bool,
    ) -> Option<EventId> {
        if into_the_world {
            Some(self.stream_in(on, plan))
        } else {
            self.stream_out(on, plan);
            None
        }
    }

    fn move_the_body(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) {
        self.reach.pick_again();
        on.ground.release(BodyOwner::Plan(plan));
        on.take_the_ground_of(plan);
    }

    fn swap_section(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        gone: &[PlanId],
        new: PlanId,
    ) -> Option<EventId> {
        for old in gone {
            on.plans.today_mut(*old).spend();
            on.ground.release(BodyOwner::Plan(*old));
            self.stream_out(on, *old);
        }
        let id = self.stream_in(on, new);
        on.plans.today_mut(new).keep_in_the_world();
        Some(id)
    }

    fn of_plan(&self, plan: PlanId) -> Option<EventId> {
        self.streamed.get(&plan)?.live
    }

    fn may_set_off(&self, plans: &dyn ports::DaysPlans, plan: PlanId) -> bool {
        self.waits_to_set_off(plans, plan)
    }

    fn set_off(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) -> Option<EventId> {
        self.comes_from_its_place(on, plan)
    }

    fn let_go_of_the_last(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId, her: Vec2) {
        self.let_the_last_go(on, plan, her);
    }
}

/// How old one comes in whose warning ran before it existed: its telegraph spent, and, for one that moves and pulses, at the
/// moment of its beat at which it is loudest as it reaches her.
pub(crate) fn age_when_warned(row: &EventDef) -> f64 {
    let spent = row.telegraphs_for();
    let beat = row.pulses_every();
    if beat <= 0.0 || !row.moves() || row.speed() <= 0.0 {
        return spent;
    }
    let flight = base::offscreen::min_boundary() / (row.speed() + tuning::WALK_SPEED);
    let loud_on_her = beat * 0.5 - flight;
    loud_on_her + ((spent - loud_on_her) / beat - 0.001).ceil() * beat
}

/// `row` as one that is warned of before it exists: itself where it already is one.
pub(crate) fn as_warned(row: &Rc<EventDef>) -> Rc<EventDef> {
    if row.warns_before_it_exists() {
        Rc::clone(row)
    } else {
        row.as_warned_first()
    }
}

/// What is asked for as the warning of a row is over: at the head of its `way`, its warning behind it. One who waits before
/// he charges is new all the same, since his notice is given where she sees him.
pub(crate) fn warned_to_come(row: &Rc<EventDef>, way: Vec<Vec2>, world: &dyn WorldMap) -> Spawn {
    let at = way[0];
    let begins_at_once = !row.pursues() || row.starts_by(Start::ArrivesChasing);
    Spawn {
        route: way,
        was_warned: true,
        aged: if begins_at_once {
            age_when_warned(row)
        } else {
            0.0
        },
        ..Spawn::at(row, at, facts::unplanned_heading(world, row, at))
    }
}
