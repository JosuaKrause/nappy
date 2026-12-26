//! The crowd's step and who is kept where. Replaces `src/crowd/crowd.gd`; the traffic lights are
//! `facts::TrafficSignals`, which the root owns and this advances.
//!
//! **The step** ([`Keeper::step`]) is `Crowd._tick_the_crowd()`, in this order: the figures of the events are gathered,
//! the lights go on, the curbs and the gaps take note of a step, the pockets and the clear runs are freshened, the first
//! day's start without cars, the queues are resolved, indexed and the turns booked, the cars are told of her, of the people
//! and of the junctions, the gates, the lines at the huts; then the field goes to where she is and the walkers a shot comes
//! to are seated; then she and those she touches; then every body's own step in the order of the list, a walker nobody
//! sees by its plan; then the cars held back are taken aside.

mod coming_in;
mod excitement;
mod pockets;

use crate::cars::{CarFreeStart, Road};
use crate::walkers::{ClearGround, Curbs, Field, Places};
use base::{Cell, Color, OrderedMap, Random, Rect, Vec2};
use coming_in::{StreetsComingIn, Stretch};
use facts::{CityMap, CityNow, DayStreets, GateId, TutorialRoute};
use ports::{
    AroundTheCrowd, CameraWay, CarId, CarsMakeWay, CrosswalkWish, Crowd, CrowdBody, CrowdSeen,
    HeldGround, HerNow, HerOrder, HutLines, LaneBodyNow, PanOverTheCity, PannedCar, PassersBy,
    Streets, Told, WalkerId,
};

pub use excitement::Excitement;
pub use pockets::CrowdPockets;

/// What a day's crowd is made from.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DayOfTheCrowd {
    pub day: i64,
    /// Where the field lies first; the middle of the city with `None`.
    pub focus: Option<Vec2>,
    /// Nobody is made, for a recipe that puts its own actors down.
    pub is_empty: bool,
    pub is_city_view: bool,
    pub walkers_uniformly: bool,
    /// So many times the day's number of walkers, and of cars.
    pub walkers_by: f64,
    pub cars_by: f64,
}

/// What the bodies ask of the street and the keeper holds, in a field of its own beside the bodies, so that one of them
/// can be changed while all of this is lent.
#[derive(Clone, Debug)]
pub struct Grounds {
    pub road: Road,
    pub curbs: Curbs,
    pub field: Field,
    pub pockets: CrowdPockets,
    pub clear: ClearGround,
}

impl Grounds {
    /// What a body is lent, out of this and of what the root lends the keeper. Made for each run of calls and gone with it.
    pub fn streets<'a>(&'a mut self, around: &'a mut AroundTheCrowd<'_>) -> Streets<'a> {
        Streets {
            traffic: &mut self.road,
            curbs: &mut self.curbs,
            huts: &mut *around.huts,
            past_her: around.past_her,
            turns: around.turns,
            ways: around.ways,
            field: &self.field,
            pockets: &self.pockets,
            clear: &self.clear,
            view: around.view,
            city: around.city,
            lights: &*around.lights,
            moves: &mut *around.moves,
        }
    }
}

/// The crowd of a day, and what goes on from step to step of it.
pub struct Keeper {
    /// Every body, in the crowd's own order; and the lines of it that are walkers and that are cars, each in that order.
    bodies: Vec<Box<dyn CrowdBody>>,
    walkers: Vec<usize>,
    cars: Vec<usize>,
    /// The next number of each kind.
    next_walker: u32,
    next_car: u32,
    grounds: Grounds,
    /// Cars taken aside while new ones are held, and how they come in again.
    parked: Vec<Box<dyn CrowdBody>>,
    let_in_clock: f64,
    let_in_gap: f64,
    car_free_start: Option<CarFreeStart>,
    // She.
    wish: CrosswalkWish,
    horn_seconds: f64,
    horn_watch: f64,
    /// Which car that stands is asked first in the next step, and which third of the cars is asked of the people.
    asks_from: usize,
    asks_of_the_people: u32,
    car_that_struck_her: Option<CarId>,
    /// Walkers given up since the last step, each set down anew before anything else of it.
    given_up: Vec<WalkerId>,
    /// How long each gate has had a car before it, by the day's gates.
    gates: OrderedMap<GateId, f64>,
    // An opening shot.
    shot_timetable: Option<Box<dyn PanOverTheCity>>,
    shot_draws: Option<Random>,
    shot_cars: OrderedMap<CarId, f64>,
    streets_coming_in: Option<StreetsComingIn>,
    seats_owed: Vec<Stretch>,
    day_walkers: u32,
}

impl Keeper {
    /// She stands asked for of so many cars a step, those that drive counted first.
    pub const MOST_ASKED: u32 = 4;
    pub const WALKER_SEATS_PER_TICK: u32 = 6;
    pub const LET_IN_OVER: f64 = 6.0;
    pub const CAR_JUNCTION_TIE: f64 = 60.0;
    pub const CAR_WARNING_HOLD: f64 = 1.4;
    pub const GATE_LANE_TOLERANCE: f64 = 40.0;
    pub const GATE_STOP_SECONDS: f64 = 1.2;

    pub fn new(map: &CityMap) -> Self {
        todo!()
    }

    // ---- the day
    /// `streets` has the day's doors, whose huts get a line each.
    pub fn start_day(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        streets: Option<&DayStreets>,
        day: &DayOfTheCrowd,
        draws: &mut Random,
    ) {
        todo!()
    }
    pub fn clear(&mut self, around: &mut AroundTheCrowd<'_>) {
        todo!()
    }
    /// The first day begins without cars; said before [`Keeper::start_day`].
    pub fn use_car_free_start(&mut self, route: &TutorialRoute, map: &CityMap) {
        todo!()
    }
    /// The field is the cut-out piece of the city there is.
    pub fn use_stretch(&mut self, city: CityNow<'_>) {
        todo!()
    }
    /// A body a recipe names, or why it may not stand there.
    pub fn add_an_actor(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        is_a_car: bool,
        place: Vec2,
        heading: Vec2,
        speed: Option<f64>,
        seed: i64,
    ) -> Result<ports::CrowdId, &'static str> {
        todo!()
    }
    fn populate(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        walkers: u32,
        cars: u32,
        draws: &mut Random,
    ) {
        todo!()
    }
    fn populate_uniformly(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        walkers: u32,
        draws: &mut Random,
    ) {
        todo!()
    }

    // ---- the step
    /// One step. `her` is `None` in a rig without her; what she is told goes on `orders`.
    #[expect(
        clippy::ptr_arg,
        reason = "until it has a body that puts something on them"
    )]
    pub fn step(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        delta: f64,
        orders: &mut Vec<HerOrder>,
        told: &mut Vec<Told>,
    ) {
        todo!()
    }
    fn advance_the_world(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        delta: f64,
    ) {
        todo!()
    }
    fn space_out_the_traffic(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: Option<&HerNow>,
        delta: f64,
    ) {
        todo!()
    }
    fn step_the_bodies(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        todo!()
    }
    /// The cars by lane and place, moved apart from the front backwards; what is left is how far each is behind the one
    /// ahead.
    fn resolve_the_queues(&mut self, around: &mut AroundTheCrowd<'_>) {
        todo!()
    }
    fn keep_room_for_the_turning(&mut self) {
        todo!()
    }
    fn index_the_queues(&mut self) {
        todo!()
    }
    fn book_the_turns(&mut self) {
        todo!()
    }
    fn tell_the_cars_of_her(&mut self, around: &mut AroundTheCrowd<'_>, her: &HerNow, delta: f64) {
        todo!()
    }
    fn tell_the_cars_of_the_people(&mut self) {
        todo!()
    }
    fn give_way_at_junctions(&mut self, around: &mut AroundTheCrowd<'_>) {
        todo!()
    }
    fn stop_for_gates(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        todo!()
    }
    fn hold_walkers_at_doors(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        todo!()
    }
    fn can_clear_the_box(&self, car: usize, distance: f64) -> bool {
        todo!()
    }
    fn goes_first(&self, one: (usize, f64), other: (usize, f64)) -> bool {
        todo!()
    }

    // ---- she
    #[expect(
        clippy::ptr_arg,
        reason = "until it has a body that puts something on them"
    )]
    fn meet_her(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        her: &HerNow,
        orders: &mut Vec<HerOrder>,
        told: &mut Vec<Told>,
    ) {
        todo!()
    }
    /// The shove she gets of this walker.
    fn bump(&mut self, around: &mut AroundTheCrowd<'_>, walker: usize, here: Vec2) -> Vec2 {
        todo!()
    }
    fn strikes(&self, car: usize, here: Vec2) -> bool {
        todo!()
    }
    fn horn(&mut self, car: usize, here: Vec2) -> bool {
        todo!()
    }

    // ---- an opening shot
    /// The timetable is made by `figures`; every draw of the shot is taken here, from its own stream.
    pub fn seat_cars_for_the_shot(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        way: &dyn CameraWay,
        timetable: Box<dyn PanOverTheCity>,
        draws: Random,
    ) {
        todo!()
    }
    pub fn let_go_of_the_shot_cars(&mut self, around: &mut AroundTheCrowd<'_>) {
        todo!()
    }
    pub fn place_the_walkers_anew(&mut self, around: &mut AroundTheCrowd<'_>) {
        todo!()
    }
    pub fn seat_walkers_for_the_shot(&mut self, around: &mut AroundTheCrowd<'_>, draws: Random) {
        todo!()
    }
    pub fn let_go_of_the_shot_walkers(&mut self, around: &mut AroundTheCrowd<'_>) {
        todo!()
    }
    fn seat_the_walkers_coming_in(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        is_under_a_cut: bool,
    ) {
        todo!()
    }
    fn put_down_a_shot_car(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        places: &Places,
        car: &PannedCar,
        now: f64,
    ) -> bool {
        todo!()
    }

    // ---- cars held back
    fn park(&mut self, around: &mut AroundTheCrowd<'_>, line: usize) {
        todo!()
    }
    fn park_the_held_cars(&mut self, around: &mut AroundTheCrowd<'_>) {
        todo!()
    }
    fn let_the_parked_in(&mut self, around: &mut AroundTheCrowd<'_>, delta: f64) {
        todo!()
    }
}

impl PassersBy for Keeper {
    fn walker_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
        inside: Rect,
    ) -> Option<(WalkerId, Vec2)> {
        todo!()
    }
    fn walker_still_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
    ) -> Option<(WalkerId, Vec2)> {
        todo!()
    }
    fn give_up_the_walker(
        &mut self,
        city: CityNow<'_>,
        walker: WalkerId,
        huts: &mut dyn HutLines,
    ) -> Option<(Vec2, Color)> {
        todo!()
    }
}

impl CarsMakeWay for Keeper {
    fn recycle_cars_on(&mut self, around: &mut AroundTheCrowd<'_>, tiles: &[Cell]) {
        todo!()
    }
    fn hold_new_cars(&mut self, around: &mut AroundTheCrowd<'_>, on: Option<HeldGround>) {
        todo!()
    }
    fn let_cars_in(&mut self) {
        todo!()
    }
}

impl Crowd for Keeper {
    fn bodies(&self) -> Vec<&LaneBodyNow> {
        self.bodies.iter().map(|body| body.now()).collect()
    }
    fn car_that_struck_her(&self) -> Option<CarId> {
        self.car_that_struck_her
    }
    fn seen(&self) -> Vec<&CrowdSeen> {
        self.bodies.iter().map(|body| body.seen()).collect()
    }
}
