//! What a step of the cordon is lent, for the tests: the parts it neither asks nor changes are made once and kept, the
//! rest is handed in by the test, a fake or the recording.

use crate::cordon::ParkCordon;
use base::{
    Cell, CellRect, CitySizes, Color, Json, OrderedMap, OrderedSet, Rect, RunTrace, StreetLattice,
    TileType, Vec2,
};
use facts::{
    BlockLayout, CityDraft, CityMap, CityNow, Corridor, EventId, EventPlan, FireStreets,
    FoundCorridor, Gates, GrownRoutes, Moves, PlanId, ReachabilityGrid, RouteBranch, RouteTree,
    RunState, TrafficSignals, WorldMap,
};
use ports::{
    AroundHer, BuildAsk, BuildsPlans, Cordon, DaysPlans, EventIs, EventNow, EventPhase, EventReach,
    EventWord, EventsAtHand, FakeClock, FakeCrowd, FakeDawn, FakeFronts, FakeLegs, FakePlaces,
    FakePlans, FakeReach, FakeStreet, GroundAndPlans, HerNow, LiveEvents, ParkFolk, ParkPersonSeen,
    SeenGround, Sight, Start, StartAsk, StartRule, Told, WarningBoard, WayFinder, WhereToStart,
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
    pub(crate) book: FakePlaces,
    pub(crate) draw: FakeDawn,
    pub(crate) reach: FakeReach,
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
        let lent = self.lend(step, |around, folk| cordon.step(delta, around, folk));
        (lent.1, lent.2)
    }

    /// Lends the whole of it to `what`, with the park's people; what it answered, what was told and the log's lines.
    pub fn lend<R>(
        &mut self,
        step: Step<'_>,
        what: impl FnOnce(&mut AroundHer<'_>, &mut dyn ParkFolk) -> R,
    ) -> (R, Vec<Told>, Vec<String>) {
        let mut told = Vec::new();
        let mut trace = RunTrace::new();
        let crowd = self.crowd.borrow();
        let mut around = AroundHer {
            her: step.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: Some(&self.routes),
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
        let answer = what(&mut around, step.folk);
        let notes = trace.take().into_iter().map(|note| note.text).collect();
        (answer, told, notes)
    }
}

/// The tile the drawn park's block is.
pub const PARK: Cell = Cell::new(3, 3);
/// A step of the game.
pub const STEP: f64 = 1.0 / 60.0;

/// The game's own streets round blocks of houses, with a park on `PARK`, one block large, and her home a few
/// blocks south of it. Drawn by hand, so a change to the generator cannot move a case.
pub fn drawn_city() -> CityMap {
    drawn_city_with_a_park_at(PARK)
}

/// The same with the park on `block`.
pub fn drawn_city_with_a_park_at(block: Cell) -> CityMap {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let offsets = lattice.offsets_at(tile);
        if offsets.x < 0 && offsets.y < 0 {
            continue;
        }
        let road = (offsets.x >= 0 && lattice.up().is_road(i64::from(offsets.x)))
            || (offsets.y >= 0 && lattice.across().is_road(i64::from(offsets.y)));
        draft.set_tile(
            tile,
            if road {
                TileType::Road
            } else {
                TileType::Sidewalk
            },
        );
    }
    let ground = lattice.block_rect(block);
    draft.fill_rect(ground, TileType::Park);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(ground);
    draft.carve_block(block, layout);
    let home = lattice.block_rect(Cell::new(block.x, block.y + 3)).position;
    draft.set_tile(home, TileType::Home);
    draft.lay_home(CellRect::at(home, Cell::new(1, 1)));
    draft.finish()
}

/// Where a thing may be, as a test says it: nobody may be on a shut tile, and what is in `view` is seen.
#[derive(Default)]
pub struct Starts {
    pub(crate) view: std::cell::Cell<Rect>,
    pub(crate) shut: OrderedSet<Cell>,
    /// The drawing of the last one asked about being out of the picture.
    pub(crate) drawn: std::cell::Cell<Rect>,
}

impl WhereToStart for Starts {
    fn allows(&self, sight: Sight<'_>, rules: &[StartRule], asked: &StartAsk, at: Vec2) -> bool {
        rules.iter().all(|&rule| match rule {
            StartRule::OpenToIt => !self.shut.has(&sight.world.world_to_tile(at)),
            StartRule::DrawingOffTheView => {
                self.drawn.set(asked.drawing);
                !self.view.get().has_point(at)
            }
            _ => unimplemented!("not asked by the cordon"),
        })
    }
    fn is_open_where_legal(&self, _: Sight<'_>, _: &StartAsk, _: Cell) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn comes_to_her(&self, _: Sight<'_>, _: &StartAsk, _: Vec2, _: Vec2) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn start_out_of_sight(&self, _: Sight<'_>, _: &StartAsk, _: &[Vec2], _: bool) -> Option<Start> {
        unimplemented!("not asked by the cordon")
    }
    fn across_the_street(&self, _: Sight<'_>, _: &StartAsk) -> Vec2 {
        unimplemented!("not asked by the cordon")
    }
    fn just_out_of_sight(&self, _: Sight<'_>, _: Rect, _: Vec2, _: Vec2) -> Vec2 {
        unimplemented!("not asked by the cordon")
    }
}

/// The people of the events of a test: they stand where the test puts them and, told to leave, walk their way out
/// as [`Persons::walk`] carries them, gone at its end.
pub struct Persons {
    pub(crate) rows: Rc<EventCatalogue>,
    pub(crate) ids: Vec<EventId>,
    pub(crate) now: Vec<Option<EventNow>>,
    /// The speed each was told to walk at.
    pub(crate) speed: Vec<f64>,
    pub(crate) told: Vec<(EventId, EventWord)>,
    /// The plans whose event is live.
    pub(crate) of_plans: Vec<(PlanId, EventId)>,
    /// Whether one told to leave does so: else it cannot, as one with no legs.
    pub(crate) deaf: bool,
}

impl Persons {
    pub fn new(rows: Rc<EventCatalogue>) -> Self {
        Self {
            rows,
            ids: Vec::new(),
            now: Vec::new(),
            speed: Vec::new(),
            told: Vec::new(),
            of_plans: Vec::new(),
            deaf: false,
        }
    }

    /// Stands one of row `row` at `place`.
    pub fn stand(&mut self, row: &str, place: Vec2) -> EventId {
        let id = EventId {
            seat: u32::try_from(self.now.len()).expect("few"),
            filling: 1,
        };
        self.ids.push(id);
        self.speed.push(0.0);
        self.now.push(Some(EventNow {
            id,
            row: self.rows.by_id(row).expect("a row of the game"),
            logged_name: row.to_string(),
            place,
            body_place: place,
            facing: Vec2::new(0.0, 1.0),
            velocity: Vec2::ZERO,
            phase: EventPhase::Running,
            age: 0.0,
            reach: EventReach::default(),
            is: EventIs::default(),
            solid: None,
            solid_box: None,
            drawn: Rect::default(),
            ways: Vec::new(),
            way_left: Vec::new(),
            loss_name: row.to_string(),
            guard: None,
            vehicle: None,
        }));
        id
    }

    pub fn set_leaving(&mut self, id: EventId, way: Vec<Vec2>, speed: f64) {
        let now = self.now[id.seat as usize].as_mut().expect("live");
        now.phase = EventPhase::Leaving;
        now.way_left = way;
        self.speed[id.seat as usize] = speed;
    }

    /// One gone from the world.
    pub fn remove(&mut self, id: EventId) {
        self.now[id.seat as usize] = None;
    }

    pub fn walk(&mut self, delta: f64) {
        for (now, &speed) in self.now.iter_mut().zip(&self.speed) {
            let Some(one) = now else { continue };
            if one.phase != EventPhase::Leaving {
                continue;
            }
            let mut step = speed * delta;
            while step > 0.0 {
                let Some(&next) = one.way_left.first() else {
                    break;
                };
                let gap = one.place.distance_to(next);
                if gap <= step {
                    one.place = next;
                    step -= gap;
                    one.way_left.remove(0);
                } else {
                    one.place += (next - one.place) / gap * step;
                    step = 0.0;
                }
            }
            if one.way_left.is_empty() {
                *now = None;
            }
        }
    }
}

impl LiveEvents for Persons {
    fn ids(&self) -> &[EventId] {
        &self.ids
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        self.now.get(id.seat as usize).and_then(Option::as_ref)
    }
    fn seen(&self, _: EventId) -> Option<&ports::EventSeen> {
        unimplemented!("not asked by the cordon")
    }
    fn bodies_on(&self, _: Rect) -> Vec<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn loudest_at(&self, _: EventId, _: Vec2) -> f64 {
        unimplemented!("not asked by the cordon")
    }
    fn mean_at(&self, _: EventId, _: Vec2) -> f64 {
        unimplemented!("not asked by the cordon")
    }
    fn landed(&self, _: EventId) -> ports::Landed {
        unimplemented!("not asked by the cordon")
    }
    fn stance(&self, _: EventId) -> Option<&facts::BodyStance> {
        unimplemented!("not asked by the cordon")
    }
    fn ends_her_day_at(&self, _: EventId, _: &dyn WorldMap, _: &dyn WayFinder, _: &HerNow) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn closes_on(&self, _: EventId, _: &dyn WorldMap, _: &HerNow) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn field_reaches(&self, _: EventId, _: Vec2) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn would_hold_her(&self, _: Vec2) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
}

impl EventsAtHand for Persons {
    fn spawn(&mut self, _: &mut GroundAndPlans<'_>, _: &ports::Spawn) -> EventId {
        unimplemented!("not asked by the cordon")
    }
    fn rolls_a_pelican(&mut self, _: &mut GroundAndPlans<'_>, _: &Rc<rows::EventDef>) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn tell(
        &mut self,
        _: &mut GroundAndPlans<'_>,
        _: Option<&HerNow>,
        id: EventId,
        word: EventWord,
    ) {
        self.told.push((id, word.clone()));
        match word {
            EventWord::LeaveAlong { way, speed, .. } if !self.deaf => {
                let speed = speed.unwrap_or(40.0);
                self.set_leaving(id, way, speed);
            }
            EventWord::LeaveAlong { .. } => {}
            EventWord::TakeAway => self.now[id.seat as usize] = None,
            _ => panic!("the cordon tells an event nothing else"),
        }
    }
    fn tell_in_the_crowd(
        &mut self,
        _: &mut GroundAndPlans<'_>,
        _: Option<&HerNow>,
        _: &ports::CrowdAtHand<'_>,
        _: EventId,
        _: EventWord,
    ) {
        unimplemented!("not asked by the cordon")
    }
    fn stream(&mut self, _: &mut GroundAndPlans<'_>, _: PlanId, _: bool) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn move_the_body(&mut self, _: &mut GroundAndPlans<'_>, _: PlanId) {
        unimplemented!("not asked by the cordon")
    }
    fn swap_section(
        &mut self,
        _: &mut GroundAndPlans<'_>,
        _: &[PlanId],
        _: PlanId,
    ) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn of_plan(&self, plan: PlanId) -> Option<EventId> {
        self.of_plans
            .iter()
            .find(|(one, id)| *one == plan && self.now(*id).is_some())
            .map(|(_, id)| *id)
    }
    fn may_set_off(&self, _: &dyn DaysPlans, _: PlanId) -> bool {
        unimplemented!("not asked by the cordon")
    }
    fn set_off(&mut self, _: &mut GroundAndPlans<'_>, _: PlanId) -> Option<EventId> {
        unimplemented!("not asked by the cordon")
    }
    fn let_go_of_the_last(&mut self, _: &mut GroundAndPlans<'_>, _: PlanId, _: Vec2) {
        unimplemented!("not asked by the cordon")
    }
}

/// The cell of the fake way-finder's ground, which counts from the world's own nothing, that a tile of the map is.
fn way_cell(city: &ports::FakeCity, tile: Cell) -> Cell {
    let at = city.tile_to_world(tile);
    Vec2::new(at.x() / 32.0, at.y() / 32.0).floor().to_cell()
}

/// The park's own people of a test: where each sits or stands until taken.
#[derive(Default)]
pub struct Folk {
    pub(crate) people: Vec<(u32, ParkPersonSeen)>,
    /// How long after they are asked each may get up.
    pub(crate) sits_on: f64,
}

impl ParkFolk for Folk {
    fn people_on(&self, _: CellRect) -> Vec<(u32, Vec2)> {
        self.people
            .iter()
            .map(|(n, seen)| (*n, seen.place))
            .collect()
    }
    fn seats_taken(&self) -> Vec<Vec2> {
        unimplemented!("not asked by the cordon")
    }
    fn gets_up_in(&self, _: u32, after: f64) -> f64 {
        after + self.sits_on
    }
    fn take(&mut self, person: u32) -> Option<ParkPersonSeen> {
        let line = self.people.iter().position(|(one, _)| *one == person)?;
        Some(self.people.remove(line).1)
    }
}

/// Day 12's park being closed on the drawn city, everything round the cordon a fake the test sets: where she is,
/// who is in the park, what is shut to a walker. She stands at the park's middle until the test moves her.
pub struct Closing {
    pub(crate) city: ports::FakeCity,
    pub(crate) ways: ports::FakeWays,
    pub(crate) starts: Starts,
    pub(crate) plans: FakePlans,
    pub(crate) events: Persons,
    pub(crate) folk: Folk,
    pub(crate) cordon: ParkCordon,
    pub(crate) her: HerNow,
    pub(crate) moves: Moves,
    /// The park's block.
    pub(crate) block: Cell,
    /// Everything told, and every line of the log, since the start.
    pub(crate) told: Vec<Told>,
    pub(crate) notes: Vec<String>,
    pub(crate) lent: Lent,
    pub(crate) fires: FireStreets,
    pub(crate) run: RunState,
    pub(crate) lights: TrafficSignals,
    pub(crate) gates: Gates,
}

impl Closing {
    pub fn new() -> Self {
        Self::on(PARK)
    }

    /// The park on `block`.
    pub fn on(block: Cell) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let rows = Rc::new(EventCatalogue::new(
            &EventCatalogue::shipped_charger_timing(),
            &lattice,
        ));
        let city = ports::FakeCity::new(drawn_city_with_a_park_at(block));
        let mut starts = Starts::default();
        for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
            if (CityNow {
                map: &city.map,
                today: &city.today,
            })
            .tile_at(tile)
                == TileType::Building
            {
                starts.shut.insert(tile);
            }
        }
        let area = city.map.calm_area_rect(block);
        let middle = city.tile_rect_to_world(area).center();
        let lent = Lent::new(&city, rows.clone());
        let lights = TrafficSignals::new(&city.map);
        // The way-finder walks straight and stops at what is shut: it is given the houses round the park.
        let mut ways = ports::FakeWays::default();
        for tile in area.grow(20).cells() {
            if starts.shut.has(&tile) {
                ways.shut.push(way_cell(&city, tile));
            }
        }
        let mut this = Self {
            city,
            ways,
            starts,
            plans: FakePlans::default(),
            events: Persons::new(rows),
            folk: Folk::default(),
            cordon: ParkCordon::new(),
            her: HerNow::standing(middle, Vec2::new(0.0, 1.0)),
            moves: Moves::default(),
            block,
            told: Vec::new(),
            notes: Vec::new(),
            lent,
            fires: FireStreets::default(),
            run: RunState::new(),
            lights,
            gates: Gates::default(),
        };
        this.go_up();
        this
    }

    pub fn go_up(&mut self) {
        self.go_up_on_a_day_that_shuts(&[]);
    }

    /// The cordon of the park in place of the one before, on a day that keeps these tiles shut.
    pub fn go_up_on_a_day_that_shuts(&mut self, shut: &[Cell]) {
        self.cordon.come_down(&mut self.city.today, &mut self.moves);
        let city = CityNow {
            map: &self.city.map,
            today: &self.city.today,
        };
        self.cordon.go_up(city, self.block, shut);
    }

    /// The park's ground in px.
    pub fn area(&self) -> Rect {
        let tiles = self.city.map.calm_area_rect(self.block);
        self.city.tile_rect_to_world(tiles)
    }

    /// Shuts `tile` to everybody who walks.
    pub fn shut(&mut self, tile: Cell) {
        self.starts.shut.insert(tile);
        self.ways.shut.push(way_cell(&self.city, tile));
    }

    /// One of the park's own people, sitting or standing at `at`.
    pub fn person(&mut self, at: Vec2) -> u32 {
        let number = u32::try_from(self.folk.people.len()).expect("few");
        let seen = ParkPersonSeen {
            place_before: at,
            place: at,
            facing: Vec2::new(0.0, 1.0),
            figure: "grown_up_a",
            is_a_child: false,
            coat: Color {
                r: 1.0,
                g: 1.0,
                b: 1.0,
                a: 1.0,
            },
            doing: "stands",
            clock: 0.0,
        };
        self.folk.people.push((number, seen));
        number
    }

    /// One step: the camera on her, the persons walked, the cordon stepped.
    pub fn step(&mut self) {
        self.step_by(STEP);
    }

    /// The same for a step of `delta` seconds.
    pub fn step_by(&mut self, delta: f64) {
        let half = base::tuning::VIEW_HALF_EXTENT;
        self.starts
            .view
            .set(Rect::at(self.her.place - half, half * 2.0));
        self.events.walk(delta);
        self.lend(|cordon, around, folk| cordon.step(delta, around, folk));
    }

    /// Lends everything round the cordon to `what`, as a step of the game does.
    pub fn lend<R>(
        &mut self,
        what: impl FnOnce(&mut ParkCordon, &mut AroundHer<'_>, &mut dyn ParkFolk) -> R,
    ) -> R {
        let step = Step {
            her: &self.her,
            city: &mut self.city,
            ways: &self.ways,
            starts: &self.starts,
            plans: &mut self.plans,
            events: &mut self.events,
            folk: &mut self.folk,
            fires: &self.fires,
            run: &mut self.run,
            lights: &self.lights,
            gates: &self.gates,
            moves: &mut self.moves,
        };
        let cordon = &mut self.cordon;
        let (answer, told, notes) = self
            .lent
            .lend(step, |around, folk| what(cordon, around, folk));
        self.told.extend(told);
        self.notes.extend(notes);
        answer
    }

    pub fn steps(&mut self, seconds: f64) {
        let many = (seconds / STEP).round() as usize;
        for _ in 0..many {
            self.step();
        }
    }

    /// Steps until the last gap is taped, at most `seconds`; whether it is.
    pub fn until_closed(&mut self, seconds: f64) -> bool {
        let many = (seconds / STEP).round() as usize;
        for _ in 0..many {
            if self.cordon.is_closed() {
                break;
            }
            self.step();
        }
        self.cordon.is_closed()
    }

    /// Whether she has been told she is shut in.
    pub fn is_shut_in(&self) -> bool {
        self.told
            .iter()
            .any(|told| matches!(told, Told::HardFail(reason) if reason == "park_cordon"))
    }
}
