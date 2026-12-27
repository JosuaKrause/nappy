//! What stands in for the other parts while a recorded dawn is planned: every answer is the old game's, found by its
//! question. A question it was not asked is told as a fault, and answered with nothing.

use super::files::{
    self, City, Day, field, list, maybe, place, plan, role_of, said, tile, whole, yes,
};
use base::{
    BlockerRole, Cell, CellRect, Json, OrderedSet, Random, Rect, StreetSide, TileType, Vec2,
};
use facts::plan::placing::blocked_by;
use facts::{CityNow, Corridor, DayWalk, EventPlan, Location, LocationKind, PlanId, WorldMap};
use ports::{
    BuildAsk, BuildsPlans, DawnsDraw, DayPaths, DayReach, DrawAsk, FakeDawn, FakePlaces, FrontStop,
    GroundForRows, GroundWeights, JudgeAsk, LocationId, MakesBags, MakesTheDraw, MakesTheRules,
    PlaceBook, PlaceJudge, RoomLeft, RoomOnTheStreet, RulesAsk, StreetRule,
};
use rows::{EventDef, PlacementView};
use std::cell::{Cell as Now, RefCell};
use std::collections::BTreeMap;
use std::rc::Rc;

/// Who holds a place.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Holder {
    Nobody,
    /// Drawn, with nothing on it.
    Empty,
    Wall,
    Plan(u32),
}

/// One phase of the old game: what it left.
#[derive(Clone, Default)]
pub struct Phase {
    pub name: String,
    pub added: Vec<EventPlan>,
    pub changed: Vec<(usize, Holder)>,
    pub notes: Vec<(String, String)>,
}

/// A row at a place, on these tiles or on all of them, among so many plans.
type Offered = (String, usize, Vec<Cell>, usize);
/// A roadblock built on a tile: where it stands, by which way and which way it faces.
type Built = (Vec2, Vec<Vec2>, Vec2);

/// How many lists of a park's tiles there are, and the first that has each tile.
type Listed = (usize, Vec<Option<usize>>);

/// A scene's row asked for at a tile after the dawn: what the ground of the old game held of the tile, and what the old
/// game answered.
#[derive(Clone)]
pub struct Recipe {
    pub row: String,
    pub tile: Cell,
    /// Whether the row's ground has it, the ground of its role, and whether it is a front short of road.
    pub ground: [bool; 3],
    /// `stands`, or why it cannot.
    pub answer: String,
    pub role: Option<BlockerRole>,
}

/// The questions of one dawn with their answers.
#[derive(Default)]
pub struct Asked {
    places: Vec<Location>,
    /// Whether the day's walk has routes, and the street her door opens onto.
    walk: (bool, CellRect),
    /// Whether the day keeps the streets round her door clear.
    from_her_door: bool,
    phases: Vec<Phase>,
    /// The phase that runs now.
    now: Now<usize>,
    faults: RefCell<Vec<String>>,
    /// The day's rules: the ground left alone, one notice at a time, her walk kept open, the main road kept open.
    rules: Option<(Vec<Rect>, bool, bool, bool)>,
    /// The ground kept quiet, and the phase that said so.
    quiet: Vec<Rect>,
    quiet_from: usize,
    /// Rules were made that have to be told of the quiet ground and are not yet.
    owes_quiet: Now<bool>,
    own: BTreeMap<(String, i64), Vec<(Cell, f64)>>,
    /// By the phase: where she starts, whether the roomiest is taken, whether routes stay on their run.
    judges: BTreeMap<usize, (Option<Vec2>, bool, bool)>,
    offers: BTreeMap<Offered, Option<EventPlan>>,
    /// By row, place and how many are placed: whether it is off the routes, whether it keeps her lines too.
    stands: BTreeMap<(String, [u32; 2], usize), (bool, bool)>,
    /// By row and the tiles in their order: how many lists, and the first that has each tile.
    parks: BTreeMap<(String, Vec<Cell>), Listed>,
    built: BTreeMap<Cell, Option<Built>>,
    /// By tile and how many stand: whether there is room, and the role it takes.
    rooms: BTreeMap<(Cell, usize), (bool, BlockerRole)>,
    /// By the roadblock's tile and how many are placed.
    covers: BTreeMap<(Cell, usize), Vec<Cell>>,
    recipes: Vec<Recipe>,
    drawn_rows: RefCell<Vec<&'static str>>,
    judged_among: RefCell<Vec<PlanId>>,
}

fn bits(at: Vec2) -> [u32; 2] {
    [at.x.to_bits(), at.y.to_bits()]
}

/// The tiles of the map that have a number, with it.
fn numbered(runs: &Json, wide: i32) -> Vec<(Cell, i64)> {
    let mut found = Vec::new();
    let mut at = 0;
    for run in files::wholes(runs).chunks(2) {
        for next in at..at + run[0] as i32 {
            if run[1] != 0 {
                found.push((Cell::new(next % wide, next / wide), run[1]));
            }
        }
        at += run[0] as i32;
    }
    found
}

impl Asked {
    pub fn read(city: &City, day: &Day, lines: &str) -> Self {
        let mut asked = Self {
            places: files::places(city, day),
            walk: (
                day.walk.corridor().is_some(),
                city.map.home_street().tile_rect(),
            ),
            from_her_door: day.spec.keeps_the_home_streets_clear(),
            ..Self::default()
        };
        let wide = city.map.size_in_tiles().x;
        let area = |of: &Json| {
            let part =
                |line: usize| facts::record::from_bits(&list(of)[line]).expect("a number's bits");
            Rect::new(part(0), part(1), part(2), part(3))
        };
        for line in lines.lines() {
            let line = Json::parse(line).expect("a line of JSON");
            let line = list(&line);
            let word = |at: usize| said(&line[at]).to_owned();
            let count = |at: usize| whole(&line[at]) as usize;
            let made = |at: usize| maybe(&line[at]).map(|told| plan(city, day.day, told));
            let runs = |at: usize| numbered(&line[at], wide);
            let this = asked.phases.len().saturating_sub(1);
            match said(&line[0]) {
                "phase" => asked.phases.push(Phase {
                    name: word(1),
                    ..Phase::default()
                }),
                "end" => {
                    let phase = &mut asked.phases[this];
                    phase.added = list(&line[2])
                        .iter()
                        .map(|told| plan(city, day.day, told))
                        .collect();
                    phase.changed = list(&line[3]).iter().map(changed).collect();
                }
                "note" => asked.phases[this].notes.push((word(1), word(2))),
                "rules" => {
                    let alone = list(&line[1]).iter().map(area).collect();
                    asked.rules = Some((alone, yes(&line[2]), yes(&line[3]), yes(&line[4])));
                }
                "quiet" => {
                    asked.quiet = list(&line[1]).iter().map(area).collect();
                    asked.quiet_from = this;
                }
                "own" => {
                    let offers = runs(3)
                        .into_iter()
                        .map(|(at, times)| (at, times as f64))
                        .collect();
                    asked.own.insert((word(1), whole(&line[2])), offers);
                }
                "judge" => {
                    let set = (maybe(&line[1]).map(place), yes(&line[2]), yes(&line[3]));
                    asked.judges.insert(this, set);
                }
                "offer" => {
                    let question = (word(1), count(2), files::tiles(&line[3]), count(4));
                    asked.offers.insert(question, made(5));
                }
                "stands" => {
                    let question = (word(1), bits(place(&line[2])), count(3));
                    asked
                        .stands
                        .insert(question, (yes(&line[4]), yes(&line[5])));
                }
                "park" => {
                    let mut order = runs(3);
                    order.sort_unstable_by_key(|(_, number)| *number);
                    let order = order.into_iter().map(|(at, _)| at).collect();
                    let first = word(4)
                        .chars()
                        .map(|of| of.to_digit(10).map(|n| n as usize))
                        .collect();
                    asked.parks.insert((word(1), order), (count(2), first));
                }
                "unbuilt" => {
                    asked.built.insert(tile(&line[1]), None);
                }
                "room" => {
                    let at = tile(&line[1]);
                    let way = list(&line[6]).iter().map(place).collect();
                    asked
                        .built
                        .insert(at, Some((place(&line[5]), way, place(&line[7]))));
                    asked
                        .rooms
                        .insert((at, count(2)), (yes(&line[3]), role_of(whole(&line[4]))));
                }
                "covers" => {
                    let near = runs(3).into_iter().map(|(at, _)| at).collect();
                    asked.covers.insert((tile(&line[1]), count(2)), near);
                }
                "recipe" => {
                    let role = whole(&line[7]);
                    asked.recipes.push(Recipe {
                        row: word(1),
                        tile: tile(&line[2]),
                        ground: [yes(&line[3]), yes(&line[4]), yes(&line[5])],
                        answer: word(6),
                        role: (role >= 0).then(|| role_of(role)),
                    });
                }
                other => panic!("no line of the kind {other:?}"),
            }
        }
        asked
    }

    pub fn recipes(&self) -> &[Recipe] {
        &self.recipes
    }

    /// The day's book of places as the dawn began it.
    pub fn book(&self) -> Box<dyn PlaceBook> {
        let places = self.places.iter().map(|place| (place.clone(), None));
        Box::new(Book(FakePlaces {
            places: places.collect(),
            ..FakePlaces::default()
        }))
    }

    /// The phase `line` of the old order runs from here on.
    pub fn begin(&self, line: usize) -> &Phase {
        self.now.set(line);
        &self.phases[line]
    }

    fn tell(&self, what: String) {
        self.faults.borrow_mut().push(what);
    }

    /// The first thing that was asked and not in the old game.
    pub fn fault(&self) -> Option<String> {
        if self.owes_quiet.get() {
            self.tell("the rules are not told of the quiet ground".to_owned());
        }
        self.faults.borrow().first().cloned()
    }

    /// The draw was made for the rows and the plans the old game made it for. A plan owed to her walk has no place yet and is
    /// among none: the draw leaves it out when it first reads them, and the recorder looked after that.
    pub fn holds_the_draw(&self, day: &Day, plans: &[EventPlan]) -> Result<(), String> {
        let mut rows: Vec<&str> = list(field(&day.locations, "rows"))
            .iter()
            .map(said)
            .collect();
        let mut ours = self.drawn_rows.borrow().clone();
        rows.sort_unstable();
        ours.sort_unstable();
        if ours != rows {
            return Err(format!("{}: the units draw {ours:?}, was {rows:?}", day.at));
        }
        let among = files::wholes(field(&day.locations, "judged_among"));
        let ours = self.judged_among.borrow();
        let ours = ours.iter().filter(|id| plans[id.0 as usize].is_placed());
        let ours: Vec<i64> = ours.map(|id| i64::from(id.0)).collect();
        if ours != among {
            return Err(format!(
                "{}: the units are judged among {ours:?}, was {among:?}",
                day.at
            ));
        }
        Ok(())
    }
}

fn changed(of: &Json) -> (usize, Holder) {
    let holder = &list(of)[1];
    let holder = match holder.as_str() {
        Some("wall") => Holder::Wall,
        Some("empty") => Holder::Empty,
        Some(other) => panic!("no holder {other:?}"),
        None => Holder::Plan(whole(holder) as u32),
    };
    (whole(&list(of)[0]) as usize, holder)
}

fn how_many_are_placed(among: &[&EventPlan]) -> usize {
    among
        .iter()
        .filter(|plan| !files::stands_beside(plan))
        .count()
}

/// Every maker, builder and judge at once, over one dawn's answers.
#[derive(Clone)]
pub struct Answered(pub Rc<Asked>);

impl MakesTheRules for Answered {
    fn ground(
        &self,
        _: CityNow<'_>,
        corridor: Option<&Corridor>,
        from_her_door: bool,
    ) -> Rc<dyn GroundForRows> {
        let asked = &self.0;
        if (corridor.is_some(), from_her_door) != (asked.walk.0, asked.from_her_door) {
            asked.tell("the ground for rows is not made for the day's routes".to_owned());
        }
        Rc::new(self.clone())
    }
    fn room(&self, _: CityNow<'_>, asked: &RulesAsk<'_>) -> Box<dyn RoomOnTheStreet> {
        // The judge of her lines alone is asked for before the day's own and judges nothing that is drawn.
        if asked.judges_what_is_drawn {
            let is_said = !self.0.quiet.is_empty() && self.0.now.get() > self.0.quiet_from;
            self.0.owes_quiet.set(is_said);
            let ours = (
                asked.leave_alone.to_vec(),
                asked.notices_one_at_a_time,
                asked.keeps_her_walk_open.is_some(),
                asked.keeps_the_main_road_open,
            );
            if self.0.rules.as_ref() != Some(&ours) {
                self.0
                    .tell(format!("the rules are {ours:?}, was {:?}", self.0.rules));
            }
        }
        Box::new(Rules {
            answers: self.clone(),
            quiet: Vec::new(),
        })
    }
    fn park_ground(&self, _: CityNow<'_>) -> Box<dyn StreetRule> {
        Box::new(self.clone())
    }
    fn off_the_routes(
        &self,
        _: CityNow<'_>,
        corridor: Option<&Corridor>,
        home_street: CellRect,
    ) -> Box<dyn StreetRule> {
        if (corridor.is_some(), home_street) != self.0.walk {
            self.0
                .tell("the rule off the routes is not told of them and her street".to_owned());
        }
        Box::new(self.clone())
    }
}

impl StreetRule for Answered {
    fn allows(&self, _: CityNow<'_>, candidate: &EventPlan, _: Cell, _: &[&EventPlan]) -> bool {
        self.stands(candidate, None).0
    }
    fn lists_best_first(&self, _: CityNow<'_>, row: &EventDef, tiles: &[Cell]) -> Vec<Vec<Cell>> {
        let question = (row.id().to_owned(), tiles.to_vec());
        let Some((lists, first)) = self.0.parks.get(&question) else {
            self.0.tell(format!(
                "a park's {} tiles for {} were not asked about",
                tiles.len(),
                row.id()
            ));
            return Vec::new();
        };
        let in_list = |list: usize| {
            let kept = tiles
                .iter()
                .zip(first)
                .filter(move |(_, at)| at.is_some_and(|at| at <= list));
            kept.map(|(tile, _)| *tile).collect()
        };
        (0..*lists).map(in_list).collect()
    }
}

impl Answered {
    /// Whether the row is off the routes and keeps her lines. The first half is asked with no plans, so it is found by
    /// row and place, among however many.
    fn stands(&self, plan: &EventPlan, among: Option<usize>) -> (bool, bool) {
        let from = (plan.row_id(), bits(plan.placed_at()), among.unwrap_or(0));
        let to = (from.0.clone(), from.1, among.unwrap_or(usize::MAX));
        let found = self.0.stands.range(from..=to).next();
        found.map_or_else(
            || {
                self.0.tell(format!(
                    "{} at {:?} was not asked about",
                    plan.row_id(),
                    plan.placed_at()
                ));
                (false, false)
            },
            |(_, answer)| *answer,
        )
    }
}

struct Rules {
    answers: Answered,
    quiet: Vec<Rect>,
}

impl RoomOnTheStreet for Rules {
    fn room(
        &mut self,
        _: CityNow<'_>,
        _: &EventPlan,
        _: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> RoomLeft {
        let asked = &self.answers.0;
        let found = asked.rooms.get(&(tile, among.len()));
        if found.is_none() {
            asked.tell(format!(
                "the room at {tile:?} among {} was not asked about",
                among.len()
            ));
        }
        let has_room = found.is_some_and(|(has_room, _)| *has_room);
        RoomLeft {
            room: if has_room {
                f64::INFINITY
            } else {
                f64::NEG_INFINITY
            },
            is_the_grounds: false,
        }
    }
    fn go_on_with_room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> Option<RoomLeft> {
        Some(self.room(city, candidate, role, tile, among))
    }
    fn role_it_takes(
        &self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
    ) -> BlockerRole {
        let tile = city.world_to_tile(candidate.placed_at());
        let mut rooms = self.answers.0.rooms.range((tile, 0)..=(tile, usize::MAX));
        rooms.next().map_or(role, |(_, (_, takes))| *takes)
    }
    fn keeps_her_lines(
        &mut self,
        _: CityNow<'_>,
        candidate: &EventPlan,
        among: &[&EventPlan],
    ) -> bool {
        let placed = how_many_are_placed(among);
        self.answers.stands(candidate, Some(placed)).1
    }
    fn keep_quiet(&mut self, ground: &[Rect]) {
        self.answers.0.owes_quiet.set(false);
        self.quiet.extend_from_slice(ground);
        if self.quiet != self.answers.0.quiet {
            self.answers
                .0
                .tell(format!("{} areas are kept quiet", self.quiet.len()));
        }
    }
    fn round(&self, _: &EventPlan, among: &[&EventPlan]) -> Vec<usize> {
        (0..among.len()).collect()
    }
}

impl GroundForRows for Answered {
    fn offers_for(&self, row: &Rc<EventDef>, _: Option<StreetSide>) -> &[(Cell, f64)] {
        self.own(row, -1)
    }
    fn offers_for_role(&self, row: &Rc<EventDef>, role: BlockerRole) -> &[(Cell, f64)] {
        let number = (0..4).find(|number| role_of(*number) == role);
        self.own(row, number.expect("a role"))
    }
    fn fronts_short_of_road(&self, _: &Rc<EventDef>) -> &[Cell] {
        &[]
    }
    fn stops_for(&self, _: CityNow<'_>, _: Vec2, _: f64, _: Vec2) -> Vec<FrontStop> {
        Vec::new()
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        &[]
    }
    fn may_hold_a_mast(&self, _: CityNow<'_>, _: Vec2) -> bool {
        false
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        &[]
    }
    fn is_a_wall_by_cost(&self, _: &Rc<EventDef>) -> bool {
        false
    }
    fn weights(&self) -> GroundWeights {
        GroundWeights::default()
    }
}

impl Answered {
    fn own(&self, row: &Rc<EventDef>, role: i64) -> &[(Cell, f64)] {
        let found = self.0.own.get(&(row.id().to_owned(), role));
        if found.is_none() {
            self.0.tell(format!(
                "the ground of {} for the role {role} was not asked about",
                row.id()
            ));
        }
        found.map_or(&[], Vec::as_slice)
    }
}

impl BuildsPlans for Answered {
    fn build(&self, _: CityNow<'_>, asked: &BuildAsk, _: &mut Random) -> Option<EventPlan> {
        let Some(found) = self.0.built.get(&asked.tile) else {
            self.0.tell(format!(
                "{} was not built at {:?}",
                asked.row.id(),
                asked.tile
            ));
            return None;
        };
        let (at, way, faces) = found.as_ref()?;
        let mut plan = EventPlan::new(&asked.row, *at, way);
        plan.face(*faces);
        Some(plan)
    }
    fn room_along(&self, _: CityNow<'_>, _: Cell, _: Cell) -> u32 {
        0
    }
}

impl MakesTheDraw for Answered {
    fn book(&self, _: CityNow<'_>, _: &DayWalk) -> Box<dyn PlaceBook> {
        let places = self.0.places.iter().map(|place| (place.clone(), None));
        Box::new(Book(FakePlaces {
            places: places.collect(),
            ..FakePlaces::default()
        }))
    }
    fn judge(
        &self,
        asked: &JudgeAsk<'_>,
        _: Rc<dyn BuildsPlans>,
        _: Rc<dyn GroundForRows>,
        _: Box<dyn RoomOnTheStreet>,
    ) -> Box<dyn PlaceJudge> {
        let ours = (
            asked.she_starts_at,
            asked.takes_the_roomiest,
            asked.keeps_routes_on_the_run,
        );
        let told = self.0.judges.get(&self.0.now.get());
        if told.is_some_and(|told| *told != ours) {
            self.0
                .tell(format!("a judge is set {ours:?}, was {told:?}"));
        }
        Box::new(self.clone())
    }
    fn draw(
        &self,
        _: CityNow<'_>,
        asked: &DrawAsk<'_>,
        _: &dyn PlaceBook,
        _: Box<dyn PlaceJudge>,
        _: &dyn MakesBags,
    ) -> Box<dyn DawnsDraw> {
        *self.0.drawn_rows.borrow_mut() = asked.rows.iter().map(|row| row.id()).collect();
        *self.0.judged_among.borrow_mut() = asked.placed.to_vec();
        Box::new(FakeDawn::default())
    }
    fn reach(&self, _: CityNow<'_>, _: &[&EventPlan]) -> Box<dyn DayReach> {
        unreachable!("no phase makes a whole reach")
    }
    fn paths(&self, city: CityNow<'_>, placed: &[&EventPlan]) -> Box<dyn DayPaths> {
        let stand = placed.iter().filter(|plan| plan.obstructs());
        let bodies: Vec<EventPlan> = stand.clone().map(|plan| (*plan).clone()).collect();
        let mut shut = blocked_by(city, &bodies);
        for tile in city.today.soft_sealed_tiles().iter() {
            shut.insert(*tile);
        }
        let feet = stand.map(|plan| {
            let foot = city.world_to_tile(plan.placed_at());
            (bits(plan.body_at()), foot)
        });
        Box::new(Reach {
            answers: self.clone(),
            shut,
            placed: how_many_are_placed(placed),
            feet: feet.collect(),
        })
    }
}

impl PlaceJudge for Answered {
    fn prepare(&mut self) {}
    fn read_ahead(&mut self, _: &[&EventPlan]) {}
    fn offer_on(
        &mut self,
        _: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        tiles: &[Cell],
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        let is_it =
            |place: &Location| place.tiles() == location.tiles() && place.kind() == location.kind();
        let line = self
            .0
            .places
            .iter()
            .position(is_it)
            .expect("a place of the day");
        let question = (
            row.id().to_owned(),
            line,
            tiles.to_vec(),
            how_many_are_placed(among),
        );
        let Some(answer) = self.0.offers.get(&question) else {
            self.0.tell(format!(
                "{} was not offered place {line}, {tiles:?}, among {}",
                question.0, question.3
            ));
            return None;
        };
        answer.clone()
    }
    fn offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        self.offer_on(city, row, location, &[], among)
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

/// The recorded places. What a place given away takes with it is as the contract says, and the old game's own changes hold
/// it to that after each phase.
struct Book(FakePlaces);

impl Book {
    fn beside(&self, id: LocationId, kind: LocationKind) -> Vec<LocationId> {
        let own = self.0.get(id).expect("a place of the day");
        let shares = |other: &LocationId| {
            let other = self.0.get(*other).expect("a place of the day");
            own.segment().is_some() && other.kind() == kind && own.shares_a_section_with(other)
        };
        self.0.all().into_iter().filter(shares).collect()
    }
    fn kind(&self, id: LocationId) -> LocationKind {
        self.0.get(id).expect("a place of the day").kind()
    }
    fn close_the_section_of(&mut self, id: LocationId) {
        if self.kind(id) == LocationKind::Sidewalk {
            for section in self.beside(id, LocationKind::Section) {
                if self
                    .0
                    .get(section)
                    .is_some_and(|place| !place.is_drawn() && !place.is_taken())
                {
                    self.record(section, None);
                }
            }
        }
    }
}

impl PlaceBook for Book {
    fn holding(&self, tile: Cell, kind: TileType) -> Option<LocationId> {
        let takes = |id: &LocationId| {
            let place = self.0.get(*id).expect("a place of the day");
            place.tiles().has_cell(tile) && place.takes(kind)
        };
        self.0.all().into_iter().find(takes)
    }
    fn all(&self) -> Vec<LocationId> {
        self.0.all()
    }
    fn open(&self) -> Vec<LocationId> {
        let mut open = self.0.all();
        open.retain(|id| self.0.get(*id).is_some_and(Location::is_open));
        // Of each street its sidewalks come first here, and its sections first among all.
        let street = |id: &LocationId| {
            let place = self.0.get(*id).expect("a place of the day");
            place.segment().map(|street| street.key())
        };
        let mut pieces: Vec<Vec<LocationId>> = Vec::new();
        for id in open {
            match pieces.last_mut() {
                Some(piece) if street(&piece[0]) == street(&id) && street(&id).is_some() => {
                    piece.push(id)
                }
                _ => pieces.push(vec![id]),
            }
        }
        for piece in &mut pieces {
            piece.sort_by_key(|id| self.kind(*id) == LocationKind::Section);
        }
        pieces.concat()
    }
    fn sections_in(&self, view: PlacementView) -> Vec<LocationId> {
        let mut sections = self.0.all();
        sections.retain(|id| {
            let place = self.0.get(*id).expect("a place of the day");
            place.kind() == LocationKind::Section
                && place.view() == view
                && place.is_available()
                && !place.is_taken()
        });
        sections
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
        let mut taken = vec![id];
        if self.kind(id) == LocationKind::Section {
            taken.extend(self.beside(id, LocationKind::Sidewalk));
        }
        for place in taken {
            self.0.assign(place, plan);
            self.0.places[place.0 as usize].0.take(plan);
        }
        self.close_the_section_of(id);
    }
    fn hold_for_the_wall(&mut self, id: LocationId) {
        self.0.hold_for_the_wall(id);
        if self.kind(id) == LocationKind::Section {
            for sidewalk in self.beside(id, LocationKind::Sidewalk) {
                self.0.hold_for_the_wall(sidewalk);
            }
        }
        self.close_the_section_of(id);
    }
    fn take_for_her_walk(&mut self, _: LocationId, _: PlanId) {
        unreachable!("nobody walks at dawn")
    }
    fn give_back(&mut self, _: LocationId, _: PlanId) {
        unreachable!("nobody walks at dawn")
    }
    fn standing_writes(&self) -> u64 {
        unreachable!("only the draw asks it")
    }
}

/// What can be walked to past the bodies it is made with.
struct Reach {
    answers: Answered,
    shut: OrderedSet<Cell>,
    placed: usize,
    /// The tile each plan stands on, by the middle of its body.
    feet: Vec<([u32; 2], Cell)>,
}

impl DayPaths for Reach {
    fn is_shut(&self, tile: Cell) -> bool {
        self.shut.has(&tile)
    }
    fn with_more(&self, city: CityNow<'_>, more: &[&EventPlan]) -> Box<dyn DayPaths> {
        let stand = more.iter().filter(|plan| plan.obstructs());
        let bodies: Vec<EventPlan> = stand.clone().map(|plan| (*plan).clone()).collect();
        let mut shut = self.shut.clone();
        for tile in blocked_by(city, &bodies).iter() {
            shut.insert(*tile);
        }
        let mut feet = self.feet.clone();
        feet.extend(stand.map(|plan| (bits(plan.body_at()), city.world_to_tile(plan.placed_at()))));
        Box::new(Reach {
            answers: self.answers.clone(),
            shut,
            placed: self.placed + how_many_are_placed(more),
            feet,
        })
    }
    fn paths_over(&self, _: CityNow<'_>, _: &[Cell], center: Vec2, _: f64) -> Vec<(Cell, f64)> {
        let asked = &self.answers.0;
        let foot = self.feet.iter().find(|(at, _)| *at == bits(center));
        let foot = foot
            .expect("the paths are asked round a plan that stands")
            .1;
        // The old game asked what a roadblock would cover before it stood, and counted those that stood in the end.
        let is_a_try = asked.phases[asked.now.get()].name == "DawnRoadblocks";
        let question = (foot, self.placed - usize::from(is_a_try));
        let Some(near) = asked.covers.get(&question) else {
            asked.tell(format!(
                "what a roadblock at {foot:?} covers among {} was not asked",
                question.1
            ));
            return Vec::new();
        };
        near.iter().map(|tile| (*tile, 0.0)).collect()
    }
}

/// The ground of one recipe's tile as the old game's had it, for the one row it was asked about.
pub struct RecipeGround {
    own: Vec<(Cell, f64)>,
    of_role: Vec<(Cell, f64)>,
    front: Vec<Cell>,
}

impl RecipeGround {
    pub fn of(recipe: &Recipe) -> Self {
        let held = |is_held: bool| {
            if is_held {
                vec![(recipe.tile, 1.0)]
            } else {
                Vec::new()
            }
        };
        let [own, of_role, front] = recipe.ground;
        Self {
            own: held(own),
            of_role: held(of_role),
            front: if front { vec![recipe.tile] } else { Vec::new() },
        }
    }
}

impl GroundForRows for RecipeGround {
    fn offers_for(&self, _: &Rc<EventDef>, _: Option<StreetSide>) -> &[(Cell, f64)] {
        &self.own
    }
    fn offers_for_role(&self, _: &Rc<EventDef>, _: BlockerRole) -> &[(Cell, f64)] {
        &self.of_role
    }
    fn fronts_short_of_road(&self, _: &Rc<EventDef>) -> &[Cell] {
        &self.front
    }
    fn stops_for(&self, _: CityNow<'_>, _: Vec2, _: f64, _: Vec2) -> Vec<FrontStop> {
        unreachable!("no recipe asks it")
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        unreachable!("no recipe asks it")
    }
    fn may_hold_a_mast(&self, _: CityNow<'_>, _: Vec2) -> bool {
        unreachable!("no recipe asks it")
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        unreachable!("no recipe asks it")
    }
    fn is_a_wall_by_cost(&self, _: &Rc<EventDef>) -> bool {
        unreachable!("no recipe asks it")
    }
    fn weights(&self) -> GroundWeights {
        unreachable!("no recipe asks it")
    }
}

/// The day's rules of the old game for one recipe: room but where it refused, and the role it gave.
pub struct RecipeRules<'a>(pub &'a Recipe);

impl RoomOnTheStreet for RecipeRules<'_> {
    fn room(
        &mut self,
        _: CityNow<'_>,
        _: &EventPlan,
        _: BlockerRole,
        _: Cell,
        _: &[&EventPlan],
    ) -> RoomLeft {
        let is_refused = self.0.answer.contains("rules refuse");
        RoomLeft {
            room: if is_refused {
                f64::NEG_INFINITY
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
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> Option<RoomLeft> {
        Some(self.room(city, candidate, role, tile, among))
    }
    fn role_it_takes(&self, _: CityNow<'_>, _: &EventPlan, role: BlockerRole) -> BlockerRole {
        self.0.role.unwrap_or(role)
    }
    fn keeps_her_lines(&mut self, _: CityNow<'_>, _: &EventPlan, _: &[&EventPlan]) -> bool {
        unreachable!("no recipe asks it")
    }
    fn keep_quiet(&mut self, _: &[Rect]) {
        unreachable!("no recipe asks it")
    }
    fn round(&self, _: &EventPlan, _: &[&EventPlan]) -> Vec<usize> {
        unreachable!("no recipe asks it")
    }
}
