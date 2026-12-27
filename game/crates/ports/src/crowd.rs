//! **The seam "the crowd's seams"**, and what walkers, cars and their keeper ask of each other.
//!
//! An event reaches the crowd through [`PassersBy`], [`HutLines`] and [`CarsMakeWay`] and through nothing else, and in
//! each the crowd chooses and moves while the event only asks. Below them stand the traits within
//! the crate `crowd`, which implements every one of them; a few are asked by others too, and say so. What a body of the
//! crowd is and what the keeper does with one is in the traits [`crate::LaneBody`] and [`crate::CrowdBody`].

use crate::{CarId, CrowdId, HerCrossing, HerOnTheStreet, WalkerId};
use base::floats::{maxf, signf};
use base::{Cell, Color, HerGround, Random, Rect, StreetId, StreetLane, Vec2, VehicleFootprint};
use facts::{CityNow, DrivenWay, GateId, Gates, LaneRun, Moves, RoadShare, TrafficSignals};

/// The crowd and her picture as they are lent with a word to an event that has to look round the street as it hears it:
/// the man a van lets out looks at whom he is after from his first picture on
/// ([`crate::LiveEvent::hear_in_the_crowd`]).
#[derive(Clone, Copy)]
pub struct CrowdAtHand<'a> {
    pub passers_by: &'a dyn PassersBy,
    /// Her picture of this step, as [`PassersBy::walker_near`] asks for it.
    pub picture: Rect,
}

/// Who walks near an event. `crowd` implements it.
pub trait PassersBy {
    /// The nearest walker to `at` within `reach` whose picture lies whole inside `inside` and who is on a sidewalk or a
    /// crosswalk by the ground of today: whom a van may stop for. `inside` is her picture of this step, the asker's to
    /// hand ([`crate::InView::picture`]): the keeper steps after the events and holds only the one of the step before.
    fn walker_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
        inside: Rect,
    ) -> Option<(WalkerId, Vec2)>;
    /// The one somebody runs at, one step later: the nearest walker within `reach` of `at`, where he stood, seen or not, on
    /// a sidewalk, a crosswalk or the road by the ground of today. `reach` is about a step's length, so that is he, but
    /// where two pass each other it may be the other, whom the runner then goes on after, as in the old game.
    fn walker_still_near(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        reach: f64,
    ) -> Option<(WalkerId, Vec2)>;
    /// The crowd gives this walker up to whoever reached it. Answers where it was and its coat, `None` where it is no
    /// longer there to take. Its place in a hut's line is given back now, and from now on nobody finds it here; the keeper
    /// sets it down at the field's edge in a new coat before anything else of the crowd's own step, so that the crowd's
    /// number is the day's ([`crate::CrowdBody::be_given_up`]). `None` too for one that stands on ground nobody is taken
    /// from, as in [`PassersBy::walker_still_near`].
    fn give_up_the_walker(
        &mut self,
        city: CityNow<'_>,
        walker: WalkerId,
        huts: &mut dyn HutLines,
    ) -> Option<(Vec2, Color)>;
}

/// The line at a checkpoint's hut, where one body at a time goes in. Walkers of the crowd and a neighbor of an event
/// stand in the same line. `crowd` implements it. A place in it is given back by [`HutLines::leave`] on every way
/// out, or the hut is shut for the day.
pub trait HutLines {
    /// The day's huts, each with where one goes in, all lines empty. The keeper says it as a day begins, from the day's
    /// doors; a day with none is told an empty list.
    fn open_for_the_day(&mut self, huts: &[(GateId, Vec2)]);
    fn huts(&self) -> &[GateId];
    /// Where one goes in at.
    fn stands_at(&self, hut: GateId) -> Vec2;
    /// How far off somebody sees the line and joins it.
    fn seen_from(&self, hut: GateId) -> f64;
    /// How far somebody at `at`, going `way`, is from the hut's near side; `None` for one it is not ahead of.
    fn in_front_of(&self, hut: GateId, at: Vec2, way: Vec2, reach: f64) -> Option<f64>;
    fn join(&mut self, hut: GateId, who: InLine);
    /// Its place in the line, 0 for the next; `None` where it is not in it.
    fn place_of(&self, hut: GateId, who: InLine) -> Option<u32>;
    /// How many the hut has to see to: those in its line and whoever is inside. Somebody who sees a line longer than he
    /// waits in turns away.
    fn committed(&self, hut: GateId) -> u32;
    /// Whether it may go in now, and if so it is in.
    fn admit(&mut self, hut: GateId, who: InLine) -> bool;
    fn leave(&mut self, hut: GateId, who: InLine);
}

/// Who may stand in a hut's line.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum InLine {
    Walker(WalkerId),
    Event(facts::EventId),
}

/// The road is made free for a body laid on it after dawn, and at a day's beginning. `crowd` implements it.
pub trait CarsMakeWay {
    /// Takes every car whose body stands on one of `tiles` off to an edge of the field, where the picture does not show it;
    /// one she sees stays and gives way as to any body. The root calls it at [`crate::StepPart::CarsMakeWay`] with the
    /// tiles bodies were laid on, already written on the map.
    fn recycle_cars_on(&mut self, around: &mut AroundTheCrowd<'_>, tiles: &[Cell]);
    /// No new car comes in until [`CarsMakeWay::let_cars_in`], and those nobody sees are taken aside now; with a patch,
    /// that is so on it alone, at once and in every step after.
    fn hold_new_cars(&mut self, around: &mut AroundTheCrowd<'_>, on: Option<HeldGround>);
    /// The cars taken aside come in again one after the other, and none waits before a crosswalk any more.
    fn let_cars_in(&mut self);
    /// One of the held cars waits before the crosswalk over `street` at `junction`, an end of it, while the others stay
    /// held: at the line of that junction, in the lane that comes down that street to it, out of her sight, until
    /// [`CarsMakeWay::send_cars_by`] or [`CarsMakeWay::let_cars_in`].
    fn wait_with_a_car_at(
        &mut self,
        around: &mut AroundTheCrowd<'_>,
        street: StreetId,
        junction: Cell,
    );
    /// The car that waits before the crosswalk drives, and with `another_follows` one more is put down out of her sight
    /// once none is on its way there: one at a time, so that whoever stands at that curb sees a car come again. Without it
    /// the one on its way is the last. Said on every step.
    fn send_cars_by(&mut self, another_follows: bool);
}

/// The ground a hold keeps the crowd's cars off: an area of the city, and every place a car could drive to it from within
/// `drive` px of road. An opening shot names it at every step of its way back: the picture it ends on, and as far round it
/// as the fastest car comes in the time that is left. Replaces `src/crowd/held_ground.gd`.
///
/// **How far a car is from the area is measured along the streets**, as far across as it is and then as far up or down,
/// since a car has no shorter way. The area grown by `drive` on every side would take in the far corners too, and empty
/// the street the picture travels before it comes there.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HeldGround {
    pub area: Rect,
    pub drive: f64,
}

impl HeldGround {
    /// Whether a car that stands at `at` is on it, its edge included.
    pub fn covers(&self, at: Vec2) -> bool {
        let (from, to) = (self.area.position, self.area.end());
        let across = maxf(maxf(from.x() - at.x(), at.x() - to.x()), 0.0);
        let along = maxf(maxf(from.y() - at.y(), at.y() - to.y()), 0.0);
        across + along <= self.drive
    }
}

/// What the root lends the keeper for its step and for every other call that moves a body. With the parts the keeper holds
/// itself (the traffic, the curbs, the field, the clear runs, its pockets) it puts a [`crate::Streets`] together out of
/// it.
pub struct AroundTheCrowd<'a> {
    pub city: CityNow<'a>,
    /// The traffic lights. The keeper advances them at the start of its step and begins their cycle anew with the day
    /// ([`TrafficSignals::advance`], [`TrafficSignals::restart_cycle`]); everybody else only reads them.
    pub lights: &'a mut TrafficSignals,
    /// The day's doors. The keeper lifts and lowers the booms for its cars.
    pub gates: &'a mut Gates,
    pub moves: &'a mut Moves,
    pub huts: &'a mut dyn HutLines,
    pub ways: &'a dyn crate::WayFinder,
    pub turns: &'a dyn Turns,
    pub past_her: &'a dyn PastHer,
    pub view: &'a crate::CrowdView,
    /// Where the field is to lie round now: she, or the camera of an opening shot. `None` leaves it where it is, as in a rig
    /// with neither. Replaces `CrowdFocus.where()`.
    pub focus: Option<&'a Vec2>,
    /// The way of the camera while an opening shot runs, whose cars the keeper sets down as their moments come
    /// ([`PanOverTheCity`]); `None` in every other step.
    pub shot: Option<&'a dyn crate::CameraWay>,
    /// What the last picture found of everything that charges her, `None` before the first of the day: the caret over a car
    /// goes by it ([`crate::CrowdBody::mark`]).
    pub lands: Option<&'a crate::AllThatLands>,
    pub makes: &'a dyn crate::MakesBodies,
}

/// The crowd as those who are not of it read it.
pub trait Crowd: PassersBy + CarsMakeWay {
    /// Every body, in the crowd's own order.
    fn bodies(&self) -> Vec<&LaneBodyNow>;
    /// The car that hit her today.
    fn car_that_struck_her(&self) -> Option<CarId>;
    /// What the bodies' looks draw from, in the same order. The root hands it to the looks.
    fn seen(&self) -> Vec<&CrowdSeen>;
}

/// One body of the crowd as the others read it: made at the end of its own step.
#[derive(Clone, Debug, PartialEq)]
pub struct LaneBodyNow {
    pub id: CrowdId,
    pub place: Vec2,
    pub heading: Vec2,
    /// px a second on the picture.
    pub velocity: Vec2,
    /// px a second along its lane.
    pub speed: f64,
    /// Its lane's number, the same for all who go one way in it.
    pub lane: LaneKey,
    /// The street that lane is in: whether it runs up the picture, and its number among those that do; and 1 for one that
    /// goes the way the places along it grow, else -1. In the arc of a turn it is the street it came from.
    pub street_runs_up: bool,
    pub corridor: i64,
    pub direction: f64,
    /// How far along its lane it is, growing the way it goes; the queue is sorted by it.
    pub along: f64,
    /// From its middle to its front.
    pub nose: f64,
    /// The junction it comes to, and how far its box is.
    pub junction_ahead: Option<(Cell, f64)>,
    /// The junction whose box it holds, and for which arms.
    pub box_held: Option<(Cell, u8)>,
    /// The turn it has taken or is committed to, and the straight that is left before its arc, in px.
    pub turn: Option<TurnNow>,
    pub run_up: f64,
    /// It wants to leave its edge and is held off the street ([`Traffic::hold_entries`]).
    pub is_held_back: bool,
    pub is_held_at_a_hut: bool,

    // What the keeper and the traffic reckon with, a car's.
    /// The way it goes runs up the picture; in the arc of a turn, the way it is turned.
    pub runs_up: bool,
    /// The speed it goes at with nothing before it.
    pub cruise: f64,
    /// How far the one ahead in its lane is, and how fast; infinite for nobody.
    pub gap_ahead: f64,
    pub leader_speed: f64,
    /// px to where it has to stand for a junction and for a boom, infinite for neither: only one that neither holds passes
    /// before somebody on foot.
    pub junction_hold: f64,
    pub gate_hold: f64,
    /// It is past the straight before its turn.
    pub is_in_the_arc: bool,
    /// Her place lets it into no junction.
    pub holds_for_her: bool,
    pub waits_for_people: bool,
    /// It has the turn over the people at the curb, and how long it stood before the junction, in seconds.
    pub has_its_turn: bool,
    pub has_stood: f64,
}

impl LaneBodyNow {
    /// A body that stands at `place` turned to `heading`, in the first lane, with nothing before it: what a test changes
    /// from.
    pub fn standing(id: CrowdId, place: Vec2, heading: Vec2) -> Self {
        let runs_up = heading.y().abs() > heading.x().abs();
        Self {
            id,
            place,
            heading,
            velocity: Vec2::default(),
            speed: 0.0,
            lane: LaneKey(0),
            street_runs_up: runs_up,
            corridor: 0,
            direction: if heading.x() + heading.y() < 0.0 {
                -1.0
            } else {
                1.0
            },
            along: place.dot(heading),
            nose: 0.0,
            junction_ahead: None,
            box_held: None,
            turn: None,
            run_up: 0.0,
            is_held_back: false,
            is_held_at_a_hut: false,
            runs_up,
            cruise: 0.0,
            gap_ahead: f64::INFINITY,
            leader_speed: 0.0,
            junction_hold: f64::INFINITY,
            gate_hold: f64::INFINITY,
            is_in_the_arc: false,
            holds_for_her: false,
            waits_for_people: false,
            has_its_turn: false,
            has_stood: 0.0,
        }
    }
}

/// A lane's number.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct LaneKey(pub i32);

impl LaneKey {
    /// The number of a lane gone one way ([`facts::lane_key`]). Whoever needs it makes it here, a car for the lane it turns
    /// into too.
    pub fn of(run: LaneRun) -> Self {
        let number = facts::lane_key(run.vertical, run.corridor, run.offset, run.direction);
        Self(i32::try_from(number).expect("a city's lanes are few"))
    }
}

/// What the picture of a body of the crowd is made from, once a step. `figures` makes the picture. A look keeps nothing
/// and has no clock, so all that goes on from step to step is in here, carried on by the body.
#[derive(Clone, Debug, PartialEq)]
pub struct CrowdSeen {
    pub id: CrowdId,
    pub place: Vec2,
    pub place_before: Vec2,
    pub heading: Vec2,
    /// px a second on the picture: a car's bob and which picture of its wheels shows go by it.
    pub velocity: Vec2,
    /// The way of eight it is drawn in ([`base::eight_direction`]), kept until it has turned well past it.
    pub way: u8,
    /// It is not drawn while it is inside a hut.
    pub is_shown: bool,
    /// The roll its coat, its walk and its make come from, all 64 bits: the upper ones say which car is a taxi.
    pub dress: i64,
    /// The paint it rolled. A taxi's body is drawn in the taxis' yellow by its look, whatever this says.
    pub coat: Color,
    /// px it covered since it was set down, which its stride is read from: a walker's along the way it is drawn in, so
    /// less where it is pushed back; and what the last step covered of it, for a picture between two steps
    /// ([`base::DrawnStep::between_ticks`]).
    pub travelled: f64,
    pub covered_last_step: f64,
    /// It stands, and how it holds itself then.
    pub is_standing: bool,
    pub stands: crate::StandsNow,
    /// The burst of a horn or a bump that runs, which the caret over it swells with.
    pub burst: BurstLeft,
    /// The caret over a car that comes for her.
    pub caret: Option<crate::Caret>,
}

/// What is left of a burst, and how long it lasts in all, in seconds.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct BurstLeft {
    pub left: f64,
    pub lasts: f64,
}

impl BurstLeft {
    /// The share of it that is left `after` seconds more, 0 to 1, and 1 where none runs: a caret with no burst has its
    /// whole size. Between two steps `after` is how far the picture is into the step, so that it shrinks evenly.
    pub fn swell(self, after: f64) -> f64 {
        if self.left > 0.0 {
            crate::startle_left(self.left - after, self.lasts)
        } else {
            1.0
        }
    }
}

/// Who is on the road, whose junction is whose, and where a gap is. `crowd` implements it; its walkers and its keeper
/// ask. Rebuilt by the keeper once a step, and written to by whoever takes a place in it.
pub trait Traffic {
    /// The day's order of the lanes, rebuilt from where every car is, once the keeper has moved apart those that stood too
    /// near.
    fn rebuild(&mut self, cars: &[LaneBodyNow]);
    /// A body as it is now. The keeper says it whenever it told a car something, and of every body that stepped, so that a
    /// walker who looks for a gap later in the same step reads the car of now, and a car asked in the next the walker of
    /// now. Of a walker who is on no road there is nothing to keep.
    fn sees(&mut self, body: &LaneBodyNow);
    /// One step goes by for who is on the road, who stands before a car among them, and for what was gathered of it.
    fn a_step_goes_by(&mut self);
    /// Everybody is off the road.
    fn empty(&mut self);

    /// How far the next one ahead of `along` in the lane is.
    fn room_ahead(&self, lane: LaneKey, along: f64) -> Option<f64>;
    /// Whether nobody in the lane is nearer to `along` than `clear`, either way.
    fn has_room_at(&self, lane: LaneKey, along: f64, clear: f64) -> bool;
    /// Where the last one of the lane is.
    fn rearmost(&self, lane: LaneKey) -> Option<f64>;
    /// Takes a place in a lane for this step, so that nobody else is set down there; and gives the nearest back.
    fn claim(&mut self, lane: LaneKey, along: f64);
    fn give_back(&mut self, lane: LaneKey, along: f64);

    /// The junctions' boxes that are held, each with its arms, in place of those of the step before.
    fn rebuild_boxes(&mut self, held: &[(Cell, u8)]);
    /// Takes the junction's box for these arms; one that holds it gives it back when its tail is out.
    fn hold_box(&mut self, junction: Cell, arms: u8);
    /// Whether somebody holds the box for an arm that is not among `arms`.
    fn is_held_across(&self, junction: Cell, arms: u8) -> bool;

    /// Whether somebody who goes `over` a road finds a gap to go now: by whose turn the lights make it, and never before
    /// an event's long car that comes there (`road`, [`Moves::road`]).
    /// It may gather the cars near the junction for this, so it is asked by whoever may change the road.
    fn has_a_gap(&mut self, over: &WalkOver, lights: &TrafficSignals, road: &RoadShare) -> bool;
    /// Somebody sets out over the road; every car that comes reckons with them until they leave it. Where they are from
    /// then on comes from [`Traffic::sees`].
    fn sets_out(&mut self, over: &WalkOver);
    fn leaves(&mut self, who: WalkerId);
    /// The crosswalks somebody is on: the junction, and whether the road under it runs up.
    fn walked_over(&self) -> Vec<(Cell, bool)>;
    /// What the road before this car is, of the people on it. Where it can no longer stop for somebody who comes, he is told
    /// to stand before it, for the three steps until the car is asked again.
    fn road_before(&mut self, car: CarId) -> RoadBefore;
    /// Whether this walker is to stand where he is, for a car that cannot stop.
    fn stands_before_a_car(&self, who: WalkerId) -> bool;
    /// Those told so since this was asked last. The keeper asks it after each car it has asked for, and ends the plan of
    /// each ([`crate::CrowdBody::end_the_plan`]), who would else walk on unseen by steps he was sure of. He stands from
    /// then on for the next car as well ([`crate::CrowdBody::hear_of_the_cars`]).
    fn told_to_stand(&mut self) -> Vec<WalkerId>;

    /// No car comes in at an edge any more; with a patch, none on that. Said by the keeper ([`CarsMakeWay::hold_new_cars`]).
    fn hold_entries(&mut self, on: Option<HeldGround>);
    fn let_entries_in(&mut self);
    /// Whether no car may come in at all; and whether `at` is on the one patch that is held, false where all are held out.
    fn holds_every_entry(&self) -> bool;
    fn holds_the_entry_at(&self, at: Vec2) -> bool;
}

/// Somebody on foot and the road they go over: what the walkers and the cars both reckon with, so that never both go or
/// both stand. A value, since a second reckoning of either sum would let the two disagree.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct WalkOver {
    pub who: WalkerId,
    /// The junction whose crosswalk it is, and which road of it.
    pub junction: Cell,
    pub road: i32,
    pub road_runs_up: bool,
    /// Where across the road they go, and where they are.
    pub line: f64,
    pub place: Vec2,
    /// The way over the road, of length 1, along one axis, also for somebody who stands.
    pub going: Vec2,
    /// px a second: the speed they would go at, by which they look for a gap; and how fast they get on along `going`, 0
    /// for somebody who is held up, which is what a car reckons with.
    pub pace: f64,
    pub goes: f64,
    pub has_waited: f64,
}

/// The people on the road before a car.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RoadBefore {
    /// px to where it has to stand for them, infinite for nobody.
    pub room: f64,
    pub waits_before_the_junction: bool,
}

impl RoadBefore {
    /// Nobody is on it.
    pub const EMPTY: Self = Self {
        room: f64::INFINITY,
        waits_before_the_junction: false,
    };
}

/// The curb somebody on foot comes to: which road is before them, and from which side and on which sidewalk they come.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Curb {
    /// The street they walk along runs up the picture.
    pub runs_up: bool,
    /// The road before them and the street they walk along, each by its number among those that run so.
    pub road: i64,
    pub street: i64,
    /// They go the way the places along the street grow.
    pub forward: bool,
    /// The first lane of their sidewalk.
    pub first_lane: i64,
}

/// A place at a curb: two stand side by side in a row, and the rows stand one behind the other, the foremost first.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct CurbPlace {
    pub row: u32,
    /// Which of the two, 0 or 1: the lanes of the sidewalk, so that whoever goes straight up to it stands in his own.
    pub file: u32,
}

/// The places at a curb where people wait. `crowd` implements it, the keeper empties it at a day's end.
pub trait CurbLines {
    /// The foremost free place he can still stop at, in his own file rather than in the other, taken, for one who is
    /// `within` px of the curb; the same one while he waits. `None` where the curb is full, or its free places lie nearer
    /// the road than he is: then he stands behind them all until one is free.
    fn take(&mut self, who: WalkerId, at: Curb, file: u32, within: f64) -> Option<CurbPlace>;
    /// Every way out gives it back through this.
    fn give_back(&mut self, who: WalkerId);
    /// Whether anybody stands in this file up at the corner: whoever finds nobody there and a gap walks on without a stop.
    /// Asked of the far curb too, by who comes off the road.
    fn has_somebody_in(&self, at: Curb, file: u32) -> bool;
    /// Whether anybody stands in his file before `place`, who then looks for the gap in his stead; and right behind it, so
    /// that he goes round him when he makes room.
    fn has_somebody_before(&self, at: Curb, place: CurbPlace) -> bool;
    fn has_somebody_behind(&self, at: Curb, place: CurbPlace) -> bool;
    /// How many px before the curb one in this place stops. One who has none yet reckons with the first.
    fn stops_before(&self, at: Curb, place: CurbPlace) -> f64;
    /// From how many px before the curb somebody has to think of it at all.
    fn reach(&self, at: Curb) -> f64;
    fn is_red(&self, junction: Cell, road_runs_up: bool) -> bool;
    /// One step goes by, with the lights as they are now: which curbs have red is noted for all who ask in this step.
    fn a_step_goes_by(&mut self, city: CityNow<'_>, lights: &TrafficSignals);
    fn empty(&mut self);
}

/// The arcs a vehicle takes round a corner. `crowd` implements it; walkers, the event cars and the legs ask.
pub trait Turns {
    /// The turn from a lane into an arm for this vehicle, `None` where there is no room for it.
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow>;
    /// Where the body is after this many px of the turn, and its heading.
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2);
    /// The places a vehicle longer than a road is wide ([`base::crowd_numbers::is_for`]) goes through on this turn, from
    /// where it begins to where it ends, both included: its way is a row of short straight pieces and not a circle, so a
    /// leg is laid through these and not through places so many px apart. Empty for any other vehicle's turn.
    fn places_of_a_long_turn(&self, turn: &TurnNow) -> Vec<Vec2>;
}

/// A turn to lay.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TurnAsk {
    pub vehicle: VehicleFootprint,
    pub at: Vec2,
    pub heading: Vec2,
    pub junction: Cell,
    /// The way it leaves by, one of the four.
    pub out: Cell,
}

/// A turn laid down: enough to go along it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TurnNow {
    pub junction: Cell,
    pub entry: Vec2,
    pub entry_heading: Vec2,
    pub exit: Vec2,
    pub exit_heading: Vec2,
    pub exit_lane: LaneKey,
    /// The street that lane is in, by its number among those that run so.
    pub exit_corridor: i64,
    /// Its whole length, and what is covered, in px.
    pub length: f64,
    pub covered: f64,
    /// The radius of its circle on the ground, which goes by the vehicle that takes it, so that whoever lays it again needs
    /// no vehicle; 0 for one longer than a road is wide, whose turn is no circle.
    pub radius: f64,
    /// The room it needs behind where it lands.
    pub room_behind: f64,
}

impl TurnNow {
    /// How far along its new lane it lands, growing the way it goes. Read off the place, since the heading an arc ends at
    /// is a last digit off its lane's.
    pub fn landing(&self) -> f64 {
        let (at, way) = (self.exit, self.exit_heading);
        if way.y().abs() > way.x().abs() {
            at.y() * signf(way.y())
        } else {
            at.x() * signf(way.x())
        }
    }
}

/// What she means to a vehicle, worked out in one place for the crowd's cars and the events'. `finding-the-way`
/// implements it. Replaces `src/world/way_past_her.gd`.
///
/// **Two questions, and the asker decides which it has.** One that drives asks [`PastHer::of`] with those of her crosswalks
/// its way comes near; one that stands, or has only begun to move, asks [`PastHer::may_set_off`] as well and writes the
/// answer into the first one's [`PastHerAnswer::may_set_off`]. One she is far from asks neither and has
/// [`PastHerAnswer::NOTHING`].
pub trait PastHer {
    /// How a vehicle goes on that drives `way` and comes down by `brakes`, with her on the ground she is on, going as she
    /// does. `near` are the crosswalks it counts, some or all of [`HerOnTheStreet::crossings`]: a car of the crowd leaves
    /// out those its way comes nowhere near, one of the events hands all.
    fn of(
        &self,
        way: &DrivenWay,
        brakes: Brakes,
        her: &HerOnTheStreet,
        near: &[HerCrossing],
    ) -> PastHerAnswer;
    /// Whether one that stands may set off: within the first `road` px of its way it touches her neither where she is nor
    /// where she walks to next. No right and no light is in that.
    fn may_set_off(&self, way: &DrivenWay, her: &HerOnTheStreet, road: f64) -> bool;
    /// How far over toward the middle a vehicle is to keep for her inside its lane, in px, 0 for nobody beside its way.
    fn berth_beside(&self, asked: &BerthAsk) -> f64;
}

/// How far over in its lane a vehicle is while it keeps clear of her, and how it gets there: a car of the crowd and one of
/// the events each hold one. [`PastHer::berth_beside`] says how far over it is to be. Replaces the state of
/// `src/crowd/lane_berth.gd`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Berth {
    /// px off the lane's line toward the middle of the road, how it slants as it goes, and where it is to be.
    pub over: f64,
    pub slant: f64,
    pub keeps: f64,
}

impl Berth {
    /// The px it leaves between its side and her, where its lane has them.
    pub const KEEPS_CLEAR: f64 = 3.0;
    /// The px between its other side and the middle of the road.
    const OFF_THE_MIDDLE: f64 = 1.0;
    /// The most it goes over for each px it drives, about 14 degrees: a car keeping over, not one changing lane.
    const SLANTS: f64 = 0.25;
    /// How much of that slant it takes on or gives up with each px.
    const STEERS: f64 = 0.03;
    /// From how far off what it is to keep it begins to straighten, in px across.
    const STRAIGHTENS_WITHIN: f64 = 3.0;
    /// How long the pieces are that the way over is laid in, in px.
    const LAID_EVERY: f64 = 8.0;
    /// In how many parts [`Berth::further_on`] drives from one place to the next, each no longer than a step's travel.
    const PARTS: u32 = 2;
    /// More places than any berth takes to come to.
    const MOST_PLACES: usize = 16;

    /// How far over it is each `every` px further on, from here until it keeps what it is to keep, that included: the
    /// places and how many of them there are. Each is kept in 32 bits, as the old list keeps it, and nothing is made
    /// on the heap.
    fn further_on(&self, every: f64) -> ([f32; Self::MOST_PLACES], usize) {
        let mut places = [0.0; Self::MOST_PLACES];
        places[0] = self.over as f32;
        let mut count = 1;
        if self.over == self.keeps {
            return (places, count);
        }
        let mut ahead = *self;
        while ahead.over != ahead.keeps && count < Self::MOST_PLACES {
            for _ in 0..Self::PARTS {
                ahead.drives(every / f64::from(Self::PARTS));
            }
            places[count] = ahead.over as f32;
            count += 1;
        }
        (places, count)
    }

    /// It is `over` px over from one step to the next: on its lane's line again, put somewhere else, or as far over as its
    /// turn has brought it. What it is to keep from now on is told it by [`Berth::keeps`].
    pub fn begin_at(over: f64) -> Self {
        Self {
            over,
            ..Self::default()
        }
    }
    /// It goes `travel` px on: a little further toward what it keeps, easing in and out of the slant. One that stands
    /// never slides sideways, since the slant only counts with the way it goes.
    pub fn drives(&mut self, travel: f64) {
        let left = self.keeps - self.over;
        if left.abs() < 0.05 && self.slant.abs() <= Self::STEERS {
            self.over = self.keeps;
            self.slant = 0.0;
            return;
        }
        let wanted =
            base::floats::clampf(left / Self::STRAIGHTENS_WITHIN, -1.0, 1.0) * Self::SLANTS;
        self.slant = base::floats::move_toward(self.slant, wanted, Self::STEERS * travel);
        self.over = base::floats::maxf(0.0, self.over + self.slant * travel);
    }
    /// How far over it is `travel` px further on, by the four parts the way is laid in.
    pub fn over_after(&self, travel: f64) -> f64 {
        if travel > 0.0 {
            let (places, count) = self.further_on(travel / 4.0);
            f64::from(places[(count - 1).min(4)])
        } else {
            f64::from(self.over as f32)
        }
    }
    /// The way of the next `length` px from `from`, straight but for this, for a car on the right side of the road
    /// (`side` 1) or the wrong one (-1): a piece for every [`Berth::LAID_EVERY`] px while it comes over, each on
    /// whichever line of its two ends is nearer the curb. `way` is laid from where the car is, so what is in it already
    /// says how far on this begins.
    pub fn lay(&self, way: &mut DrivenWay, from: Vec2, heading: Vec2, length: f64, side: f64) {
        let (places, count) = self.further_on(Self::LAID_EVERY);
        let toward = Self::toward_the_middle(heading) * side;
        let mut on = 0.0;
        let mut index = (way.length() / Self::LAID_EVERY) as usize;
        while index + 1 < count && on <= length {
            let part = base::floats::minf(Self::LAID_EVERY, length - on);
            let over = base::floats::minf(f64::from(places[index]), f64::from(places[index + 1]));
            way.goes_straight(from + heading * on + toward * over, heading, part);
            on += Self::LAID_EVERY;
            index += 1;
        }
        if on <= length {
            let over = f64::from(places[count - 1]);
            way.goes_straight(from + heading * on + toward * over, heading, length - on);
        }
    }
    /// How far over from its line a vehicle that is `half_wide` px from its line to its side may be in `lane` and still be in
    /// that lane.
    pub fn spare_in(lane: &StreetLane, half_wide: f64) -> f64 {
        let band = lane.band();
        base::floats::maxf(
            0.0,
            (band.y() - band.x()) * 0.5 - half_wide - Self::OFF_THE_MIDDLE,
        )
    }
    /// Which way the middle of the road is from the lane of a car that goes `heading`: it drives on the right.
    pub fn toward_the_middle(heading: Vec2) -> Vec2 {
        heading.orthogonal()
    }
}

/// How a vehicle comes down from its speed for her, noticing her included.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Brakes {
    /// It brakes: `hard` px a second a second at the most, `gently` as it means to, and from `crawl` px a second it stands
    /// at once. A car of the crowd.
    Braking { hard: f64, gently: f64, crawl: f64 },
    /// It stands from any speed in the step it needs to and drives `drives_on` px until it notices her. Its pace is all or
    /// nothing, but past somebody at the curb it may come down `gently` to a `crawl`; 0 and 0 for one that does not. A
    /// vehicle of the events.
    StandsAtOnce {
        drives_on: f64,
        gently: f64,
        crawl: f64,
    },
}

impl Brakes {
    /// How long a vehicle takes to notice that she has stepped off the curb, in seconds: the step between hers and its
    /// brake, and one more that steps round the two ways up by.
    pub const NOTICES_WITHIN: f64 = 2.0 / 30.0;
}

/// What a car does for her.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PastHerAnswer {
    /// px it may go; infinite where she is nothing to it.
    pub room: f64,
    /// The fastest it may go.
    pub pace: f64,
    pub holds_before_the_junction: bool,
    pub may_set_off: bool,
    /// She was near enough to be reckoned with, which takes time: the keeper asks for so many of the cars that stand a
    /// step and for the others in their turn.
    pub is_worked_out: bool,
}

impl PastHerAnswer {
    /// She is nothing to it.
    pub const NOTHING: Self = Self {
        room: f64::INFINITY,
        pace: f64::INFINITY,
        holds_before_the_junction: false,
        may_set_off: true,
        is_worked_out: false,
    };
    /// It stands behind another that stands, short of anywhere she could be: it stays out of the junction, and nothing of
    /// her holds it yet.
    pub const BEHIND_ONE_THAT_STANDS: Self = Self {
        holds_before_the_junction: true,
        ..Self::NOTHING
    };
}

/// Who keeps over for her, and where: a vehicle that drives `runs` px straight on from `at` along `heading`, in a lane
/// whose line is at `line` across a street that runs up the picture or not. She counts from where she is and from where she
/// comes to, `going` as she does.
#[derive(Clone, Debug, PartialEq)]
pub struct BerthAsk {
    pub her: HerGround,
    pub going: Vec2,
    pub vehicle: VehicleFootprint,
    pub lane: StreetLane,
    pub runs_up: bool,
    pub line: f64,
    pub at: Vec2,
    pub heading: Vec2,
    pub runs: f64,
}

/// The field round her the crowd lives in. `crowd` implements it, the keeper moves it.
pub trait CrowdField {
    /// It lies round `at`, larger where the city ends beside it.
    fn center_on(&mut self, city: CityNow<'_>, at: Vec2);
    /// The whole city is the field, behind the title.
    fn use_city_view(&mut self, is_on: bool);
    /// Every sidewalk has as many walkers as any other, for a still of the whole city.
    fn use_uniform_walkers(&mut self, is_on: bool);
    /// A walker the field leaves behind stays where it is, for an opening shot whose camera goes faster than they do.
    fn outrun_the_walkers(&mut self, is_on: bool);
    /// The field is the cut-out piece of the city there is, and bodies come and go at its open ends.
    fn use_stretch(&mut self, city: CityNow<'_>);

    fn is_city_view(&self) -> bool;
    fn weighs_walkers_uniformly(&self) -> bool;
    fn outruns_its_walkers(&self) -> bool;
    fn has_stretch(&self) -> bool;
    /// The open ends of the cut-out piece, in the city's order.
    fn ends_of_the_stretch(&self) -> &[StretchEnd];
    /// Its middle, how far it reaches to each side, and the place it was laid round, which differs from the middle only
    /// for a cut-out piece.
    fn center(&self) -> Vec2;
    fn half_extent(&self) -> f64;
    fn looks_at(&self) -> Vec2;
    fn has_left(&self, at: Vec2) -> bool;
    /// Where nobody is set down in sight of an edge.
    fn well_inside(&self) -> Rect;
    /// From where to where along the corridors that run up, or across.
    fn along_bounds(&self, runs_up: bool) -> (f64, f64);
    /// The first and the last corridor of the field that runs so, round `here` where one is given.
    fn corridors(&self, runs_up: bool, here: Option<f64>) -> (i64, i64);
}

/// An open end of a cut-out piece of the city, where a street goes on that is not there.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct StretchEnd {
    pub runs_up: bool,
    pub corridor: i64,
    /// The last tile along the street.
    pub along: i64,
    /// The way in: 1 where the street's places grow, else -1.
    pub inward: f64,
}

/// Where in the lanes a car may be set down. `crowd` implements it. The rooftop camera of the title asks it too.
pub trait LanePlaces {
    /// The stretches of `lane` inside `bounds` a body may stand on.
    fn stretches_within(
        &self,
        city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
    ) -> Vec<(f64, f64)>;
    /// The place at `roll` (0 to 1) of all of them together, `None` where there is none.
    fn place_within(
        &self,
        city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
        roll: f64,
    ) -> Option<f64>;
}

/// The cars of an opening shot, worked out before it runs so that its picture is never empty of them. `figures`
/// implements it, the keeper asks, so that nobody comes into its picture from nowhere.
pub trait PanOverTheCity {
    /// Works the whole shot out: who drives where and when while the camera goes this way, no two of a lane nearer than
    /// `room_in_a_lane`. All draws of the shot are taken here.
    fn plan(
        &mut self,
        city: CityNow<'_>,
        way: &dyn crate::CameraWay,
        places: &dyn LanePlaces,
        room_in_a_lane: f64,
        draws: &mut Random,
    );
    fn picture_at(&self, moment: f64) -> Rect;
    fn is_unseen(&self, at: Vec2, moment: f64) -> bool;
    /// The next car that is on its way by `now`, each given out once.
    fn next(&mut self, now: f64) -> Option<PannedCar>;
}

/// How many of the shot's own cars are to be in its picture at every moment: the keeper leaves out a car that would be one
/// more.
pub const CARS_IN_VIEW: u32 = 2;

/// A car of an opening shot: a lane, a pace, and where it is when. Along its lane it is reckoned in 64 bits, since the
/// keeper asks whether the lane has room there.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PannedCar {
    pub lane: LaneRun,
    /// The lane's line across its street.
    pub across: f64,
    pub speed: f64,
    /// How far along the street it is at the moment `since`, when it is set down; and when it comes into the picture and
    /// leaves it, in seconds of the shot.
    pub along: f64,
    pub since: f64,
    pub enters: f64,
    pub leaves: f64,
}

impl PannedCar {
    /// How far along its street it is at `moment`, driving on as it does.
    pub fn along_at(&self, moment: f64) -> f64 {
        self.along + self.lane.direction * self.speed * (moment - self.since)
    }
    /// Where that is.
    pub fn point_at(&self, moment: f64) -> Vec2 {
        self.lane.point(self.along_at(moment), self.across)
    }
}

/// Lanes no car can get out of today: a car in one stands and is taken off where nobody sees it. `crowd`
/// implements it, the bodies ask.
pub trait Pockets {
    /// Whether `place` is anywhere near one, which is quick to say.
    fn may_hold(&self, place: Vec2) -> bool;
    fn holds(&self, tile: Cell) -> bool;
}

/// How far a street is free of everything, for the look ahead of a body. `crowd` implements it, the keeper freshens it
/// once a step.
pub trait ClearRuns {
    fn refresh(&mut self, city: CityNow<'_>);
    /// How many tiles from `from` on, `limit` at most, nothing stands on for this kind of body, by the numbers of
    /// [`base::crowd_numbers`] (a kind's own `clear_ground_kind`).
    fn clear_run(&self, kind: i64, from: Cell, step: Cell, limit: u32) -> u32;
}

/// A field, places, no pockets and a clear street over a still square.
#[derive(Clone, Copy, Debug)]
pub struct FakeField(pub Rect);

impl CrowdField for FakeField {
    fn center_on(&mut self, _city: CityNow<'_>, at: Vec2) {
        self.0 = Rect::at(at - self.0.size / 2.0, self.0.size);
    }
    fn use_city_view(&mut self, _is_on: bool) {}
    fn use_uniform_walkers(&mut self, _is_on: bool) {}
    fn outrun_the_walkers(&mut self, _is_on: bool) {}
    fn use_stretch(&mut self, _city: CityNow<'_>) {}
    fn is_city_view(&self) -> bool {
        false
    }
    fn weighs_walkers_uniformly(&self) -> bool {
        false
    }
    fn outruns_its_walkers(&self) -> bool {
        false
    }
    fn has_stretch(&self) -> bool {
        false
    }
    fn ends_of_the_stretch(&self) -> &[StretchEnd] {
        &[]
    }
    fn center(&self) -> Vec2 {
        self.0.position + self.0.size / 2.0
    }
    fn half_extent(&self) -> f64 {
        self.0.size.x() / 2.0
    }
    fn looks_at(&self) -> Vec2 {
        self.center()
    }
    fn has_left(&self, at: Vec2) -> bool {
        !self.0.has_point(at)
    }
    fn well_inside(&self) -> Rect {
        self.0
    }
    fn along_bounds(&self, runs_up: bool) -> (f64, f64) {
        let (from, to) = (self.0.position, self.0.end());
        if runs_up {
            (from.y(), to.y())
        } else {
            (from.x(), to.x())
        }
    }
    fn corridors(&self, _runs_up: bool, _here: Option<f64>) -> (i64, i64) {
        (0, 0)
    }
}

impl LanePlaces for FakeField {
    fn stretches_within(
        &self,
        _city: CityNow<'_>,
        _lane: LaneRun,
        bounds: (f64, f64),
    ) -> Vec<(f64, f64)> {
        vec![bounds]
    }
    fn place_within(
        &self,
        _city: CityNow<'_>,
        _lane: LaneRun,
        bounds: (f64, f64),
        roll: f64,
    ) -> Option<f64> {
        Some(bounds.0 + (bounds.1 - bounds.0) * roll)
    }
}

impl PanOverTheCity for FakeField {
    fn plan(
        &mut self,
        _city: CityNow<'_>,
        _way: &dyn crate::CameraWay,
        _places: &dyn LanePlaces,
        _room_in_a_lane: f64,
        _draws: &mut Random,
    ) {
    }
    fn picture_at(&self, _moment: f64) -> Rect {
        self.0
    }
    fn is_unseen(&self, at: Vec2, _moment: f64) -> bool {
        !self.0.has_point(at)
    }
    fn next(&mut self, _now: f64) -> Option<PannedCar> {
        None
    }
}

impl Pockets for FakeField {
    fn may_hold(&self, _place: Vec2) -> bool {
        false
    }
    fn holds(&self, _tile: Cell) -> bool {
        false
    }
}

impl ClearRuns for FakeField {
    fn refresh(&mut self, _city: CityNow<'_>) {}
    fn clear_run(&self, _kind: i64, _from: Cell, _step: Cell, limit: u32) -> u32 {
        limit
    }
}

/// A crowd of a test: its bodies, its walkers to take, and a line at each hut that really is one.
#[derive(Clone, Debug, Default)]
pub struct FakeCrowd {
    pub bodies: Vec<LaneBodyNow>,
    pub seen: Vec<CrowdSeen>,
    /// Those an event may choose: number, place, coat.
    pub walkers: Vec<(WalkerId, Vec2, Color)>,
    pub huts: Vec<GateId>,
    /// Where one goes in at each of them, in the same order; (0, 0) for one past its end.
    pub huts_stand_at: Vec<Vec2>,
    pub huts_seen_from: f64,
    /// How far off somebody's line a hut may stand and still be ahead of him; any where `None`.
    pub huts_within: Option<f64>,
    pub lines: Vec<(GateId, InLine)>,
    pub inside: Vec<(GateId, InLine)>,
    pub freed: Vec<Cell>,
    pub cars_are_held: bool,
    /// The crosswalk a held car was asked to wait at, and what was last said to those that come by there.
    pub waits_at: Option<(StreetId, Cell)>,
    pub another_follows: Option<bool>,
    /// The car that hit her today.
    pub struck: Option<CarId>,
}

impl PassersBy for FakeCrowd {
    fn walker_near(
        &self,
        _city: CityNow<'_>,
        at: Vec2,
        reach: f64,
        inside: Rect,
    ) -> Option<(WalkerId, Vec2)> {
        let far = |walker: &&(WalkerId, Vec2, Color)| walker.1.distance_to(at);
        let seen = self
            .walkers
            .iter()
            .filter(|walker| inside.has_point(walker.1));
        seen.filter(|walker| far(walker) <= reach)
            .min_by(|one, two| far(one).total_cmp(&far(two)))
            .map(|walker| (walker.0, walker.1))
    }
    fn walker_still_near(
        &self,
        _city: CityNow<'_>,
        at: Vec2,
        reach: f64,
    ) -> Option<(WalkerId, Vec2)> {
        let far = |walker: &&(WalkerId, Vec2, Color)| walker.1.distance_to(at);
        let near = self.walkers.iter().filter(|walker| far(walker) <= reach);
        near.min_by(|one, two| far(one).total_cmp(&far(two)))
            .map(|walker| (walker.0, walker.1))
    }
    fn give_up_the_walker(
        &mut self,
        _city: CityNow<'_>,
        walker: WalkerId,
        huts: &mut dyn HutLines,
    ) -> Option<(Vec2, Color)> {
        let line = self.walkers.iter().position(|here| here.0 == walker)?;
        for hut in huts.huts().to_vec() {
            huts.leave(hut, InLine::Walker(walker));
        }
        let (_, place, coat) = self.walkers.remove(line);
        Some((place, coat))
    }
}

impl CarsMakeWay for FakeCrowd {
    fn recycle_cars_on(&mut self, _around: &mut AroundTheCrowd<'_>, tiles: &[Cell]) {
        self.freed.extend_from_slice(tiles);
    }
    fn hold_new_cars(&mut self, _around: &mut AroundTheCrowd<'_>, _on: Option<HeldGround>) {
        self.cars_are_held = true;
    }
    fn let_cars_in(&mut self) {
        self.cars_are_held = false;
        self.waits_at = None;
    }
    fn wait_with_a_car_at(
        &mut self,
        _around: &mut AroundTheCrowd<'_>,
        street: StreetId,
        junction: Cell,
    ) {
        self.waits_at = Some((street, junction));
    }
    fn send_cars_by(&mut self, another_follows: bool) {
        self.waits_at = None;
        self.another_follows = Some(another_follows);
    }
}

impl Crowd for FakeCrowd {
    fn bodies(&self) -> Vec<&LaneBodyNow> {
        self.bodies.iter().collect()
    }
    fn car_that_struck_her(&self) -> Option<CarId> {
        self.struck
    }
    fn seen(&self) -> Vec<&CrowdSeen> {
        self.seen.iter().collect()
    }
}

impl HutLines for FakeCrowd {
    fn open_for_the_day(&mut self, huts: &[(GateId, Vec2)]) {
        (self.huts, self.huts_stand_at) = huts.iter().copied().unzip();
        self.lines.clear();
        self.inside.clear();
    }
    fn huts(&self) -> &[GateId] {
        &self.huts
    }
    fn stands_at(&self, hut: GateId) -> Vec2 {
        let line = self.huts.iter().position(|here| *here == hut);
        line.and_then(|line| self.huts_stand_at.get(line))
            .copied()
            .unwrap_or_default()
    }
    fn seen_from(&self, _hut: GateId) -> f64 {
        self.huts_seen_from
    }
    fn in_front_of(&self, hut: GateId, at: Vec2, way: Vec2, reach: f64) -> Option<f64> {
        let offset = self.stands_at(hut) - at;
        let ahead = offset.dot(way);
        let is_near =
            (self.huts_within).is_none_or(|within| (offset - way * ahead).length() <= within);
        (ahead >= 0.0 && ahead <= reach && is_near).then_some(ahead)
    }
    fn join(&mut self, hut: GateId, who: InLine) {
        if self.place_of(hut, who).is_none() {
            self.lines.push((hut, who));
        }
    }
    fn place_of(&self, hut: GateId, who: InLine) -> Option<u32> {
        let line = self.lines.iter().filter(|(at, _)| *at == hut);
        line.map(|(_, body)| *body)
            .position(|body| body == who)
            .and_then(|place| u32::try_from(place).ok())
    }
    fn committed(&self, hut: GateId) -> u32 {
        let all = self.lines.iter().chain(&self.inside);
        u32::try_from(all.filter(|(at, _)| *at == hut).count()).expect("a test's few")
    }
    fn admit(&mut self, hut: GateId, who: InLine) -> bool {
        let is_free = !self.inside.iter().any(|(at, _)| *at == hut);
        let goes_in = is_free && self.place_of(hut, who) == Some(0);
        if goes_in {
            self.lines.retain(|line| *line != (hut, who));
            self.inside.push((hut, who));
        }
        goes_in
    }
    fn leave(&mut self, hut: GateId, who: InLine) {
        self.lines.retain(|line| *line != (hut, who));
        self.inside.retain(|line| *line != (hut, who));
    }
}

/// An empty road with every light green: what is taken is written down, and held as long as it is not given back. A curb has
/// two places a row, a tile apart, and as many rows as are wanted.
#[derive(Clone, Debug, Default)]
pub struct FakeTraffic {
    pub cars: Vec<LaneBodyNow>,
    pub boxes: Vec<(Cell, u8)>,
    pub claimed: Vec<(LaneKey, f64)>,
    pub on_the_road: Vec<WalkOver>,
    pub waiting: Vec<(WalkerId, Curb, CurbPlace)>,
    /// Who is to stand before a car, and who of them was not asked for yet.
    pub before_a_car: Vec<WalkerId>,
    pub told_to_stand: Vec<WalkerId>,
    /// No walker finds a gap.
    pub is_full: bool,
    pub is_red: bool,
    /// The patches no car comes in on; the whole city with `None`.
    pub held: Option<Option<HeldGround>>,
}

impl Traffic for FakeTraffic {
    fn rebuild(&mut self, cars: &[LaneBodyNow]) {
        self.cars = cars.to_vec();
        self.claimed = cars.iter().map(|car| (car.lane, car.along)).collect();
    }
    fn sees(&mut self, body: &LaneBodyNow) {
        if let Some(kept) = self.cars.iter_mut().find(|kept| kept.id == body.id) {
            kept.clone_from(body);
        }
        let mut on_it = self.on_the_road.iter_mut();
        if let Some(over) = on_it.find(|over| CrowdId::Walker(over.who) == body.id) {
            over.place = body.place;
            over.goes = body.velocity.dot(over.going).max(0.0);
        }
    }
    fn a_step_goes_by(&mut self) {}
    fn empty(&mut self) {
        self.on_the_road.clear();
    }
    fn room_ahead(&self, lane: LaneKey, along: f64) -> Option<f64> {
        let ahead = self
            .claimed
            .iter()
            .filter(|(at, place)| *at == lane && *place > along);
        ahead.map(|(_, place)| place - along).min_by(f64::total_cmp)
    }
    fn has_room_at(&self, lane: LaneKey, along: f64, clear: f64) -> bool {
        let is_near = |(at, place): &(LaneKey, f64)| *at == lane && (place - along).abs() < clear;
        !self.claimed.iter().any(is_near)
    }
    fn rearmost(&self, lane: LaneKey) -> Option<f64> {
        let its = self.claimed.iter().filter(|(at, _)| *at == lane);
        its.map(|(_, place)| *place).min_by(f64::total_cmp)
    }
    fn claim(&mut self, lane: LaneKey, along: f64) {
        self.claimed.push((lane, along));
    }
    fn give_back(&mut self, lane: LaneKey, along: f64) {
        let far = |line: &usize| (self.claimed[*line].1 - along).abs();
        let its = (0..self.claimed.len()).filter(|line| self.claimed[*line].0 == lane);
        if let Some(nearest) = its.min_by(|one, two| far(one).total_cmp(&far(two))) {
            self.claimed.remove(nearest);
        }
    }
    fn rebuild_boxes(&mut self, held: &[(Cell, u8)]) {
        self.boxes = held.to_vec();
    }
    fn hold_box(&mut self, junction: Cell, arms: u8) {
        self.boxes.push((junction, arms));
    }
    fn is_held_across(&self, junction: Cell, arms: u8) -> bool {
        let is_across = |(at, held): &(Cell, u8)| *at == junction && held & !arms != 0;
        self.boxes.iter().any(is_across)
    }
    fn has_a_gap(&mut self, _over: &WalkOver, _lights: &TrafficSignals, _road: &RoadShare) -> bool {
        !self.is_full
    }
    fn sets_out(&mut self, over: &WalkOver) {
        self.leaves(over.who);
        self.on_the_road.push(*over);
    }
    fn leaves(&mut self, who: WalkerId) {
        self.on_the_road.retain(|over| over.who != who);
    }
    fn walked_over(&self) -> Vec<(Cell, bool)> {
        let over = self.on_the_road.iter();
        over.map(|over| (over.junction, over.road_runs_up))
            .collect()
    }
    fn road_before(&mut self, _car: CarId) -> RoadBefore {
        RoadBefore::EMPTY
    }
    fn stands_before_a_car(&self, who: WalkerId) -> bool {
        self.before_a_car.contains(&who)
    }
    fn told_to_stand(&mut self) -> Vec<WalkerId> {
        std::mem::take(&mut self.told_to_stand)
    }
    fn hold_entries(&mut self, on: Option<HeldGround>) {
        self.held = Some(on);
    }
    fn let_entries_in(&mut self) {
        self.held = None;
    }
    fn holds_every_entry(&self) -> bool {
        self.held == Some(None)
    }
    fn holds_the_entry_at(&self, at: Vec2) -> bool {
        self.held.flatten().is_some_and(|patch| patch.covers(at))
    }
}

impl CurbLines for FakeTraffic {
    fn take(&mut self, who: WalkerId, at: Curb, file: u32, within: f64) -> Option<CurbPlace> {
        if let Some(his) = self.waiting.iter().find(|here| here.0 == who) {
            return Some(his.2);
        }
        let mut row = 0;
        let place = loop {
            let files = [file, 1 - file].map(|file| CurbPlace { row, file });
            if row > 0 && self.stops_before(at, files[0]) > within {
                return None;
            }
            let is_free = |place: &CurbPlace| {
                !self
                    .waiting
                    .iter()
                    .any(|(_, curb, taken)| (curb, taken) == (&at, place))
            };
            if let Some(place) = files.into_iter().find(is_free) {
                break place;
            }
            row += 1;
        };
        self.waiting.push((who, at, place));
        Some(place)
    }
    fn give_back(&mut self, who: WalkerId) {
        self.waiting.retain(|here| here.0 != who);
    }
    fn has_somebody_in(&self, at: Curb, file: u32) -> bool {
        let mut there = self.waiting.iter().filter(|(_, curb, _)| *curb == at);
        there.any(|(_, _, taken)| taken.file == file)
    }
    fn has_somebody_before(&self, at: Curb, place: CurbPlace) -> bool {
        let mut there = self.waiting.iter().filter(|(_, curb, _)| *curb == at);
        there.any(|(_, _, taken)| taken.file == place.file && taken.row < place.row)
    }
    fn has_somebody_behind(&self, at: Curb, place: CurbPlace) -> bool {
        let mut there = self.waiting.iter().filter(|(_, curb, _)| *curb == at);
        there.any(|(_, _, taken)| taken.file == place.file && taken.row == place.row + 1)
    }
    fn stops_before(&self, _at: Curb, place: CurbPlace) -> f64 {
        const TILE: f64 = base::tuning::TILE_SIZE as f64;
        f64::from(place.row) * TILE
    }
    fn reach(&self, at: Curb) -> f64 {
        self.stops_before(at, CurbPlace { row: 5, file: 0 })
    }
    fn is_red(&self, _junction: Cell, _road_runs_up: bool) -> bool {
        self.is_red
    }
    fn a_step_goes_by(&mut self, _city: CityNow<'_>, _lights: &TrafficSignals) {}
    fn empty(&mut self) {
        self.waiting.clear();
    }
}

/// She means the same to every car, and no vehicle turns.
#[derive(Clone, Copy, Debug)]
pub struct FakePastHer(pub PastHerAnswer);

impl Default for FakePastHer {
    /// She is nothing to anybody.
    fn default() -> Self {
        Self(PastHerAnswer::NOTHING)
    }
}

impl PastHer for FakePastHer {
    fn of(&self, _: &DrivenWay, _: Brakes, _: &HerOnTheStreet, _: &[HerCrossing]) -> PastHerAnswer {
        self.0
    }
    fn may_set_off(&self, _: &DrivenWay, _: &HerOnTheStreet, _: f64) -> bool {
        self.0.may_set_off
    }
    fn berth_beside(&self, _asked: &BerthAsk) -> f64 {
        0.0
    }
}

impl Turns for FakePastHer {
    fn turn_into_an_arm(&self, _asked: &TurnAsk) -> Option<TurnNow> {
        None
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        let share = if turn.length > 0.0 {
            covered / turn.length
        } else {
            1.0
        };
        (
            turn.entry.lerp(turn.exit, share),
            if share < 1.0 {
                turn.entry_heading
            } else {
                turn.exit_heading
            },
        )
    }
    fn places_of_a_long_turn(&self, _turn: &TurnNow) -> Vec<Vec2> {
        Vec::new()
    }
}

#[cfg(test)]
mod tests;
