//! What this crate's tests stand on: a town drawn by hand over the game's own streets, and everything lent for a call,
//! each a fake of `ports`.
//!
//! The town is four streets across by six up, houses between them, her door above the third street across and the power
//! station's door on the second. A test reads what was asked and done off the fakes.

use base::{
    Cell, CellRect, CitySizes, OrderedMap, OrderedSet, RunTrace, StreetId, StreetLattice, Vec2,
};
use facts::{
    CityDraft, CityMap, CityNow, Corridor, EventPlan, FireStreets, FoundCorridor, Gates,
    GrownRoutes, Moves, ReachabilityGrid, RouteBranch, RouteTree, RunState, TrafficSignals,
};
use ports::{
    AroundHer, BuildAsk, BuildsPlans, FakeClock, FakeCordon, FakeCrowd, FakeDawn, FakeEvents,
    FakeFronts, FakeLegs, FakePark, FakePlaces, FakePlans, FakeReach, FakeSender, FakeStreet,
    FakeWays, GroundAndPlans, HerNow, SeenGround, WarningBoard,
};
use rows::{EventCatalogue, PictureSizes};
use std::rc::Rc;

use crate::BesideHer;

pub(crate) const TILES_UP: i32 = 6;
pub(crate) const TILES_ACROSS: i32 = 4;

/// The tiles from her door's tile below to the near end of each way along her street, as the room is given.
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct FakeRoom {
    pub east: u32,
    pub west: u32,
}

impl BuildsPlans for FakeRoom {
    fn build(&self, _: CityNow<'_>, _: &BuildAsk, _: &mut base::Random) -> Option<EventPlan> {
        None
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
    pub cordon: FakeCordon,
    pub park: FakePark,
    /// The one rule of a start that is answered yes, where a test holds which rule is asked.
    pub only_rule: Option<OnlyRule>,
}

/// A siting that allows a start under one rule alone, and is asked for nothing else.
#[derive(Clone, Copy)]
pub(crate) struct OnlyRule(pub ports::StartRule);

impl ports::WhereToStart for OnlyRule {
    fn allows(
        &self,
        _: ports::Sight<'_>,
        rules: &[ports::StartRule],
        _: &ports::StartAsk,
        _: Vec2,
    ) -> bool {
        rules == [self.0]
    }
    fn is_open_where_legal(&self, _: ports::Sight<'_>, _: &ports::StartAsk, _: Cell) -> bool {
        panic!("not asked")
    }
    fn comes_to_her(&self, _: ports::Sight<'_>, _: &ports::StartAsk, _: Vec2, _: Vec2) -> bool {
        panic!("not asked")
    }
    fn start_out_of_sight(
        &self,
        _: ports::Sight<'_>,
        _: &ports::StartAsk,
        _: &[Vec2],
        _: bool,
    ) -> Option<ports::Start> {
        panic!("not asked")
    }
    fn across_the_street(&self, _: ports::Sight<'_>, _: &ports::StartAsk) -> Vec2 {
        panic!("not asked")
    }
    fn just_out_of_sight(&self, _: ports::Sight<'_>, _: base::Rect, _: Vec2, _: Vec2) -> Vec2 {
        panic!("not asked")
    }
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
            cordon: FakeCordon::default(),
            park: FakePark::default(),
            only_rule: None,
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
        let mut around = AroundHer {
            her: &self.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: &self.routes,
            first_days_route: None,
            fires: &self.fires,
            run: &mut self.run,
            view: &self.view,
            ways: &self.ways,
            starts: match &self.only_rule {
                Some(only) => only,
                None => &self.ways,
            },
            ground: &self.dawn,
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
