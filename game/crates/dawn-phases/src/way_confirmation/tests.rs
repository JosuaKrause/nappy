//! Whether she can be sent to a place, asked of fakes: a street of one road between two sidewalks, her at its left end.

use super::WayConfirmation;
use base::{Cell, CellRect, CitySizes, OrderedMap, Rect, RunTrace, StreetLattice, Vec2};
use facts::{
    CityDraft, CityNow, Corridor, EventPlan, FireStreets, FoundCorridor, Gates, GrownRoutes,
    Location, LocationKind, Moves, PlanId, ReachabilityGrid, RouteBranch, RouteTree, RunState,
    Today,
};
use ports::{
    AroundHer, ConfirmsAWay, DawnsDraw, DaysPlans, DrawnStreet, FakeCity, FakeClock, FakeCrowd,
    FakeDawn, FakeEvents, FakeFronts, FakeLegs, FakePlaces, FakePlans, FakeReach, FakeStreet,
    FakeUnit, FakeWays, GroundAndPlans, HerNow, LocationId, PlaceBook, Readiness, SeenGround, Told,
    UnitId, WarningBoard, WayOnFoot,
};
use rows::{EventCatalogue, PictureSizes, PlacementView};
use std::rc::Rc;

fn at(tile: Cell) -> Vec2 {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let ground = CellRect::at(tile, Cell::new(1, 1));
    lattice.grid().rect_of(ground).center()
}

struct World {
    her: HerNow,
    rows: EventCatalogue,
    sizes: PictureSizes,
    routes: RouteTree,
    fires: FireStreets,
    run: RunState,
    view: SeenGround,
    passers: FakeCrowd,
    ways: FakeWays,
    street: FakeStreet,
    legs: FakeLegs,
    fronts: FakeFronts,
    lights: facts::TrafficSignals,
    clock: FakeClock,
    ground: FakeCity,
    plans: FakePlans,
    moves: Moves,
    gates: Gates,
    told: Vec<Told>,
    judge: FakePlaces,
    book: FakePlaces,
    draw: FakeDawn,
    reach: FakeReach,
    events: FakeEvents,
    warnings: WarningBoard,
    fronts_do: Vec<ports::FrontOrder>,
    trace: RunTrace,
}

impl World {
    fn new() -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let lines = ["#", ".", ".", "=", "."].map(|letter| letter.repeat(100));
        let lines: Vec<&str> = lines.iter().map(String::as_str).collect();
        let map = CityDraft::drawn(&lattice, &lines)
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
            branches: vec![RouteBranch {
                area: Cell::default(),
                routes: vec![vec![map.route_cells().cell_of(Cell::new(2, 2))]],
            }],
            parents: OrderedMap::new(),
            branches_of_node: OrderedMap::new(),
            home_nodes: Vec::new(),
            home_street: None,
            streets: Vec::new(),
            adopted: Vec::new(),
            end_tiles: base::OrderedSet::new(),
        };
        let her = at(Cell::new(2, 2));
        let place = (
            Location::new(
                None,
                0,
                CellRect::new(0, 1, 100, 4),
                Vec2::ZERO,
                PlacementView::OnTheRoute,
                true,
                LocationKind::Junction,
                CellRect::default(),
            ),
            None,
        );
        let book = FakePlaces {
            places: vec![place],
            ..FakePlaces::default()
        };
        Self {
            lights: facts::TrafficSignals::new(&map),
            her: HerNow::standing(her, Vec2::new(1.0, 0.0)),
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            sizes: PictureSizes::default(),
            routes: RouteTree::grown(grown, grid, corridor, &map),
            fires: FireStreets::default(),
            run: RunState::new(),
            view: SeenGround {
                picture: Rect::at(her, Vec2::new(1.0, 1.0)),
                margin: 0.0,
                covered: None,
            },
            passers: FakeCrowd::default(),
            ways: FakeWays::default(),
            street: FakeStreet::default(),
            legs: FakeLegs::default(),
            fronts: FakeFronts::default(),
            clock: FakeClock::default(),
            ground: FakeCity::new(map),
            plans: FakePlans::default(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            judge: FakePlaces::default(),
            book,
            draw: FakeDawn {
                draw_ahead: 400.0,
                ..FakeDawn::default()
            },
            reach: FakeReach::default(),
            events: FakeEvents::default(),
            warnings: WarningBoard::default(),
            fronts_do: Vec::new(),
            trace: RunTrace::new(),
        }
    }

    fn around(&mut self) -> AroundHer<'_> {
        AroundHer {
            lands: None,
            her: &self.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: Some(&self.routes),
            first_days_route: None,
            fires: &self.fires,
            run: &mut self.run,
            view: &self.view,
            passers_by: &self.passers,
            ways: &self.ways,
            starts: &self.ways,
            ground: &self.street,
            builds: &self.street,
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
        }
    }

    /// An undrawn unit on the tile `x` along the upper sidewalk, which places `plans` when it is drawn.
    fn unit(&mut self, x: i32, plans: Vec<EventPlan>) {
        let ground = Rect::at(at(Cell::new(x, 2)), Vec2::new(32.0, 32.0));
        self.draw.units.push(FakeUnit {
            ground,
            work: 0,
            done: 0,
            plans: plans
                .into_iter()
                .map(|plan| (LocationId(0), plan))
                .collect(),
            is_drawn: false,
        });
    }

    /// Whether she can be sent to the tile `x` along the upper sidewalk, and how often the place was asked again.
    fn stands(&mut self, way: &mut WayConfirmation, x: i32, still: bool) -> (bool, u32) {
        let mut asked = 0;
        let mut around = self.around();
        let found = way.a_way_stands(
            Cell::new(x, 2),
            WayOnFoot::AlongARoad,
            &mut |_| {
                asked += 1;
                still
            },
            &mut around,
        );
        (found, asked)
    }

    fn drawn(&self) -> Vec<bool> {
        self.draw.units.iter().map(|unit| unit.is_drawn).collect()
    }
}

#[test]
fn a_place_her_own_paths_reach_with_nothing_left_to_draw_stands_as_it_is() {
    let mut world = World::new();
    let mut way = WayConfirmation::default();
    assert_eq!(world.stands(&mut way, 60, false), (true, 0));
    world.reach.shut = vec![Cell::new(60, 2), Cell::new(2, 2)];
    assert_eq!(world.stands(&mut way, 2, false), (true, 0), "where she is");
    assert_eq!(world.stands(&mut way, 60, false), (false, 0));
}

#[test]
fn a_place_well_short_of_the_nearest_undrawn_unit_draws_nothing() {
    let mut world = World::new();
    world.unit(90, Vec::new());
    let mut way = WayConfirmation::default();
    assert_eq!(world.stands(&mut way, 20, false), (true, 0));
    assert_eq!(world.drawn(), [false]);
}

#[test]
fn a_place_farther_off_stands_once_the_ground_round_a_way_to_it_is_drawn() {
    let mut world = World::new();
    world.unit(60, Vec::new());
    let mut way = WayConfirmation::default();
    assert_eq!(world.stands(&mut way, 62, true), (true, 1));
    assert_eq!(world.drawn(), [true]);
    let mut world = World::new();
    world.unit(60, Vec::new());
    assert_eq!(
        world.stands(&mut way, 62, false),
        (false, 1),
        "what was asked no longer holds"
    );
}

#[test]
fn a_place_what_was_drawn_has_shut_off_does_not_stand() {
    let mut world = World::new();
    let row = world.rows.by_id("roadblock").expect("a row");
    let on_it = EventPlan::new(&row, at(Cell::new(62, 2)), &[]);
    assert!(on_it.row().has_a_body(), "the roadblock has a body");
    world.unit(60, vec![on_it]);
    let mut way = WayConfirmation::default();
    assert_eq!(world.stands(&mut way, 62, true), (false, 0));
}

#[test]
fn what_a_unit_drawn_has_for_her_walk_is_handed_on_once() {
    let mut world = World::new();
    let row = world
        .rows
        .available_on(14, 0)
        .iter()
        .find(|row| EventPlan::new(row, Vec2::INF, &[]).is_handed_to_her_walk())
        .map(Rc::clone)
        .expect("a row is handed to her walk");
    let plain = world.rows.by_id("busker").expect("a row");
    let owed = EventPlan::new(&row, Vec2::INF, &[]);
    let laid = EventPlan::new(&plain, at(Cell::new(70, 4)), &[]);
    world.unit(60, vec![owed, laid]);
    let mut way = WayConfirmation::default();
    assert_eq!(world.stands(&mut way, 62, true), (true, 1));
    let handed = way.take_what_her_walk_is_owed();
    assert_eq!(handed.len(), 1);
    assert!(world.plans.plan(handed[0]).is_handed_to_her_walk());
    assert!(way.take_what_her_walk_is_owed().is_empty());
}

#[test]
fn a_place_with_no_way_to_it_is_refused_and_nothing_draws() {
    let mut world = World::new();
    world.unit(60, Vec::new());
    world.reach.shut = vec![Cell::new(62, 2)];
    let mut way = WayConfirmation::default();
    assert_eq!(world.stands(&mut way, 62, true), (false, 0));
    assert_eq!(world.drawn(), [false]);
}

/// A draw that has always one more unit to draw, so that no pass along a way comes up empty.
struct Endless(u32);

impl DawnsDraw for Endless {
    fn undrawn_within(&self, _: Vec2, _: f64) -> Vec<UnitId> {
        vec![UnitId(0)]
    }
    fn distance_from(&self, _: UnitId, _: Vec2) -> f64 {
        0.0
    }
    fn draw_ahead(&self) -> f64 {
        0.0
    }
    fn draw(
        &mut self,
        _: UnitId,
        _: &mut GroundAndPlans<'_>,
        _: &mut dyn PlaceBook,
    ) -> Vec<PlanId> {
        self.0 += 1;
        Vec::new()
    }
    fn ground_of(&self, _: UnitId) -> CellRect {
        unreachable!("not asked")
    }
    fn name_of(&self, _: UnitId) -> String {
        unreachable!("not asked")
    }
    fn next_towards(&self, _: UnitId) -> UnitId {
        unreachable!("not asked")
    }
    fn readiness(&self, _: UnitId, _: DrawnStreet<'_>) -> Readiness {
        unreachable!("not asked")
    }
    fn work_towards(&mut self, _: UnitId, _: DrawnStreet<'_>, _: &mut dyn FnMut() -> bool) -> bool {
        unreachable!("not asked")
    }
    fn rows_worked_out(&self, _: UnitId) -> Vec<&facts::EventPlan> {
        Vec::new()
    }
    fn read_one_again(&mut self, _: DrawnStreet<'_>) -> bool {
        unreachable!("not asked")
    }
    fn draw_them_all(
        &mut self,
        _: CityNow<'_>,
        _: &[&EventPlan],
        _: PlanId,
        _: &mut dyn PlaceBook,
    ) -> Vec<EventPlan> {
        unreachable!("not asked")
    }
}

#[test]
fn a_way_whose_ground_never_stops_drawing_is_given_up_after_so_many_passes() {
    let mut world = World::new();
    let mut endless = Endless(0);
    let mut way = WayConfirmation::default();
    let found = {
        let mut around = world.around();
        around.draw = &mut endless;
        way.a_way_stands(
            Cell::new(62, 2),
            WayOnFoot::AlongARoad,
            &mut |_| true,
            &mut around,
        )
    };
    assert!(!found);
    assert_eq!(endless.0 % super::PASSES, 0);
    assert!(endless.0 >= super::PASSES);
}

/// The ground drawn round her is certain only well short of the nearest undrawn unit: by how far a unit is drawn ahead,
/// less half the eight tiles a way's ground is drawn by.
#[test]
fn a_place_stands_unasked_only_well_short_of_the_nearest_undrawn_unit() {
    let asked = |x| {
        let mut world = World::new();
        world.unit(60, Vec::new());
        world.stands(&mut WayConfirmation::default(), x, true).1
    };
    let mut world = World::new();
    world.unit(60, Vec::new());
    let her = at(Cell::new(2, 2));
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let size = lattice.sizes().tile();
    let tile = f64::from(size.x.max(size.y));
    let within = world.draw.distance_from(UnitId(0), her) - (400.0 - 4.0 * tile);
    let last = (3..60)
        .take_while(|&x| at(Cell::new(x, 2)).distance_to(her) < within)
        .last()
        .expect("some are short of it");
    assert_eq!(asked(last), 0, "inside the certain ground");
    assert_eq!(asked(last + 1), 1, "past it a way from home is asked");
}

/// From where she stands she may reach by an open way what she reached along a road herself: one has to lead there from home.
#[test]
fn an_open_way_of_hers_is_one_only_where_one_leads_there_from_home() {
    let mut world = World::new();
    world.reach.along_a_road = vec![Cell::new(60, 2)];
    let mut way = WayConfirmation::default();
    let mut stands = |by| {
        let mut around = world.around();
        way.a_way_stands(Cell::new(60, 2), by, &mut |_| true, &mut around)
    };
    assert!(stands(WayOnFoot::AlongARoad));
    assert!(!stands(WayOnFoot::Open));
}
