//! **A day written down by hand, for the rules of the phases.** The city is the whole lattice of streets round blocks of
//! buildings, with her home notched into the first block and three parks, one with a playground. The other parts are fakes that
//! answer from what a test sets and keep what they were asked.

use crate::{Given, Made, Standing};
use base::{
    BlockPurpose, Cell, CellRect, CitySizes, Random, Rect, RunTrace, StreetLattice, TileType, Vec2,
};
use facts::{
    BlockLayout, BlockPlan, CalmAreas, CityDraft, CityMap, CityNow, CityState, Corridor,
    DawnWishes, DayWalk, EventPlan, FireStreets, Location, LocationKind, PlanId, Scar, Segment,
    Today, TutorialRoute, WorldMap,
};
use ports::{
    BuildAsk, BuildsPlans, DawnsDraw, DayPaths, DayReach, DrawAsk, FakeMakers, FakePlaces,
    GroundForRows, JudgeAsk, LocationId, MakesBags, MakesTheDraw, MakesTheRules, PlaceBook,
    PlaceJudge, RoomLeft, RoomOnTheStreet, RulesAsk, StreetRule, ViewBag,
};
use rows::{DaySpec, EventCatalogue, EventDef, PlacementView};
use std::cell::RefCell;
use std::rc::Rc;

pub(crate) const PARK: Cell = Cell::new(3, 3);
pub(crate) const OTHER_PARK: Cell = Cell::new(6, 6);
pub(crate) const THIRD_PARK: Cell = Cell::new(8, 2);

pub(crate) fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// The playground, in a corner of the other park.
pub(crate) fn playground() -> CellRect {
    let lot = lattice().block_rect(OTHER_PARK);
    CellRect::at(lot.position + Cell::new(1, 1), Cell::new(4, 4))
}

/// The city, with what a test lays besides.
pub(crate) fn city(change: impl FnOnce(&mut CityDraft, &StreetLattice)) -> CityMap {
    let lattice = lattice();
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let offsets = lattice.offsets_at(tile);
        if offsets.x < 0 && offsets.y < 0 {
            continue;
        }
        let road = (offsets.x >= 0 && lattice.up().is_road(i64::from(offsets.x)))
            || (offsets.y >= 0 && lattice.across().is_road(i64::from(offsets.y)));
        let kind = if road {
            TileType::Road
        } else {
            TileType::Sidewalk
        };
        draft.set_tile(tile, kind);
    }
    let first = lattice.block_rect(Cell::ZERO);
    let home = CellRect::new(first.position.x + 2, first.end().y - 2, 2, 2);
    draft.lay_home(home);
    draft.fill_rect(home, TileType::Home);
    for block in [PARK, OTHER_PARK, THIRD_PARK] {
        let lot = lattice.block_rect(block);
        draft.plan_block(block, BlockPlan::of(BlockPurpose::Park));
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(lot);
        if block == OTHER_PARK {
            layout.carve_playground(playground());
        }
        draft.carve_block(block, layout);
        draft.fill_rect(lot, TileType::Park);
    }
    change(&mut draft, &lattice);
    draft.repaint();
    draft.finish()
}

pub(crate) fn segment(from: (i32, i32), runs_across: bool) -> Segment {
    Segment::new(&lattice(), Cell::new(from.0, from.1), runs_across)
}

/// The street her door opens onto.
pub(crate) fn her_street() -> Segment {
    segment((0, 1), true)
}

/// A walk whose routes run over every cell of `streets`.
pub(crate) fn walk_along(
    map: &CityMap,
    today: &Today,
    streets: &[Segment],
    start: Vec2,
) -> DayWalk {
    let now = CityNow { map, today };
    let grid = Rc::new(facts::ReachabilityGrid::build(now, None));
    let mut found = facts::FoundCorridor {
        node_depth: vec![Corridor::DEEP as u8; grid.node_count() as usize],
        home_street: Some(her_street().key()),
        ..facts::FoundCorridor::default()
    };
    for street in streets {
        for tile in street.tile_rect().cells() {
            let node = grid.node_at(tile);
            if node >= 0 {
                found.node_depth[node as usize] = 0;
            }
        }
        found.segment_depth.insert(street.key(), 0);
    }
    DayWalk::Escape(Box::new(facts::EscapeWalk {
        streets: streets.iter().map(Segment::key).collect(),
        tiles: base::OrderedSet::default(),
        street_tiles: base::OrderedSet::default(),
        end_tiles: base::OrderedSet::default(),
        starts_in: Some(her_street().key()),
        start,
        ends: Vec::new(),
        corridor: Some(Corridor::new(found, grid, map)),
    }))
}

/// A place of the day's book: of a street where `street` is named, on `tiles`.
pub(crate) fn location(
    street: Option<Segment>,
    kind: LocationKind,
    view: PlacementView,
    tiles: CellRect,
) -> Location {
    let at = lattice().grid().rect_of(tiles).center();
    Location::new(street, 1, tiles, at, view, true, kind, CellRect::default())
}

/// The streets the routes of these tests run along: across the city, away from her door.
pub(crate) fn route() -> Vec<Segment> {
    (0..8).map(|x| segment((x, 5), true)).collect()
}

/// A stretch of the carriageway and sidewalks of a street, as long as a section.
pub(crate) fn stretch(street: &Segment, along: i32) -> CellRect {
    let ground = street.tile_rect();
    CellRect::at(
        ground.position + Cell::new(along, 0),
        Cell::new(3, ground.size.y),
    )
}

/// Day 13 with a section beside the routes on each of `grounds`, on the street of each, and a ground that offers the
/// roadblock all of it.
pub(crate) fn roadblock_day(map: facts::CityMap, grounds: &[(Segment, i32)]) -> Day {
    let mut day = Day::on(13, map);
    day.walk = walk_along(
        &day.map,
        &day.today,
        &route(),
        day.map.stepping_out_position(),
    );
    let places = grounds.iter().map(|(street, along)| {
        location(
            Some(*street),
            LocationKind::Section,
            PlacementView::RouteAdjacent,
            stretch(street, *along),
        )
    });
    let places: Vec<_> = places.collect();
    let offered: Vec<Cell> = places
        .iter()
        .flat_map(|place| day.map.rect_tiles(place.tiles()))
        .collect();
    day.book(places);
    day.offer(offered);
    day
}

pub(crate) fn two_sections() -> [(Segment, i32); 2] {
    [(segment((1, 5), true), 4), (segment((5, 5), true), 4)]
}

/// Builds the row it is asked for in the middle of the tile it is asked on, but on the tiles it is told to refuse.
#[derive(Clone, Default)]
pub(crate) struct Builder {
    pub refuses: Vec<Cell>,
    pub asked: RefCell<Vec<(String, Cell, CellRect)>>,
    /// The first number of the draws each build was handed.
    pub drew: RefCell<Vec<f64>>,
}

impl BuildsPlans for Builder {
    fn build(&self, city: CityNow<'_>, asked: &BuildAsk, draws: &mut Random) -> Option<EventPlan> {
        self.asked
            .borrow_mut()
            .push((asked.row.id().to_owned(), asked.tile, asked.within));
        self.drew.borrow_mut().push(draws.randf());
        let is_built = !self.refuses.contains(&asked.tile);
        is_built.then(|| EventPlan::new(&asked.row, city.tile_to_world(asked.tile), &[]))
    }
    fn room_along(&self, _: CityNow<'_>, _: Cell, _: Cell) -> u32 {
        0
    }
}

/// What a judge was set to judge by.
#[derive(Clone, Debug, PartialEq)]
pub(crate) struct Judged {
    pub she_starts_at: Option<Vec2>,
    pub takes_the_roomiest: bool,
    pub keeps_routes_on_the_run: bool,
    pub passes_todays_bodies: bool,
    pub day: i64,
    pub seed: i64,
    pub has_a_corridor: bool,
    pub standing: usize,
    pub sack_piles: Vec<Cell>,
}

/// What the day's rules and judges were told beside the settings: what each question was asked among, by the rows of
/// those plans.
#[derive(Clone, Default)]
pub(crate) struct Told {
    /// The role and the tile of each question of room.
    pub rooms: Vec<(base::BlockerRole, Cell)>,
    pub lines_among: Vec<Vec<String>>,
    pub offered_among: Vec<Vec<String>>,
    /// What stands, of each set of rules that keeps her walk open.
    pub walk_stands: Vec<Vec<String>>,
    /// Whether the ground for rows was made with the day's routes.
    pub ground_has_a_corridor: Vec<bool>,
    /// Whether the rule off the routes has them, and the home street it was told of.
    pub off_the_routes: Vec<(bool, CellRect)>,
    /// How many plans stood when the ground and her paths were asked for.
    pub paths_of: Vec<usize>,
    /// The tiles her paths were asked from, the circle's middle and its width.
    pub paths_over: Vec<(Vec<Cell>, Vec2, f64)>,
    /// Where each body stood that the paths of the last ask were made with besides, the first first.
    pub paths_with: Vec<Vec2>,
}

fn rows_of(among: &[&EventPlan]) -> Vec<String> {
    among.iter().map(|plan| plan.row_id()).collect()
}

/// What a set of the day's rules was asked to hold.
#[derive(Clone, Debug, PartialEq)]
pub(crate) struct Ruled {
    pub has_a_corridor: bool,
    pub doors: Vec<Vec2>,
    pub notices_one_at_a_time: bool,
    pub keeps_her_walk_open: bool,
    pub keeps_the_main_road_open: bool,
    pub has_the_fires: bool,
    pub judges_what_is_drawn: bool,
}

/// What the fakes were asked while a dawn ran.
#[derive(Clone, Default)]
pub(crate) struct Heard {
    /// The calm ground each set of the day's rules was told to leave alone.
    pub left_alone: Vec<Vec<Rect>>,
    pub quiet: Vec<Vec<Rect>>,
    pub judges: Vec<Judged>,
    pub ruled: Vec<Ruled>,
    /// Whether the ground for rows keeps the streets round her door clear.
    pub from_her_door: Vec<bool>,
    /// The day, the seed and whether it has routes, of the draw.
    pub draw_ask: Option<(i64, i64, bool)>,
    /// The rows of the draw and how many plans it is judged among.
    pub drawn: Option<(Vec<&'static str>, usize)>,
    pub told: Told,
}

/// Every maker at once: the answers a test sets, and what was asked.
#[derive(Clone, Default)]
pub(crate) struct Makers {
    pub fakes: FakeMakers,
    /// Tiles the day's rules leave no room on.
    pub no_room: Vec<Cell>,
    /// Tiles they leave some room on and not all of it.
    pub little_room: Vec<Cell>,
    /// How far apart the day's rules hold two that stand, in px.
    pub apart: f64,
    /// Tiles whose plan would take her line from her.
    pub takes_her_line: Vec<Cell>,
    /// Tiles the judge of places refuses.
    pub refused: Vec<Cell>,
    /// Tiles a park's own rule offers no row.
    pub no_park_ground: Vec<Cell>,
    /// The ground of each role, where a test gives the roles their own; with none, every role has the whole ground.
    pub role_ground: Vec<(base::BlockerRole, Vec<(Cell, f64)>)>,
    /// The fronts whose road is too short.
    pub short_of_road: Vec<Cell>,
    /// What her paths reach round a circle with this middle; a circle not named reaches every tile asked from.
    pub paths_round: Vec<(Vec2, Vec<Cell>)>,
    pub heard: Rc<RefCell<Heard>>,
}

/// The day's rules: room everywhere but on the tiles named.
struct Rules {
    no_room: Vec<Cell>,
    little_room: Vec<Cell>,
    apart: f64,
    takes_her_line: Vec<Cell>,
    heard: Rc<RefCell<Heard>>,
}

impl RoomOnTheStreet for Rules {
    fn room(
        &mut self,
        _: CityNow<'_>,
        plan: &EventPlan,
        role: base::BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> RoomLeft {
        self.heard.borrow_mut().told.rooms.push((role, tile));
        let is_crowded = among
            .iter()
            .any(|other| other.placed_at().distance_to(plan.placed_at()) < self.apart);
        let is_refused = is_crowded || self.no_room.contains(&tile);
        RoomLeft {
            room: if is_refused {
                f64::NEG_INFINITY
            } else if self.little_room.contains(&tile) {
                1.0
            } else {
                f64::INFINITY
            },
            is_the_grounds: false,
        }
    }
    fn go_on_with_room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: base::BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> Option<RoomLeft> {
        Some(self.room(city, candidate, role, tile, among))
    }
    fn role_it_takes(
        &self,
        _: CityNow<'_>,
        _: &EventPlan,
        role: base::BlockerRole,
    ) -> base::BlockerRole {
        role
    }
    fn keeps_her_lines(
        &mut self,
        city: CityNow<'_>,
        plan: &EventPlan,
        among: &[&EventPlan],
    ) -> bool {
        let told = rows_of(among);
        self.heard.borrow_mut().told.lines_among.push(told);
        !self
            .takes_her_line
            .contains(&city.world_to_tile(plan.placed_at()))
    }
    fn keep_quiet(&mut self, ground: &[Rect]) {
        self.heard.borrow_mut().quiet.push(ground.to_vec());
    }
    fn round(&self, _: &EventPlan, among: &[&EventPlan]) -> Vec<usize> {
        (0..among.len()).collect()
    }
}

impl MakesTheRules for Makers {
    fn ground(
        &self,
        _: CityNow<'_>,
        corridor: Option<&Corridor>,
        from_her_door: bool,
    ) -> Rc<dyn GroundForRows> {
        let mut heard = self.heard.borrow_mut();
        heard.from_her_door.push(from_her_door);
        heard.told.ground_has_a_corridor.push(corridor.is_some());
        drop(heard);
        Rc::new(self.ground_for_rows())
    }
    fn room(&self, _: CityNow<'_>, asked: &RulesAsk<'_>) -> Box<dyn RoomOnTheStreet> {
        self.heard.borrow_mut().ruled.push(Ruled {
            has_a_corridor: asked.corridor.is_some(),
            doors: asked.doors.to_vec(),
            notices_one_at_a_time: asked.notices_one_at_a_time,
            keeps_her_walk_open: asked.keeps_her_walk_open.is_some(),
            keeps_the_main_road_open: asked.keeps_the_main_road_open,
            has_the_fires: asked.fires.is_some(),
            judges_what_is_drawn: asked.judges_what_is_drawn,
        });
        if asked.judges_what_is_drawn {
            let left = asked.leave_alone.to_vec();
            self.heard.borrow_mut().left_alone.push(left);
        }
        if let Some((standing, _)) = asked.keeps_her_walk_open {
            let stands = standing.iter().map(EventPlan::row_id).collect();
            self.heard.borrow_mut().told.walk_stands.push(stands);
        }
        Box::new(Rules {
            no_room: self.no_room.clone(),
            little_room: self.little_room.clone(),
            apart: self.apart,
            takes_her_line: self.takes_her_line.clone(),
            heard: Rc::clone(&self.heard),
        })
    }
    fn park_ground(&self, _: CityNow<'_>) -> Box<dyn StreetRule> {
        Box::new(ParkGround {
            refused: self.no_park_ground.clone(),
        })
    }
    fn off_the_routes(
        &self,
        city: CityNow<'_>,
        corridor: Option<&Corridor>,
        home_street: CellRect,
    ) -> Box<dyn StreetRule> {
        let told = (corridor.is_some(), home_street);
        self.heard.borrow_mut().told.off_the_routes.push(told);
        self.fakes.off_the_routes(city, corridor, home_street)
    }
}

/// The ground for rows: the fake street's, with each role's own ground and the fronts short of road as a test set
/// them.
#[derive(Clone)]
pub(crate) struct Ground {
    street: ports::FakeStreet,
    roles: Vec<(base::BlockerRole, Vec<(Cell, f64)>)>,
    short_of_road: Vec<Cell>,
}

impl GroundForRows for Ground {
    fn offers_for(&self, row: &Rc<EventDef>, side: Option<base::StreetSide>) -> &[(Cell, f64)] {
        self.street.offers_for(row, side)
    }
    fn offers_for_role(&self, row: &Rc<EventDef>, role: base::BlockerRole) -> &[(Cell, f64)] {
        let own = self.roles.iter().find(|(of, _)| *of == role);
        match own {
            Some((_, offers)) => offers,
            None if self.roles.is_empty() => self.street.offers_for_role(row, role),
            None => &[],
        }
    }
    fn fronts_short_of_road(&self, _: &Rc<EventDef>) -> &[Cell] {
        &self.short_of_road
    }
    fn stops_for(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        within: f64,
        burning: Vec2,
    ) -> Vec<ports::FrontStop> {
        self.street.stops_for(city, at, within, burning)
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        self.street.mast_sites()
    }
    fn may_hold_a_mast(&self, city: CityNow<'_>, at: Vec2) -> bool {
        self.street.may_hold_a_mast(city, at)
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        self.street.posters_go_up_at()
    }
    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool {
        self.street.is_a_wall_by_cost(row)
    }
    fn weights(&self) -> ports::GroundWeights {
        self.street.weights()
    }
}

impl Makers {
    /// The ground for rows as the test set it.
    pub fn ground_for_rows(&self) -> Ground {
        Ground {
            street: self.fakes.street.clone(),
            roles: self.role_ground.clone(),
            short_of_road: self.short_of_road.clone(),
        }
    }
}

/// Her paths as a test names them: straight to each tile asked from that is not shut, but round a circle the test
/// answers for.
struct Paths {
    shut: Vec<Cell>,
    with: Vec<Vec2>,
    round: Vec<(Vec2, Vec<Cell>)>,
    heard: Rc<RefCell<Heard>>,
}

impl DayPaths for Paths {
    fn is_shut(&self, tile: Cell) -> bool {
        self.shut.contains(&tile)
    }
    fn with_more(&self, _: CityNow<'_>, more: &[&EventPlan]) -> Box<dyn DayPaths> {
        let more = more.iter().map(|plan| plan.placed_at());
        Box::new(Self {
            shut: self.shut.clone(),
            with: self.with.iter().copied().chain(more).collect(),
            round: self.round.clone(),
            heard: Rc::clone(&self.heard),
        })
    }
    fn paths_over(
        &self,
        _: CityNow<'_>,
        from: &[Cell],
        center: Vec2,
        radius: f64,
    ) -> Vec<(Cell, f64)> {
        let told = (from.to_vec(), center, radius);
        let heard = &mut self.heard.borrow_mut().told;
        heard.paths_over.push(told);
        heard.paths_with.clone_from(&self.with);
        let named = self.round.iter().find(|(at, _)| *at == center);
        let reached = named.map_or(from, |(_, tiles)| tiles);
        reached.iter().map(|tile| (*tile, 0.0)).collect()
    }
}

/// A park's own rule: one list, of the tiles that are not refused.
struct ParkGround {
    refused: Vec<Cell>,
}

impl StreetRule for ParkGround {
    fn allows(&self, _: CityNow<'_>, _: &EventPlan, tile: Cell, _: &[&EventPlan]) -> bool {
        !self.refused.contains(&tile)
    }
    fn lists_best_first(&self, _: CityNow<'_>, _: &EventDef, tiles: &[Cell]) -> Vec<Vec<Cell>> {
        let kept: Vec<Cell> = tiles
            .iter()
            .copied()
            .filter(|tile| !self.refused.contains(tile))
            .collect();
        if kept.is_empty() {
            Vec::new()
        } else {
            vec![kept]
        }
    }
}

/// A judge that stands a row on the first tile it is offered that the test does not refuse.
struct Judge {
    refused: Vec<Cell>,
    heard: Rc<RefCell<Heard>>,
}

impl PlaceJudge for Judge {
    fn prepare(&mut self) {}
    fn read_ahead(&mut self, _: &[&EventPlan]) {}
    fn offer_on(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        _: &Location,
        tiles: &[Cell],
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        let told = rows_of(among);
        self.heard.borrow_mut().told.offered_among.push(told);
        let tile = tiles.iter().find(|tile| !self.refused.contains(tile))?;
        Some(EventPlan::new(row, city.tile_to_world(*tile), &[]))
    }
    fn offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        let tiles: Vec<Cell> = location.tiles().cells().collect();
        self.offer_on(city, row, location, &tiles, among)
    }
    fn go_on_with_offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        Some(self.offer(city, row, location, among))
    }
    fn scale(&mut self, _: CityNow<'_>, _: &Rc<EventDef>, _: &Location) -> f64 {
        1.0
    }
    fn ground(&self) -> Rc<dyn GroundForRows> {
        unreachable!("only the draw asks it")
    }
}

/// The fake book, its places told as well who holds them: the fake keeps that beside them.
struct Book(FakePlaces);

impl PlaceBook for Book {
    fn holding(&self, tile: Cell, kind: TileType) -> Option<LocationId> {
        self.0.holding(tile, kind)
    }
    fn all(&self) -> Vec<LocationId> {
        self.0.all()
    }
    fn open(&self) -> Vec<LocationId> {
        let mut open = self.0.all();
        open.retain(|id| self.0.get(*id).is_some_and(Location::is_open));
        open
    }
    fn sections_in(&self, view: PlacementView) -> Vec<LocationId> {
        self.0.sections_in(view)
    }
    fn get(&self, id: LocationId) -> Option<&Location> {
        self.0.get(id)
    }
    fn held_by(&self, id: LocationId) -> Option<PlanId> {
        self.0.held_by(id)
    }
    fn record(&mut self, id: LocationId, plan: Option<PlanId>) {
        self.0.record(id, plan);
        self.0.places[id.0 as usize].0.record(plan);
    }
    fn assign(&mut self, id: LocationId, plan: PlanId) {
        self.0.assign(id, plan);
        self.0.places[id.0 as usize].0.take(plan);
    }
    fn hold_for_the_wall(&mut self, id: LocationId) {
        self.0.hold_for_the_wall(id);
    }
    fn take_for_her_walk(&mut self, id: LocationId, plan: PlanId) {
        self.0.take_for_her_walk(id, plan);
    }
    fn give_back(&mut self, id: LocationId, plan: PlanId) {
        self.0.give_back(id, plan);
    }
    fn standing_writes(&self) -> u64 {
        self.0.standing_writes()
    }
}

impl MakesTheDraw for Makers {
    fn book(&self, _: CityNow<'_>, _: &DayWalk) -> Box<dyn PlaceBook> {
        Box::new(Book(self.fakes.places.clone()))
    }
    fn judge(
        &self,
        asked: &JudgeAsk<'_>,
        _: Rc<dyn BuildsPlans>,
        _: Rc<dyn GroundForRows>,
        _: Box<dyn RoomOnTheStreet>,
    ) -> Box<dyn PlaceJudge> {
        self.heard.borrow_mut().judges.push(Judged {
            she_starts_at: asked.she_starts_at,
            takes_the_roomiest: asked.takes_the_roomiest,
            keeps_routes_on_the_run: asked.keeps_routes_on_the_run,
            passes_todays_bodies: asked.passes_todays_bodies,
            day: asked.day,
            seed: asked.seed,
            has_a_corridor: asked.corridor.is_some(),
            standing: asked.standing.len(),
            sack_piles: asked.sack_piles.to_vec(),
        });
        Box::new(Judge {
            refused: self.refused.clone(),
            heard: Rc::clone(&self.heard),
        })
    }
    fn draw(
        &self,
        city: CityNow<'_>,
        asked: &DrawAsk<'_>,
        book: &dyn PlaceBook,
        judge: Box<dyn PlaceJudge>,
        bags: &dyn MakesBags,
    ) -> Box<dyn DawnsDraw> {
        let rows = asked.rows.iter().map(|row| row.id()).collect();
        self.heard.borrow_mut().drawn = Some((rows, asked.placed.len()));
        let told = (
            asked.spec.day_number(),
            asked.seed,
            asked.corridor.is_some(),
        );
        self.heard.borrow_mut().draw_ask = Some(told);
        self.fakes.draw(city, asked, book, judge, bags)
    }
    fn reach(&self, city: CityNow<'_>, placed: &[&EventPlan]) -> Box<dyn DayReach> {
        self.fakes.reach(city, placed)
    }
    fn paths(&self, _: CityNow<'_>, placed: &[&EventPlan]) -> Box<dyn DayPaths> {
        self.heard.borrow_mut().told.paths_of.push(placed.len());
        Box::new(Paths {
            shut: self.fakes.paths.shut.clone(),
            with: Vec::new(),
            round: self.paths_round.clone(),
            heard: Rc::clone(&self.heard),
        })
    }
}

impl MakesBags for Makers {
    fn bag(&self, fill: &[(Option<&'static str>, u32)], seed: i64) -> Box<dyn ViewBag> {
        self.fakes.bag(fill, seed)
    }
    fn kept(&self) -> Rc<dyn MakesBags> {
        self.fakes.kept()
    }
}

/// A day as a test has it, everything a dawn may ask for held here.
#[derive(Clone)]
pub(crate) struct Day {
    pub map: CityMap,
    pub today: Today,
    pub rows: EventCatalogue,
    pub spec: DaySpec,
    pub walk: DayWalk,
    pub tutorial: Option<TutorialRoute>,
    /// The calm areas she settled in this act, the last first.
    pub used: Vec<Cell>,
    pub spent: Vec<String>,
    pub scars: Vec<Scar>,
    pub doors: Vec<Vec2>,
    pub standing: Vec<EventPlan>,
    pub sites: Vec<facts::MastSite>,
    pub sacks: Vec<Cell>,
    /// The tiles the resistance's task of the day is on.
    pub sent_to: Vec<Cell>,
    pub seed: i64,
    pub heat: i64,
    pub is_traced: bool,
    pub makes: Makers,
    pub builder: Rc<Builder>,
}

impl Day {
    /// Day `number` on the city as `city()` lays it, the routes along the street she lives on, and nothing placed,
    /// used or run before it.
    pub fn new(number: i64) -> Self {
        Self::on(number, city(|_, _| {}))
    }

    pub fn on(number: i64, map: CityMap) -> Self {
        let lattice = Rc::new(lattice());
        let mut today = Today::new(&map);
        today.repaint(
            &map,
            &CityState::new(),
            &DawnWishes::default(),
            &mut RunTrace::new(),
        );
        let walk = walk_along(&map, &today, &[her_street()], map.stepping_out_position());
        let mut makes = Makers::default();
        makes.fakes.street.room.otherwise(RoomLeft {
            room: f64::INFINITY,
            is_the_grounds: false,
        });
        Self {
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            spec: DaySpec::for_day(number, base::tuning::day_length(number)),
            map,
            today,
            walk,
            tutorial: None,
            used: Vec::new(),
            spent: Vec::new(),
            scars: Vec::new(),
            doors: Vec::new(),
            standing: Vec::new(),
            sites: Vec::new(),
            sacks: Vec::new(),
            sent_to: Vec::new(),
            seed: 4242,
            heat: 0,
            is_traced: false,
            makes,
            builder: Rc::new(Builder::default()),
        }
    }

    pub fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    pub fn middle_of(&self, tile: Cell) -> Vec2 {
        self.now().tile_to_world(tile)
    }

    /// Lends the day to `asked`, as the dawn is given it.
    pub fn lend<R>(&self, asked: impl FnOnce(&Given<'_>) -> R) -> R {
        let number = self.spec.day_number();
        let calm = CalmAreas::of(self.now(), &self.used, number, &self.sent_to);
        let (wall, seals) = self
            .standing
            .iter()
            .cloned()
            .partition(EventPlan::is_in_the_wall);
        let standing = Standing::of(seals, wall);
        let builds: Rc<dyn BuildsPlans> = self.builder.clone();
        let fires = FireStreets::default();
        asked(&Given {
            city: self.now(),
            spec: &self.spec,
            seed: self.seed,
            rows: &self.rows,
            walk: &self.walk,
            tutorial: self.tutorial.as_ref(),
            calm: &calm,
            spent_one_shots: &self.spent,
            scars: &self.scars,
            heat: self.heat,
            doors: &self.doors,
            fires: Some(&fires),
            standing: &standing,
            mast_sites: &self.sites,
            sack_piles: &self.sacks,
            is_traced: self.is_traced,
            makes_rules: &self.makes,
            makes_the_draw: &self.makes,
            makes_bags: &self.makes,
            builds: &builds,
        })
    }

    /// What the day is after `phases`.
    pub fn after(&self, phases: &[fn(&Given<'_>, &mut Made)]) -> Made {
        self.lend(|given| {
            let mut made = Made::new(given);
            for phase in phases {
                phase(given, &mut made);
            }
            made
        })
    }

    pub fn row(&self, id: &str) -> Rc<EventDef> {
        let row = self.rows.by_id(id).expect("a row of the catalogue");
        self.rows.heated(&row, self.heat)
    }

    pub fn plan(&self, id: &str, at: Vec2) -> EventPlan {
        EventPlan::new(&self.row(id), at, &[])
    }

    /// Sets the ground the day offers: every row on `tiles`, each once.
    pub fn offer(&mut self, tiles: impl IntoIterator<Item = Cell>) {
        self.makes.fakes.street.offers = tiles.into_iter().map(|tile| (tile, 1.0)).collect();
    }

    pub fn book(&mut self, places: impl IntoIterator<Item = Location>) {
        let places = places.into_iter().map(|place| (place, None));
        self.makes.fakes.places.places = places.collect();
    }
}

/// The rows of the plans, in their order.
pub(crate) fn ids(made: &Made) -> Vec<String> {
    let plans = made.events().placements();
    plans.iter().map(EventPlan::row_id).collect()
}

/// The tile each plan of the row `id` stands on.
pub(crate) fn tiles_of(day: &Day, made: &Made, id: &str) -> Vec<Cell> {
    let plans = made.events().placements().iter();
    plans
        .filter(|plan| plan.row_id() == id)
        .map(|plan| day.now().world_to_tile(plan.placed_at()))
        .collect()
}

/// The row of junctions the lesson walk runs along: the street above the park it passes.
const WALKED_JUNCTION_ROW: i32 = 3;

/// The junctions of the lesson walk, in the order she passes them.
pub(crate) fn lesson_junctions() -> [Cell; 5] {
    [1, 2, 3, 4, 5].map(|x| Cell::new(x, WALKED_JUNCTION_ROW))
}

/// The four lesson streets, in the order she walks them.
pub(crate) fn lesson_streets() -> [Segment; 4] {
    [1, 2, 3, 4].map(|x| segment((x, WALKED_JUNCTION_ROW), true))
}

/// A lesson walk: her own street, four streets east of it and the park `park`; with `remembered`, day 2's, which
/// passes the park of the day before at its third junction.
pub(crate) fn lesson_walk(map: &CityMap, park: Cell, remembered: Option<Cell>) -> TutorialRoute {
    let lattice = lattice();
    let streets = lesson_streets();
    let boxes: Vec<CellRect> = lesson_junctions()
        .iter()
        .map(|junction| lattice.box_rect(*junction))
        .collect();
    let mut units = Vec::new();
    for (line, rect) in boxes.iter().enumerate() {
        let street = streets.get(line).map(Segment::tile_rect);
        for (rect, is_street) in [(Some(*rect), false), (street, true)] {
            units.extend(rect.map(|rect| facts::WalkUnit {
                rect,
                step: Cell::RIGHT,
                starts_after: 0,
                is_street,
            }));
        }
    }
    let day = if remembered.is_some() {
        rows::day_spec::TutorialWalk::Second
    } else {
        rows::day_spec::TutorialWalk::First
    };
    let layout = rows::tutorial_lessons::layout_for(day);
    let mut lessons = base::OrderedMap::new();
    for lesson in [
        rows::tutorial_lessons::Lesson::AShutSidewalk,
        rows::tutorial_lessons::Lesson::NoiseWithLessRoom,
        rows::tutorial_lessons::Lesson::CrossingWithCars,
        rows::tutorial_lessons::Lesson::TimingTheYeller,
    ] {
        lessons.insert(lesson, layout.street_of(lesson));
    }
    let laid = facts::LaidLessonWalk {
        doorstep_street: her_street().key(),
        junctions: lesson_junctions().to_vec(),
        lesson_streets: streets.iter().map(Segment::key).collect(),
        lessons,
        sides: vec![0, 0, 0, 0],
        also_open: Vec::new(),
        left_open: vec![lattice.box_rect(Cell::new(7, WALKED_JUNCTION_ROW))],
        park_block: park,
        park_rect: map.calm_area_rect(park),
        park_street: None,
        remembered_park: remembered
            .map_or_else(CellRect::default, |block| map.calm_area_rect(block)),
        units,
        slots: layout.slots().to_vec(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: base::OrderedMap::new(),
        kept_ground: base::OrderedSet::default(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, map)
}
