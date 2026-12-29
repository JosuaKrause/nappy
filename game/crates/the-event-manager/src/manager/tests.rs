//! The manager on a drawn street, with events that write down what they are told, a sender that sends nothing and a mother
//! who is put where a door lets her out.

mod begun;
mod counted;
mod doored;
mod dressed;
mod kept;
mod lost;
mod old_game;
mod pasted;
mod shown;
mod solids;
mod stepped;
mod streamed;
mod summoned;

use super::{AroundTheEvents, EventManager, StreamsBy};
use base::crowd_numbers::BUMP_SHOVE_SPEED;
use base::{CitySizes, OrderedMap, Rect, RunTrace, StreetLattice, Vec2};
use facts::{
    CityDraft, CityNow, Corridor, EventId, EventPlan, FireStreets, FoundCorridor, Gates,
    GrownRoutes, Moves, PlanId, ReachabilityGrid, RouteTree, RunState, Today,
};
use ports::{
    Alert, AlertSource, BabyNow, DaysPlans, EventPhase, EventWord, EventsAtHand, ExcitementSources,
    FakeCity, FakeClock, FakeCrowd, FakeDawn, FakeFronts, FakeLegs, FakeMakesEvents, FakePastHer,
    FakePlaces, FakePlans, FakeReach, FakeSender, FakeStreet, FakeWays, HerNow, HerOnTheStreet,
    HerOrder, LampsNow, LiveEvents, SeenGround, Spawn, TakesOrders, Told,
};
use rows::{EventCatalogue, EventDef, PictureSizes};
use std::rc::Rc;

/// She is where the last order put her, and what was ordered is written down.
struct PutsHer<'a>(HerNow, &'a mut Vec<HerOrder>);

impl TakesOrders for PutsHer<'_> {
    fn carry_out(&mut self, orders: &[HerOrder]) -> HerNow {
        self.1.extend_from_slice(orders);
        for order in orders {
            if let HerOrder::TeleportTo(at) = order {
                self.0 = HerNow::standing(*at, self.0.facing);
                self.0.times_put_down += 1;
            }
        }
        self.0.clone()
    }
}

/// A camera that goes east from where it is, so many px a second.
#[derive(Clone, Copy, Debug)]
struct CameraAt {
    from: Vec2,
    pace: f64,
    now: f64,
}

impl ports::CameraWay for CameraAt {
    fn now(&self) -> f64 {
        self.now
    }
    fn point_at(&self, moment: f64) -> Vec2 {
        self.from + EAST * (moment * self.pace)
    }
    fn ends_at(&self) -> f64 {
        f64::INFINITY
    }
    fn lets_a_car_drive(&self, _: Vec2, _: Vec2, _: f64, _: f64) -> bool {
        true
    }
    fn kept(&self) -> Box<dyn ports::CameraWay> {
        Box::new(*self)
    }
}

/// A street of 80 by 5 tiles, its sidewalk in the second row, and all the manager asks.
struct Street {
    manager: EventManager,
    sender: FakeSender,
    her: HerNow,
    she_is_here: bool,
    ground: FakeCity,
    plans: FakePlans,
    told: Vec<Told>,
    orders: Vec<HerOrder>,
    rows: EventCatalogue,
    sizes: PictureSizes,
    routes: RouteTree,
    run: RunState,
    view: SeenGround,
    moves: Moves,
    trace: RunTrace,
    lights: facts::TrafficSignals,
    dawn: FakeStreet,
    ways: FakeWays,
    fronts: FakeFronts,
    draw: FakeDawn,
    camera: Option<CameraAt>,
    /// Who else owns warnings, and the lines at the huts.
    resistance: FakeSender,
    huts: FakeCrowd,
    sends_on_her_way: bool,
    /// What a door had carried out on her at once.
    carried: Vec<HerOrder>,
    /// What a look at the clock costs, so that a step's time for work ahead runs out.
    a_look_takes: i64,
}

impl Street {
    fn new(dressed: fn(&mut ports::FakeLiveEvent)) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let line = ".".repeat(80);
        let drawn = [&*line, &*line, &*line, &*line, &*line];
        let map = CityDraft::drawn(&lattice, &drawn)
            .expect("letters it knows")
            .finish();
        let today = Today::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let grid = Rc::new(ReachabilityGrid::build(city, None));
        let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), &map);
        let grown = GrownRoutes {
            branches: Vec::new(),
            parents: OrderedMap::new(),
            branches_of_node: OrderedMap::new(),
            home_nodes: Vec::new(),
            home_street: None,
            streets: Vec::new(),
            adopted: Vec::new(),
            end_tiles: base::OrderedSet::new(),
        };
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let her = HerNow::standing(Vec2::new(48.0, 48.0), Vec2::new(1.0, 0.0));
        let makes = FakeMakesEvents {
            speed: 0.0,
            dressed,
        };
        Self {
            manager: EventManager::new(
                Box::new(makes),
                || Box::new(FakeWays::default()),
                rows.charger_timing().warning(),
                rows.door_guard(),
            ),
            sender: FakeSender::default(),
            her,
            she_is_here: true,
            routes: RouteTree::grown(grown, grid, corridor, &map),
            lights: facts::TrafficSignals::new(&map),
            ground: FakeCity::new(map),
            plans: FakePlans::default(),
            told: Vec::new(),
            orders: Vec::new(),
            rows,
            sizes: PictureSizes::default(),
            run: RunState::new(),
            view: SeenGround {
                picture: Rect::at(Vec2::new(-300.0, -200.0), Vec2::new(600.0, 400.0)),
                margin: 0.0,
                covered: None,
            },
            moves: Moves::default(),
            trace: RunTrace::new(),
            dawn: FakeStreet::default(),
            ways: FakeWays::default(),
            fronts: FakeFronts::default(),
            draw: FakeDawn::default(),
            camera: None,
            resistance: FakeSender::default(),
            huts: FakeCrowd::default(),
            sends_on_her_way: true,
            carried: Vec::new(),
            a_look_takes: 0,
        }
    }

    fn her_at(&mut self, place: Vec2) {
        let times_put_down = self.her.times_put_down;
        self.her = HerNow::standing(place, self.her.facing);
        self.her.times_put_down = times_put_down;
    }

    fn row(&self, id: &str) -> Rc<EventDef> {
        self.rows.by_id(id).expect("a row of the catalogue")
    }

    fn a_row_that_ends_the_day(&self) -> Rc<EventDef> {
        let mut rows = self.rows.all().iter();
        let row = rows.find(|row| row.ends_the_day() && !row.drives() && !row.pursues());
        Rc::clone(row.expect("a row of the catalogue"))
    }

    fn lay(&mut self, id: &str, at: Vec2) -> PlanId {
        let plan = EventPlan::as_it_stands(&self.row(id), at, Vec2::new(1.0, 0.0));
        self.plans.add(plan)
    }

    fn spawn(&mut self, id: &str, at: Vec2) -> EventId {
        let asked = Spawn::at(&self.row(id), at, Vec2::new(1.0, 0.0));
        self.spawn_row(&asked)
    }

    fn spawn_row(&mut self, asked: &Spawn) -> EventId {
        self.with(|manager, around| manager.living_mut().spawn(&mut around.on(), asked))
    }

    fn tell(&mut self, id: EventId, word: EventWord) {
        self.with(|manager, around| manager.living_mut().tell(&mut around.on(), None, id, word));
    }

    fn step(&mut self, delta: f64) {
        let mut sender = std::mem::take(&mut self.sender);
        let mut resistance = std::mem::take(&mut self.resistance);
        self.with(|manager, around| manager.step(delta, &mut sender, &mut resistance, around));
        self.sender = sender;
        self.resistance = resistance;
    }

    fn with<R>(
        &mut self,
        call: impl FnOnce(&mut EventManager, &mut AroundTheEvents<'_>) -> R,
    ) -> R {
        let (legs, past_her) = (FakeLegs::default(), FakePastHer::default());
        let clock = FakeClock {
            a_look_takes: self.a_look_takes,
            ..FakeClock::default()
        };
        let (mut judge, mut book) = (FakePlaces::default(), FakePlaces::default());
        let mut reach = FakeReach::default();
        let mut crowd = FakeCrowd::default();
        let on_the_street = HerOnTheStreet {
            ground: self.her.ground,
            going: Vec2::ZERO,
            crossings: Vec::new(),
            horn_seconds: 0.0,
        };
        let mut around = AroundTheEvents {
            lets_her_out: &mut PutsHer(self.her.clone(), &mut self.carried),
            her: &mut self.her,
            she_is_here: &self.she_is_here,
            sends_on_her_way: &self.sends_on_her_way,
            on_the_street: &on_the_street,
            baby: &BabyNow::awake(),
            rows: &self.rows,
            sizes: &self.sizes,
            routes: Some(&self.routes),
            first_days_route: None,
            fires: &FireStreets::default(),
            run: &mut self.run,
            view: &self.view,
            ways: &self.ways,
            starts: &self.ways,
            ground_for_rows: &self.dawn,
            builds: &self.dawn,
            legs: &legs,
            turns: &past_her,
            past_her: &past_her,
            fronts: &self.fronts,
            lamps: &LampsNow::default(),
            placards_point_at: None,
            lands: None,
            lights: &self.lights,
            clock: &clock,
            shot: self.camera.as_ref().map(|at| at as &dyn ports::CameraWay),
            ground: &mut self.ground,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &Gates::default(),
            told: &mut self.told,
            judge: &mut judge,
            book: &mut book,
            draw: &mut self.draw,
            reach: &mut reach,
            fronts_do: &mut Vec::new(),
            passers_by: &mut crowd,
            huts: &mut self.huts,
            orders: &mut self.orders,
            trace: &mut self.trace,
        };
        call(&mut self.manager, &mut around)
    }
}

const EAST: Vec2 = Vec2 { x: 1.0, y: 0.0 };

/// A day's routes of which one runs through `tile`.
fn routes_through(street: &Street, tile: base::Cell) -> RouteTree {
    routes_through_all(street, &[tile])
}

/// A day's routes that run through each of `tiles`.
fn routes_through_all(street: &Street, tiles: &[base::Cell]) -> RouteTree {
    let map = &street.ground.map;
    let city = CityNow {
        map,
        today: &street.ground.today,
    };
    let grid = Rc::new(ReachabilityGrid::build(city, None));
    let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), map);
    let mut branches_of_node = OrderedMap::new();
    for tile in tiles {
        branches_of_node.insert(grid.node_at(*tile), Vec::new());
    }
    let grown = GrownRoutes {
        branches: Vec::new(),
        parents: OrderedMap::new(),
        branches_of_node,
        home_nodes: Vec::new(),
        home_street: None,
        streets: Vec::new(),
        adopted: Vec::new(),
        end_tiles: base::OrderedSet::new(),
    };
    RouteTree::grown(grown, grid, corridor, map)
}

#[test]
fn a_plan_comes_near_her_and_keeps_what_it_was_in_the_middle_of_while_she_is_far() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("dog_walker", Vec2::new(1000.0, 48.0));
    street.her_at(Vec2::new(90.0, 48.0));
    street.step(0.5);
    assert_eq!(street.manager.living().of_plan(plan), None, "910 px off");
    street.her_at(Vec2::new(100.0, 48.0));
    street.step(0.5);
    let first = street.manager.living().of_plan(plan).expect("900 px off");
    street.her_at(Vec2::new(2160.0, 48.0));
    street.step(0.5);
    assert_eq!(
        street.manager.living().of_plan(plan),
        Some(first),
        "1160 px off"
    );
    street.her_at(Vec2::new(2161.0, 48.0));
    street.step(0.5);
    assert_eq!(street.manager.living().of_plan(plan), None);
    assert!(LiveEvents::ids(street.manager.living()).is_empty());
    assert_eq!(street.plans.today(plan).saved().age(), 1.0);
    street.her_at(Vec2::new(1000.0, 48.0));
    street.step(0.0);
    let again = street.manager.living().of_plan(plan).expect("it is back");
    assert_ne!(again, first, "a number of its own");
    assert_eq!(
        street.manager.living().now(again).expect("it lives").age,
        1.0
    );
}

#[test]
fn what_is_over_is_spent_and_its_successor_joins_behind_all_others() {
    let mut street = Street::new(dressed::the_first_leaves_one);
    let plan = street.lay("dog_walker", Vec2::new(200.0, 48.0));
    let other = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.step(0.1);
    let first = street.manager.living().of_plan(plan).expect("it is near");
    street.tell(first, EventWord::TakeAway);
    street.step(0.1);
    let ids = LiveEvents::ids(street.manager.living()).to_vec();
    assert_eq!((ids.len(), ids[0]), (2, other));
    assert!(ids[1] != first && street.plans.today(plan).is_spent());
    street.step(0.1);
    assert_eq!(
        street.manager.living().of_plan(plan),
        None,
        "it starts no more"
    );
}

#[test]
fn one_on_its_way_out_as_she_leaves_it_behind_does_not_stand_there_again() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("dog_walker", Vec2::new(200.0, 48.0));
    street.step(0.1);
    let id = street.manager.living().of_plan(plan).expect("it is near");
    street.tell(id, EventWord::Retire);
    street.her_at(Vec2::new(4000.0, 48.0));
    street.step(0.1);
    assert!(street.plans.today(plan).is_spent());
}

#[test]
fn the_whole_day_is_there_at_once_where_she_does_not_walk_about() {
    let mut street = Street::new(dressed::nothing);
    street.manager.living_mut().stream_by(StreamsBy::AllAtOnce);
    let plan = street.lay("dog_walker", Vec2::new(2500.0, 48.0));
    street.step(0.1);
    assert!(street.manager.living().of_plan(plan).is_some());
}

#[test]
fn every_mast_speaks_on_the_days_own_clock() {
    let mut street = Street::new(dressed::nothing);
    street.step(2.5);
    let at = Vec2::new(200.0, 48.0);
    let row = street.rows.mast().expect("a row of the catalogue");
    let mut plan = EventPlan::as_it_stands(&row, at, EAST);
    plan.stand_as_a_mast("mast");
    let id = street.plans.add(plan);
    street.step(0.5);
    let mast = street.manager.living().of_plan(id).expect("it is near");
    // Three seconds of the day as it comes, and the step it takes then.
    assert_eq!(
        street.manager.living().now(mast).expect("it lives").age,
        3.5
    );
}

#[test]
fn a_word_is_heard_in_the_step_it_is_said_by_whoever_steps_after() {
    let mut street = Street::new(dressed::the_first_calls_the_second_off);
    street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let second = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.step(0.1);
    let phase = street.manager.living().now(second).expect("it lives").phase;
    assert_eq!(phase, EventPhase::Leaving);
}

/// Who speaks to one before the events look in a step has her where she has walked to; it goes by where they saw her.
#[test]
fn a_word_comes_with_her_as_the_events_were_last_told_of_her() {
    let mut street = Street::new(|_| {});
    let id = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    let seen_at = Vec2::new(100.0, 48.0);
    street.her_at(seen_at);
    street.step(0.1);
    let walked_on = HerNow::standing(Vec2::new(108.0, 48.0), EAST);
    let word = EventWord::LeaveForACompletedTask;
    street.with(|manager, around| {
        let living = manager.living_mut();
        living.tell(&mut around.on(), Some(&walked_on), id, word);
    });
    let now = street.manager.living().now(id).expect("it lives");
    assert_eq!(now.ways, [seen_at]);
}

#[test]
fn two_who_push_her_shove_her_no_harder_than_one() {
    let mut street = Street::new(dressed::pushes_east);
    street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.step(0.1);
    assert_eq!(street.orders, [HerOrder::Shove(EAST * BUMP_SHOVE_SPEED)]);
}

#[test]
fn the_first_whose_reach_ends_her_day_ends_it_once() {
    let mut street = Street::new(dressed::ends_her_day_everywhere);
    let first = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.step(0.1);
    street.step(0.1);
    let fails = |told: &[Told]| {
        let fail = |one: &&Told| matches!(one, Told::HardFail(_));
        told.iter().filter(fail).count()
    };
    assert_eq!(fails(&street.told), 1);
    assert_eq!(street.sender.caught_by, [first]);
    assert_eq!(street.manager.struck_by().map(|(id, _)| id), Some(first));
}

#[test]
fn behind_the_title_the_events_go_on_and_nobody_minds_her() {
    let mut street = Street::new(dressed::ends_her_day_everywhere);
    let id = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.she_is_here = false;
    street.step(0.5);
    let now = street.manager.living().now(id).expect("it lives");
    assert_eq!(now.age, 0.5);
    assert_eq!(street.sender.steps, 0, "nothing is sent to her");
    assert!(street.manager.struck_by().is_none() && street.orders.is_empty());
}

#[test]
fn of_the_barriers_that_count_as_one_the_strongest_alone_charges_and_stands_last() {
    let mut street = Street::new(dressed::barriers_that_give_their_place);
    let weak = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let strong = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    let apart = street.spawn("dog_walker", Vec2::new(100.0, 48.0));
    street.step(0.1);
    let living = street.manager.living();
    let gives = living.sources_at(&street.ground, Vec2::ZERO);
    let event = ports::SourceId::Event;
    assert_eq!(gives, [(event(apart), 100.0), (event(strong), 300.0)]);
    assert!(living.is_outranked(event(weak)));
    assert!(!living.is_outranked(event(strong)) && !living.is_outranked(event(apart)));
}

#[test]
fn a_hut_takes_her_in_holds_her_and_lets_her_out_on_the_far_side_at_once() {
    let mut street = Street::new(dressed::a_hut);
    street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.her_at(Vec2::new(270.0, 50.0));
    street.step(0.1);
    let place = Vec2::new(300.0, 48.0);
    assert_eq!(
        street.orders,
        [
            HerOrder::HideForInspection,
            HerOrder::FocusCameraOn(place),
            HerOrder::Detain(2.0)
        ]
    );
    street.orders.clear();
    // Nothing but its toll reaches her inside, and nobody shoves her.
    assert!(street.manager.living().holds_her_alone(street.her.place));
    street.step(0.1);
    assert!(street.her.is_held_at_a_door && street.orders.is_empty());
    // The two seconds of its hold.
    street.step(2.0);
    // Its own 20 px, hers and the margin past its middle, as far across as she went in.
    let clear = 20.0 + base::tuning::PLAYER_BODY_RADIUS + 8.0;
    let far = 30.0_f64.max(clear);
    assert_eq!(street.her.place, Vec2::new(300.0 + far, 50.0));
    let crossed = |one: &Told| {
        matches!(
            one,
            Told::DoorCrossed {
                inspected: true,
                ..
            }
        )
    };
    assert!(street.told.iter().any(crossed));
    // She stands in its reach still and is not taken in again until she has once left it.
    street.step(0.1);
    assert!(street.orders.is_empty());
    street.her_at(Vec2::new(400.0, 48.0));
    street.step(0.1);
    street.her_at(Vec2::new(330.0, 48.0));
    street.step(0.1);
    assert!(street.orders.contains(&HerOrder::HideForInspection));
}

#[test]
fn walking_through_beside_a_hut_warns_her_and_a_guard_comes_unless_she_goes_back() {
    let through = |goes_back: bool| {
        let mut street = Street::new(dressed::a_boom_and_a_hut);
        street.spawn("dog_walker", Vec2::new(300.0, 48.0));
        street.spawn("dog_walker", Vec2::new(300.0, 112.0));
        street.her_at(Vec2::new(290.0, 48.0));
        street.step(0.1);
        street.her_at(Vec2::new(310.0, 48.0));
        street.step(0.1);
        if goes_back {
            street.her_at(Vec2::new(290.0, 48.0));
        }
        // The charger's warning, and a step.
        for _ in 0..(street.rows.charger_timing().warning() / 0.1) as usize + 2 {
            street.step(0.1);
        }
        let crossed = |one: &&Told| matches!(one, Told::DoorCrossed { .. });
        let told = street.told.iter().filter(crossed).count();
        (LiveEvents::ids(street.manager.living()).len(), told)
    };
    assert_eq!(through(true), (2, 0));
    assert_eq!(through(false), (3, 1));
}

#[test]
fn only_what_ends_the_day_raises_the_mark_over_her() {
    let mut street = Street::new(dressed::nothing);
    street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.step(0.1);
    assert!(street.orders.is_empty());
    let row = street.a_row_that_ends_the_day();
    let at = street.her.place;
    street.spawn_row(&Spawn::at(&row, at, EAST));
    street.step(0.1);
    let level = Alert::Now;
    assert_eq!(
        street.orders,
        [HerOrder::Warn(level, 0.35, AlertSource::Events)]
    );
}

/// The day's loss picks its line by the row, and the cause the log and the counts name is the pelican.
#[test]
fn a_loss_is_told_by_its_row_and_named_as_what_struck_her() {
    let mut street = Street::new(dressed::a_pelican_that_strikes);
    let id = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.step(0.1);
    assert!(
        street
            .told
            .contains(&Told::HardFail("dog_walker".to_owned()))
    );
    assert_eq!(street.manager.struck_by(), Some((id, "pelican")));
    assert_eq!(street.manager.behind_the_loss("pelican"), Some(id));
}

/// The man after a passer-by looks at them as he is put down only where the word comes with the crowd.
#[test]
fn a_man_let_out_is_told_with_the_crowd_lent_where_the_word_is_said_in_it() {
    let mut street = Street::new(dressed::nothing);
    for in_the_crowd in [false, true] {
        let vehicle = street.spawn("abduction", Vec2::new(200.0, 48.0));
        let man = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
        let word = EventWord::LetOut(man);
        if in_the_crowd {
            street.with(|manager, around| {
                let nobody = FakeCrowd::default();
                let crowd = ports::CrowdAtHand {
                    passers_by: &nobody,
                    picture: Rect::default(),
                };
                let living = manager.living_mut();
                living.tell_in_the_crowd(&mut around.on(), None, &crowd, vehicle, word);
            });
        } else {
            street.tell(vehicle, word);
        }
        let now = street.manager.living().now(man).expect("it lives");
        assert_eq!(now.is.after_a_passer_by, in_the_crowd);
        // He walks back to where his vehicle stands, not to where he does.
        assert_eq!(now.ways, [Vec2::new(200.0, 48.0)]);
    }
}

#[test]
fn one_a_recipe_holds_by_hand_takes_no_step_of_its_own() {
    let mut street = Street::new(dressed::nothing);
    let held = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let free = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.tell(held, EventWord::HoldByHand);
    street.step(0.5);
    let age = |id| street.manager.living().now(id).expect("it lives").age;
    assert_eq!((age(held), age(free)), (0.0, 0.5));
}
