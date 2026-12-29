//! What dawn's parts ask of each other while a day is planned: the ground for a row, the plan a row gets at a tile, and
//! whether there is room. `street-judge` implements all three; `dawn-draws`, `dawn-phases`, `resistance` and the
//! manager are handed them. Who makes them in the middle of a dawn is in [`crate::MakesTheRules`].

use base::{BlockerRole, Cell, CellRect, Random, Rect, StreetSide, Vec2};
use facts::{CityNow, DrawnBox, EventPlan, WorldMap};
use rows::EventDef;
use std::rc::Rc;

/// The ground each row may stand on today. Replaces what is asked of `src/events/model/street_rules/row_ground.gd`.
pub trait GroundForRows {
    /// The tiles a row may be put on, and how likely each against the others, in the order they are drawn from.
    /// `side` keeps to one side of the street.
    fn offers_for(&self, row: &Rc<EventDef>, side: Option<StreetSide>) -> &[(Cell, f64)];
    /// As above for a row that takes this role in the day's plan.
    fn offers_for_role(&self, row: &Rc<EventDef>, role: BlockerRole) -> &[(Cell, f64)];
    /// The tiles a row may be put on in the one lane before a front the city draws, the north sidewalk of a street across
    /// the screen: what her walk asks for a row that pastes a front. The old `offers_for(row, AT_THE_FRONT)`.
    fn fronts_for(&self, row: &Rc<EventDef>) -> &[(Cell, f64)] {
        self.offers_for(row, None)
    }
    /// Whether `offers_for_role()` names this one tile, with nothing worked out for any other. The old
    /// `offers_for_role_at()`.
    fn is_offered(&self, row: &Rc<EventDef>, role: BlockerRole, tile: Cell) -> bool {
        self.offers_for_role(row, role)
            .iter()
            .any(|(offered, _)| *offered == tile)
    }
    /// How many times likelier a tile of a route's own street is than any other, for what is met on the way. The fifth
    /// of the weights, beside the four of [`GroundWeights`].
    fn weight_on_the_routes(&self) -> i64 {
        1
    }
    /// The house fronts whose road is too short for the vehicle that comes to them. They are offered too, after the
    /// others: the engine still comes near.
    fn fronts_short_of_road(&self, row: &Rc<EventDef>) -> &[Cell];
    /// The fronts of houses a fire on her way may take, whatever the day has put into their streets: all the city draws but
    /// those of her own street, the power station's and those of a street closed off today.
    fn fronts_to_burn(&self, _row: &Rc<EventDef>) -> &[Cell] {
        &[]
    }
    /// Where such a vehicle stops for a front at `at`, nearest first; `burning` is the middle of what burns there
    /// ([`crate::middle_of_the_fire`]). The roads to a stop are [`crate::roads_to_a_stop`].
    fn stops_for(&self, city: CityNow<'_>, at: Vec2, within: f64, burning: Vec2) -> Vec<FrontStop>;
    /// Where a loudspeaker mast stands today: its name and its foot.
    fn mast_sites(&self) -> &[(String, Vec2)];
    /// Whether one could stand here: on a sidewalk, clear of every door.
    fn may_hold_a_mast(&self, city: CityNow<'_>, at: Vec2) -> bool;
    /// The tiles before a wall somebody may paste a poster on today.
    fn posters_go_up_at(&self) -> &[Cell];
    /// Whether the row costs so much that she takes it for a wall.
    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool;
    /// How many times likelier each kind of ground is than any other. The places' scale and the bags' fill
    /// ([`crate::MakesBags`]) are worked out from the same four.
    fn weights(&self) -> GroundWeights;
}

/// The weights of the ground, whole numbers as they are declared.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct GroundWeights {
    /// A street with no cars.
    pub precinct: i64,
    /// Beside a route, where a row is met and may be left.
    pub rim: i64,
    /// Between two routes, for a row that costs as much as a wall.
    pub gap: i64,
    /// Off the routes, for a row that belongs there.
    pub deep: i64,
}

impl Default for GroundWeights {
    /// All ground alike.
    fn default() -> Self {
        Self {
            precinct: 1,
            rim: 1,
            gap: 1,
            deep: 1,
        }
    }
}

/// A place a vehicle stops at before a front, for each way it may leave the road again by.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct FrontStop(pub Vec<StopOnAWay>);

/// A stop for one that has the road behind it in the direction `out`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct StopOnAWay {
    pub out: Vec2,
    pub at: Vec2,
    /// The place farthest on in its block it could still stop at, which a road round a corner may not come in beyond.
    pub furthest: Vec2,
}

/// Makes a row's plan at a tile. How a thing nobody planned faces and how a plan is parked along its curb are
/// [`facts::plan::placing`]'s. Replaces what is asked of `src/events/model/plan_builder.gd`.
pub trait BuildsPlans {
    /// The plan: turned, given its route and its boxes; `None` where the row's route has no room from there. It draws from
    /// `draws`, whose place in its stream the caller answers for, and at most once, for a route that could go either way.
    fn build(&self, city: CityNow<'_>, asked: &BuildAsk, draws: &mut Random) -> Option<EventPlan>;
    /// How many tiles are free from `tile` on this way.
    fn room_along(&self, city: CityNow<'_>, tile: Cell, way: Cell) -> u32;
}

/// What a plan is asked for.
#[derive(Clone, Debug)]
pub struct BuildAsk {
    pub row: Rc<EventDef>,
    pub tile: Cell,
    /// Its route stays inside this ground; with no size, anywhere.
    pub within: CellRect,
    /// Its route goes through the bodies that stand there today: dawn's draw, whose units come out the same whatever was
    /// laid before.
    pub passes_todays_bodies: bool,
}

/// Whether a plan leaves everybody the room the street's rules owe them. Replaces
/// `src/events/model/street_rules/street_invalidation.gd` as it is asked from outside its part.
pub trait RoomOnTheStreet {
    /// How much room `candidate` in `role` on `tile` has left among the plans round it. It may stand in `among` itself:
    /// it is left out there only as the very reference handed in as `candidate`, so a copy of a plan that stands is
    /// judged against that plan and refused.
    fn room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> RoomLeft;
    /// The same question a piece at a time, for work done ahead: the next rule is asked, and the answer given once the last
    /// one was. The question under way is kept by the answerer from one step to the next, by the candidate, the role and
    /// the tile, and begun anew where another is asked or the plans in `among` are others than before.
    fn go_on_with_room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> Option<RoomLeft>;
    /// The role `candidate`, asked about in `role`, takes on the ground it was built on: a wall where it walks a beat that
    /// leaves her no way off its sidewalk, else `role`. [`RoomOnTheStreet::room`] judges it so, and whoever takes the
    /// place gives the plan this one.
    fn role_it_takes(
        &self,
        _city: CityNow<'_>,
        _candidate: &EventPlan,
        role: BlockerRole,
    ) -> BlockerRole {
        role
    }
    /// Whether the lines she can walk past `candidate` stay open.
    fn keeps_her_lines(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        among: &[&EventPlan],
    ) -> bool;
    /// This ground is kept quiet for the rest of the day. Said once to each judge of the day, by the first day's lessons;
    /// it only adds a refusal.
    fn keep_quiet(&mut self, ground: &[Rect]);
    /// The plans round `candidate` a rule could look at.
    fn round(&self, candidate: &EventPlan, among: &[&EventPlan]) -> Vec<usize>;
}

/// The verdict of the street's rules.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RoomLeft {
    /// px it keeps to the nearest thing beyond what the rules ask; below 0 it may not stand.
    pub room: f64,
    /// It was refused by the ground alone, so no other plan has to go for it.
    pub is_the_grounds: bool,
}

/// One rule of the street, asked by itself where a caller judges by that one alone (a fixture in the way, a route's
/// line, a park's ground). The scheduler is handed its rules as a list of these. Replaces `StreetRule` as named from
/// outside its part.
pub trait StreetRule {
    fn allows(
        &self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        tile: Cell,
        among: &[&EventPlan],
    ) -> bool;
    /// The tiles in the order the rule would have them, best first, for a rule that has a wish.
    fn best_first(&self, tiles: &[Cell]) -> Vec<Cell> {
        tiles.to_vec()
    }
    /// Those of `tiles`, in their order, where the rule lets `row` stand, in lists of which each holds the one before it:
    /// the best places, and then more and more of the lesser ones. The old `ParkGroundRule.best_first()`.
    fn lists_best_first(
        &self,
        _city: CityNow<'_>,
        _row: &EventDef,
        tiles: &[Cell],
    ) -> Vec<Vec<Cell>> {
        vec![self.best_first(tiles)]
    }
}

/// A rule that refuses the tiles it is given.
#[derive(Clone, Debug, Default)]
pub struct FakeRule(pub Vec<Cell>);

impl StreetRule for FakeRule {
    fn allows(
        &self,
        _city: CityNow<'_>,
        _candidate: &EventPlan,
        tile: Cell,
        _among: &[&EventPlan],
    ) -> bool {
        !self.0.contains(&tile)
    }
}

/// What a day's placement asks about the pictures on the screen, so that nobody stands where a parked vehicle is drawn
/// over him. `picture-tables` implements it; `street-judge` is handed it as it is made. The boxes are in px of the world,
/// where the plan stands. Replaces `src/events/model/drawn_boxes.gd`.
pub trait DrawnBoxes {
    /// The box the picture covers where the plan is a vehicle standing still.
    fn vehicle_of(&self, world: &dyn WorldMap, plan: &EventPlan) -> Option<DrawnBox>;
    /// A box that holds every box of `people_of()`, with no area for a plan with nobody: asked first, since it is cheap.
    fn people_reach(&self, world: &dyn WorldMap, plan: &EventPlan) -> Rect;
    /// The boxes of those who stand or sit in one place in the plan's picture.
    fn people_of(&self, world: &dyn WorldMap, plan: &EventPlan) -> Vec<DrawnBox>;
}

/// Boxes by the row's id, each about the place its plan was given.
#[derive(Clone, Debug, Default)]
pub struct FakeDrawnBoxes {
    pub vehicles: Vec<(&'static str, DrawnBox)>,
    pub people: Vec<(&'static str, DrawnBox)>,
}

impl FakeDrawnBoxes {
    fn drawn(boxes: &[(&'static str, DrawnBox)], plan: &EventPlan) -> Vec<DrawnBox> {
        let at = plan.placed_at();
        boxes
            .iter()
            .filter(|(row, _)| *row == plan.row().id())
            .map(|(_, one)| {
                let about = one.bounds();
                DrawnBox::new(
                    Rect::at(about.position + at, about.size),
                    one.sorts_at() + at.y(),
                    one.may_be_covered(),
                )
            })
            .collect()
    }
}

impl DrawnBoxes for FakeDrawnBoxes {
    fn vehicle_of(&self, _world: &dyn WorldMap, plan: &EventPlan) -> Option<DrawnBox> {
        Self::drawn(&self.vehicles, plan).pop()
    }
    fn people_reach(&self, world: &dyn WorldMap, plan: &EventPlan) -> Rect {
        let people = self.people_of(world, plan);
        people
            .iter()
            .map(DrawnBox::bounds)
            .reduce(Rect::merge)
            .unwrap_or_default()
    }
    fn people_of(&self, _world: &dyn WorldMap, plan: &EventPlan) -> Vec<DrawnBox> {
        Self::drawn(&self.people, plan)
    }
}

/// The bag a stretch of streets she sees at once draws its rows from: a marble comes up, and is taken or refused.
/// `dawn-phases` implements it, `dawn-draws` draws. Replaces `src/events/model/view_bag.gd`.
pub trait ViewBag {
    /// The row that comes up, by its id, its share scaled by `scale`; `None` for the marble that says nothing stands here.
    fn come_up(&mut self, scale: &dyn Fn(&str) -> f64) -> Option<&'static str>;
    fn take(&mut self);
    /// The marble goes back where it was, and the next one comes up in its place.
    fn refuse(&mut self);
}

/// A bag whose marbles come up in the order given.
#[derive(Clone, Debug, Default)]
pub struct FakeBag {
    pub marbles: Vec<Option<&'static str>>,
    pub taken: u32,
}

impl ViewBag for FakeBag {
    fn come_up(&mut self, _scale: &dyn Fn(&str) -> f64) -> Option<&'static str> {
        self.marbles.first().copied().flatten()
    }
    fn take(&mut self) {
        self.taken += 1;
        self.refuse();
    }
    fn refuse(&mut self) {
        if !self.marbles.is_empty() {
            self.marbles.remove(0);
        }
    }
}

/// Ground, plans and room as a test gives them.
#[derive(Clone, Debug, Default)]
pub struct FakeStreet {
    pub offers: Vec<(Cell, f64)>,
    pub stops: Vec<FrontStop>,
    pub walls: Vec<&'static str>,
    pub plan: Option<EventPlan>,
    pub room: crate::Answers<Cell, RoomLeft>,
    pub weights: GroundWeights,
    /// What [`GroundForRows::posters_go_up_at`] answers.
    pub posters: Vec<Cell>,
    /// What [`GroundForRows::fronts_short_of_road`] answers.
    pub short_of_road: Vec<Cell>,
    /// What [`GroundForRows::fronts_to_burn`] answers.
    pub to_burn: Vec<Cell>,
    /// What [`GroundForRows::may_hold_a_mast`] answers, wherever it is asked.
    pub holds_masts: bool,
}

impl GroundForRows for FakeStreet {
    fn weights(&self) -> GroundWeights {
        self.weights
    }
    fn offers_for(&self, _row: &Rc<EventDef>, _side: Option<StreetSide>) -> &[(Cell, f64)] {
        &self.offers
    }
    fn offers_for_role(&self, _row: &Rc<EventDef>, _role: BlockerRole) -> &[(Cell, f64)] {
        &self.offers
    }
    fn fronts_short_of_road(&self, _row: &Rc<EventDef>) -> &[Cell] {
        &self.short_of_road
    }
    fn fronts_to_burn(&self, _row: &Rc<EventDef>) -> &[Cell] {
        &self.to_burn
    }
    fn stops_for(
        &self,
        _city: CityNow<'_>,
        _at: Vec2,
        _within: f64,
        _burning: Vec2,
    ) -> Vec<FrontStop> {
        self.stops.clone()
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        &[]
    }
    fn may_hold_a_mast(&self, _city: CityNow<'_>, _at: Vec2) -> bool {
        self.holds_masts
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        &self.posters
    }
    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool {
        self.walls.contains(&row.id())
    }
}

impl BuildsPlans for FakeStreet {
    fn build(
        &self,
        _city: CityNow<'_>,
        _asked: &BuildAsk,
        _draws: &mut Random,
    ) -> Option<EventPlan> {
        self.plan.clone()
    }
    fn room_along(&self, _city: CityNow<'_>, _tile: Cell, _way: Cell) -> u32 {
        u32::MAX
    }
}

impl RoomOnTheStreet for FakeStreet {
    fn room(
        &mut self,
        _city: CityNow<'_>,
        _candidate: &EventPlan,
        _role: BlockerRole,
        tile: Cell,
        _among: &[&EventPlan],
    ) -> RoomLeft {
        self.room.of(tile)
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
    fn keeps_her_lines(
        &mut self,
        _city: CityNow<'_>,
        _candidate: &EventPlan,
        _among: &[&EventPlan],
    ) -> bool {
        true
    }
    fn keep_quiet(&mut self, _ground: &[Rect]) {}
    fn round(&self, _candidate: &EventPlan, among: &[&EventPlan]) -> Vec<usize> {
        (0..among.len()).collect()
    }
}
