//! A street of fakes for the tests of this module: a road between two sidewalks, her on the upper one at its left end, and
//! everything [`AroundHer`] lends. Every collaborator is a fake of `ports`; the map is drawn by hand.

use base::{
    Cell, CellRect, CitySizes, OrderedMap, Rect, RunTrace, StreetId, StreetLattice, Vec2, tuning,
};
use facts::{
    CityDraft, CityNow, Corridor, EventPlan, FireStreets, FoundCorridor, Gates, GrownRoutes,
    LaidLessonWalk, Location, LocationKind, Moves, PlanId, ReachabilityGrid, RouteBranch,
    RouteTree, RunState, Today, TutorialRoute, WalkUnit,
};
use ports::{
    AroundHer, DaysPlans, FakeCity, FakeClock, FakeCrowd, FakeDawn, FakeEvents, FakeFronts,
    FakeLegs, FakePlaces, FakePlans, FakeReach, FakeStreet, FakeWays, GroundAndPlans, HerNow,
    LocationId, SeenGround, Told, WarningBoard,
};
use rows::event_def::Look;
use rows::picture_sizes::FigureBoxes;
use rows::tutorial_lessons::Lesson;
use rows::{EventCatalogue, EventDef, PictureSizes};
use std::rc::Rc;

/// A straight street of fakes with her on it, and everything [`AroundHer`] lends.
pub(super) struct Street {
    pub(super) her: HerNow,
    pub(super) rows: EventCatalogue,
    pub(super) sizes: PictureSizes,
    pub(super) routes: RouteTree,
    pub(super) fires: FireStreets,
    pub(super) run: RunState,
    pub(super) view: SeenGround,
    pub(super) crowd: FakeCrowd,
    pub(super) ways: FakeWays,
    pub(super) dawn: FakeStreet,
    pub(super) legs: FakeLegs,
    pub(super) fronts: FakeFronts,
    pub(super) lights: facts::TrafficSignals,
    pub(super) clock: FakeClock,
    pub(super) ground: FakeCity,
    pub(super) plans: FakePlans,
    pub(super) judge: FakePlaces,
    pub(super) book: FakePlaces,
    pub(super) draw: FakeDawn,
    pub(super) reach: FakeReach,
    pub(super) events: FakeEvents,
    pub(super) warnings: WarningBoard,
    pub(super) fronts_do: Vec<ports::FrontOrder>,
    pub(super) moves: Moves,
    pub(super) gates: Gates,
    pub(super) told: Vec<Told>,
    pub(super) trace: RunTrace,
}

/// The middle of a tile.
pub(super) fn at(tile: Cell) -> Vec2 {
    Vec2::new(
        f64::from(tile.x) * 32.0 + 16.0,
        f64::from(tile.y) * 32.0 + 16.0,
    )
}

/// A free place of four tiles of her sidewalk.
pub(super) fn sidewalk(first: i32) -> Location {
    let tiles = CellRect::new(first, 2, 4, 1);
    let middle = at(Cell::new(first + 2, 2));
    let view = rows::PlacementView::OnTheRoute;
    let kind = LocationKind::Sidewalk;
    Location::new(None, 0, tiles, middle, view, true, kind, tiles)
}

impl Street {
    /// A road between two sidewalks, her on the upper one at its left end, facing right.
    pub(super) fn new() -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let rows = [
            "#".repeat(80),
            ".".repeat(80),
            ".".repeat(80),
            "=".repeat(80),
            ".".repeat(80),
        ];
        let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
        let map = CityDraft::drawn(&lattice, &rows)
            .expect("letters it knows")
            .finish();
        let today = Today::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let grid = Rc::new(ReachabilityGrid::build(city, None));
        let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), &map);
        // Her one route, from its far end to her: the whole of the sidewalk she is on.
        let on_it = |x| Cell::new(x, 2);
        let mut route: Vec<Cell> = (0..80)
            .rev()
            .map(|x| map.route_cells().cell_of(on_it(x)))
            .collect();
        route.dedup();
        let grown = GrownRoutes {
            branches: vec![RouteBranch {
                area: Cell::default(),
                routes: vec![route],
            }],
            parents: OrderedMap::new(),
            branches_of_node: (0..80).map(|x| (grid.node_at(on_it(x)), vec![0])).collect(),
            home_nodes: Vec::new(),
            home_street: None,
            streets: Vec::new(),
            adopted: Vec::new(),
            end_tiles: base::OrderedSet::new(),
        };
        let routes = RouteTree::grown(grown, grid, corridor, &map);
        let her = at(Cell::new(2, 2));
        Self {
            lights: facts::TrafficSignals::new(&map),
            her: HerNow::standing(her, Vec2::new(1.0, 0.0)),
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            sizes: PictureSizes::default(),
            routes,
            fires: FireStreets::default(),
            run: RunState::new(),
            crowd: FakeCrowd::default(),
            view: SeenGround {
                picture: Rect::at(her - Vec2::new(300.0, 200.0), Vec2::new(600.0, 400.0)),
                margin: 0.0,
                covered: None,
            },
            ways: FakeWays::default(),
            dawn: FakeStreet::default(),
            legs: FakeLegs::default(),
            fronts: FakeFronts::default(),
            clock: FakeClock::default(),
            ground: FakeCity::new(map),
            plans: FakePlans::default(),
            judge: FakePlaces::default(),
            book: FakePlaces::default(),
            draw: FakeDawn::default(),
            reach: FakeReach::default(),
            events: FakeEvents::default(),
            warnings: WarningBoard::default(),
            fronts_do: Vec::new(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            trace: RunTrace::new(),
        }
    }

    pub(super) fn around(&mut self) -> AroundHer<'_> {
        AroundHer {
            lands: None,
            her: &self.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: &self.routes,
            first_days_route: None,
            fires: &self.fires,
            run: &mut self.run,
            view: &self.view,
            passers_by: &self.crowd,
            ways: &self.ways,
            starts: &self.ways,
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
        }
    }

    /// Gives the man and his dog a picture as large as a figure, so that a place out of her sight can be told.
    pub(super) fn draw_the_walker_as_a_figure(&mut self) {
        let figure = FigureBoxes {
            body: Rect::new(-8.0, -30.0, 16.0, 30.0),
            shadow: Rect::new(-8.0, -4.0, 16.0, 8.0),
        };
        let mut figures = OrderedMap::new();
        figures.insert(Look::DogWalker, vec![figure, figure]);
        self.sizes = PictureSizes::new(OrderedMap::new(), figures);
    }

    pub(super) fn row(&self, id: &str) -> Rc<EventDef> {
        self.rows.by_id(id).expect("a row of the catalogue")
    }

    /// She walks right along her sidewalk.
    pub(super) fn she_walks(&mut self) {
        self.her.velocity = Vec2::RIGHT * tuning::WALK_SPEED;
    }

    /// A place ahead of her that the judge gives `row`, drawn already or not.
    pub(super) fn a_place_for(
        &mut self,
        row: &Rc<EventDef>,
        first: i32,
        is_drawn: bool,
    ) -> LocationId {
        let place = sidewalk(first);
        let stands = EventPlan::new(row, at(Cell::new(first, 2)), &[]);
        self.judge
            .offers
            .say((row.id(), place.tiles()), Some(stands));
        self.dawn.offers.push((Cell::new(first, 2), 1.0));
        let mut place = place;
        if is_drawn {
            place.record(None);
        }
        self.book.places.push((place, None));
        LocationId(u32::try_from(self.book.places.len() - 1).expect("few"))
    }

    pub(super) fn plan(&mut self, row: &str, place: Vec2) -> PlanId {
        let plan = EventPlan::new(&self.row(row), place, &[]);
        self.plans.add(plan)
    }

    pub(super) fn log(&mut self) -> Vec<String> {
        self.trace
            .take()
            .into_iter()
            .map(|note| note.text)
            .collect()
    }
}

/// The street of fakes with its map open sidewalk all round her, for a way that leaves the street: she is at tile
/// (10, 30) of 80 by 60.
pub(super) fn open_ground() -> Street {
    let mut street = Street::new();
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let row = ".".repeat(80);
    let rows = vec![row.as_str(); 60];
    let map = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    street.ground = FakeCity::new(map.finish());
    street.her.place = at(Cell::new(10, 30));
    street.view.picture = Rect::at(
        street.her.place - Vec2::new(300.0, 200.0),
        Vec2::new(600.0, 400.0),
    );
    street
}

/// One lesson street, the noise's, between the first two junctions.
pub(super) fn lesson_street(street: &Street) -> TutorialRoute {
    lesson_walk_with(street, CellRect::default(), &[])
}

/// The same with its park at `park_rect`, and with more ground of the walk that leads to no lesson.
pub(super) fn lesson_walk_with(
    street: &Street,
    park_rect: CellRect,
    also: &[CellRect],
) -> TutorialRoute {
    let map = &street.ground.map;
    let street_of_lesson = StreetId {
        junction: Cell::new(0, 0),
        runs_up: false,
    };
    let segment = map.street_network().by_key(street_of_lesson);
    let street_of_lesson_tiles = segment.expect("a street of the lattice").tile_rect();
    let mut lessons = OrderedMap::new();
    lessons.insert(Lesson::NoiseWithLessRoom, 0);
    let laid = LaidLessonWalk {
        doorstep_street: street_of_lesson,
        junctions: vec![Cell::new(0, 0), Cell::new(1, 0)],
        lesson_streets: vec![street_of_lesson],
        lessons,
        sides: vec![0],
        also_open: Vec::new(),
        left_open: Vec::new(),
        park_block: Cell::default(),
        park_rect,
        park_street: None,
        remembered_park: CellRect::default(),
        units: std::iter::once(street_of_lesson_tiles)
            .chain(also.iter().copied())
            .map(|rect| WalkUnit {
                rect,
                step: Cell::new(1, 0),
                starts_after: 0,
                is_street: true,
            })
            .collect(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: Default::default(),
    };
    TutorialRoute::laid(laid, map)
}
