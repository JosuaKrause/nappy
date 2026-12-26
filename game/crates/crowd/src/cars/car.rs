//! What makes a body a car. Replaces `src/crowd/car_strategy.gd`; how it speeds up, brakes and what room it wants past a
//! box is in `base::crowd_numbers`, how it keeps over for her in `ports::Berth`.

use super::turn::CarTurn;
use crate::kind::LaneKind;
use base::{Cell, Color, GroundShape, HerGround, Random, Rect, Vec2, VehicleFootprint};
use facts::{CityNow, DrivenWay, Mover, Moves};
use ports::{
    Berth, CrowdSeen, HerOnTheStreet, LaneBody, LaneNow, PastHerAnswer, RoadBefore, Streets,
};

/// The ways of turning a car tries, in this order, and why each did not fit when it was tried last.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum TurnCandidate {
    NearArm,
    FarArm,
    BoxAboutFace,
    StreetAboutFace,
}

/// One for each reason the old `CarStrategy.TurnRefusal` has.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
enum TurnRefusal {
    #[default]
    NotTried,
    Fits,
    NoArm,
    Passed,
    SweepsOverSomething,
    LandingTaken,
    NoWayOut,
}

/// A car: what it plans, what it was told of her, of the people and of the junction, and how long it stands.
#[derive(Clone, Debug)]
pub struct Car {
    vehicle: VehicleFootprint,
    /// Its shape across the picture and up it, and which it has now.
    shapes: [GroundShape; 2],
    runs_up: bool,
    least_gap: f64,
    // Its turn.
    turn: Option<CarTurn>,
    refusals: [TurnRefusal; 4],
    turned_on_this_approach: bool,
    waited_to_turn: f64,
    nowhere_to_turn: bool,
    speeding_up: bool,
    // She.
    past_her: PastHerAnswer,
    stopped_for_her: bool,
    has_only_begun: bool,
    stood_for_her: f64,
    berth: Berth,
    over_for_her: f64,
    way_to_her: f64,
    way_to_horn: f64,
    horn_from_its_middle: f64,
    // The people.
    before_people: RoadBefore,
    has_stood: f64,
    stood_at: Option<Cell>,
    is_free_but_for_people: bool,
    is_at_red: bool,
}

impl Car {
    pub fn new() -> Self {
        todo!()
    }

    // What it does each step before it moves.
    fn give_way(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64) {
        todo!()
    }
    fn following_speed(&self, lane: &LaneNow) -> f64 {
        todo!()
    }
    fn distance_to_a_figure(&self, lane: &LaneNow, moves: &Moves) -> f64 {
        todo!()
    }
    fn road_before_a_parked_figure(&self, lane: &LaneNow, moves: &Moves) -> f64 {
        todo!()
    }
    fn distance_to_the_blockage(&self, lane: &LaneNow, moves: &Moves, city: CityNow<'_>) -> f64 {
        todo!()
    }
    fn room_to_stop_in(&self, lane: &LaneNow, moves: &Moves, city: CityNow<'_>) -> f64 {
        todo!()
    }
    fn is_in_a_closed_pocket(&self, lane: &LaneNow, streets: &Streets<'_>) -> bool {
        todo!()
    }

    // What she means to it.
    fn keep_over_for(
        &mut self,
        body: &dyn LaneBody,
        streets: &Streets<'_>,
        her: &HerGround,
        going: Vec2,
    ) {
        todo!()
    }
    fn ends_the_turn_off_its_line(&mut self, off: f64) {
        todo!()
    }
    fn room_to_turn_round_beside_her(&self, lane: &LaneNow, city: CityNow<'_>) -> f64 {
        todo!()
    }
    fn would_turn_into_her(&self, turn: &CarTurn, her: &HerOnTheStreet) -> bool {
        todo!()
    }
    /// Which side of its lane the curb is on, 1 where across the street grows.
    fn curb_side(&self, lane: &LaneNow) -> f64 {
        todo!()
    }
    fn ground_ahead(&self, lane: &LaneNow) -> Rect {
        todo!()
    }
    fn straight_ahead(&self, city: CityNow<'_>) -> f64 {
        todo!()
    }
    /// The places its whole body goes over from here on.
    fn its_way(&self, lane: &LaneNow, city: CityNow<'_>) -> DrivenWay {
        todo!()
    }
    fn way_to(&self, lane: &LaneNow, ahead: f64, across: f64, within: f64, widths: f64) -> f64 {
        todo!()
    }

    // Its turn.
    fn plan_a_turn(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64) {
        todo!()
    }
    fn try_a_turn(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        which: TurnCandidate,
        turn: CarTurn,
    ) -> bool {
        todo!()
    }
    fn commit_to_a_turn(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        turn: CarTurn,
    ) -> TurnRefusal {
        todo!()
    }
    fn follow_the_turn(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64) {
        todo!()
    }
    fn land_the_turn(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        todo!()
    }
    fn the_ground_a_turn_sweeps_is_clear(&self, turn: &CarTurn, city: CityNow<'_>) -> bool {
        todo!()
    }
    fn the_exit_has_room_to_leave(&self, turn: &CarTurn, streets: &Streets<'_>) -> bool {
        todo!()
    }
    fn has_room_to_land(&self, turn: &CarTurn, streets: &Streets<'_>) -> bool {
        todo!()
    }
    fn half_turn_reach(&self, runs_up: bool, city: CityNow<'_>) -> f64 {
        todo!()
    }
    fn has_no_road_the_other_way(&self, lane: &LaneNow, city: CityNow<'_>) -> bool {
        todo!()
    }

    // Its place as it comes in.
    fn picks_the_axis_by_weight(&self, streets: &Streets<'_>, draws: &mut Random) -> bool {
        todo!()
    }
    fn is_clear_of_a_long_car(&self, at: Vec2, heading: Vec2, moves: &Moves) -> bool {
        todo!()
    }
    fn can_leave_the_box_it_holds(&self, body: &dyn LaneBody, streets: &Streets<'_>) -> bool {
        todo!()
    }
    fn go_back_to(&self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, along: f64) {
        todo!()
    }
    fn spine_room(&self, city: CityNow<'_>, lane: &LaneNow, at_the_foot: bool) -> f64 {
        todo!()
    }
}

impl LaneKind for Car {
    fn mover(&self) -> Mover {
        todo!()
    }
    fn shape(&self) -> GroundShape {
        self.shapes[usize::from(self.runs_up)]
    }
    fn run_along(&mut self, runs_up: bool) {
        todo!()
    }
    fn nose(&self) -> f64 {
        todo!()
    }
    fn speeds(&self) -> (f64, f64) {
        let speeds = base::tuning::CAR_SPEED;
        (speeds.x(), speeds.y())
    }
    fn stride_length(&self) -> f64 {
        todo!()
    }
    fn picture_reach(&self, runs_up: bool) -> f64 {
        todo!()
    }
    fn coats(&self) -> &[Color] {
        todo!()
    }
    fn clear_ground_kind(&self, runs_up: bool) -> i64 {
        todo!()
    }
    fn acts_within_tiles(&self) -> u32 {
        todo!()
    }
    fn scans_from_its_lane(&self) -> bool {
        true
    }
    fn dress(&mut self, seen: &mut CrowdSeen, roll: i64) {
        todo!()
    }
    fn go_on_in_its_picture(&mut self, seen: &mut CrowdSeen, covered: Vec2, is_seen: bool) {
        todo!()
    }
    fn lane_offsets(&self, city: CityNow<'_>, lane: &LaneNow, along: i64) -> Vec<i64> {
        todo!()
    }
    fn placement_problem(&self, city: CityNow<'_>, lane: &LaneNow) -> Option<&'static str> {
        todo!()
    }
    fn may_stand_off_the_map(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        todo!()
    }
    fn may_be_placed_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        todo!()
    }
    fn may_stand_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        todo!()
    }
    fn cannot_go_on(&self, city: CityNow<'_>, lane: &LaneNow, runs_up: bool, tile: Cell) -> bool {
        todo!()
    }
    fn is_in_a_pocket(&self, lane: &LaneNow, streets: &Streets<'_>) -> bool {
        todo!()
    }
    fn choose_a_lane(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, roll: f64) {
        todo!()
    }
    fn lane_center_here(&self, city: CityNow<'_>, lane: &LaneNow) -> f64 {
        todo!()
    }
    fn enter_at_an_end(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        along: i64,
    ) -> bool {
        todo!()
    }
    fn entry_room(&self, city: CityNow<'_>, lane: &LaneNow, at_the_foot: bool) -> f64 {
        todo!()
    }
    fn hide_its_entry(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        todo!()
    }
    fn has_left_the_map(&self, city: CityNow<'_>, lane: &LaneNow, limit: f64) -> bool {
        todo!()
    }
    fn has_room_here(&self, body: &dyn LaneBody, streets: &Streets<'_>) -> bool {
        todo!()
    }
    fn is_clear_of_crossing_traffic(&self, body: &dyn LaneBody, streets: &Streets<'_>) -> bool {
        todo!()
    }
    fn can_go_on_from_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        todo!()
    }
    fn join_the_back_of_the_queue(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        todo!()
    }
    fn claim_the_road_here(&mut self, body: &dyn LaneBody, streets: &mut Streets<'_>) {
        todo!()
    }
    fn hold_the_box_here(&mut self, body: &dyn LaneBody, streets: &mut Streets<'_>) {
        todo!()
    }
    fn on_recycled(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        todo!()
    }
    fn begin_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) -> bool {
        todo!()
    }
    fn paced_velocity(&self, lane: &LaneNow, streets: &Streets<'_>, moving: Vec2) -> Vec2 {
        todo!()
    }
    fn give_way_on_the_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) {
        todo!()
    }
    fn heading_in_the_arc(&self) -> Vec2 {
        todo!()
    }
    fn pace_seen_in_the_arc(&self) -> f64 {
        todo!()
    }
    fn on_a_clear_road(&mut self) {
        todo!()
    }
    fn is_blocked_by_a_figure(&self, lane: &LaneNow, moves: &Moves) -> bool {
        todo!()
    }
    fn divert(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64) {
        todo!()
    }
    fn has_nowhere_to_turn(&self) -> bool {
        self.nowhere_to_turn
    }
    fn on_turned_round(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        todo!()
    }
    fn forget_the_detour(&mut self) {
        self.berth = Berth::begin_at(0.0);
    }
    fn go_past_her(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &Streets<'_>,
        her: &HerOnTheStreet,
    ) -> PastHerAnswer {
        todo!()
    }
    fn be_told_of_her(&mut self, answer: PastHerAnswer) {
        self.past_her = answer;
    }
    fn past_her(&self) -> PastHerAnswer {
        self.past_her
    }
    fn be_told_of_the_people(&mut self, road: RoadBefore) {
        self.before_people = road;
    }
    fn be_told_of_the_junction(&mut self, is_free_but_for_people: bool, is_red: bool) {
        self.is_free_but_for_people = is_free_but_for_people;
        self.is_at_red = is_red;
    }
    fn waits_for_people(&self) -> bool {
        self.before_people.waits_before_the_junction
    }
    fn has_its_turn(&self) -> bool {
        todo!()
    }
    fn has_stood(&self) -> f64 {
        self.has_stood
    }
    fn road_before_a_figure(&self, lane: &LaneNow, moves: &Moves, reach: f64) -> f64 {
        todo!()
    }
    fn sounds_its_horn_at(&mut self, body: &dyn LaneBody, her: Vec2, seconds: f64) -> bool {
        todo!()
    }
}
