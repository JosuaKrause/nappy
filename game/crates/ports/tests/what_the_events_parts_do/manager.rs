//! EventManager's step over its own events, the sender, the resistance and her orders.
use base::*;
use facts::*;
use ports::*;
use rows::*;
use std::rc::Rc;

/// The live events with their making: what is lent as `AroundHer::events`.
pub struct Hands {
    live: Seats<Box<dyn LiveEvent>>,
    of_plan: Vec<(PlanId, EventId)>,
    clock: f64,
    bag: MarbleBag2,
    her: Option<HerNow>,
    makes: Rc<dyn MakesEvents>,
}
pub struct MarbleBag2;
/// What she has seen and what it called in.
pub struct Summons {
    called: Vec<(PlanId, Option<WarningId>)>,
}
pub struct Manager {
    hands: Hands,
    summons: Summons,
    struck_by: Option<EventId>,
}

impl LiveEvents for Hands {
    fn ids(&self) -> &[EventId] {
        LiveEvents::ids(&self.live)
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        LiveEvents::now(&self.live, id)
    }
    fn seen(&self, id: EventId) -> Option<&EventSeen> {
        LiveEvents::seen(&self.live, id)
    }
    fn bodies_on(&self, s: Rect) -> Vec<EventId> {
        LiveEvents::bodies_on(&self.live, s)
    }
    fn loudest_at(&self, id: EventId, p: Vec2) -> f64 {
        LiveEvents::loudest_at(&self.live, id, p)
    }
    fn mean_at(&self, id: EventId, p: Vec2) -> f64 {
        LiveEvents::mean_at(&self.live, id, p)
    }
    fn landed(&self, id: EventId) -> Landed {
        LiveEvents::landed(&self.live, id)
    }
    fn stance(&self, id: EventId) -> Option<&BodyStance> {
        LiveEvents::stance(&self.live, id)
    }
    fn ends_her_day_at(
        &self,
        id: EventId,
        world: &dyn WorldMap,
        ways: &dyn WayFinder,
        her: &HerNow,
    ) -> bool {
        LiveEvents::ends_her_day_at(&self.live, id, world, ways, her)
    }
    fn closes_on(&self, id: EventId, world: &dyn WorldMap, her: &HerNow) -> bool {
        LiveEvents::closes_on(&self.live, id, world, her)
    }
    fn field_reaches(&self, id: EventId, at: Vec2) -> bool {
        LiveEvents::field_reaches(&self.live, id, at)
    }
    fn would_hold_her(&self, _: Vec2) -> Option<EventId> {
        None
    }
}
impl Hands {
    fn make(&mut self, on: &mut GroundAndPlans<'_>, asked: &Spawn, scar: bool) -> EventId {
        if asked.row.passes_walls() {
            on.told.push(Told::BangOutside)
        }
        let (makes, her) = (Rc::clone(&self.makes), self.her.clone());
        let id = self
            .live
            .seat_made(|id| makes.make(id, asked, her.as_ref(), on));
        let event = self.live.get(id).expect("just seated");
        if let Some(stance) = event.stance() {
            obstruct_with(on.ground, BodyOwner::Live(id), stance);
        }
        if scar && asked.row.scar_id() != "" {
            on.told
                .push(Told::ScarLeft(asked.row.scar_id(), event.now().place))
        }
        id
    }
    fn stream_out(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        huts: Option<&mut dyn HutLines>,
        plan: PlanId,
    ) {
        let Some(at) = self.of_plan.iter().position(|(p, _)| *p == plan) else {
            return;
        };
        let (_, id) = self.of_plan.remove(at);
        let mut event = self.live.take(id).expect("streamed in");
        on.plans.today_mut(plan).leave_the_world(event.save());
        if event.now().phase == EventPhase::Leaving && !event.now().guard.is_some_and(|g| g.is_gone)
        {
            on.plans.today_mut(plan).spend();
            on.ground.release(BodyOwner::Plan(plan));
        }
        on.ground.release(BodyOwner::Live(id));
        let _hut = event.leave_the_world(on);
    }
}
impl Hands {
    /// One who lets a man out is told, and then the man whose he is, in the crowd where it is lent.
    fn say(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        her: Option<&HerNow>,
        crowd: Option<&CrowdAtHand<'_>>,
        id: EventId,
        word: EventWord,
    ) {
        if let EventWord::LetOut(man) = &word {
            let man = *man;
            let Some(vehicle) = self.live.get_mut(id) else {
                return;
            };
            vehicle.hear(&word, her, on);
            let at = vehicle.now().place;
            if let Some(e) = self.live.get_mut(man) {
                let out = EventWord::GotOutOf { vehicle: id, at };
                match crowd {
                    Some(crowd) => e.hear_in_the_crowd(&out, her, crowd, on),
                    None => e.hear(&out, her, on),
                }
            }
            return;
        }
        if let Some(e) = self.live.get_mut(id) {
            match crowd {
                Some(crowd) => e.hear_in_the_crowd(&word, her, crowd, on),
                None => e.hear(&word, her, on),
            }
        }
    }
}
impl EventsAtHand for Hands {
    fn spawn(&mut self, on: &mut GroundAndPlans<'_>, asked: &Spawn) -> EventId {
        let stands = EventPlan::as_it_stands(&asked.row, asked.at, asked.facing);
        on.ground
            .make_way_for(WhatComesToStand::WithNoPlan(&stands), &*on.plans);
        self.make(on, asked, true)
    }
    fn rolls_a_pelican(&mut self, on: &mut GroundAndPlans<'_>, _: &Rc<EventDef>) -> bool {
        on.told.push(Told::PelicanDrawn);
        false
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
    fn stream(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId, into: bool) -> Option<EventId> {
        if !into {
            self.stream_out(on, None, plan);
            return None;
        }
        let first = !on.plans.today(plan).has_been_in_the_world();
        let asked = Spawn::of_plan(on.plans.plan(plan));
        let id = self.make(on, &asked, first);
        self.of_plan.push((plan, id));
        let save = on.plans.today(plan).saved().clone();
        let event = self.live.get_mut(id)?;
        event.restore(&save, on);
        let now = event.now();
        on.plans.today_mut(plan).enter_the_world(Standing {
            at: now.place,
            facing: now.facing,
        });
        Some(id)
    }
    fn move_the_body(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) {
        on.ground.release(BodyOwner::Plan(plan));
        on.take_the_ground_of(plan)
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
            self.stream_out(on, None, *old)
        }
        let id = self.stream(on, new, true);
        on.plans.today_mut(new).keep_in_the_world();
        id
    }
    fn of_plan(&self, plan: PlanId) -> Option<EventId> {
        let its = self.of_plan.iter().find(|(p, _)| *p == plan);
        its.map(|(_, id)| *id)
    }
    fn may_set_off(&self, plans: &dyn DaysPlans, plan: PlanId) -> bool {
        !plans.today(plan).is_spent() && EventsAtHand::of_plan(self, plan).is_none()
    }
    fn set_off(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) -> Option<EventId> {
        self.stream(on, plan, true)
    }
    fn let_go_of_the_last(&mut self, _: &mut GroundAndPlans<'_>, _: PlanId, _: Vec2) {}
}
impl OwnsWarnings for Summons {
    fn comes(&mut self, w: &Warned, _: WarningId, around: &mut AroundHer<'_>) -> Comes {
        let ComesBy::ToAStop(road) = &w.way else {
            return Comes::Never;
        };
        let way = way_down_a_road(road, level_with_her(road, around.her.place));
        let asked = Spawn {
            route: way.clone(),
            was_warned: true,
            ..Spawn::at(&w.row, way[0], Vec2::default())
        };
        Comes::Came(vec![around.events.spawn(&mut around.on, &asked)])
    }
    fn search_again(&mut self, _: Owed, _: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, _: &Warned, id: WarningId, _: &mut AroundHer<'_>) {
        self.called.retain(|(_, w)| *w != Some(id))
    }
}
/// **A way round for each event, by its number**: made when the event is first lent one, and dropped with the event.
/// Never one for them all, since when a sweep is begun and taken up hangs on how far its own chaser is.
pub struct Chases {
    fresh: fn() -> Box<dyn ChaseWays>,
    of: OrderedMap<EventId, Box<dyn ChaseWays>>,
}
impl Chases {
    fn lend(&mut self, id: EventId) -> &mut dyn ChaseWays {
        &mut **self.of.get_or_insert_with(id, self.fresh)
    }
    fn drop_the_gone(&mut self, live: &[EventId]) {
        let ids = self.of.keys().copied();
        let gone: Vec<EventId> = ids.filter(|id| !live.contains(id)).collect();
        for id in &gone {
            self.of.erase(id);
        }
    }
}
/// All the root lends for the events' step.
pub struct Lent<'a> {
    her: HerNow,
    takes: &'a mut dyn TakesOrders,
    on_the_street: &'a HerOnTheStreet,
    baby: &'a BabyNow,
    rows: &'a EventCatalogue,
    sizes: &'a PictureSizes,
    routes: &'a RouteTree,
    first: Option<&'a TutorialRoute>,
    fires: &'a FireStreets,
    run: &'a mut RunState,
    fronts_do: &'a mut Vec<FrontOrder>,
    lights: &'a TrafficSignals,
    placards: Option<&'a Vec2>,
    view: &'a dyn InView,
    ways: &'a dyn WayFinder,
    starts: &'a dyn WhereToStart,
    street: &'a dyn GroundForRows,
    builds: &'a dyn BuildsPlans,
    legs: &'a dyn LaysLegs,
    fronts: &'a dyn Fronts,
    clock: &'a dyn WorkClock,
    on: GroundAndPlans<'a>,
    judge: &'a mut dyn PlaceJudge,
    book: &'a mut dyn PlaceBook,
    draw: &'a mut dyn DawnsDraw,
    reach: &'a mut dyn DayReach,
    warnings: &'a mut WarningBoard,
    trace: &'a mut RunTrace,
    chases: &'a mut Chases,
    turns: &'a dyn Turns,
    past: &'a dyn PastHer,
    lamps: &'a LampsNow,
    passers: &'a mut dyn PassersBy,
    huts: &'a mut dyn HutLines,
    orders: &'a mut Vec<HerOrder>,
    sender: &'a mut dyn SendsToHer,
    resistance: &'a mut dyn OwnsWarnings,
}
fn again<'b>(on: &'b mut GroundAndPlans<'_>) -> GroundAndPlans<'b> {
    GroundAndPlans {
        ground: &mut *on.ground,
        ways: on.ways,
        plans: &mut *on.plans,
        moves: &mut *on.moves,
        gates: on.gates,
        told: &mut *on.told,
    }
}
macro_rules! around_her {
    ($l:expr, $h:expr) => {
        AroundHer {
            lands: None,
            her: &$l.her,
            rows: $l.rows,
            sizes: $l.sizes,
            routes: Some($l.routes),
            first_days_route: $l.first,
            fires: $l.fires,
            run: &mut *$l.run,
            view: $l.view,
            passers_by: &*$l.passers,
            ways: $l.ways,
            starts: $l.starts,
            ground: $l.street,
            builds: $l.builds,
            legs: $l.legs,
            fronts: $l.fronts,
            clock: $l.clock,
            on: again(&mut $l.on),
            judge: &mut *$l.judge,
            book: &mut *$l.book,
            draw: &mut *$l.draw,
            reach: &mut *$l.reach,
            events: $h,
            warnings: &mut *$l.warnings,
            fronts_do: &mut *$l.fronts_do,
            lights: $l.lights,
            trace: &mut *$l.trace,
        }
    };
}
impl Manager {
    pub fn step(&mut self, l: &mut Lent<'_>, delta: f64) {
        self.hands.her = Some(l.her.clone());
        l.sender
            .draw_what_comes_near(&mut around_her!(l, &mut self.hands));
        l.sender
            .site_what_is_on_her_way(delta, &mut around_her!(l, &mut self.hands));
        {
            let mut around = around_her!(l, &mut self.hands);
            let (sender, resistance, summons) =
                (&mut *l.sender, &mut *l.resistance, &mut self.summons);
            run_the_warnings(delta, &mut around, &mut |by, asks| match by {
                WarnedBy::Sender => asks(sender),
                WarnedBy::Resistance => asks(resistance),
                WarnedBy::Manager => asks(summons),
            });
        }
        for id in LiveEvents::ids(&self.hands.live).to_vec() {
            let mut words = Vec::new();
            self.hands.live.lend(id, |event, others| {
                let mut around = AroundAnEvent {
                    lands: None,
                    her: Some(&l.her),
                    on_the_street: l.on_the_street,
                    baby: l.baby,
                    rows: l.rows,
                    on: again(&mut l.on),
                    others,
                    to_others: &mut words,
                    view: l.view,
                    ways: l.ways,
                    chase: l.chases.lend(id),
                    may_go_on: &*l.sender,
                    legs: l.legs,
                    turns: l.turns,
                    past_her: l.past,
                    fronts: l.fronts,
                    lamps: l.lamps,
                    lights: l.lights,
                    placards_point_at: l.placards,
                    passers_by: &mut *l.passers,
                    huts: &mut *l.huts,
                    orders: &mut *l.orders,
                    trace: &mut *l.trace,
                };
                event.step(&mut around, delta)
            });
            for (to, word) in words {
                self.hands.tell(&mut l.on, Some(&l.her), to, word)
            }
        }
        // what has gone takes its way with it
        l.chases.drop_the_gone(LiveEvents::ids(&self.hands.live));
        l.sender
            .let_the_officers_out(&mut around_her!(l, &mut self.hands));
        // the doors
        l.her = l.takes.carry_out(&[
            HerOrder::TeleportTo(Vec2::default()),
            HerOrder::ShowAfterInspection,
            HerOrder::ReleaseCameraFocus,
        ]);
        let hit = LiveEvents::ids(&self.hands.live)
            .iter()
            .copied()
            .find(|id| {
                self.hands
                    .live
                    .get(*id)
                    .is_some_and(|e| e.ends_her_day_at(&*l.on.ground, l.ways, &l.her))
            });
        self.struck_by = hit;
    }
}
