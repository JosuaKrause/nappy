//! The life of a warning, from going up at the picture's edge to its thing coming or being withdrawn.
//!
//! **Who does what.** The asker finds the first place itself and hands the warning over with everything frozen that a
//! later question needs ([`ComesBy`]). The [`WarningBoard`] moves the badge by itself, along with her or along one line.
//! When the time is over, the owner named in the warning is asked once a step at a fixed place
//! ([`crate::EventsPart::Warnings`]), and answers with what came ([`Comes`]); it does the spawning itself, so that one
//! warning may end in one event, in several, or in a plan that sets off. A warning nobody can place is withdrawn after
//! twice its time, and its owner is told.
//!
//! Replaces `src/events/simulation/warning_board.gd` and what lives on in `pending_warning.gd`; the search for a place is
//! the sender's (in `the-event-manager`) and `resistance`'s own.

use crate::{
    AroundHer, AskedAgain, FrontStop, InView, SeenGround, Sight, StartAsk, StartRule, StopOnAWay,
    TurnAsk, Turns, WarningClock, WarningId, junction_boxes,
};
use base::crowd_numbers::{box_index, is_for};
use base::floats::{clampf, minf, signf};
use base::polygons::closest_on_segment;
use base::{Cell, Vec2, VehicleFootprint, run_trace, tuning};
use facts::{CityNow, CrowdLanes, EventId, PlanId, WorldMap};
use rows::EventDef;
use std::rc::Rc;

/// A warning as it is handed to the board.
#[derive(Clone, Debug)]
pub struct Warned {
    /// As a warned row, which makes no second telegraph of its own when it comes.
    pub row: Rc<EventDef>,
    /// Its name in the log, the pelican's where it comes as one.
    pub logged_name: String,
    pub is_the_pelican: bool,
    /// Who is asked when the time is over.
    pub by: WarnedBy,
    pub way: ComesBy,
    /// Where it would come from as the badge goes up, and where she stood then.
    pub place: Vec2,
    pub her: Vec2,
    /// The badge goes along with her on this line alone, of length 1; with none it goes along with her every way, as a
    /// thing in its lane that keeps level with her.
    pub along: Option<Vec2>,
}

/// Who answers for a warning.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum WarnedBy {
    /// What sends events to her, in `the-event-manager`.
    Sender,
    Resistance,
    /// The event manager, for what a thing she has seen calls in ([`crate::EventsPart::Summon`]).
    Manager,
}

/// How a warned thing comes, with what was fixed as its badge went up. The place chosen and where she stood stand in
/// the [`Warned`].
#[derive(Clone, Debug, PartialEq)]
pub enum ComesBy {
    /// Down her own line, against her, along `direction` as it was then: she may turn, the line does not.
    HerLine { direction: Vec2 },
    /// Down her heading of then, to wait there: the first charging dog.
    HerHeading { direction: Vec2 },
    /// In its lane of her street, going this way, between two bounds along it. The corner it turns at is chosen by where
    /// she stood.
    ItsLane {
        lane: Vec2,
        going: Vec2,
        low: f64,
        high: f64,
    },
    /// From out of her sight on foot, from this start as long as it still stands, else searched again on this bearing.
    OutOfSight { start: crate::Start, bearing: Vec2 },
    /// The plan's waiting event sets off.
    SetsOff(PlanId),
    /// By a road to where it stops, its points from the stop back.
    ToAStop(Vec<Vec2>),
    /// Something of the owner's own, by its own number: the thirteenth day's column, a robber drawn again.
    ItsOwners(u32),
}

/// What an owner answers for a warning whose time is over.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Comes {
    /// These are in the world now; for a plan that set off, its event.
    Came(Vec<EventId>),
    /// No place just now: asked again once she has gone a tile, until twice its time.
    NotYet,
    /// It may not come at all where it would be; it is withdrawn at once.
    Never,
}

/// Where a thing that comes down a lane stands for `her`, the place asked about, which need not be where she is now:
/// level with it on the line of `lane` (of which only the part across `going` is read), just out of her sight back along
/// it, and held between `low` and `high` along it; none where an end of the lane holds it where she would see it. What a
/// warned thing of the road asks as its badge goes up and again when its time is over. Replaces
/// `PendingWarning.in_its_lane()`.
pub fn in_its_lane(
    row: &EventDef,
    her: Vec2,
    lane: Vec2,
    going: Vec2,
    (low, high): (f64, f64),
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    let is_vertical = going.y().abs() > going.x().abs();
    let (toward_her, level) = if is_vertical {
        (
            Vec2::new(0.0, -signf(going.y())),
            Vec2::new(lane.x(), her.y()),
        )
    } else {
        (
            Vec2::new(-signf(going.x()), 0.0),
            Vec2::new(her.x(), lane.y()),
        )
    };
    let asked = StartAsk {
        her,
        drawing: rows::event_boxes::arriving_footprint_of(around.sizes, row),
        mover: None,
        in_sight: true,
    };
    let out = what_she_may_see(her, around).clear_of_sight(
        level,
        toward_her,
        asked.drawing,
        row.nearest_it_is_created(),
    );
    let (along, sign) = if is_vertical {
        (her.y(), toward_her.y())
    } else {
        (her.x(), toward_her.x())
    };
    let wanted = along + sign * out;
    let held = clampf(wanted, low, high);
    let at = if is_vertical {
        Vec2::new(lane.x(), held)
    } else {
        Vec2::new(held, lane.y())
    };
    #[expect(
        clippy::float_cmp,
        reason = "held is wanted itself unless an end held it back"
    )]
    let was_held_back = held != wanted;
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    (!was_held_back
        || around
            .starts
            .allows(sight, &[StartRule::OutOfSight], &asked, at))
    .then_some(at)
}

/// The camera's whole picture with its margin and nothing covered, or, where the camera has looked through none, the
/// picture about her.
fn what_she_may_see(her: Vec2, around: &AroundHer<'_>) -> SeenGround {
    let whole = around.view.picture_to_place_out_of();
    if whole.has_area() {
        SeenGround {
            picture: whole,
            margin: 0.0,
            covered: None,
        }
    } else {
        SeenGround::around(her)
    }
}

/// The roads a vehicle may come to `stop` by, in the order they are tried, each from the stop back as in
/// [`ComesBy::ToAStop`]: up its street each way, then round the next crossing's corner from either side, and each only as
/// far as it stays a road for `vehicle`. The day's coin says which way is first. The corners are the ones `turns` lays
/// for this vehicle. The old `EventSpawner._roads_to()` and `src/events/simulation/road_to_a_stop.gd`.
pub fn roads_to_a_stop(
    city: CityNow<'_>,
    stop: &FrontStop,
    the_other_way: bool,
    vehicle: &VehicleFootprint,
    turns: &dyn Turns,
) -> Vec<Vec<Vec2>> {
    let mut ways: Vec<&StopOnAWay> = stop.0.iter().collect();
    if the_other_way {
        ways.reverse();
    }
    // A stop's `out` is the way up its road, so a car drives `-out` on the way to it.
    let straight = ways.iter().map(|way| {
        let reach = room_to_the_edge(city, way.at, way.out);
        vec![way.at, way.at - -way.out * reach]
    });
    let round_a_corner = ways.iter().flat_map(|way| {
        let sides = [way.out.orthogonal(), -way.out.orthogonal()];
        sides.into_iter().filter_map(move |along_it| {
            round_the_next_crossing(city, way, along_it, vehicle, turns)
        })
    });
    let half_length = vehicle.half_length(false);
    straight
        .chain(round_a_corner)
        .filter_map(|road| short_of_paving(city, road, half_length))
        .collect()
}

/// How far the road runs from `from` along the way `out`, which lies along an axis, before the map's edge, less half a
/// tile: as far up its street as a called vehicle may wait.
fn room_to_the_edge(city: CityNow<'_>, from: Vec2, out: Vec2) -> f64 {
    let size = city.world_size();
    let room = if out.x() > 0.0 {
        size.x() - from.x()
    } else if out.x() < 0.0 {
        from.x()
    } else if out.y() > 0.0 {
        size.y() - from.y()
    } else if out.y() < 0.0 {
        from.y()
    } else {
        f64::INFINITY
    };
    room - HALF_A_TILE
}

/// The road up from the stop to the next crossing, and there round the corner from the street that crosses, driven
/// `along_it`: down that street's own lane from the map's edge, through the box as a car turns there, and on down the
/// stop's lane, which is the one it comes out in. `None` where the vehicle is not round before the farthest it may stop,
/// or where there is no crossing that way.
fn round_the_next_crossing(
    city: CityNow<'_>,
    way: &StopOnAWay,
    along_it: Vec2,
    vehicle: &VehicleFootprint,
    turns: &dyn Turns,
) -> Option<Vec<Vec2>> {
    let (stop, travel) = (way.at, -way.out);
    let lattice = city.map.lattice();
    let vertical = travel.y() != 0.0;
    let (street, crossing) = (lattice.streets(vertical), lattice.cross_streets(vertical));
    let (along, across) = if vertical {
        (stop.y(), stop.x())
    } else {
        (stop.x(), stop.y())
    };
    let up = box_index(crossing, along, -(travel.x() + travel.y()));
    let corridor = CrowdLanes::corridor_at(street, across);
    let size = city.world_size();
    let edge_of_the_map = if vertical { size.y() } else { size.x() };
    if corridor < 0 || up < 0 || crossing.end_px(up) > edge_of_the_map + 1.0 {
        return None;
    }
    let lane = CrowdLanes::road_lane(crossing, along_it.x() + along_it.y());
    let line = CrowdLanes::lane_center(crossing, up, lane);
    let (far, junction) = if vertical {
        let from = if along_it.x() > 0.0 {
            HALF_A_TILE
        } else {
            size.x() - HALF_A_TILE
        };
        (Vec2::new(from, line), Cell::new(corridor as i32, up as i32))
    } else {
        let from = if along_it.y() > 0.0 {
            HALF_A_TILE
        } else {
            size.y() - HALF_A_TILE
        };
        (Vec2::new(line, from), Cell::new(up as i32, corridor as i32))
    };
    let asked = TurnAsk {
        vehicle: *vehicle,
        at: far,
        heading: along_it,
        junction,
        out: Cell::new(travel.x() as i32, travel.y() as i32),
    };
    let mut road = round_the_box(city, &asked, travel, turns)?;
    let out = road.last().copied()?;
    if (way.furthest - out).dot(travel) < 0.0 {
        return None;
    }
    if (stop - out).dot(travel) > 0.0 {
        road.push(stop);
    }
    road.reverse();
    Some(road)
}

/// The places from where the car is to where it leaves the box it turns in: down its lane to where the turn begins,
/// round it, and on in the new lane to the box's edge on that side. `None` where the turn would begin behind it. The
/// turning half of the old `WayOn.through()`.
fn round_the_box(
    city: CityNow<'_>,
    asked: &TurnAsk,
    out: Vec2,
    turns: &dyn Turns,
) -> Option<Vec<Vec2>> {
    let turn = turns.turn_into_an_arm(asked)?;
    let lattice = city.map.lattice();
    let (at, vertical) = (asked.at, asked.heading.y() != 0.0);
    let out_vertical = out.y() != 0.0;
    let turning = out.x() + out.y();
    // The box by its number along the street it leaves by, and that street by its own.
    let (box_on_it, its_street) = if out_vertical {
        (asked.junction.y, asked.junction.x)
    } else {
        (asked.junction.x, asked.junction.y)
    };
    let edge = junction_boxes::exit(
        lattice.cross_streets(out_vertical),
        box_on_it,
        turning > 0.0,
    );
    if is_for(&asked.vehicle) {
        let places = turns.places_of_a_long_turn(&turn);
        let last = places.last().copied()?;
        let leaves = if out_vertical {
            Vec2::new(last.x(), edge)
        } else {
            Vec2::new(edge, last.y())
        };
        let mut leg = vec![at];
        leg.extend(places);
        // A long one may have driven past the box's edge before it is straight in its new lane.
        if (leaves - last).dot(out) > 0.0 {
            leg.push(leaves);
        }
        return Some(leg);
    }
    let begins = if vertical {
        Vec2::new(at.x(), turn.entry.y())
    } else {
        Vec2::new(turn.entry.x(), at.y())
    };
    let mut leg = vec![at, begins];
    for i in 1..TURN_PIECES {
        let covered = turn.length * f64::from(i) / f64::from(TURN_PIECES);
        leg.push(turns.along(&turn, covered).0);
    }
    let ends = turns.along(&turn, turn.length).0;
    let out_street = lattice.streets(out_vertical);
    let joins = CrowdLanes::road_lane(out_street, turning);
    let lane = CrowdLanes::lane_center(out_street, i64::from(its_street), joins);
    // The arc's two ends are written on the lanes' own lines, so that the straight on either side of it is straight to
    // the last digit.
    let (lands, leaves) = if out_vertical {
        (Vec2::new(lane, ends.y()), Vec2::new(lane, edge))
    } else {
        (Vec2::new(ends.x(), lane), Vec2::new(edge, lane))
    };
    leg.push(lands);
    leg.push(leaves);
    Some(leg)
}

/// `road` as far as a car stays off a pedestrian street's paving on it: itself where it meets none, else cut
/// `half_length`, the car's reach about the point it is at, short of the first paved point up from its stop. `None`
/// where nothing of it is left.
fn short_of_paving(city: CityNow<'_>, road: Vec<Vec2>, half_length: f64) -> Option<Vec<Vec2>> {
    let reach = road
        .windows(2)
        .fold(0.0, |sum, leg| sum + leg[0].distance_to(leg[1]));
    let mut up = 0.0;
    while up < reach + PAVING_STEP {
        let tile = city.world_to_tile(point_up_a_road(&road, minf(up, reach)));
        if !city.map.is_driveable_at(false, tile) {
            let left = up - PAVING_STEP - half_length;
            if left <= 0.0 {
                return None;
            }
            let mut kept = way_down_a_road(&road, left);
            kept.reverse();
            return Some(kept);
        }
        up += PAVING_STEP;
    }
    Some(road)
}

/// Half a tile, how far inside the map's edge a road ends.
const HALF_A_TILE: f64 = tuning::TILE_SIZE as f64 * 0.5;
/// How finely a road is walked for paving, in px: a quarter of a tile, so that a paved tile is met.
const PAVING_STEP: f64 = tuning::TILE_SIZE as f64 * 0.25;
/// In how many straight pieces a corner's arc is laid.
const TURN_PIECES: u32 = 4;

/// How far up `road` from its stop the place level with `her` is; what [`facts::plan::placing::place_on_its_road`] is
/// asked with.
pub fn level_with_her(road: &[Vec2], her: Vec2) -> f64 {
    let (mut nearest, mut found, mut before) = (f64::INFINITY, 0.0, 0.0);
    for leg in road.windows(2) {
        let on = closest_on_segment(her, leg[0], leg[1]);
        if on.distance_squared_to(her) < nearest {
            nearest = on.distance_squared_to(her);
            found = before + leg[0].distance_to(on);
        }
        before += leg[0].distance_to(leg[1]);
    }
    found
}

/// The way from `up` px up `road` down to its stop, which whoever comes by it is spawned with.
pub fn way_down_a_road(road: &[Vec2], up: f64) -> Vec<Vec2> {
    let mut way = vec![point_up_a_road(road, up)];
    // Then the road's points it has passed, those short of `up`, the one nearest it first.
    let mut left = up;
    let mut passed = 0;
    for leg in road.windows(2) {
        passed += 1;
        left -= leg[0].distance_to(leg[1]);
        if left <= 0.0 {
            break;
        }
    }
    way.extend(road.iter().take(passed).rev());
    way
}

/// The point `up` px up `road` from its stop, its far end where it is shorter than that.
fn point_up_a_road(road: &[Vec2], up: f64) -> Vec2 {
    let mut left = up;
    for leg in road.windows(2) {
        let length = leg[0].distance_to(leg[1]);
        if left <= length {
            return leg[0].move_toward(leg[1], left);
        }
        left -= length;
    }
    road.last().copied().unwrap_or_default()
}

/// Whoever has warnings on the board: the sender, `resistance` and the manager. The manager is lent the first two
/// for the warnings' part of its step and asks the one a warning names.
///
/// **How the manager answers for its own**, while it is lent as [`AroundHer::events`]: it is two fields and lends them
/// apart. The live events and their making are the one, and that one is what implements [`crate::EventsAtHand`] and goes
/// into the lent things. What she has seen and what each of it called in is the other, and that one implements this trait.
/// It knows by the warning's number which thing called: a warning withdrawn frees that thing to call again, one that came
/// does not.
pub trait OwnsWarnings {
    /// The time is over. It looks for the place of now, and spawns.
    fn comes(&mut self, warning: &Warned, id: WarningId, around: &mut AroundHer<'_>) -> Comes;
    /// What it owes is due to be searched for again: it puts a warning up, or owes it once more ([`WarningBoard::owe`]).
    fn search_again(&mut self, owed: Owed, around: &mut AroundHer<'_>);
    /// It was withdrawn, so what it stood for is owed again, or free to be warned of again. Never called for one that came.
    fn was_withdrawn(&mut self, warning: &Warned, id: WarningId, around: &mut AroundHer<'_>);
}

/// The warnings that are up. The root owns it and lends it in [`AroundHer`].
#[derive(Clone, Debug, Default)]
pub struct WarningBoard {
    up: Vec<Up>,
    owed: Vec<Owed>,
    given: u32,
}

/// Something that has no open way at her from out of her sight just now and is searched for again as she walks on. All
/// owners' stand in one list, asked in the order they were first refused.
#[derive(Clone, Debug)]
pub struct Owed {
    pub row: Rc<EventDef>,
    pub by: WarnedBy,
    /// Which of its owner's things it is, by the owner's own number.
    pub which: u32,
    pub again: AskedAgain,
}

#[derive(Clone, Debug)]
struct Up {
    id: WarningId,
    warned: Warned,
    offset: Vec2,
    points_at: Vec2,
    shown: f64,
    clock: WarningClock,
    again: AskedAgain,
    is_over: bool,
}

/// What a warning needs in this step.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Ticked {
    /// Nothing: it stays up.
    Up,
    /// Its owner is asked ([`OwnsWarnings::comes`]) and the answer handed to [`WarningBoard::answer`].
    IsDue(WarningId),
    /// Its twice the time is over; its owner is told ([`OwnsWarnings::was_withdrawn`]).
    IsWithdrawn(WarningId),
}

impl WarningBoard {
    /// Puts a warning up. The asker knows its place, so this never refuses. One put up while the board is walked is
    /// walked in the same step.
    pub fn put_up(&mut self, warned: Warned) -> WarningId {
        self.given += 1;
        let id = WarningId(self.given);
        let mut clock = WarningClock::default();
        clock.start(0.0, warned.row.warned_for());
        let (offset, points_at) = (warned.place - warned.her, warned.place);
        let again = AskedAgain::after(0.0);
        self.up.push(Up {
            id,
            warned,
            offset,
            points_at,
            shown: 0.0,
            clock,
            again,
            is_over: false,
        });
        id
    }

    /// One step of the warning on `line`, `None` past the last. The manager walks the lines from 0, asks what is asked,
    /// and calls [`WarningBoard::sweep`] when it is through.
    pub fn tick(&mut self, line: usize, delta: f64, her: Vec2) -> Option<Ticked> {
        let up = self.up.get_mut(line)?;
        let gone = her - up.warned.her;
        let along = up.warned.along.map_or(gone, |line| gone.project(line));
        up.points_at = up.warned.her + up.offset + along;
        up.shown += delta;
        Some(if !up.clock.has_run(up.shown) {
            Ticked::Up
        } else if up.again.is_due(delta, her) {
            Ticked::IsDue(up.id)
        } else {
            up.withdraw_after_twice_its_time()
        })
    }

    /// The owner's answer. What it says is whether the warning is withdrawn, and then its owner is told.
    pub fn answer(&mut self, line: usize, comes: &Comes, her: Vec2) -> Ticked {
        let up = &mut self.up[line];
        match comes {
            Comes::Came(_) => {
                up.is_over = true;
                Ticked::Up
            }
            Comes::Never => {
                up.is_over = true;
                Ticked::IsWithdrawn(up.id)
            }
            Comes::NotYet => {
                up.again.refuse(her);
                up.withdraw_after_twice_its_time()
            }
        }
    }

    /// How long the warning on `line` has been up.
    fn shown_for(&self, line: usize) -> f64 {
        self.up.get(line).map_or(0.0, |up| up.shown)
    }

    /// Takes down what is over.
    pub fn sweep(&mut self) {
        self.up.retain(|up| !up.is_over);
    }

    /// The warning, `None` once it was swept.
    pub fn get(&self, id: WarningId) -> Option<&Warned> {
        self.up.iter().find(|up| up.id == id).map(|up| &up.warned)
    }

    /// Keeps something to be searched for again. One searched for in vain is handed back with its [`AskedAgain`] as it was
    /// given out, and refused once more at `her`.
    pub fn owe(&mut self, mut owed: Owed, her: Vec2) {
        owed.again.refuse(her);
        self.owed.push(owed);
    }

    /// Takes what is due out of the list, before the warnings of a step are walked.
    pub fn owed_now(&mut self, delta: f64, her: Vec2) -> Vec<Owed> {
        let mut due = Vec::new();
        self.owed.retain_mut(|owed| {
            let is_due = owed.again.is_due(delta, her);
            if is_due {
                due.push(owed.clone());
            }
            !is_due
        });
        due
    }

    /// What the badges show, oldest first.
    pub fn badges(&self) -> Vec<Badge> {
        let badge = |up: &Up| Badge {
            id: up.id,
            row: up.warned.row.clone(),
            logged_name: up.warned.logged_name.clone(),
            points_at: up.points_at,
            seconds_left: up.clock.left(up.shown),
            shown_for: up.shown,
        };
        self.up.iter().filter(|up| !up.is_over).map(badge).collect()
    }

    /// A day ends.
    pub fn clear(&mut self) {
        self.up.clear();
        self.owed.clear();
    }
}

impl Up {
    fn withdraw_after_twice_its_time(&mut self) -> Ticked {
        self.is_over = self.shown >= self.warned.row.warned_for() * 2.0;
        if self.is_over {
            Ticked::IsWithdrawn(self.id)
        } else {
            Ticked::Up
        }
    }
}

/// A warning at the picture's edge, as it is drawn and logged.
#[derive(Clone, Debug)]
pub struct Badge {
    pub id: WarningId,
    pub row: Rc<EventDef>,
    pub logged_name: String,
    pub points_at: Vec2,
    /// Until its time is over, 0 for one that waits for a place.
    pub seconds_left: f64,
    pub shown_for: f64,
}

/// Gives whoever answers for a warning to a question about it.
pub type AsksTheOwner<'a> = dyn FnMut(WarnedBy, &mut dyn FnMut(&mut dyn OwnsWarnings)) + 'a;

/// Walks the board for one step: the manager's [`crate::EventsPart::Warnings`]. `owner` gives who answers for a warning.
/// It stands here and not in the manager, so that a part that owns warnings tests them with the board as it is.
pub fn run_the_warnings(delta: f64, around: &mut AroundHer<'_>, owner: &mut AsksTheOwner<'_>) {
    let her = around.her.place;
    for owed in around.warnings.owed_now(delta, her) {
        let by = owed.by;
        owner(by, &mut |owns| owns.search_again(owed.clone(), around));
    }
    let mut line = 0;
    while let Some(ticked) = around.warnings.tick(line, delta, her) {
        let mut ticked = ticked;
        if let Ticked::IsDue(id) = ticked {
            let warned = around
                .warnings
                .get(id)
                .expect("a warning that is up")
                .clone();
            let mut comes = Comes::NotYet;
            owner(warned.by, &mut |owns| {
                comes = owns.comes(&warned, id, around)
            });
            ticked = around.warnings.answer(line, &comes, her);
        }
        if let Ticked::IsWithdrawn(id) = ticked {
            let warned = around
                .warnings
                .get(id)
                .expect("a warning that is up")
                .clone();
            let shown_for = around.warnings.shown_for(line);
            let at = around.on.ground.world_to_tile(her);
            let text = format!(
                "{}'s warning is withdrawn after {shown_for:.2}s: nowhere out of sight to put it at {}",
                warned.logged_name,
                run_trace::tile(at)
            );
            around.trace.note("ahead", text);
            owner(warned.by, &mut |owns| {
                owns.was_withdrawn(&warned, id, around)
            });
        }
        line += 1;
    }
    around.warnings.sweep();
}

#[cfg(test)]
mod tests;
