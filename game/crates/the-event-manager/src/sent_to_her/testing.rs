//! A street of fakes for the tests of this module: a road between two sidewalks, her on the upper one at its left end, and
//! everything [`AroundHer`] lends. Every collaborator is a fake of `ports`; the map is drawn by hand.

use base::{
    Cell, CellRect, CitySizes, OrderedMap, Rect, RunTrace, StreetId, StreetLattice, Vec2, tuning,
};
use facts::{
    CityDraft, CityMap, CityNow, Corridor, EventPlan, FireStreets, FoundCorridor, Gates,
    GrownRoutes, LaidLessonWalk, Location, LocationKind, Moves, PlanId, ReachabilityGrid,
    RouteBranch, RouteTree, RunState, Today, TutorialRoute, WalkUnit,
};
use ports::{
    AroundHer, DaysPlans, FakeCity, FakeClock, FakeCrowd, FakeDawn, FakeEvents, FakeFronts,
    FakeLegs, FakePlaces, FakePlans, FakeReach, FakeStreet, FakeWays, GroundAndPlans,
    GroundForRows, HerNow, LaysLegs, LegAsk, LocationId, MayGoOn, PlaceJudge, SeenGround, Sight,
    Start, StartAsk, StartRule, Told, WarningBoard, WhatStands, WhereToStart,
};
use rows::event_def::Look;
use rows::picture_sizes::FigureBoxes;
use rows::tutorial_lessons::Lesson;
use rows::{EventCatalogue, EventDef, PictureSizes};
use std::cell::RefCell;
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

/// The day's routes as a list of tiles each, from the far end of the route to the near one, on `map`.
pub(super) fn routes_through(map: &CityMap, along: &[Vec<Cell>]) -> RouteTree {
    let today = Today::new(map);
    let city = CityNow { map, today: &today };
    let grid = Rc::new(ReachabilityGrid::build(city, None));
    let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), map);
    let mut routes = Vec::new();
    let mut branches_of_node = OrderedMap::new();
    for tiles in along {
        let mut route: Vec<Cell> = tiles
            .iter()
            .map(|tile| map.route_cells().cell_of(*tile))
            .collect();
        route.dedup();
        routes.push(route);
        for tile in tiles {
            branches_of_node.insert(grid.node_at(*tile), vec![0]);
        }
    }
    let grown = GrownRoutes {
        branches: vec![RouteBranch {
            area: Cell::default(),
            routes,
        }],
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
        // Her one route, from its far end to her: the whole of the sidewalk she is on.
        let along: Vec<Cell> = (0..80).rev().map(|x| Cell::new(x, 2)).collect();
        let routes = routes_through(&map, &[along]);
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
            routes: Some(&self.routes),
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

    /// Her at `place`, with the picture round her as she sees it.
    pub(super) fn stand_her_at(&mut self, place: Vec2) {
        let half = tuning::VIEW_HALF_EXTENT;
        self.her.place = place;
        self.view.picture = Rect::at(place - half, half * 2.0);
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

/// Two streets across the screen and two up it with the blocks between them, as the lattice lays them, and her in the
/// middle of a block: on the upper sidewalk of a street across the screen, or on the left one of a street up it. The next
/// box is 160 px from her on the first, which her view reaches, and 192 px on the second, which it does not.
pub(super) fn crossroads(runs_up: bool) -> Street {
    crossroads_with(runs_up, |_| {})
}

/// The same with what `lay` lays on the map before it is finished.
pub(super) fn crossroads_with(runs_up: bool, lay: impl FnOnce(&mut CityDraft)) -> Street {
    let mut street = Street::new();
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let tile = |x, y| {
        let into = lattice.offsets_at(Cell::new(x, y));
        let is_road = |street: &base::StreetSection, offset: i32| street.is_road(offset.into());
        match (into.x >= 0, into.y >= 0) {
            (false, false) => '#',
            (true, true) => '=',
            (true, false) if is_road(lattice.up(), into.x) => '=',
            (false, true) if is_road(lattice.across(), into.y) => '=',
            _ => '.',
        }
    };
    let rows: Vec<String> = (0..60)
        .map(|y| (0..60).map(|x| tile(x, y)).collect())
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut map = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    lay(&mut map);
    street.ground = FakeCity::new(map.finish());
    let block = Vec2::new(1056.0, 1056.0);
    let place = if runs_up {
        Vec2::new(lattice.up().start_px(1) + 20.0, block.y())
    } else {
        Vec2::new(block.x(), lattice.across().start_px(1) + 20.0)
    };
    street.stand_her_at(place);
    street
}

/// Legs that go straight on from wherever they are asked, but where a test shuts them, each written down with its heading.
pub(super) struct StraightOn<'a> {
    pub(super) shut: Box<dyn Fn(Vec2, Vec2) -> bool + 'a>,
    pub(super) asked: RefCell<Vec<(Vec2, Vec2)>>,
}

impl<'a> StraightOn<'a> {
    pub(super) fn but_where(shut: impl Fn(Vec2, Vec2) -> bool + 'a) -> Self {
        Self {
            shut: Box::new(shut),
            asked: RefCell::default(),
        }
    }
}

impl LaysLegs for StraightOn<'_> {
    fn next_leg(&self, _: WhatStands<'_>, _: &dyn MayGoOn, asked: &LegAsk) -> Vec<Vec2> {
        self.asked.borrow_mut().push((asked.at, asked.heading));
        if (self.shut)(asked.at, asked.heading) {
            return Vec::new();
        }
        vec![asked.at, asked.at + asked.heading * 200.0]
    }
    fn leg_out_by(
        &self,
        _: WhatStands<'_>,
        _: &dyn MayGoOn,
        asked: &LegAsk,
        out: Vec2,
    ) -> Vec<Vec2> {
        vec![asked.at, asked.at + out * 64.0]
    }
    fn driven(&self, _: WhatStands<'_>, _: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2> {
        path.to_vec()
    }
}

/// Starts of which a test says which rule refuses which place, and from where there is a way to her; else as [`FakeWays`].
pub(super) struct Starts<'a> {
    pub(super) refused: Box<dyn Fn(StartRule, Vec2) -> bool + 'a>,
    pub(super) has_a_way: bool,
    /// The way of the thing with each question whether it comes to her.
    pub(super) asked_ways: RefCell<Vec<Vec2>>,
    ways: FakeWays,
}

impl<'a> Starts<'a> {
    pub(super) fn but_where(refused: impl Fn(StartRule, Vec2) -> bool + 'a) -> Self {
        Self {
            refused: Box::new(refused),
            has_a_way: true,
            asked_ways: RefCell::default(),
            ways: FakeWays::default(),
        }
    }
}

impl WhereToStart for Starts<'_> {
    fn allows(&self, _: Sight<'_>, rules: &[StartRule], _: &StartAsk, at: Vec2) -> bool {
        !rules.iter().any(|rule| (self.refused)(*rule, at))
    }
    fn is_open_where_legal(&self, _: Sight<'_>, _: &StartAsk, _: Cell) -> bool {
        true
    }
    fn comes_to_her(&self, _: Sight<'_>, _: &StartAsk, _: Vec2, way: Vec2) -> bool {
        self.asked_ways.borrow_mut().push(way);
        self.has_a_way
    }
    fn start_out_of_sight(
        &self,
        sight: Sight<'_>,
        asked: &StartAsk,
        bearings: &[Vec2],
        may_walk_round: bool,
    ) -> Option<Start> {
        self.ways
            .start_out_of_sight(sight, asked, bearings, may_walk_round)
    }
    fn across_the_street(&self, _: Sight<'_>, asked: &StartAsk) -> Vec2 {
        asked.her
    }
    fn just_out_of_sight(&self, _: Sight<'_>, _: Rect, her: Vec2, way: Vec2) -> Vec2 {
        her + way * 400.0
    }
}

/// A judge that writes down what it is asked: which row, on which tiles, and where the plans stand that it is judged among.
#[derive(Default)]
pub(super) struct Watched {
    pub(super) judge: FakePlaces,
    pub(super) prepared: u32,
    pub(super) asked: Vec<(&'static str, Vec<Cell>, Vec<Vec2>)>,
}

impl PlaceJudge for Watched {
    fn prepare(&mut self) {
        self.prepared += 1;
    }
    fn read_ahead(&mut self, _: &[&EventPlan]) {}
    fn offer_on(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        tiles: &[Cell],
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        let among_places = among.iter().map(|plan| plan.placed_at()).collect();
        self.asked.push((row.id(), tiles.to_vec(), among_places));
        self.judge.offer_on(city, row, location, tiles, among)
    }
    fn offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        self.judge.offer(city, row, location, among)
    }
    fn go_on_with_offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        self.judge.go_on_with_offer(city, row, location, among)
    }
    fn ground(&self) -> Rc<dyn GroundForRows> {
        self.judge.ground()
    }
    fn scale(&mut self, city: CityNow<'_>, row: &Rc<EventDef>, location: &Location) -> f64 {
        self.judge.scale(city, row, location)
    }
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
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, map)
}
