//! What this crate's tests stand on: a town drawn by hand over the game's own streets, and everything lent for a call,
//! each a fake of `ports`.
//!
//! The town is four streets across by six up, houses between them, her door above the third street across and the power
//! station's door on the second. A test reads what was asked and done off the fakes.

use base::{
    BlockerRole, Cell, CellRect, CitySizes, OrderedMap, OrderedSet, RunTrace, StreetId,
    StreetLattice, StreetSide, Vec2,
};
use facts::{
    CityDraft, CityFixtures, CityMap, CityNow, Corridor, EventPlan, FireStreets, FoundCorridor,
    Gates, GrownRoutes, Moves, ReachabilityGrid, RouteBranch, RouteTree, RunState, TrafficSignals,
    WorldMap,
};
use ports::{
    AroundHer, BuildAsk, BuildsPlans, FakeClock, FakeCrowd, FakeDawn, FakeEvents, FakeFronts,
    FakeLegs, FakePark, FakePlaces, FakePlans, FakeReach, FakeSender, FakeStreet, FakeWays,
    FrontStop, GroundAndPlans, GroundForRows, GroundWeights, HerNow, SeenGround, WarningBoard,
};
use rows::{EventCatalogue, EventDef, Fixture, PictureSizes, fixture::Kind as FixtureKind};
use std::cell::RefCell;
use std::rc::Rc;

use crate::BesideHer;

pub(crate) mod old_ground;

pub(crate) const TILES_UP: i32 = 6;
pub(crate) const TILES_ACROSS: i32 = 4;

/// The tiles from her door's tile below to the near end of each way along her street, as the room is given.
#[derive(Clone, Debug, Default)]
pub(crate) struct FakeRoom {
    pub east: u32,
    pub west: u32,
    /// What it builds, wherever it is asked to.
    pub plan: Option<EventPlan>,
    /// What it builds on each of these tiles and no other, where any is named.
    pub table: Vec<(Cell, EventPlan)>,
}

impl BuildsPlans for FakeRoom {
    fn build(&self, _: CityNow<'_>, ask: &BuildAsk, _: &mut base::Random) -> Option<EventPlan> {
        if !self.table.is_empty() {
            let built = self.table.iter().find(|(tile, _)| *tile == ask.tile);
            return built.map(|(_, plan)| plan.clone());
        }
        self.plan.clone()
    }
    fn room_along(&self, _: CityNow<'_>, _: Cell, way: Cell) -> u32 {
        if way == Cell::RIGHT {
            self.east
        } else {
            self.west
        }
    }
}

pub(crate) fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// The tiles a street across begins at, its top sidewalk: `index` 0 is the top of the town.
pub(crate) fn across_start(lattice: &StreetLattice, index: i32) -> i32 {
    i32::try_from(lattice.across().period()).expect("a period") * index
}

pub(crate) fn up_start(lattice: &StreetLattice, index: i32) -> i32 {
    i32::try_from(lattice.up().period()).expect("a period") * index
}

/// Her door's tile: in the house above the third street across, two tiles into the third block.
pub(crate) fn door_tile(lattice: &StreetLattice) -> Cell {
    let width = i32::try_from(lattice.up().width()).expect("a width");
    Cell::new(
        up_start(lattice, 2) + width + 2,
        across_start(lattice, 2) - 1,
    )
}

/// The tile of the station's door: on the top sidewalk of the second street across, five blocks along.
pub(crate) fn station_tile(lattice: &StreetLattice) -> Cell {
    let width = i32::try_from(lattice.up().width()).expect("a width");
    Cell::new(up_start(lattice, 4) + width + 3, across_start(lattice, 1))
}

/// The town's letters, streets both ways and houses between.
fn letters(lattice: &StreetLattice) -> Vec<String> {
    let wide = up_start(lattice, TILES_UP);
    let deep = across_start(lattice, TILES_ACROSS);
    let door = door_tile(lattice);
    (0..deep)
        .map(|y| {
            (0..wide)
                .map(|x| {
                    let up = lattice.up().offset_at(i64::from(x));
                    let across = lattice.across().offset_at(i64::from(y));
                    if Cell::new(x, y) == door {
                        return 'H';
                    }
                    let road_up = up >= 0 && lattice.up().is_road(up);
                    let road_across = across >= 0 && lattice.across().is_road(across);
                    match (up >= 0, across >= 0) {
                        (false, false) => '#',
                        (true, false) => {
                            if road_up {
                                '='
                            } else {
                                '.'
                            }
                        }
                        (false, true) => {
                            if road_across {
                                '='
                            } else {
                                '.'
                            }
                        }
                        (true, true) => {
                            if road_up && road_across {
                                '='
                            } else if road_up || road_across {
                                'x'
                            } else {
                                '.'
                            }
                        }
                    }
                })
                .collect()
        })
        .collect()
}

/// What a test changes on the town before it is finished.
pub(crate) fn town_with(write: impl FnOnce(&mut CityDraft, &StreetLattice)) -> CityMap {
    let lattice = lattice();
    let lines = letters(&lattice);
    let rows: Vec<&str> = lines.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    write(&mut draft, &lattice);
    draft.finish()
}

/// The town with the station's door.
pub(crate) fn town() -> CityMap {
    town_with(|draft, lattice| {
        let door = station_tile(lattice);
        let street = StreetId {
            junction: Cell::new(4, 1),
            runs_up: false,
        };
        draft.record_power_station(
            CellRect::new(4, 0, 2, 1),
            street,
            CellRect::new(door.x, door.y, 2, 1),
        );
    })
}

/// A route tree with one route: the cells of the tiles `tiles`, in their order.
pub(crate) fn route_along(map: &CityMap, today: &facts::Today, tiles: &[Cell]) -> RouteTree {
    let city = CityNow { map, today };
    let grid = Rc::new(ReachabilityGrid::build(city, None));
    let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), map);
    let mut route: Vec<Cell> = tiles
        .iter()
        .map(|&tile| map.route_cells().cell_of(tile))
        .collect();
    route.dedup();
    let grown = GrownRoutes {
        branches: vec![RouteBranch {
            area: Cell::default(),
            routes: vec![route],
        }],
        parents: OrderedMap::new(),
        branches_of_node: tiles
            .iter()
            .map(|&tile| (grid.node_at(tile), vec![0]))
            .collect(),
        home_nodes: Vec::new(),
        home_street: None,
        streets: Vec::new(),
        adopted: Vec::new(),
        end_tiles: OrderedSet::new(),
    };
    RouteTree::grown(grown, grid, corridor, map)
}

/// Everything lent to the happenings, to read and to change between two calls.
#[derive(Clone)]
pub(crate) struct Stage {
    pub city: ports::FakeCity,
    pub her: HerNow,
    pub rows: EventCatalogue,
    pub sizes: PictureSizes,
    pub routes: RouteTree,
    pub fires: FireStreets,
    pub run: RunState,
    pub view: SeenGround,
    pub ways: FakeWays,
    pub dawn: FakeStreet,
    pub builds: FakeRoom,
    pub legs: FakeLegs,
    pub fronts: FakeFronts,
    pub lights: TrafficSignals,
    pub clock: FakeClock,
    pub plans: FakePlans,
    pub judge: FakePlaces,
    pub book: FakePlaces,
    pub draw: FakeDawn,
    pub reach: FakeReach,
    pub events: FakeEvents,
    pub warnings: WarningBoard,
    pub fronts_do: Vec<ports::FrontOrder>,
    pub moves: Moves,
    pub gates: Gates,
    pub told: Vec<ports::Told>,
    pub trace: RunTrace,
    pub sender: FakeSender,
    pub crowd: FakeCrowd,
    pub cordon: KeptCordon,
    pub park: FakePark,
    /// The siting asked in place of [`Stage::ways`], where a test holds what is asked and by which rule.
    pub siting: Option<Siting>,
    /// The one row the ground is offered to, where a test holds which row it is asked by.
    pub offered_to: Option<&'static str>,
}

/// The stage's ground, offered to one row alone, as the streets name their ground for some rows and none for others.
struct OfferedTo<'a> {
    row: &'static str,
    all: &'a FakeStreet,
}

impl GroundForRows for OfferedTo<'_> {
    fn offers_for(&self, row: &Rc<EventDef>, side: Option<StreetSide>) -> &[(Cell, f64)] {
        if row.id() == self.row {
            self.all.offers_for(row, side)
        } else {
            &[]
        }
    }
    fn offers_for_role(&self, _: &Rc<EventDef>, _: BlockerRole) -> &[(Cell, f64)] {
        panic!("not asked")
    }
    fn fronts_short_of_road(&self, _: &Rc<EventDef>) -> &[Cell] {
        panic!("not asked")
    }
    fn stops_for(&self, _: CityNow<'_>, _: Vec2, _: f64, _: Vec2) -> Vec<FrontStop> {
        panic!("not asked")
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        panic!("not asked")
    }
    fn may_hold_a_mast(&self, _: CityNow<'_>, _: Vec2) -> bool {
        panic!("not asked")
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        panic!("not asked")
    }
    fn is_a_wall_by_cost(&self, _: &Rc<EventDef>) -> bool {
        panic!("not asked")
    }
    fn weights(&self) -> GroundWeights {
        panic!("not asked")
    }
}

/// A siting that keeps what it is asked and is asked for nothing else. It allows a start under one rule alone, or,
/// handed answers, what they say of the rules and the place asked.
#[derive(Clone)]
pub(crate) struct Siting {
    pub yes_to: ports::StartRule,
    pub answers: Vec<(Vec<ports::StartRule>, Vec2, bool)>,
    pub asked: RefCell<Vec<Asked>>,
    /// The tiles a neighbor's walk may begin on, where a test says so: every question of a drawing is of those then.
    pub starts: Option<Vec<Cell>>,
    /// Whether a drawing is off her view is answered by the view itself, and every other rule holds.
    pub by_the_view: bool,
    /// Where somebody sent after her starts out of her sight, and where across the street; asked by no rule of its own.
    pub start: Option<ports::Start>,
    pub across: Vec2,
    /// The bearings of each look for a start out of her sight, and what was asked with them.
    pub looked_along: RefCell<Vec<Vec<Vec2>>>,
    pub looked_for: RefCell<Vec<ports::StartAsk>>,
    /// A rule that refuses one place, whatever else is answered.
    pub refused: Vec<(ports::StartRule, Vec2)>,
}

/// One question to a [`Siting`].
pub(crate) type Asked = (Vec<ports::StartRule>, ports::StartAsk, Vec2);

impl Siting {
    pub(crate) fn that_allows(yes_to: ports::StartRule) -> Self {
        Self {
            yes_to,
            answers: Vec::new(),
            asked: RefCell::default(),
            starts: None,
            by_the_view: false,
            start: None,
            across: Vec2::INF,
            refused: Vec::new(),
            looked_along: RefCell::default(),
            looked_for: RefCell::default(),
        }
    }
}

impl ports::WhereToStart for Siting {
    fn allows(
        &self,
        sight: ports::Sight<'_>,
        rules: &[ports::StartRule],
        ask: &ports::StartAsk,
        at: Vec2,
    ) -> bool {
        if let Some(starts) = &self.starts
            && ask.drawing.size != Vec2::ZERO
        {
            return starts.contains(&sight.world.world_to_tile(at));
        }
        self.asked.borrow_mut().push((rules.to_vec(), *ask, at));
        let refuses =
            |(rule, place): &(ports::StartRule, Vec2)| *place == at && rules.contains(rule);
        if self.refused.iter().any(refuses) {
            return false;
        }
        if self.by_the_view {
            let drawn = base::Rect::at(at + ask.drawing.position, ask.drawing.size);
            return rules != [ports::StartRule::DrawingOffTheView] || !sight.view.sees_any(drawn);
        }
        if self.answers.is_empty() {
            return rules == [self.yes_to];
        }
        let answer = self.answers.iter().find(|(of, place, _)| {
            of == rules
                && place.x().to_bits() == at.x().to_bits()
                && place.y().to_bits() == at.y().to_bits()
        });
        // A question the old game never asked is answered no, and the test that holds what was asked names it.
        answer.is_some_and(|line| line.2)
    }
    fn is_open_where_legal(&self, _: ports::Sight<'_>, _: &ports::StartAsk, tile: Cell) -> bool {
        let starts = self
            .starts
            .as_ref()
            .expect("asked of a neighbor's start alone");
        starts.contains(&tile)
    }
    fn comes_to_her(&self, _: ports::Sight<'_>, _: &ports::StartAsk, _: Vec2, _: Vec2) -> bool {
        panic!("not asked")
    }
    fn start_out_of_sight(
        &self,
        _: ports::Sight<'_>,
        asked: &ports::StartAsk,
        bearings: &[Vec2],
        _: bool,
    ) -> Option<ports::Start> {
        self.looked_along.borrow_mut().push(bearings.to_vec());
        self.looked_for.borrow_mut().push(*asked);
        self.start
    }
    fn across_the_street(&self, _: ports::Sight<'_>, _: &ports::StartAsk) -> Vec2 {
        self.across
    }
    fn just_out_of_sight(&self, _: ports::Sight<'_>, _: base::Rect, _: Vec2, _: Vec2) -> Vec2 {
        panic!("not asked")
    }
}

/// A cordon that keeps what it was sent up with and every step it was given.
#[derive(Clone, Default)]
pub(crate) struct KeptCordon {
    pub round: Option<Cell>,
    pub shut: Vec<Cell>,
    pub steps: Vec<f64>,
    pub seen: ports::CordonSeen,
}

impl ports::Cordon for KeptCordon {
    fn go_up(&mut self, _: CityNow<'_>, park: Cell, day_shut: &[Cell]) {
        self.round = Some(park);
        self.shut = day_shut.to_vec();
        self.steps.clear();
    }
    fn step(&mut self, delta: f64, _: &mut AroundHer<'_>, _: &mut dyn ports::ParkFolk) {
        self.steps.push(delta);
    }
    fn come_down(&mut self, _: &mut facts::Today, _: &mut facts::Moves) {
        self.round = None;
    }
    fn is_closed(&self) -> bool {
        false
    }
    fn shuts(&self, _: Vec2) -> bool {
        false
    }
    fn is_empty_of_people(&self) -> bool {
        true
    }
    fn seen(&self) -> &ports::CordonSeen {
        &self.seen
    }
}

/// The block boarded up, and the day it was, as the city's arcs save it.
pub(crate) fn moved_on(stage: &Stage, block: Cell) -> Option<i64> {
    let kept = stage.run.attempt_spend().block_arcs().to_data();
    let days = kept.get("changed_on").and_then(base::Json::as_list);
    days.expect("the days of the moves")
        .iter()
        .find(|day| {
            let is = |name, part: i32| {
                day.get(name).and_then(base::Json::as_i64) == Some(i64::from(part))
            };
            is("x", block.x) && is("y", block.y)
        })
        .and_then(|day| day.get("v").and_then(base::Json::as_i64))
}

/// The day the shops of [`shops`] would board up on their own.
pub(crate) const SHOPS_BOARD_UP_ON: i64 = 13;

/// A town with a shop waiting to board up in each of `blocks`, all in the row below the third street across, and her on
/// the sidewalk above them at its western end. Her route is that sidewalk, listed from its eastern end home.
pub(crate) fn shops(blocks: &[Cell]) -> Stage {
    let map = town_with(|draft, _| {
        for &block in blocks {
            let shop = facts::BlockPlan::of(base::BlockPurpose::Commercial).then(
                base::BlockPurpose::BoardedUp,
                SHOPS_BOARD_UP_ON,
                base::BlockCause::Scheduled,
            );
            draft.plan_block(block, shop);
        }
    });
    let mut stage = Stage::on(map);
    stage.run.start_run(7);
    let lattice = lattice();
    let row =
        across_start(&lattice, 2) + i32::try_from(lattice.across().width()).expect("tiles") - 1;
    let tiles: Vec<Cell> = (0..up_start(&lattice, TILES_UP))
        .rev()
        .map(|x| Cell::new(x, row))
        .collect();
    stage.routes = route_along(&stage.city.map, &stage.city.today, &tiles);
    stage.her.place = stage.city.tile_to_world(Cell::new(1, row));
    stage
}

/// What a market on `block` stands in: its lot and the sidewalk round it.
pub(crate) fn frontage(stage: &Stage, block: Cell) -> base::Rect {
    let sidewalk = i32::try_from(stage.city.map.lattice().sidewalk()).expect("tiles");
    let lot = stage.city.map.lot_rect(block).grow(sidewalk);
    stage.city.tile_rect_to_world(lot)
}

/// A town with a street lamp where a body of `row_id` put down on `tile` would stand, so that its foot is under it.
pub(crate) fn town_with_a_lamp_under(row_id: &str, tile: Cell) -> CityMap {
    let stage = Stage::on(town());
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let row = stage.rows.by_id(row_id).expect("a row");
    let at = city.tile_to_world(tile);
    let facing = facts::unplanned_heading(&city, &row, at);
    let stands = facts::BodyStance::of(&city, &row, at, facing).pieces()[0].center();
    town_with(|draft, _| {
        let lamp = Fixture::in_a_crossing(FixtureKind::StreetLamp, stands, tile, Cell::LEFT);
        draft.lay_fixtures(CityFixtures::new(&[lamp], lattice().grid()));
    })
}

/// The baked sizes of the game's pictures, which a drawing's box is worked out from.
pub(crate) fn baked_sizes() -> PictureSizes {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    let json = base::Json::parse(&text).expect("JSON");
    PictureSizes::read(&json).expect("the pictures' sizes")
}

impl Stage {
    pub(crate) fn on(map: CityMap) -> Self {
        let lattice = lattice();
        let door = map.doorstep_world_position();
        let city = ports::FakeCity::new(map);
        let routes = route_along(&city.map, &city.today, &[]);
        let lights = TrafficSignals::new(&city.map);
        let draw = FakeDawn {
            draw_ahead: 320.0,
            ..FakeDawn::default()
        };
        Self {
            her: HerNow::standing(door, Vec2::new(0.0, 1.0)),
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &Rc::new(lattice)),
            sizes: PictureSizes::default(),
            routes,
            fires: FireStreets::default(),
            run: RunState::new(),
            view: SeenGround {
                picture: base::Rect::at(Vec2::ZERO, Vec2::ZERO),
                margin: 0.0,
                covered: None,
            },
            ways: FakeWays::default(),
            dawn: FakeStreet::default(),
            builds: FakeRoom {
                east: 200,
                west: 100,
                plan: None,
                table: Vec::new(),
            },
            legs: FakeLegs::default(),
            fronts: FakeFronts::default(),
            lights,
            clock: FakeClock::default(),
            plans: FakePlans::default(),
            judge: FakePlaces::default(),
            book: FakePlaces::default(),
            draw,
            reach: FakeReach::default(),
            events: FakeEvents::default(),
            warnings: WarningBoard::default(),
            fronts_do: Vec::new(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            trace: RunTrace::new(),
            sender: FakeSender::default(),
            crowd: FakeCrowd::default(),
            cordon: KeptCordon::default(),
            park: FakePark::default(),
            siting: None,
            offered_to: None,
            city,
        }
    }

    /// Lends the whole of it for one call.
    pub(crate) fn lend<T>(
        &mut self,
        call: impl FnOnce(&mut AroundHer<'_>, &mut BesideHer<'_>) -> T,
    ) -> T {
        let mut beside_park = FakePark::default();
        std::mem::swap(&mut beside_park, &mut self.park);
        // The kept walk of the park's ground and the park's people are one fake, lent apart.
        let mut kept = beside_park.clone();
        let mut folk = beside_park;
        let offered = self.offered_to.map(|row| OfferedTo {
            row,
            all: &self.dawn,
        });
        let mut around = AroundHer {
            her: &self.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: Some(&self.routes),
            first_days_route: None,
            fires: &self.fires,
            run: &mut self.run,
            view: &self.view,
            ways: &self.ways,
            starts: match &self.siting {
                Some(siting) => siting,
                None => &self.ways,
            },
            ground: match &offered {
                Some(one) => one,
                None => &self.dawn,
            },
            builds: &self.builds,
            legs: &self.legs,
            fronts: &self.fronts,
            lands: None,
            lights: &self.lights,
            clock: &self.clock,
            on: GroundAndPlans {
                ground: &mut self.city,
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
            passers_by: &mut self.crowd,
            warnings: &mut self.warnings,
            fronts_do: &mut self.fronts_do,
            trace: &mut self.trace,
        };
        let mut beside = BesideHer {
            sender: &mut self.sender,
            cordon: &mut self.cordon,
            folk: &mut folk,
            park_ground: &mut kept,
        };
        let answer = call(&mut around, &mut beside);
        folk.laid = kept.laid;
        self.park = folk;
        answer
    }

    /// The lines the log was given, by their text.
    pub(crate) fn said(&mut self) -> Vec<String> {
        self.trace
            .take()
            .into_iter()
            .map(|note| note.text)
            .collect()
    }
}
