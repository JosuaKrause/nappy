//! **The escape city's explosion, which comes all at once, goes off ahead of her however far her view leads her, and
//! never while its crater would be in her sight.** Its badge is the whole of its notice.
//!
//! The old cases are three of `tests/test_set_off_watch.gd`, the ones that need her real camera and the real question of
//! what is out of her sight. **Not through `Play`**: the escape's city is not on the new page, so the director's watch of
//! what a place sets off is driven here by hand with her real camera (`her`), the real siting (`finding-the-way`), the
//! game's rows and picture sizes and the fakes of `ports` for all else. The other cases of the old suite are held in
//! `the-event-manager`.

use crate::rig;
use base::{CitySizes, OrderedMap, OrderedSet, RunTrace, StreetLattice, Vec2, tuning};
use facts::map::world_map::OpenGround;
use facts::{
    CityDraft, CityNow, Corridor, EventPlan, FireStreets, FoundCorridor, Gates, GrownRoutes, Moves,
    PlanId, ReachabilityGrid, RouteTree, RunState, SitingRegion, Today,
};
use finding_the_way::SpawnSiting;
use her::{Her, HerMakeup};
use ports::{
    AroundHer, DaysPlans as _, FakeCity, FakeClock, FakeCrowd, FakeDawn, FakeEvents, FakeFronts,
    FakeLegs, FakePlaces, FakePlans, FakeReach, FakeStreet, FakeWays, GroundAndPlans, HerFigure,
    HerKeys, HerNow, HerOrder, InView, SeenGround, SendsToHer as _, TakesOrders as _, Told,
    WarningBoard,
};
use rows::{EventCatalogue, PictureSizes};
use slide::BodySlide;
use std::rc::Rc;
use the_event_manager::Director;

const ROW: &str = "finale_explosion";
/// Where it stands.
const START: (f64, f64) = (2000.0, 2000.0);
/// At least as far, in px, as the middle of a street's further lane lies from the far edge of the sidewalk across from it.
const STREET_WIDTH: f64 = 192.0;
/// Further from it than any place sets a row off.
const FURTHEST: f64 = 1500.0;
/// The rig's tick, a physics tick of the old suite's.
const TICK: f64 = 1.0 / 60.0;
/// How long she walks before the watch begins, so that her view leads her as far as it will.
const BEFORE: f64 = 12.0;

fn start() -> Vec2 {
    Vec2::new(START.0, START.1)
}

/// The director over one plan a place sets off, with all it is lent.
struct Watch {
    her: HerNow,
    rows: EventCatalogue,
    sizes: Rc<PictureSizes>,
    routes: RouteTree,
    fires: FireStreets,
    run: RunState,
    view: SeenGround,
    crowd: FakeCrowd,
    ways: FakeWays,
    siting: SpawnSiting,
    dawn: FakeStreet,
    legs: FakeLegs,
    fronts: FakeFronts,
    lights: facts::TrafficSignals,
    clock: FakeClock,
    ground: FakeCity,
    plans: FakePlans,
    judge: FakePlaces,
    book: FakePlaces,
    draw: FakeDawn,
    reach: FakeReach,
    events: FakeEvents,
    warnings: WarningBoard,
    fronts_do: Vec<ports::FrontOrder>,
    moves: Moves,
    gates: Gates,
    told: Vec<Told>,
    trace: RunTrace,
    director: Director,
    plan: PlanId,
}

fn sizes() -> Rc<PictureSizes> {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let file = std::fs::read_to_string(file).expect("the bake's own file");
    let file = base::Json::parse(&file).expect("the bake's own file");
    Rc::new(PictureSizes::read(&file).expect("the bake's own file"))
}

impl Watch {
    fn new() -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let row = ".".repeat(80);
        let drawn = vec![row.as_str(); 60];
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
            end_tiles: OrderedSet::new(),
        };
        let routes = RouteTree::grown(grown, grid, corridor, &map);
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let row = rows.by_id(ROW).expect("the explosion");
        let mut plans = FakePlans::default();
        let plan = plans.add(EventPlan::new(&row, start(), &[]));
        let mut events = FakeEvents::default();
        events.may_set_off.push(plan);
        Self {
            her: HerNow::standing(start(), Vec2::DOWN),
            rows,
            sizes: sizes(),
            routes,
            fires: FireStreets::default(),
            run: RunState::new(),
            view: SeenGround::around(start()),
            crowd: FakeCrowd::default(),
            ways: FakeWays::default(),
            siting: SpawnSiting::new(SitingRegion::default()),
            dawn: FakeStreet::default(),
            legs: FakeLegs::default(),
            fronts: FakeFronts::default(),
            lights: facts::TrafficSignals::new(&map),
            clock: FakeClock::default(),
            ground: FakeCity::new(map),
            plans,
            judge: FakePlaces::default(),
            book: FakePlaces::default(),
            draw: FakeDawn::default(),
            reach: FakeReach::default(),
            events,
            warnings: WarningBoard::default(),
            fronts_do: Vec::new(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            trace: RunTrace::new(),
            director: Director::default(),
            plan,
        }
    }

    /// One tick with her at `her` seeing `view`: the director watches what a place sets off, and the warnings run.
    fn tick(&mut self, her: Vec2, view: SeenGround, delta: f64) {
        self.her = HerNow::standing(her, Vec2::DOWN);
        self.view = view;
        let mut around = AroundHer {
            lands: None,
            her: &self.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: Some(&self.routes),
            first_days_route: None,
            fires: &self.fires,
            run: &mut self.run,
            view: &self.view,
            passers_by: &self.crowd,
            ways: &self.ways,
            starts: &self.siting,
            ground: &self.dawn,
            builds: &self.dawn,
            legs: &self.legs,
            fronts: &self.fronts,
            lights: &self.lights,
            clock: &self.clock,
            on: GroundAndPlans {
                ground: &mut self.ground,
                ways: &self.ways,
                plans: &mut self.plans,
                moves: &mut self.moves,
                gates: &self.gates,
                told: &mut self.told,
            },
            judge: &mut self.judge,
            book: &mut self.book,
            draw: &mut self.draw,
            reach: &mut self.reach,
            events: &mut self.events,
            warnings: &mut self.warnings,
            fronts_do: &mut self.fronts_do,
            trace: &mut self.trace,
        };
        let director = &mut self.director;
        director.watch_what_sets_off(&mut around);
        ports::run_the_warnings(delta, &mut around, &mut |_, asks| asks(director));
    }

    /// A tick with her camera over her, not led.
    fn stands(&mut self, her: Vec2, delta: f64) {
        self.tick(her, SeenGround::around(her), delta);
    }

    fn has_a_badge(&self) -> bool {
        !self.warnings.badges().is_empty()
    }

    fn has_gone_off(&self) -> bool {
        self.events.streamed == [(self.plan, true)]
    }

    fn warned_for(&self) -> f64 {
        self.rows.by_id(ROW).expect("the explosion").warned_for()
    }

    /// How far from it she is set down, out from it along `way`, when its badge first goes up.
    fn comes_within(mut self, way: Vec2) -> f64 {
        let mut off = FURTHEST;
        while off > 0.0 && !self.has_a_badge() {
            off -= 5.0;
            self.stands(start() + way * off, 0.0);
        }
        off
    }
}

/// Her, walked by her own keys, whose camera's lead grows by up to `grows` px.
fn mother(from: Vec2, facing: Vec2, grows: Vec2) -> Her {
    let makeup = HerMakeup {
        figure: HerFigure {
            is_the_father: false,
            is_carrying: true,
        },
        step_rate: Vec2::new(1.0, 1.0),
        lead_grows: grows,
    };
    let mut her = Her::new(makeup, from, facing);
    her.carry_out(&[HerOrder::ResetAt(from, facing)]);
    her
}

/// How far ahead of her it goes off as she goes `way` at it, running if `runs`, her view led by her own camera, along the
/// sidewalk furthest from the lane it lies in; 0 where she comes to it first.
fn goes_off_at(way: Vec2, runs: bool, part: f64, grows: Vec2) -> f64 {
    let mut watch = Watch::new();
    let speed = if runs {
        tuning::RUN_SPEED
    } else {
        tuning::WALK_SPEED
    };
    let aside = way.orthogonal() * STREET_WIDTH;
    let from = start() - way * (FURTHEST + speed * BEFORE - part * speed * TICK) + aside;
    let ground = OpenGround::new(base::GroundRule::shipped());
    let mut her = mother(from, way, grows);
    let keys = HerKeys { way, runs };
    loop {
        her.step(TICK, &keys, &ground, &BodySlide, &Vec::new());
        her.note_the_camera();
        let at = her.now().place;
        her.end_the_step();
        let ahead = (start() + aside - at).dot(way);
        if ahead <= 0.0 {
            return 0.0;
        }
        if ahead > FURTHEST {
            continue;
        }
        watch.tick(at, her.camera().view(None), TICK);
        if watch.has_gone_off() {
            return ahead;
        }
    }
}

/// Without `OLD_SWEEPS=all` the longest lead a run may ask for alone, from one start each way and pace.
#[test]
fn it_goes_off_ahead_of_her_however_far_her_view_leads() {
    let heard = rows::event_catalogue::FINALE_EXPLOSION_HEARD_WITHIN;
    let is_whole = rig::is_the_large_set_asked_for();
    let reaches: &[f64] = if is_whole {
        &[
            0.0,
            tuning::CAMERA_LEAD_GROWS_ACROSS,
            tuning::CAMERA_LEAD_GROWS_ACROSS_MOST,
        ]
    } else {
        &[tuning::CAMERA_LEAD_GROWS_ACROSS_MOST]
    };
    // From one start to the next the step she crosses its distance on falls at another part of a step.
    let parts: &[f64] = if is_whole {
        &[0.0, 0.25, 0.5, 0.75]
    } else {
        &[0.0]
    };
    let mut failed = Vec::new();
    for &reach in reaches {
        let grows = if reach > 0.0 {
            Vec2::new(reach, tuning::CAMERA_LEAD_GROWS_DOWN)
        } else {
            Vec2::ZERO
        };
        for way in [Vec2::RIGHT, Vec2::UP, Vec2::DOWN] {
            for runs in [false, true] {
                for &part in parts {
                    let went_off_at = goes_off_at(way, runs, part, grows);
                    if went_off_at <= heard {
                        failed.push(format!(
                            "at {reach}, going {way:?}, running {runs}: {went_off_at:.0} px"
                        ));
                    }
                }
            }
        }
    }
    assert!(
        failed.is_empty(),
        "it goes off farther than {heard} px ahead of her: {failed:?}"
    );
}

#[test]
fn it_waits_while_its_crater_would_be_in_sight() {
    let mut watch = Watch::new();
    let row = watch.rows.by_id(ROW).expect("the explosion");
    let half = SeenGround::around(start()).picture().size.y() * 0.5;
    let drawn = rows::event_boxes::arriving_footprint_of(&watch.sizes, &row);
    let at_the_edge = start() + Vec2::new(0.0, half + 8.0);
    let picture = SeenGround::around(at_the_edge).picture();
    let crater = base::Rect::at(start() + drawn.position, drawn.size);
    assert!(
        !picture.has_point(start()) && picture.intersects(crater),
        "at the edge its point is out of sight and its crater is not"
    );
    watch.stands(start() + Vec2::new(900.0, 0.0), 0.0);
    assert!(watch.has_a_badge(), "far off, its badge is up");
    watch.stands(at_the_edge, watch.warned_for() + 0.1);
    assert!(
        !watch.has_gone_off(),
        "its time over with its crater reaching into her view, it does not go off"
    );
    let clear = start() + Vec2::new(0.0, half + 120.0);
    watch.stands(clear, 0.1);
    assert!(
        watch.has_gone_off(),
        "with the crater wholly out of sight, it goes off where it stands"
    );
}

#[test]
fn running_into_its_place_still_brings_it() {
    let within = Watch::new().comes_within(Vec2::RIGHT);
    let mut watch = Watch::new();
    let badge = watch.warned_for();
    watch.stands(start() + Vec2::new(within + 10.0, 0.0), 0.0);
    watch.stands(start() + Vec2::new(within - 10.0, 0.0), 0.0);
    assert!(
        watch.has_a_badge(),
        "running into its place, its badge goes up"
    );
    let ran_to = start() + Vec2::new(within - 10.0 - tuning::RUN_SPEED * badge, 0.0);
    watch.stands(ran_to, badge + 0.01);
    assert!(
        watch.has_gone_off(),
        "run on through its badge, it goes off ({:.0} px from her)",
        ran_to.distance_to(start())
    );
}
