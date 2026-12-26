//! Rules two parts have to work out alike, taken over from the old contract scripts: the boxes of junctions, the
//! crosswalks that are hers, what a source will have netted her, the mark over her head, a warning's clock. Each stands
//! here once, since two copies that differ in a last digit would let two parts disagree about one moment.

use crate::{Alert, BabyNow, ExcitementSources, HerNow, LiveEvents, SourceId};
use base::{HerGround, Rect, Vec2, vehicle_touch};
use facts::{CityNow, EventPlan, TrafficSignals, WorldMap};
use rows::EventDef;

/// The junction boxes along a street, by their number from its beginning. Replaces `src/crowd/junction_boxes.gd`:
/// positions in px along the street, `forward` for one that goes the way they grow.
pub mod junction_boxes {
    use base::StreetSection;

    /// The middle of box `index`.
    pub fn center(crossing: &StreetSection, index: i32) -> f64 {
        let _ = (crossing, index);
        todo!()
    }

    /// The box `along` lies in, `None` between two.
    pub fn holding(crossing: &StreetSection, along: f64) -> Option<i32> {
        let _ = (crossing, along);
        todo!()
    }

    /// The next box whose near edge is not passed yet.
    pub fn ahead(crossing: &StreetSection, along: f64, forward: bool) -> i32 {
        let _ = (crossing, along, forward);
        todo!()
    }

    /// The next box that lies wholly past `along`, the one it stands in left out.
    pub fn past(crossing: &StreetSection, along: f64, forward: bool) -> i32 {
        let _ = (crossing, along, forward);
        todo!()
    }

    /// The last box left behind.
    pub fn behind(crossing: &StreetSection, along: f64, forward: bool) -> i32 {
        let _ = (crossing, along, forward);
        todo!()
    }

    /// Where one that goes so comes into box `index`.
    pub fn entry(crossing: &StreetSection, index: i32, forward: bool) -> f64 {
        let _ = (crossing, index, forward);
        todo!()
    }

    /// Where it leaves it.
    pub fn exit(crossing: &StreetSection, index: i32, forward: bool) -> f64 {
        let _ = (crossing, index, forward);
        todo!()
    }

    /// The last place short of box `index` that keeps its crosswalk free.
    pub fn short_of(crossing: &StreetSection, index: i32, forward: bool) -> f64 {
        let _ = (crossing, index, forward);
        todo!()
    }
}

/// What she is to a vehicle: the ground she stands on, where she goes, and the crosswalks she may go over. Made once a
/// step for all cars by [`CrosswalkWish::her_on_the_street`]. Replaces `src/world/her_on_the_street.gd`.
#[derive(Clone, Debug, PartialEq)]
pub struct HerOnTheStreet {
    pub ground: HerGround,
    pub going: Vec2,
    pub crossings: Vec<HerCrossing>,
    /// The horn the road she is by needs, in seconds.
    pub horn_seconds: f64,
}

impl HerOnTheStreet {
    /// How far short of the ground she walks over a vehicle stands, in px.
    pub const STANDS_SHORT: f64 = 6.0;

    /// How far from her middle any of her can be soon, touching included.
    pub fn comes_to(&self) -> f64 {
        self.ground.reach()
            + vehicle_touch::TOUCHES_WITHIN
            + self.going.length() * vehicle_touch::SEES_HER_COME
    }
    /// The ground of `crossing` with what she leans over its edge, and how far short of it a vehicle stands for her.
    pub fn leans_over(&self, crossing: &HerCrossing) -> Rect {
        crossing
            .ground
            .grow(self.ground.reach() + Self::STANDS_SHORT)
    }
    /// Whether anything of hers, where she can be soon or one of her crosswalks, is on `way`, ground that holds all a
    /// vehicle will drive over: what lets a car far from her ask nothing more.
    pub fn is_near(&self, way: Rect) -> bool {
        let soon = Rect::at(self.ground.middle(), Vec2::ZERO).grow(self.comes_to());
        let leans = self.crossings.iter().map(|one| self.leans_over(one));
        leans.fold(soon, Rect::merge).intersects(way)
    }
}

/// A crosswalk near her, as ground she may go over: from when it is hers, until she is at a curb. Replaces
/// `src/world/her_crossing.gd`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HerCrossing {
    pub ground: Rect,
    /// The road it lies over runs up the picture.
    pub road_runs_up: bool,
    /// Seconds until it is hers for a car that drives over it; 0 for now, infinite for never. Asked by
    /// [`HerCrossing::seconds_until_hers`], since it is not all of the answer.
    pub hers_in: f64,
    /// She wants to cross here; and she is on its road or walks to it, as against standing at the curb.
    pub wants_to_cross: bool,
    pub steps_out: bool,
}

impl HerCrossing {
    /// In how many seconds she has the right to it against a vehicle: at once against one that turns onto it out of another
    /// street, which has no light of its own there and gives no whole horn.
    pub fn seconds_until_hers(&self, turns_onto_it: bool) -> f64 {
        if turns_onto_it { 0.0 } else { self.hers_in }
    }
    /// Its ground with all of her on it as far along the street as she is, while she steps out: her stroller past its end is
    /// in the way of a vehicle that has only just left it.
    pub fn ground_with(&self, her: &HerGround) -> Rect {
        let _ = her;
        todo!()
    }
    /// The place on it nearest to `from`.
    pub fn nearest_to(&self, from: Vec2) -> Vec2 {
        let _ = from;
        todo!()
    }
}

/// Follows her along the curbs, once a step, and says which crosswalks are hers: the one answer for the crowd's cars and
/// the events'. `crowd` keeps it and lets it follow her in the crowd's step before the cars are told of her, so
/// the events' cars, which step earlier, read the one of the step before. Replaces `src/world/crosswalk_wish.gd`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CrosswalkWish {
    /// The curb she stands at, how long, and how long she has not moved: what the first seconds of a turn are counted from.
    at_the_curb: f64,
    still: f64,
    crossings: Vec<HerCrossing>,
}

impl CrosswalkWish {
    /// One step of `delta` seconds. The lights say from when a crosswalk of the main road is hers.
    pub fn follow(
        &mut self,
        delta: f64,
        her: &HerNow,
        world: &dyn WorldMap,
        lights: &TrafficSignals,
    ) {
        let _ = (delta, her, world, lights, self.at_the_curb, self.still);
        todo!()
    }

    pub fn forget(&mut self) {
        *self = Self::default();
    }

    /// What she is to a vehicle now.
    pub fn her_on_the_street(&self, her: &HerNow, world: &dyn WorldMap) -> HerOnTheStreet {
        let _ = (her, world, &self.crossings);
        todo!()
    }
}

/// A source of excitement as its owner knows it: what it gives where, and later. Implemented by an event's core and by
/// a body of the crowd, so that the sums below stand once.
pub trait Gives {
    /// What it gives at `at` when it will be `after` seconds older and gone on as it goes, a second, walls counted.
    fn gives_at(&self, world: &dyn WorldMap, at: Vec2, after: f64) -> f64;
    /// How long it still gives anything, in seconds.
    fn horizon(&self) -> f64;
    /// Whether its own way brings its deadly reach over her and the stroller, standing still on this ground: a car of the
    /// events counts her on the carriageway alone, which the world says.
    fn strikes(&self, world: &dyn WorldMap, her: &HerGround) -> bool;
    /// px a second it goes on at while the next seconds are reckoned, zero for one that stands. **One that moves has to
    /// answer it**: where neither it nor she moves nothing changes and it has no cost ahead ([`expected_impact`]).
    fn goes_at(&self) -> Vec2 {
        Vec2::default()
    }
    /// Whether the next seconds are reckoned at all; one that is taken as it is now has no cost ahead.
    fn is_reckoned_ahead(&self) -> bool {
        true
    }
    /// The points a chase costs somebody at `at` if it catches her, 0 for one that chases nobody: its cost ahead is never
    /// less than that.
    fn costs_if_it_catches(&self, at: Vec2) -> f64 {
        let _ = at;
        0.0
    }
}

/// A source that gives the same everywhere for as long as it lasts.
#[derive(Clone, Copy, Debug)]
pub struct FakeGives {
    pub gives: f64,
    pub lasts: f64,
    pub strikes: bool,
}

impl Gives for FakeGives {
    fn gives_at(&self, _world: &dyn WorldMap, _at: Vec2, after: f64) -> f64 {
        if after <= self.lasts { self.gives } else { 0.0 }
    }
    fn horizon(&self) -> f64 {
        self.lasts
    }
    fn strikes(&self, _world: &dyn WorldMap, _her: &HerGround) -> bool {
        self.strikes
    }
}

/// The places round which units are drawn ahead for a way that is kept: every eighth tile of it, and its last. Replaces
/// `WayConfirmation.ground_round()`.
pub fn ground_round(way: &[base::Cell], world: &dyn WorldMap) -> Vec<Vec2> {
    let every_eighth = way.iter().step_by(8).chain(way.last());
    every_eighth
        .map(|tile| world.tile_to_world(*tile))
        .collect()
}

/// Those of `among` whose box comes within `spacing` of `ground`, or within their own field where that is wider, by
/// their place in the list. The first look every rule takes. Replaces `src/events/model/plan_boxes.gd`; what it kept to
/// be quick is an implementer's own matter.
pub fn plans_near(ground: Rect, spacing: f64, among: &[&EventPlan]) -> Vec<usize> {
    let _ = (ground, spacing, among);
    todo!()
}

/// Whether a body of `row` here stands over the foot of a tree or a lamp, or in a tree's pit where it keeps off those.
/// Replaces `src/events/model/street_rules/fixture_ground_rule.gd`, whose verdict over a plan is this one for a plan that
/// stands still.
pub fn stands_over_a_foot(city: CityNow<'_>, row: &EventDef, at: Vec2, facing: Vec2) -> bool {
    let _ = (city, row, at, facing);
    todo!()
}

/// The pit alone, for a wall that may stand over a foot.
pub fn stands_in_a_pit(city: CityNow<'_>, row: &EventDef, at: Vec2, facing: Vec2) -> bool {
    let _ = (city, row, at, facing);
    todo!()
}

/// The middle of what burns of a house front that is on fire, in px along the front from its western edge, `None` where
/// nothing does: a fire on any one tile of a front burns its whole width. The engine stops before it, and the flames are
/// drawn round it. Replaces `BuildingFire.middle()`.
pub fn middle_of_the_fire(parts: &crate::FrontParts) -> Option<f64> {
    let _ = parts;
    todo!()
}

/// Whether the road before a house front is too short for the engine that comes to it, on both sides. The stops
/// themselves are [`crate::GroundForRows::stops_for`]. Replaces `src/events/model/roads_to_a_front.gd`.
pub fn is_short_of_road(city: CityNow<'_>, front: base::Cell) -> bool {
    let _ = (city, front);
    todo!()
}

/// Whether a thing at `at` that goes along `path` keeps `reach` px clear of every door of the day. Asked of a place
/// before it is given and of a leg before it is gone. Replaces `DoorClearanceRule.clear_of_the_doors()`.
pub fn is_clear_of_the_doors(at: Vec2, path: &[Vec2], doors: &[Vec2], reach: f64) -> bool {
    let limit = base::tuning::CHECKPOINT_EVENT_GAP + reach;
    let distance = |door: Vec2| {
        if path.len() < 2 {
            return door.distance_to(at);
        }
        let to_leg = |leg: &[Vec2]| {
            door.distance_to(base::polygons::closest_on_segment(door, leg[0], leg[1]))
        };
        path.windows(2).map(to_leg).fold(f64::INFINITY, f64::min)
    };
    doors.iter().all(|door| distance(*door) >= limit)
}

/// How long a point stays in the window the halo is colored by, in seconds: a source's ([`Landed::lately`]), her own and
/// what went out ([`crate::BabyNow::from_herself`], [`crate::BabyNow::decay_lately`]) alike. As long as the cost ahead is
/// reckoned.
pub const LANDED_WINDOW: f64 = base::tuning::EXPECTED_IMPACT_HORIZON;

/// What one source has put on her meter, kept beside the source by its owner.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Landed {
    /// In the window the halo is colored by, and since it exists.
    pub lately: f64,
    pub ever: f64,
}

/// What all sources together will put on her meter in the next seconds, and she as she was when that was found: made once
/// a picture ([`crate::PicturePart::Glows`]) by [`all_that_lands`], and read by every caret until the next one is made.
/// The root keeps it and lends it.
///
/// **A caret goes by the last picture.** She may have moved a step since; the old game's carets do the same, since a source
/// heard of her from the halo alone. A body of the crowd takes her place from here too ([`crate::CrowdBody::mark`]), an
/// event is told her place of now.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct AllThatLands {
    pub her: HerGround,
    /// px a second on the picture.
    pub her_velocity: Vec2,
    /// What goes out of the meter where she stood if nothing comes in, a second, and how much of a cost reaches it.
    pub decay_rate: f64,
    pub sensitivity: f64,
    /// Points that land from all sources together, and those that go out meanwhile.
    pub total: f64,
    pub decay_taken: f64,
}

/// The seconds from one moment ahead to the next, as the series of a source is laid out over
/// [`base::tuning::EXPECTED_IMPACT_HORIZON`]: the first stands this long after now.
pub const AHEAD_IN_STEPS_OF: f64 = 0.25;

/// Finds it for this picture: every source of every owner in the order they are listed, each one's series added up
/// moment by moment, then the baby's own part taken ([`crate::decay_taken_over`]). Replaces the sums of
/// `ExcitementHalo._pick_and_predict()`, whose order of adding it keeps.
pub fn all_that_lands(
    owners: &[&dyn ExcitementSources],
    world: &dyn WorldMap,
    her: &HerNow,
    baby: &BabyNow,
) -> AllThatLands {
    let _ = (owners, world, her, baby);
    todo!()
}

/// Adds what one source will give her in each moment ahead to `series`: the body of
/// [`ExcitementSources::add_what_it_will_give`], which the owner calls for one that is not outranked.
pub fn add_what_it_will_give(
    source: &dyn Gives,
    her: &HerNow,
    world: &dyn WorldMap,
    series: &mut [f64],
) {
    let _ = (source, her, world, series);
    todo!()
}

/// What the source will net her in the next seconds more than it gives now, if both go on as they do, with its share of
/// what goes out taken off; never less than a chase costs that catches her. Every caret is this number. `lands` is `None`
/// for a source no picture has met yet: then she stands, and nothing goes out. Replaces
/// `ExcitementSource.expected_impact_at()`; the steps of its sum are part of what is compared, so its body keeps the old
/// order of adding.
pub fn expected_impact(
    source: &dyn Gives,
    at: Vec2,
    lands: Option<&AllThatLands>,
    world: &dyn WorldMap,
) -> f64 {
    let _ = (source, at, lands, world);
    todo!()
}

/// A source's share of what was landed, with its share of the decay taken off. Replaces `ExcitementSource.net_landed()`.
pub fn net_landed(landed: f64, total_landed: f64, decay: f64) -> f64 {
    let _ = (landed, total_landed, decay);
    todo!()
}

/// The mark over her head that the events raise for the ground she stands on: only for what ends the day, and
/// [`Alert::Now`] only where it comes nearer; for a car of the events what [`LiveEvents::closes_on`] says. The crowd's cars raise their own. Replaces
/// `WarningBoard.warn_about_the_ground_she_is_on()`.
pub fn mark_over_her(
    events: &dyn LiveEvents,
    world: &dyn WorldMap,
    her: &HerNow,
) -> (Alert, Option<SourceId>) {
    let _ = (events, world, her);
    todo!()
}

/// How far somebody of the crowd whose middle is `distance` from hers has to be moved to stand clear of her, in px: 0
/// for one neither in `reach` nor `touched`. Replaces `Bump.overlap()`.
pub fn bump_overlap(distance: f64, touched: bool, reach: f64) -> f64 {
    let _ = (distance, touched, reach);
    todo!()
}

/// The way two who stand in each other are moved apart, of length 1; `heading` decides where they stand on one place.
/// Replaces `Bump.direction()`.
pub fn bump_direction(away: Vec2, heading: Vec2) -> Vec2 {
    let _ = (away, heading);
    todo!()
}

/// The share of a burst that is left, 0 to 1, with so many seconds of it to go. Replaces `Bump.startle_left()`.
pub fn startle_left(seconds: f64, lasts: f64) -> f64 {
    base::floats::clampf(seconds / lasts, 0.0, 1.0)
}

/// A tile, as the walk is measured.
const TILE: f64 = base::tuning::TILE_SIZE as f64;

/// A question that had no answer, asked again only once she has gone a tile from where it was refused and a while has
/// passed. Replaces `src/events/simulation/asked_again.gd`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct AskedAgain {
    after: f64,
    refused_at: Option<Vec2>,
    left: f64,
}

impl Default for AskedAgain {
    /// A second.
    fn default() -> Self {
        Self::after(1.0)
    }
}

impl AskedAgain {
    /// Asked again no sooner than this many seconds after a refusal.
    pub fn after(seconds: f64) -> Self {
        Self {
            after: seconds,
            refused_at: None,
            left: 0.0,
        }
    }
    pub fn refuse(&mut self, her: Vec2) {
        self.refused_at = Some(her);
        self.left = self.after;
    }
    pub fn was_refused(&self) -> bool {
        self.refused_at.is_some()
    }
    /// Whether it may be asked now; asked once a step, since it counts the time.
    pub fn is_due(&mut self, delta: f64, her: Vec2) -> bool {
        let Some(refused_at) = self.refused_at else {
            return true;
        };
        self.left -= delta;
        self.left <= 0.0 && refused_at.distance_to(her) >= TILE
    }
}

/// A warning's own clock, stated on the clock of what it warns of, so that nothing has to count it. What it was held is
/// kept apart and taken off last, as in the old game, since the two orders of one sum differ in the last digit.
/// Replaces `src/events/simulation/warning.gd`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct WarningClock {
    /// When it began, `None` for one that does not run, how long it lasts, and how long it was held.
    began: Option<f64>,
    lasts: f64,
    held: f64,
}

impl WarningClock {
    pub fn start(&mut self, now: f64, lasts: f64) {
        *self = Self {
            began: Some(now),
            lasts,
            held: 0.0,
        };
    }
    pub fn stop(&mut self) {
        *self = Self {
            lasts: self.lasts,
            ..Self::default()
        };
    }
    pub fn is_running(&self) -> bool {
        self.began.is_some()
    }
    /// Seconds it has run at `now`, 0 for one that does not.
    pub fn elapsed(&self, now: f64) -> f64 {
        self.began.map_or(0.0, |began| now - began - self.held)
    }
    /// Seconds left at `now`; all of them for one that does not run.
    pub fn left(&self, now: f64) -> f64 {
        (self.lasts - self.elapsed(now)).max(0.0)
    }
    /// Whether it ran and is over.
    pub fn has_run(&self, now: f64) -> bool {
        self.is_running() && self.elapsed(now) >= self.lasts
    }
    /// It stands still for this long.
    pub fn hold(&mut self, seconds: f64) {
        self.held += seconds;
    }
}

/// What the crowd takes for seen. The picture between two steps, the one on the screen and the square round the
/// camera differ, and each has its question. Made by the root from the camera and the screen. Replaces
/// `src/crowd/crowd_view.gd`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct CrowdView {
    /// The ground every drawing is asked against, larger than the screen by its margin.
    pub drawn: Rect,
    /// The ground on the screen.
    pub shown: Rect,
    /// The square round the camera that holds the picture both upright and turned; with no size while there is no camera.
    pub square: Rect,
}

impl CrowdView {
    /// Whether `at` is out of the picture however the screen is turned, by `room` px. Without a camera, whether it is out
    /// of sight of `otherwise`.
    pub fn is_beyond(&self, at: Vec2, room: f64, otherwise: Vec2) -> bool {
        if !self.square.has_area() {
            return at.distance_to(otherwise) > base::tuning::OUT_OF_SIGHT;
        }
        let half = self.square.size / 2.0;
        let off = at - (self.square.position + half);
        off.x().abs() > half.x() + room || off.y().abs() > half.y() + room
    }
}

/// The way a camera takes that is not hers, as an opening picture's. Whoever sets a car down asks whether it would
/// drive into the picture. Implemented by `day-flow`. Replaces `src/world/camera_way.gd`.
pub trait CameraWay {
    /// How far the camera is on its way, in seconds.
    fn now(&self) -> f64;
    fn point_at(&self, moment: f64) -> Vec2;
    fn ends_at(&self) -> f64;
    fn lets_a_car_drive(&self, from: Vec2, velocity: Vec2, since: f64, until: f64) -> bool;
    /// The way as a value of its own, which answers [`CameraWay::point_at`] the same for every moment after the lent one is
    /// gone. The timetable of the shot's cars keeps one, since it is asked what the picture shows later in the shot.
    fn kept(&self) -> Box<dyn CameraWay>;
}

/// A camera that stands still and minds no car.
#[derive(Clone, Copy, Debug, Default)]
pub struct FakeCameraWay(pub Vec2);

impl CameraWay for FakeCameraWay {
    fn now(&self) -> f64 {
        0.0
    }
    fn point_at(&self, _moment: f64) -> Vec2 {
        self.0
    }
    fn ends_at(&self) -> f64 {
        0.0
    }
    fn lets_a_car_drive(&self, _from: Vec2, _velocity: Vec2, _since: f64, _until: f64) -> bool {
        true
    }
    fn kept(&self) -> Box<dyn CameraWay> {
        Box::new(*self)
    }
}

/// A door of a vehicle, from its look and the way it is turned: where one gets out, and which picture shows it how far
/// open. Replaces `src/events/simulation/vehicle_door.gd`; its numbers are a table beside the sheets' sizes.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct VehicleDoor {
    /// From the vehicle's middle to the door, and the way out.
    pub at: Vec2,
    pub out: Vec2,
    /// The picture shows this side of the vehicle.
    pub is_in_view: bool,
    pub pictures: u32,
    /// Seconds until somebody is through.
    pub through_after: f64,
}

/// What a day's summary, a brief, an ending says. The words are made here from the run and a screen lays them out.
/// Replaces `src/ui/summary_model.gd`.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Summary {
    pub heading: String,
    pub title: String,
    pub is_the_title_a_sentence: bool,
    pub note: String,
    pub body: String,
    pub brief: String,
    pub offers_to_continue: bool,
    pub tells_of_a_loss: bool,
}

/// A press that began on a button of one screen and may not press what the next one lays under the same finger.
/// Replaces `src/ui/release_latch.gd`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct ReleaseLatch {
    held: Option<(Vec2, f64)>,
}

impl ReleaseLatch {
    pub fn arm(&mut self, center: Vec2, radius: f64) {
        self.held = Some((center, radius));
    }
    /// The finger is here now; once it has left the circle the latch is open.
    pub fn update(&mut self, finger: Vec2) {
        self.held = self
            .held
            .filter(|(center, radius)| center.distance_to(finger) <= *radius);
    }
    pub fn holds(&self) -> bool {
        self.held.is_some()
    }
}

#[cfg(test)]
mod tests;
