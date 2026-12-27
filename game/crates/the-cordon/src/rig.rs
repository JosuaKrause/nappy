//! What a step of the cordon is lent, for the tests: the parts it neither asks nor changes are made once and kept, the
//! rest is handed in by the test, a fake or the recording.

use crate::cordon::ParkCordon;
use base::{Cell, Json, OrderedMap, OrderedSet, Rect, RunTrace};
use facts::{
    CityMap, CityNow, Corridor, EventPlan, FireStreets, FoundCorridor, Gates, GrownRoutes, Moves,
    ReachabilityGrid, RouteBranch, RouteTree, RunState, TrafficSignals,
};
use ports::{
    AroundHer, BuildAsk, BuildsPlans, Cordon, EventsAtHand, FakeClock, FakeCrowd, FakeDawn,
    FakeFronts, FakeLegs, FakePlaces, FakePlans, FakeReach, FakeStreet, GroundAndPlans, HerNow,
    ParkFolk, SeenGround, Told, WarningBoard, WayFinder, WhereToStart,
};
use rows::{EventCatalogue, PictureSizes};
use std::cell::RefCell;
use std::rc::Rc;

/// A builder that builds nothing: the cordon asks for no plan.
struct NoBuilds;

impl BuildsPlans for NoBuilds {
    fn build(&self, _: CityNow<'_>, _: &BuildAsk, _: &mut base::Random) -> Option<EventPlan> {
        None
    }
    fn room_along(&self, _: CityNow<'_>, _: Cell, _: Cell) -> u32 {
        0
    }
}

/// A route tree with no route: the cordon reads none.
fn no_routes(map: &CityMap, today: &facts::Today) -> RouteTree {
    let city = CityNow { map, today };
    let grid = Rc::new(ReachabilityGrid::build(city, None));
    let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), map);
    let grown = GrownRoutes {
        branches: vec![RouteBranch {
            area: Cell::default(),
            routes: vec![Vec::new()],
        }],
        parents: OrderedMap::new(),
        branches_of_node: std::iter::empty().collect(),
        home_nodes: Vec::new(),
        home_street: None,
        streets: Vec::new(),
        adopted: Vec::new(),
        end_tiles: OrderedSet::new(),
    };
    RouteTree::grown(grown, grid, corridor, map)
}

fn baked_sizes() -> PictureSizes {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    let json = Json::parse(&text).expect("JSON");
    PictureSizes::read(&json).expect("the pictures' sizes")
}

/// What one step is lent that changes or is asked from the recording.
pub struct Step<'a> {
    pub her: &'a HerNow,
    pub city: &'a mut ports::FakeCity,
    pub ways: &'a dyn WayFinder,
    pub starts: &'a dyn WhereToStart,
    pub plans: &'a mut FakePlans,
    pub events: &'a mut dyn EventsAtHand,
    pub folk: &'a mut dyn ParkFolk,
    pub fires: &'a FireStreets,
    pub run: &'a mut RunState,
    pub lights: &'a TrafficSignals,
    pub gates: &'a Gates,
    pub moves: &'a mut Moves,
}

/// All a step is lent that the cordon neither asks nor changes, kept from step to step.
pub struct Lent {
    rows: Rc<EventCatalogue>,
    sizes: PictureSizes,
    routes: RouteTree,
    view: SeenGround,
    street: FakeStreet,
    legs: FakeLegs,
    fronts: FakeFronts,
    clock: FakeClock,
    judge: FakePlaces,
    book: FakePlaces,
    draw: FakeDawn,
    reach: FakeReach,
    warnings: WarningBoard,
    fronts_do: Vec<ports::FrontOrder>,
    crowd: RefCell<FakeCrowd>,
}

impl Lent {
    pub fn new(city: &ports::FakeCity, rows: Rc<EventCatalogue>) -> Self {
        Self {
            rows,
            sizes: baked_sizes(),
            routes: no_routes(&city.map, &city.today),
            view: SeenGround {
                picture: Rect::default(),
                margin: 0.0,
                covered: None,
            },
            street: FakeStreet::default(),
            legs: FakeLegs::default(),
            fronts: FakeFronts::default(),
            clock: FakeClock::default(),
            judge: FakePlaces::default(),
            book: FakePlaces::default(),
            draw: FakeDawn::default(),
            reach: FakeReach::default(),
            warnings: WarningBoard::default(),
            fronts_do: Vec::new(),
            crowd: RefCell::new(FakeCrowd::default()),
        }
    }

    /// Lends the whole of it for one step of `cordon`; what was told, and the lines the log was given.
    pub fn step(
        &mut self,
        cordon: &mut ParkCordon,
        delta: f64,
        step: Step<'_>,
    ) -> (Vec<Told>, Vec<String>) {
        let mut told = Vec::new();
        let mut trace = RunTrace::new();
        let crowd = self.crowd.borrow();
        let mut around = AroundHer {
            her: step.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: &self.routes,
            first_days_route: None,
            fires: step.fires,
            run: step.run,
            view: &self.view,
            passers_by: &*crowd,
            ways: step.ways,
            starts: step.starts,
            ground: &self.street,
            builds: &NoBuilds,
            legs: &self.legs,
            fronts: &self.fronts,
            lands: None,
            lights: step.lights,
            clock: &self.clock,
            on: GroundAndPlans {
                ground: step.city,
                ways: step.ways,
                plans: step.plans,
                moves: step.moves,
                gates: step.gates,
                told: &mut told,
            },
            judge: &mut self.judge,
            book: &mut self.book,
            draw: &mut self.draw,
            reach: &mut self.reach,
            events: step.events,
            warnings: &mut self.warnings,
            fronts_do: &mut self.fronts_do,
            trace: &mut trace,
        };
        cordon.step(delta, &mut around, step.folk);
        let notes = trace.take().into_iter().map(|note| note.text).collect();
        (told, notes)
    }
}
