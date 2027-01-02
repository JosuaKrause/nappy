//! One whole step of a day as the root calls it, `ports::CITY_STEP` in full, for a step in which she touches the
//! resistance's task, a van that has stopped lets its men out, and a chaser catches her.
//! The fourth review of the contracts wrote it; what it asks is what matters, what it answers is no port, so nothing here
//! runs.
#![allow(
    dead_code,
    unused_variables,
    reason = "calls that have to compile, and no game"
)]
use base::*;
use facts::*;
use ports::*;
use rows::*;
use std::rc::Rc;

// ---- what the parts are, as the root holds them -------------------------------------------------------------------

/// The ground of now over the map, the day and the heaps.
struct Ground<'a> {
    map: &'a CityMap,
    today: &'a mut Today,
    heaps: &'a mut dyn Dressing,
    cars_leave: &'a mut Vec<Cell>,
}
impl WorldMap for Ground<'_> {
    fn blocked(&self) -> &BlockedLayer {
        self.today.blocked()
    }
    fn has_ground(&self) -> bool {
        true
    }
    fn day_record_version(&self) -> i64 {
        CityNow {
            map: self.map,
            today: self.today,
        }
        .day_record_version()
    }
    fn fixtures(&self) -> &CityFixtures {
        self.map.fixtures()
    }
    fn lattice(&self) -> Option<&StreetLattice> {
        Some(self.map.lattice())
    }
    fn grid(&self) -> &TileGrid {
        self.map.grid()
    }
    fn ground_rule(&self) -> &GroundRule {
        self.map.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        self.map.size_in_tiles()
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.map.is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        self.today.walk_tiles()
    }
    fn walkable_lut(&self) -> &[u8] {
        &Tile::WALKABLE
    }
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.map.ground_lets(tile, layers)
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.map.is_open_to_sight(x, y)
    }
}
impl HoldsGround for Ground<'_> {
    fn city(&self) -> Option<CityNow<'_>> {
        Some(CityNow {
            map: self.map,
            today: self.today,
        })
    }
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], lanes: Option<&ShutLanes>) {
        self.today
            .obstruct_body(owner, tiles, lanes.expect("streets"));
    }
    fn release(&mut self, owner: BodyOwner) {
        self.today.release_obstruction(owner)
    }
    fn recompute_calm(&mut self, blocks: &CityState) {
        self.today.recompute_calm(self.map, blocks)
    }
    fn make_way_for(&mut self, what: WhatComesToStand<'_>, plans: &dyn DaysPlans) {
        self.heaps.make_way_for(what, plans, self.today)
    }
    fn clear_of_cars(&mut self, tiles: &[Cell]) {
        self.cars_leave.extend_from_slice(tiles)
    }
}

/// `the-event-manager`: the live events, the sender, what called in, and the day's catch, in fields of their own.
pub struct Manager<H, S> {
    hands: H,
    sender: S,
    summons: Summons,
    struck_by: Option<EventId>,
    has_failed: bool,
}
struct Summons;
impl OwnsWarnings for Summons {
    fn comes(&mut self, _: &Warned, _: WarningId, _: &mut AroundHer<'_>) -> Comes {
        Comes::NotYet
    }
    fn search_again(&mut self, _: Owed, _: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, _: &Warned, _: WarningId, _: &mut AroundHer<'_>) {}
}

/// The boxes, reached through the manager's hands.
pub trait Boxes: EventsAtHand + ExcitementSources + SolidThings {
    fn live(&mut self) -> &mut Seats<Box<dyn LiveEvent>>;
    fn keep_her(&mut self, her: &HerNow);
}

/// `ParkCordon._walk_out()` and `ParkLeaver.walk()`: whoever got up is a step further, in the value they are drawn from,
/// turned with the old hold.
fn walk_out(seen: &mut ParkPersonSeen, to: Vec2) {
    seen.place_before = seen.place;
    seen.place = to;
    let covered = seen.place_before.distance_to(to);
    if covered > 0.01 {
        let went = (to - seen.place_before).normalized();
        let shown = eight_direction::nearest(seen.facing);
        seen.facing = eight_direction::way(eight_direction::update(shown, went, 0.0));
        seen.clock += covered;
        seen.doing = "walks";
    } else {
        seen.doing = "stands";
    }
}

/// `resistance`.
pub struct Resistance {
    contact: Option<(u32, Vec2, Option<EventId>)>,
    block: Cell,
    owes_a_pursuer: bool,
}
impl Resistance {
    fn tick(
        &mut self,
        delta: f64,
        around: &mut AroundHer<'_>,
        sender: &mut dyn SendsToHer,
        confirms: &mut dyn ConfirmsAWay,
        cordon: &mut dyn Cordon,
        folk: &mut dyn ParkFolk,
    ) {
        cordon.step(delta, around, folk);
        // `ResistanceDirector._she_can_be_sent_to()`: a contact stands where a way to it does
        if let Some((_, at, _)) = self.contact {
            let city = around.on.ground.city();
            let tile = city.map(|city| city.world_to_tile(at));
            if !tile.is_some_and(|tile| {
                confirms.a_way_stands(tile, WayOnFoot::AlongARoad, &mut |_| true, around)
            }) {
                self.contact = None;
            }
        }
        if sender.owed() == 0 {
            sender.ask(SendAsk::OweTheReturn, around);
        }
    }
    /// `ContactPoint._physics_process()`, from her place of now and from where the event it rides stood after the step before.
    fn touches(&self, her: &HerNow, events: &dyn LiveEvents) -> Option<u32> {
        let (step, at, rides) = self.contact?;
        let at = match rides {
            Some(id) => events.now(id)?.place,
            None => at,
        };
        (at.distance_to(her.place) <= 36.0).then_some(step)
    }
    /// `_on_contact_completed()`: the park is taken, its calm goes at once, and a pursuer is sent.
    fn done(
        &mut self,
        step: u32,
        around: &mut AroundHer<'_>,
        sender: &mut dyn SendsToHer,
        cordon: &mut dyn Cordon,
    ) {
        self.contact = None;
        around.on.told.push(Told::ResistanceStepCompleted(step));
        let (plans, shut) = {
            let city = around.on.ground.city().expect("a city");
            let shut = around.reach.shut().to_vec();
            cordon.go_up(city, self.block, &shut);
            (city.map.plans_by_block(), shut)
        };
        let day = 12;
        let went = around.run.attempt_spend_mut().block_arcs_mut().advance_now(
            plans,
            self.block,
            day,
            BlockPurpose::BoardedUp,
            BlockCause::Scheduled,
            around.trace,
        );
        if went {
            around
                .on
                .ground
                .recompute_calm(around.run.attempt_spend().block_arcs());
            around.fronts_do.push(FrontOrder::PresentBlock(self.block));
        }
        // the run and the ground are read again right after, by one who holds both
        let calm = around.run.has_joined_resistance() && around.on.ground.city().is_some();
        let guard = around.rows.by_id("robber_giving_chase").expect("a row");
        let id = around.warnings.put_up(Warned {
            logged_name: guard.id().to_owned(),
            row: guard,
            is_the_pelican: false,
            by: WarnedBy::Resistance,
            way: ComesBy::ItsOwners(1),
            place: around.her.place,
            her: around.her.place,
            along: None,
        });
        if calm {
            sender.ask(SendAsk::APursuer, around);
        }
        self.owes_a_pursuer = around.warnings.get(id).is_none();
    }
}
impl OwnsWarnings for Resistance {
    fn comes(&mut self, w: &Warned, _: WarningId, around: &mut AroundHer<'_>) -> Comes {
        // the second borrower: a warning of the resistance's, asked for in the manager's step, writes the run too
        around.run.resistance_mut();
        Comes::Came(vec![around.events.spawn(
            &mut around.on,
            &Spawn {
                was_warned: true,
                ..Spawn::at(&w.row, w.place, Vec2::default())
            },
        )])
    }
    fn search_again(&mut self, _: Owed, _: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, _: &Warned, _: WarningId, _: &mut AroundHer<'_>) {
        self.owes_a_pursuer = true
    }
}

/// The day's results and the day's parts.
pub struct Root<H, S> {
    her: Box<dyn HerPart>,
    her_now: HerNow,
    /// Where a recording has her and the camera in this step, `None` in a game that is played.
    recorded: Option<(HerPlaced, Vec2, f64)>,
    baby: Box<dyn BabyPart>,
    baby_now: BabyNow,
    day: Box<dyn DayPart>,
    manager: Manager<H, S>,
    resistance: Resistance,
    confirms: Box<dyn ConfirmsAWay>,
    cordon: Box<dyn Cordon>,
    folk: Box<dyn ParkFolk>,
    crowd: Box<dyn CrowdPart>,
    map: CityMap,
    today: Today,
    heaps: Box<dyn Dressing>,
    cars_leave: Vec<Cell>,
    run: RunState,
    rows: EventCatalogue,
    sizes: PictureSizes,
    routes: RouteTree,
    first: Option<TutorialRoute>,
    fires: FireStreets,
    view: SeenGround,
    crowd_view: CrowdView,
    ways: Box<dyn WayFinder>,
    chases: Chases,
    starts: Box<dyn WhereToStart>,
    past_her: Box<dyn PastHer>,
    turns: Box<dyn Turns>,
    street: Box<dyn GroundForRows>,
    builds: Box<dyn BuildsPlans>,
    legs: Box<dyn LaysLegs>,
    fronts: Box<dyn FrontsPart>,
    clock: Box<dyn WorkClock>,
    judge: Box<dyn PlaceJudge>,
    book: Box<dyn PlaceBook>,
    draw: Box<dyn DawnsDraw>,
    reach: Box<dyn DayReach>,
    plans: Box<dyn DaysPlans>,
    moves: Moves,
    gates: Gates,
    lights: TrafficSignals,
    huts: Box<dyn HutLines>,
    on_the_street: HerOnTheStreet,
    lamps: LampsNow,
    lands: Option<AllThatLands>,
    makes_bodies: Box<dyn MakesBodies>,
    slide: Box<dyn Slide>,
    warnings: WarningBoard,
    fronts_do: Vec<FrontOrder>,
    orders: Vec<HerOrder>,
    told: Vec<Told>,
    trace: RunTrace,
    placards: Option<Vec2>,
}
pub trait HerPart: TakesOrders + TakesHerPlace {
    fn step(
        &mut self,
        keys: HerKeys,
        slide: &dyn Slide,
        solid: &SolidNearHer,
        delta: f64,
    ) -> HerNow;
}
pub trait BabyPart {
    fn step(
        &mut self,
        her: &HerNow,
        ground: GroundForTheBaby,
        owners: &mut [&mut dyn ExcitementSources],
        world: &dyn WorldMap,
        told: &mut Vec<Told>,
        delta: f64,
    ) -> BabyNow;
}
pub trait DayPart {
    fn tick(&mut self, delta: f64, her: &HerNow, run: &mut RunState, told: &mut Vec<Told>);
    fn hears(&mut self, told: &[Told]) -> bool;
}
pub trait CrowdPart: Crowd + ExcitementSources + SolidThings {
    fn step(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: &HerNow,
        orders: &mut Vec<HerOrder>,
        told: &mut Vec<Told>,
        delta: f64,
    );
}
pub trait FrontsPart: Fronts {
    fn carry_out(&mut self, orders: &[FrontOrder], run: &RunState);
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

macro_rules! ground {
    ($r:ident) => {
        Ground {
            map: &$r.map,
            today: &mut $r.today,
            heaps: &mut *$r.heaps,
            cars_leave: &mut $r.cars_leave,
        }
    };
}
macro_rules! on {
    ($r:ident, $g:ident) => {
        GroundAndPlans {
            ground: &mut $g,
            ways: &*$r.ways,
            plans: &mut *$r.plans,
            moves: &mut $r.moves,
            gates: &$r.gates,
            told: &mut $r.told,
        }
    };
}
macro_rules! around_her {
    ($r:ident, $g:ident) => {
        AroundHer {
            her: &$r.her_now,
            rows: &$r.rows,
            sizes: &$r.sizes,
            routes: Some(&$r.routes),
            first_days_route: $r.first.as_ref(),
            fires: &$r.fires,
            run: &mut $r.run,
            view: &$r.view,
            passers_by: &*$r.crowd,
            ways: &*$r.ways,
            starts: &*$r.starts,
            ground: &*$r.street,
            builds: &*$r.builds,
            legs: &*$r.legs,
            fronts: &*$r.fronts,
            lands: $r.lands.as_ref(),
            lights: &$r.lights,
            clock: &*$r.clock,
            on: on!($r, $g),
            judge: &mut *$r.judge,
            book: &mut *$r.book,
            draw: &mut *$r.draw,
            reach: &mut *$r.reach,
            events: &mut $r.manager.hands,
            warnings: &mut $r.warnings,
            fronts_do: &mut $r.fronts_do,
            trace: &mut $r.trace,
        }
    };
}
macro_rules! an_event {
    ($r:ident, $g:ident, $id:ident, $others:ident, $words:ident) => {
        AroundAnEvent {
            her: Some(&$r.her_now),
            on_the_street: &$r.on_the_street,
            baby: &$r.baby_now,
            lands: $r.lands.as_ref(),
            rows: &$r.rows,
            on: on!($r, $g),
            others: $others,
            to_others: &mut $words,
            view: &$r.view,
            ways: &*$r.ways,
            chase: $r.chases.lend($id),
            may_go_on: &$r.manager.sender,
            legs: &*$r.legs,
            turns: &*$r.turns,
            past_her: &*$r.past_her,
            fronts: &*$r.fronts,
            lamps: &$r.lamps,
            placards_point_at: $r.placards.as_ref(),
            lights: &$r.lights,
            passers_by: &mut *$r.crowd,
            huts: &mut *$r.huts,
            orders: &mut $r.orders,
            trace: &mut $r.trace,
        }
    };
}

impl<H: Boxes, S: SendsToHer> Root<H, S> {
    fn cars_make_way(&mut self) {
        let tiles = std::mem::take(&mut self.cars_leave);
        if tiles.is_empty() {
            return;
        }
        let r = self;
        let mut around = AroundTheCrowd {
            city: CityNow {
                map: &r.map,
                today: &r.today,
            },
            lights: &mut r.lights,
            gates: &mut r.gates,
            moves: &mut r.moves,
            huts: &mut *r.huts,
            ways: &*r.ways,
            turns: &*r.turns,
            past_her: &*r.past_her,
            view: &r.crowd_view,
            focus: Some(&r.her_now.place),
            shot: None,
            lands: r.lands.as_ref(),
            makes: &*r.makes_bodies,
        };
        r.crowd.recycle_cars_on(&mut around, &tiles);
    }
    fn front_orders(&mut self) {
        let orders = std::mem::take(&mut self.fronts_do);
        self.fronts.carry_out(&orders, &self.run);
    }

    pub fn step(&mut self, keys: HerKeys, delta: f64) {
        let mut touched = None;
        let mut solid = SolidNearHer::new();
        let mut is_over = false;
        for part in CITY_STEP {
            if is_over && !part.still_runs_once_the_day_is_over(Pause::Still) {
                continue;
            }
            let r = &mut *self;
            match part {
                StepPart::Header => {}
                StepPart::Resistance => {
                    let mut ground = ground!(r);
                    // the sender stands in `around` as nobody, so it can be lent beside
                    r.resistance.tick(
                        delta,
                        &mut around_her!(r, ground),
                        &mut r.manager.sender,
                        &mut *r.confirms,
                        &mut *r.cordon,
                        &mut *r.folk,
                    );
                    // `EventsAhead._take_what_was_drawn()`: the poster crews drawn for her way are owed to her walk
                    for plan in r.confirms.take_what_her_walk_is_owed() {
                        let sender = &mut r.manager.sender;
                        sender.ask(SendAsk::OnHerWay(plan), &mut around_her!(r, ground));
                    }
                }
                StepPart::CarsMakeWay => r.cars_make_way(),
                StepPart::FrontOrders => r.front_orders(),
                StepPart::Day => r.day.tick(delta, &r.her_now, &mut r.run, &mut r.told),
                StepPart::SolidNearHer => {
                    solid.clear();
                    let near = Rect::at(
                        r.her_now.place - Vec2::new(64.0, 64.0),
                        Vec2::new(128.0, 128.0),
                    );
                    r.manager.hands.solid_within(near, &mut solid);
                    r.crowd.solid_within(near, &mut solid);
                }
                StepPart::Her => {
                    r.her_now = match &r.recorded {
                        Some((at, ..)) => {
                            let ground = ground!(r);
                            r.her.step_to(delta, &keys, &ground, at)
                        }
                        None => r.her.step(keys, &*r.slide, &solid, delta),
                    };
                }
                StepPart::Baby => {
                    let city = CityNow {
                        map: &r.map,
                        today: &r.today,
                    };
                    let quiet = GroundForTheBaby::ORDINARY;
                    let mut told = std::mem::take(&mut r.told);
                    let ground = ground!(r);
                    let owners: &mut [&mut dyn ExcitementSources] =
                        &mut [&mut r.manager.hands, &mut *r.crowd];
                    r.baby_now = r
                        .baby
                        .step(&r.her_now, quiet, owners, &ground, &mut told, delta);
                    r.told = told;
                    r.her_now.baby_is_awake = r.baby_now.state == BabyState::Awake;
                }
                StepPart::CameraPlace => {
                    if let Some((_, place, margin)) = r.recorded {
                        r.her.note_the_camera_at(place, margin);
                    }
                    r.view = SeenGround::around(r.her_now.place);
                }
                StepPart::Contact => touched = r.resistance.touches(&r.her_now, &r.manager.hands),
                StepPart::TaskDone => {
                    if let Some(step) = touched.take() {
                        let mut ground = ground!(r);
                        r.resistance.done(
                            step,
                            &mut around_her!(r, ground),
                            &mut r.manager.sender,
                            &mut *r.cordon,
                        );
                    }
                }
                StepPart::Posters => {}
                StepPart::Events => r.events(delta),
                StepPart::HerOrders | StepPart::CrowdsOrders => {
                    let orders = std::mem::take(&mut r.orders);
                    r.her_now = r.her.carry_out(&orders);
                }
                StepPart::CameraDrawnTo => {}
                StepPart::Crowd => {
                    let mut around = AroundTheCrowd {
                        city: CityNow {
                            map: &r.map,
                            today: &r.today,
                        },
                        lights: &mut r.lights,
                        gates: &mut r.gates,
                        moves: &mut r.moves,
                        huts: &mut *r.huts,
                        ways: &*r.ways,
                        turns: &*r.turns,
                        past_her: &*r.past_her,
                        view: &r.crowd_view,
                        focus: Some(&r.her_now.place),
                        shot: None,
                        lands: r.lands.as_ref(),
                        makes: &*r.makes_bodies,
                    };
                    r.crowd
                        .step(&mut around, &r.her_now, &mut r.orders, &mut r.told, delta);
                }
                StepPart::CarFreeStart
                | StepPart::LedByAScene
                | StepPart::BuildingClock
                | StepPart::Blackout
                | StepPart::Hints
                | StepPart::Scenes
                | StepPart::Observers => {}
                StepPart::ToldIsRead => r.told.clear(),
            }
            is_over |= part.may_end_the_day() && self.day.hears(&self.told);
        }
    }

    /// `EventManager._tick_the_events()`, part for part.
    fn events(&mut self, delta: f64) {
        for part in EVENTS_STEP {
            let r = &mut *self;
            let mut ground = ground!(r);
            match part {
                // what has gone takes its way with it
                EventsPart::Repeats => r
                    .chases
                    .drop_the_gone(LiveEvents::ids(r.manager.hands.live())),
                EventsPart::Broadcast
                | EventsPart::Stream
                | EventsPart::Summon
                | EventsPart::PelicansInView
                | EventsPart::ShotEvents
                | EventsPart::WarnHer => {}
                EventsPart::DrawWhatComesNear => r
                    .manager
                    .sender
                    .draw_what_comes_near(&mut around_her!(r, ground)),
                EventsPart::SiteWhatIsOnHerWay => r
                    .manager
                    .sender
                    .site_what_is_on_her_way(delta, &mut around_her!(r, ground)),
                EventsPart::PlaceWhatIsOwed => r
                    .manager
                    .sender
                    .place_what_is_owed(delta, &mut around_her!(r, ground)),
                EventsPart::Encounters => r
                    .manager
                    .sender
                    .watch_the_encounters(delta, &mut around_her!(r, ground)),
                EventsPart::SetOff => r
                    .manager
                    .sender
                    .watch_what_sets_off(&mut around_her!(r, ground)),
                EventsPart::Warnings => {
                    // the pursuer `done()` warned of in this very step runs down from here on
                    let mut around = around_her!(r, ground);
                    let (sender, resistance, summons) = (
                        &mut r.manager.sender,
                        &mut r.resistance,
                        &mut r.manager.summons,
                    );
                    run_the_warnings(delta, &mut around, &mut |by, asks| match by {
                        WarnedBy::Sender => asks(sender),
                        WarnedBy::Resistance => asks(resistance),
                        WarnedBy::Manager => asks(summons),
                    });
                }
                EventsPart::TellWhereSheIs => {
                    let strongest = r
                        .manager
                        .hands
                        .sources_at(&ground, r.her_now.place)
                        .last()
                        .map(|(id, _)| *id);
                    // what is made from here on knows this of her
                    r.manager.hands.keep_her(&r.her_now);
                    let live = r.manager.hands.live();
                    for id in LiveEvents::ids(live).to_vec() {
                        if let Some(e) = live.get_mut(id) {
                            e.mind_her(&r.her_now)
                        }
                    }
                    for id in LiveEvents::ids(r.manager.hands.live()).to_vec() {
                        let is_one = r
                            .manager
                            .hands
                            .now(id)
                            .is_some_and(|e| e.is.counted_as_one_barrier);
                        if let Some(e) = r.manager.hands.live().get_mut(id) {
                            e.be_outranked(is_one && strongest != Some(SourceId::Event(id)))
                        }
                    }
                }
                EventsPart::EveryEvent => {
                    for id in LiveEvents::ids(r.manager.hands.live()).to_vec() {
                        let mut words = Vec::new();
                        r.manager.hands.live().lend(id, |event, others| {
                            event.step(&mut an_event!(r, ground, id, others, words), delta)
                        });
                        for (to, word) in words {
                            r.manager
                                .hands
                                .tell(&mut on!(r, ground), Some(&r.her_now), to, word);
                        }
                    }
                }
                EventsPart::MeetHer => {
                    if r.her_now.is_held_at_a_door {
                        continue;
                    }
                    let mut push = Vec2::default();
                    for id in LiveEvents::ids(r.manager.hands.live()).to_vec() {
                        let mut words = Vec::new();
                        push += r
                            .manager
                            .hands
                            .live()
                            .lend(id, |event, others| {
                                event.meet_her(&mut an_event!(r, ground, id, others, words))
                            })
                            .unwrap_or_default();
                    }
                    if push != Vec2::default() {
                        r.orders.push(HerOrder::Shove(
                            push.normalized() * crowd_numbers::BUMP_SHOVE_SPEED,
                        ))
                    }
                }
                EventsPart::LetTheOfficersOut => {
                    let mut around = around_her!(r, ground);
                    let_the_officers_out(&mut around);
                    r.manager.sender.let_the_officers_out(&mut around);
                }
                EventsPart::Doors => {
                    r.her_now = r.her.carry_out(&[
                        HerOrder::TeleportTo(r.her_now.place),
                        HerOrder::ShowAfterInspection,
                        HerOrder::ReleaseCameraFocus,
                    ]);
                }
                EventsPart::HardFails => {
                    if r.manager.has_failed {
                        continue;
                    }
                    let ids = LiveEvents::ids(r.manager.hands.live()).to_vec();
                    let hit = ids.into_iter().find(|id| {
                        r.manager
                            .hands
                            .ends_her_day_at(*id, &ground, &*r.ways, &r.her_now)
                    });
                    let Some(id) = hit else { continue };
                    r.manager.has_failed = true;
                    r.manager.struck_by = Some(id);
                    r.manager.sender.caught_by(id, &mut around_her!(r, ground));
                    let now = r.manager.hands.now(id).expect("it stands").clone();
                    if let Some(e) = r.manager.hands.live().get_mut(id) {
                        e.charge_ends(ChargeEnd::Caught, &mut r.told)
                    }
                    if now.is.drawn_as_the_pelican {
                        r.told.push(Told::PelicanStruckHer(id, now.row.id()))
                    }
                    r.told.push(Told::HardFail(now.loss_name));
                }
            }
        }
    }
}

/// `EventsAhead.let_the_officers_out()`.
fn let_the_officers_out(around: &mut AroundHer<'_>) {
    for van in around.events.ids().to_vec() {
        let Some(it) = around.events.now(van) else {
            continue;
        };
        if it.vehicle.is_none() {
            continue;
        }
        let row: Rc<EventDef> = around.rows.by_id("policeman_giving_chase").expect("a row");
        around.events.tell(
            &mut around.on,
            Some(around.her),
            van,
            EventWord::LetsOutAs(Rc::clone(&row)),
        );
        let Some(it) = around.events.now(van).and_then(|e| e.vehicle.clone()) else {
            continue;
        };
        let asked = StartAsk {
            her: around.her.place,
            drawing: Rect::default(),
            mover: Some(mover_for(&row)),
            in_sight: true,
        };
        for places in it.doors.iter().take(it.officers_owed as usize) {
            let sight = Sight {
                world: &*around.on.ground,
                view: around.view,
            };
            let at = places
                .iter()
                .copied()
                .find(|at| {
                    around
                        .starts
                        .allows(sight, &[StartRule::OpenToIt], &asked, *at)
                })
                .or(places.last().copied())
                .expect("a door");
            let man = around
                .events
                .spawn(&mut around.on, &Spawn::at(&row, at, Vec2::new(0.0, 1.0)));
            around.events.tell(
                &mut around.on,
                Some(around.her),
                van,
                EventWord::LetOut(man),
            );
        }
        around.trace.note("ahead", format!("{} stops", row.id()));
    }
}

// ---- what the core of a live event needed beside the reviews' calls ------------------------------------------------

/// `EventInstance._sees_along()`, the doors of `VehicleDoor`, a hut's open door and the ground those behind a thing
/// have covered.
fn what_the_core_of_an_event_asks(
    row: &EventDef,
    seen: &EventSeen,
) -> (Mover, f64, bool, u32, f64, bool, f64) {
    let along = sees_along(row);
    let heading = Vec2::new(1.0, 0.0);
    let (stands, proud, faces, pictures, slides) = VehicleDoor::of(row.look().picture(), heading)
        .map_or((Vec2::ZERO, 0.0, false, 0, 0.0), |door| {
            (
                door.stands_at(9.0, 0, 2),
                door.stands_proud(),
                door.is_in_view(heading, Vec2::new(0.0, 1.0)),
                door.pictures(),
                door.through_after(),
            )
        });
    (
        along,
        stands.x() + proud,
        faces,
        pictures,
        slides,
        seen.is_its_door_open,
        seen.trail_covered,
    )
}

/// `EventInstance.walk_back_to()`: the man a vehicle let out is told of it with the place it stands at.
fn whose_man_he_is(man: EventId, van: EventId, around: &mut AroundHer<'_>) {
    let Some(at) = around.events.now(van).map(|van| van.place) else {
        return;
    };
    let word = EventWord::GotOutOf { vehicle: van, at };
    let crowd = CrowdAtHand {
        passers_by: around.passers_by,
        picture: around.view.picture(),
    };
    around
        .events
        .tell_in_the_crowd(&mut around.on, Some(around.her), &crowd, man, word);
}

/// `EventPlan.live()` as the resistance asks it: the stall of a plan is taken away where it is in the world.
fn takes_the_plans_event_away(plan: PlanId, around: &mut AroundHer<'_>) -> bool {
    let live = around.events.of_plan(plan);
    if let Some(id) = live {
        around
            .events
            .tell(&mut around.on, Some(around.her), id, EventWord::TakeAway);
    }
    live.is_some()
}

/// `RoadblockLook._roadblock_band_at()`: the row of barriers is drawn where it stands, not where its guard runs.
fn where_the_barriers_are_drawn(seen: &EventSeen) -> Vec2 {
    seen.body_place - seen.place
}
