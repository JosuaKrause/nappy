//! How the event manager makes, steps and lets go of live events without naming the part that is one: the contract's own
//! proof of [`LiveEvent`] and [`MakesEvents`], no deeper than its calls need.

use base::{CitySizes, OrderedMap, RunTrace, StreetLattice, Vec2};
use facts::{CityDraft, EventId, Gates, Moves};
use ports::{
    AroundAnEvent, ChargeEnd, EventPhase, EventWord, FakeCity, FakeCrowd, FakeFronts, FakeLegs,
    FakeMakesEvents, FakeMayGoOn, FakePastHer, FakePlans, FakeWays, GroundAndPlans, HerNow,
    HerOnTheStreet, HerOrder, HutLines, InLine, LampsNow, LiveEvent, LiveEvents, MakesEvents,
    Seats, SeenGround, Spawn, Told,
};
use rows::EventCatalogue;
use std::rc::Rc;

/// The manager's list and who makes what is in it.
struct Manager {
    live: Seats<Box<dyn LiveEvent>>,
    makes: Box<dyn MakesEvents>,
}

impl Manager {
    fn spawn(&mut self, asked: &Spawn, her: &HerNow, on: &mut GroundAndPlans<'_>) -> EventId {
        let makes = &self.makes;
        self.live
            .seat_made(|id| makes.make(id, asked, Some(her), on))
    }

    /// `EventsPart::Repeats`: what is gone leaves, what it leaves behind joins at the end of the list.
    fn repeats(
        &mut self,
        huts: &mut dyn HutLines,
        chases: &mut OrderedMap<EventId, FakeWays>,
        her: &HerNow,
        on: &mut GroundAndPlans<'_>,
    ) {
        for id in LiveEvents::ids(&self.live).to_vec() {
            let Some(event) = self.live.get_mut(id) else {
                continue;
            };
            if event.now().phase != EventPhase::Gone {
                continue;
            }
            let (left, place) = (event.leaves_behind(), event.now().place);
            if let Some(hut) = event.leave_the_world(on) {
                huts.leave(hut, InLine::Event(id));
            }
            self.live.take(id);
            chases.erase(&id);
            if let Some(row) = left {
                self.spawn(&Spawn::at(&row, place, Vec2::new(0.0, 1.0)), her, on);
            }
        }
    }

    /// `EventsPart::EveryEvent`: over the list as it was; what one says the others hear before the next one steps.
    fn every_event(&mut self, delta: f64, lent: &mut Lent) {
        for id in LiveEvents::ids(&self.live).to_vec() {
            let mut words = Vec::new();
            self.live.lend(id, |event, others| {
                event.step(&mut lent.around(id, others, &mut words), delta);
            });
            for (to, word) in words {
                let her = lent.her.clone();
                if let Some(event) = self.live.get_mut(to) {
                    event.hear(&word, Some(&her), &mut lent.on());
                }
            }
        }
    }

    /// `EventsPart::MeetHer`: one shove of all pushes.
    fn meet_her(&mut self, lent: &mut Lent) {
        let mut push = Vec2::default();
        for id in LiveEvents::ids(&self.live).to_vec() {
            let mut words = Vec::new();
            let met = self.live.lend(id, |event, others| {
                event.meet_her(&mut lent.around(id, others, &mut words))
            });
            push += met.unwrap_or_default();
        }
        if push != Vec2::default() {
            let shove = push.normalized() * base::crowd_numbers::BUMP_SHOVE_SPEED;
            lent.orders.push(HerOrder::Shove(shove));
        }
    }

    /// `EventsPart::HardFails`: the first that ends her day is told so.
    fn hard_fails(&mut self, lent: &mut Lent) -> Option<EventId> {
        let ids = LiveEvents::ids(&self.live).to_vec();
        let ends = |id: &EventId| {
            let event = self.live.get(*id);
            event.is_some_and(|event| event.ends_her_day_at(&lent.ground, &lent.ways, &lent.her))
        };
        let id = ids.into_iter().find(ends)?;
        let event = self.live.get_mut(id)?;
        event.charge_ends(ChargeEnd::Caught, &mut lent.told);
        Some(id)
    }
}

/// What the root lends the manager.
struct Lent {
    her: HerNow,
    on_the_street: HerOnTheStreet,
    baby: ports::BabyNow,
    rows: EventCatalogue,
    ground: FakeCity,
    plans: FakePlans,
    moves: Moves,
    gates: Gates,
    told: Vec<Told>,
    view: SeenGround,
    ways: FakeWays,
    /// A way round for each event, by its number: made when it is first lent one, and dropped with the event.
    chases: OrderedMap<EventId, FakeWays>,
    may_go_on: FakeMayGoOn,
    legs: FakeLegs,
    past_her: FakePastHer,
    fronts: FakeFronts,
    lamps: LampsNow,
    lights: facts::TrafficSignals,
    crowd: FakeCrowd,
    huts: FakeCrowd,
    orders: Vec<HerOrder>,
    trace: RunTrace,
}

impl Lent {
    fn new() -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let map = CityDraft::drawn(&lattice, &["....................", "...................."])
            .expect("letters it knows")
            .finish();
        let her = HerNow::standing(Vec2::new(300.0, 32.0), Vec2::new(1.0, 0.0));
        Self {
            on_the_street: HerOnTheStreet {
                ground: her.ground,
                going: Vec2::default(),
                crossings: Vec::new(),
                horn_seconds: 0.0,
            },
            her,
            lights: facts::TrafficSignals::new(&map),
            baby: ports::BabyNow::awake(),
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            ground: FakeCity::new(map),
            plans: FakePlans::default(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            view: SeenGround {
                picture: base::Rect::default(),
                margin: 0.0,
                covered: None,
            },
            ways: FakeWays::default(),
            chases: OrderedMap::new(),
            may_go_on: FakeMayGoOn::default(),
            legs: FakeLegs::default(),
            past_her: FakePastHer::default(),
            fronts: FakeFronts::default(),
            lamps: LampsNow::default(),
            crowd: FakeCrowd::default(),
            huts: FakeCrowd::default(),
            orders: Vec::new(),
            trace: RunTrace::new(),
        }
    }

    fn on(&mut self) -> GroundAndPlans<'_> {
        GroundAndPlans {
            ground: &mut self.ground,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut self.told,
        }
    }

    fn around<'a>(
        &'a mut self,
        id: EventId,
        others: &'a dyn LiveEvents,
        to_others: &'a mut Vec<(EventId, EventWord)>,
    ) -> AroundAnEvent<'a> {
        AroundAnEvent {
            lands: None,
            her: Some(&self.her),
            on_the_street: &self.on_the_street,
            baby: &self.baby,
            rows: &self.rows,
            on: GroundAndPlans {
                ground: &mut self.ground,
                ways: &self.ways,
                plans: &mut self.plans,
                moves: &mut self.moves,
                gates: &self.gates,
                told: &mut self.told,
            },
            others,
            to_others,
            view: &self.view,
            ways: &self.ways,
            chase: self.chases.get_or_insert_with(id, FakeWays::default),
            may_go_on: &self.may_go_on,
            legs: &self.legs,
            turns: &self.past_her,
            past_her: &self.past_her,
            fronts: &self.fronts,
            lamps: &self.lamps,
            placards_point_at: None,
            lights: &self.lights,
            passers_by: &mut self.crowd,
            huts: &mut self.huts,
            orders: &mut self.orders,
            trace: &mut self.trace,
        }
    }
}

#[test]
fn an_event_is_made_stepped_met_and_let_go_of_by_its_number_alone() {
    let mut lent = Lent::new();
    let row = lent.rows.by_id("dog_walker").expect("a row");
    let hut = facts::GateId(0);
    // Each goes along its route; the first says something to the second, pushes her and stands in a hut's line.
    let makes = FakeMakesEvents {
        speed: 60.0,
        dressed: |event| {
            event.pushes = Vec2::new(3.0, 0.0);
            event.in_the_line_of = Some(facts::GateId(0));
            if event.now.id.seat == 0 {
                let second = EventId {
                    seat: 1,
                    filling: 1,
                };
                event.says.push((second, EventWord::Retire));
                event.leaves = Some(Rc::clone(&event.now.row));
                event.ends_her_day_within = 1000.0;
            }
        },
    };
    let mut manager = Manager {
        live: Seats::default(),
        makes: Box::new(makes),
    };
    let from = Vec2::new(100.0, 16.0);
    let asked = Spawn {
        route: vec![from, from + Vec2::new(200.0, 0.0)],
        ..Spawn::at(&row, from, Vec2::new(1.0, 0.0))
    };
    let her = lent.her.clone();
    let first = manager.spawn(&asked, &her, &mut lent.on());
    let second = manager.spawn(&asked, &her, &mut lent.on());
    assert_eq!(LiveEvents::ids(&manager.live), [first, second]);
    let signals: Vec<&str> = lent.told.iter().map(Told::signal).collect();
    assert_eq!(signals, ["event_telegraphed"; 2]);

    manager.every_event(0.5, &mut lent);
    let now = |manager: &Manager, id| LiveEvents::now(&manager.live, id).cloned();
    assert_eq!(
        now(&manager, first).expect("it lives").place,
        from + Vec2::new(30.0, 0.0)
    );
    // The word was heard in the same step.
    assert_eq!(
        now(&manager, second).expect("it lives").phase,
        EventPhase::Leaving
    );

    manager.meet_her(&mut lent);
    assert_eq!(lent.orders, [HerOrder::Shove(Vec2::new(55.0, 0.0))]);
    assert_eq!(manager.hard_fails(&mut lent), Some(first));

    // It is taken away: its place in the line is given back, and what it leaves behind joins behind the second, by a
    // number of its own though it takes the free seat.
    lent.huts.lines.push((hut, InLine::Event(first)));
    if let Some(event) = manager.live.get_mut(first) {
        event.hear(&EventWord::TakeAway, Some(&her), &mut lent.on());
    }
    let mut huts = std::mem::take(&mut lent.huts);
    let mut chases = std::mem::take(&mut lent.chases);
    manager.repeats(&mut huts, &mut chases, &her, &mut lent.on());
    assert!(!chases.has(&first) && chases.has(&second));
    assert!(huts.lines.is_empty() && now(&manager, first).is_none());
    let ids = LiveEvents::ids(&manager.live);
    assert_eq!((ids.len(), ids[0]), (2, second));
    assert_eq!((ids[1].seat, ids[1].filling), (first.seat, 2));
}
