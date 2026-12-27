//! The arc a vehicle takes round a corner, or to turn back. Replaces `src/crowd/car_turn.gd`.

use super::long_turn::LongTurn;
use super::strike::CarStrike;
use base::crowd_numbers::{is_for, junction_at, world};
use base::floats::{maxf, minf, signf};
use base::{Cell, StreetLattice, StreetSection, UnshortenedGround, Vec2, VehicleFootprint, angles};
use facts::{CrowdLanes, LaneRun};
use ports::{LaneKey, TurnAsk, TurnNow, Turns};
use std::f64::consts::PI;

/// How far a half turn in the street turns on its wide circle before it takes the tight one, and again after it, in
/// radians. The more of it there is the less road the turn takes in front of it, and the nearer the car's back comes to
/// the curb it leaves.
const EASES_BY: f64 = PI / 6.0;

/// How far inside the curb the furthest corner of a car stays in a half turn in the street, in px: what the rounding of its
/// places needs, since its road has no more to give.
pub const INSIDE_THE_CURB: f64 = 0.1;

/// px that a place worked out again may be off the one a [`TurnNow`] holds, which has fewer digits.
const ROUNDED_BY: f64 = 0.01;

/// What stands for "in no junction" in a [`TurnNow`].
const NO_JUNCTION: Cell = Cell { x: -1, y: -1 };

/// A turn laid down on the ground before the camera shortens it: a circle, or for one that turns back in its street three
/// pieces of two circles. A car holds one from when it commits to it until it has landed; what others read is the
/// [`TurnNow`] of it, out of which [`CarTurn::again`] makes the same turn.
///
/// What of the streets and of the vehicle it goes by is worked out as it is laid, so it asks neither while it is driven.
#[derive(Clone, Debug, PartialEq)]
pub struct CarTurn {
    ground: UnshortenedGround,
    entry: LaneOfATurn,
    /// Where along its street the arc begins, and where across it.
    entry_along: f64,
    entry_across: f64,
    cross_sign: f64,
    center: Vec2,
    radius: f64,
    /// Radians at each end of a half turn in the street that are on the wide circle, none for any other turn.
    eases: f64,
    wide_radius: f64,
    first_center: Vec2,
    last_center: Vec2,
    sweep: f64,
    spin: f64,
    start_angle: f64,
    exit: LaneOfATurn,
    /// The line of the lane it goes into, which side of it its curb is on, and the middle of that road.
    exit_line: f64,
    exit_curb: f64,
    road_middle: f64,
    /// The widest circle round the middle of the road that keeps all of the vehicle between the curbs, on the ground.
    widest: f64,
    /// The box it turns in, `None` for one that turns back in its street.
    junction: Option<Cell>,
    travelled: f64,
    tightest: f64,
    off_its_line: f64,
    room_behind: f64,
}

/// The lane a turn comes from or goes into.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct LaneOfATurn {
    pub runs_up: bool,
    pub corridor: i64,
    pub lane: i64,
    pub direction: f64,
}

impl LaneOfATurn {
    pub fn key(self) -> LaneKey {
        LaneKey::of(LaneRun {
            vertical: self.runs_up,
            corridor: self.corridor,
            offset: self.lane,
            direction: self.direction,
        })
    }
    /// The lane a turn goes into by its [`TurnNow`]: the key has the way it goes, and its street has a lane for each way.
    fn it_goes_into(lattice: &StreetLattice, turn: &TurnNow) -> Self {
        let runs_up = turn.exit_heading.y().abs() > turn.exit_heading.x().abs();
        let along = if runs_up {
            turn.exit_heading.y()
        } else {
            turn.exit_heading.x()
        };
        let direction = signf(along);
        Self {
            runs_up,
            corridor: turn.exit_corridor,
            lane: CrowdLanes::road_lane(lattice.streets(runs_up), direction),
            direction,
        }
    }
}

/// What a turn is laid with: the city's lattice, its ground as the cars' pictures show it, and the vehicle that turns.
#[derive(Clone, Copy, Debug)]
pub struct Lays<'a> {
    pub lattice: &'a StreetLattice,
    pub ground: &'a UnshortenedGround,
    pub vehicle: &'a VehicleFootprint,
}

impl Lays<'_> {
    /// The quarter turn out of a lane into the arm `turning` of the junction with corridor `band`, for a car `across` its
    /// own street.
    pub fn into_an_arm(self, entry: LaneOfATurn, across: f64, band: i64, turning: f64) -> CarTurn {
        let (up, direction) = (entry.runs_up, entry.direction);
        let street = self.lattice.streets(up);
        let joins = self.lattice.cross_streets(up);
        let exit = LaneOfATurn {
            runs_up: !up,
            corridor: band,
            lane: CrowdLanes::road_lane(joins, turning),
            direction: turning,
        };
        let lane_along = CrowdLanes::lane_center(joins, band, exit.lane);
        let mut begins = carriageway_edge(joins, band, direction);
        let its_lane = CrowdLanes::road_lane(street, direction);
        let own_line = CrowdLanes::lane_center(street, entry.corridor, its_lane);
        let edge = if turning > 0.0 {
            street.road_end()
        } else {
            street.road_start()
        };
        let mut leaves_at = street.start_px(entry.corridor) + street.px_of(edge);
        // A car's back swings to the outside of its turn. On the arm that turns away from its own curb that curb is the
        // outside, so it begins once its tail is past it; and it is done while its nose is still inside the junction, since
        // that swings out over the far curb of the street it joins.
        if turning == -curb_side(street, its_lane) {
            begins += direction * self.vehicle.half_length(up);
            leaves_at -= turning * self.vehicle.half_length(!up);
        }
        let radius = minf(
            self.ground.length_of_seen(up, (lane_along - begins).abs()),
            self.ground
                .length_of_seen(!up, (leaves_at - own_line).abs()),
        );
        let junction = junction_at(band, entry.corridor, up);
        let mut turn = self.unlaid(entry, exit, Some(junction), PI * 0.5);
        turn.radius = radius;
        turn.tightest = self.lattice.tightest_turn();
        turn.entry_along = lane_along - direction * self.ground.seen_length(up, radius);
        turn.cross_sign = turning;
        turn.begin_at(across);
        turn
    }
    /// The turn back down the other lane of its street, begun `at_along`. In a junction's box it is the semicircle between
    /// the lines of the two lanes; in the street, `junction` naming none, it goes round the middle of the road from wherever
    /// the car is across it, between the curbs.
    pub fn about_face(
        self,
        entry: LaneOfATurn,
        across: f64,
        at_along: f64,
        junction: Option<Cell>,
    ) -> CarTurn {
        let street = self.lattice.streets(entry.runs_up);
        let exit = LaneOfATurn {
            lane: CrowdLanes::road_lane(street, -entry.direction),
            direction: -entry.direction,
            ..entry
        };
        // Between the two lines and not from wherever the car is: the radius decides where the arc ends, and that is on a
        // lane.
        let over = CrowdLanes::lane_center(street, entry.corridor, exit.lane)
            - CrowdLanes::lane_center(street, entry.corridor, entry.lane);
        let mut turn = self.unlaid(entry, exit, junction, PI);
        turn.radius = self.ground.length_of_seen(!entry.runs_up, over.abs()) * 0.5;
        turn.entry_along = at_along;
        turn.cross_sign = signf(over);
        turn.begin_at(across);
        turn
    }
    fn unlaid(
        self,
        entry: LaneOfATurn,
        exit: LaneOfATurn,
        junction: Option<Cell>,
        sweep: f64,
    ) -> CarTurn {
        let joins = self.lattice.streets(exit.runs_up);
        let is_about_face = entry.runs_up == exit.runs_up;
        let in_the_street = is_about_face && junction.is_none();
        CarTurn {
            ground: *self.ground,
            entry,
            entry_along: 0.0,
            entry_across: 0.0,
            cross_sign: 1.0,
            center: Vec2::ZERO,
            radius: 0.0,
            eases: 0.0,
            wide_radius: 0.0,
            first_center: Vec2::ZERO,
            last_center: Vec2::ZERO,
            sweep,
            spin: 1.0,
            start_angle: 0.0,
            exit,
            exit_line: CrowdLanes::lane_center(joins, exit.corridor, exit.lane),
            exit_curb: curb_side(joins, exit.lane),
            road_middle: joins.middle_px(exit.corridor),
            widest: self.widest_between_the_curbs(joins),
            junction,
            travelled: 0.0,
            tightest: 0.0,
            off_its_line: 0.0,
            // A half turn's body sweeps further back than the usual gap reaches; a quarter turn's no further than it drives.
            room_behind: if is_about_face {
                maxf(
                    0.0,
                    self.about_face_reach(exit.runs_up, in_the_street)
                        - (self.vehicle.least_gap(exit.runs_up)
                            - self.vehicle.half_length(exit.runs_up)),
                )
            } else {
                0.0
            },
        }
    }
    /// How far along its street a turn back needs in front of where it begins: the furthest a corner of the body gets, in px
    /// as seen, in a junction's box or between the two curbs of a street. A car stops so far short of what shuts its street.
    pub fn about_face_reach(self, runs_up: bool, in_the_street: bool) -> f64 {
        let street = self.lattice.streets(runs_up);
        let lanes = street.road_lanes();
        let line = |lane: i64| street.lane(lane).expect("a road has its two lanes").line();
        let between = line(lanes[1]) - line(lanes[0]);
        let mut radius = self.ground.length_of_seen(!runs_up, between) * 0.5;
        let mut over = 0.0;
        if in_the_street {
            let off_the_middle = radius;
            radius = minf(radius, self.widest_between_the_curbs(street));
            over = (wide_radius_for(off_the_middle, radius) - radius) * angles::sin(EASES_BY);
        }
        let corner = Vec2::new(
            self.vehicle.half_length(false),
            radius + self.vehicle.half_width(true),
        );
        self.ground.seen_length(runs_up, over + corner.length())
    }
    fn widest_between_the_curbs(self, street: &StreetSection) -> f64 {
        let to_the_curb = self
            .ground
            .length_of_seen(!street.runs_up(), street.road_px() * 0.5 - INSIDE_THE_CURB);
        let long = self.vehicle.half_length(false);
        maxf(0.0, to_the_curb * to_the_curb - long * long).sqrt() - self.vehicle.half_width(true)
    }
}

impl CarTurn {
    /// The turn `now` was made of, `covered` as far, whatever vehicle it was laid for: it is laid anew by where it begins and
    /// by its circle's radius, so the two are the same to the last digit; only a turn that ends off its line and has not
    /// begun may differ in the last digit of a place.
    pub fn again(lays: Lays<'_>, now: &TurnNow) -> Self {
        let up = now.entry_heading.y().abs() > now.entry_heading.x().abs();
        let (along, across, ahead) = if up {
            (now.entry.y(), now.entry.x(), now.entry_heading.y())
        } else {
            (now.entry.x(), now.entry.y(), now.entry_heading.x())
        };
        let direction = signf(ahead);
        let street = lays.lattice.streets(up);
        let exit = LaneOfATurn::it_goes_into(lays.lattice, now);
        let is_about_face = exit.runs_up == up;
        let junction = (now.junction.x >= 0).then_some(now.junction);
        let entry = LaneOfATurn {
            runs_up: up,
            corridor: if is_about_face {
                now.exit_corridor
            } else if up {
                i64::from(now.junction.x)
            } else {
                i64::from(now.junction.y)
            },
            lane: CrowdLanes::road_lane(street, direction),
            direction,
        };
        let mut turn = if is_about_face {
            lays.about_face(entry, across, along, junction)
        } else {
            let mut turn = lays.into_an_arm(entry, across, now.exit_corridor, exit.direction);
            // Another circle than the one laid here: of another vehicle, or of a car that learned late that it turns.
            if turn.radius != now.radius {
                turn.lay_on_a_circle(now.radius, along, across);
            }
            if Vec2::new(turn.entry_along, 0.0).x() != along {
                turn.land_off_its_line(along - turn.entry_along);
            }
            turn
        };
        turn.travelled = now.covered;
        turn
    }

    /// The arc begins where the car is across its street, `across`, so its start is continuous. A quarter turn's lane is a
    /// place along that street, so it is landed on exactly however far off its own line the car began.
    pub fn begin_at(&mut self, across: f64) {
        let up = self.entry.runs_up;
        let mut off_the_middle = self.radius;
        if self.is_in_the_street() {
            let off = (self.road_middle - across).abs();
            off_the_middle = self.ground.length_of_seen(!up, off);
            self.radius = minf(off_the_middle, self.widest);
        }
        self.entry_across = across;
        let start = self.ground.of_seen(world(up, self.entry_along, across));
        self.center = start + world(up, 0.0, self.cross_sign * off_the_middle);
        self.start_angle = (start - self.center).angle();
        let forward = world(up, self.entry.direction, 0.0);
        let right = Vec2::new(-forward.y(), forward.x());
        self.spin = if (self.center - start).dot(right) > 0.0 {
            1.0
        } else {
            -1.0
        };
        if self.is_about_face() {
            self.off_its_line = across
                + self.cross_sign * 2.0 * self.ground.seen_length(!up, off_the_middle)
                - self.exit_line;
        }
        self.lay_it_between_the_curbs(start, off_the_middle);
    }
    /// The three arcs of a half turn in the street: over on a wide circle, round the middle of the road, and out on a wide
    /// one, the mirror of the first. One circle for a car that is near enough to the middle, and for every other turn.
    fn lay_it_between_the_curbs(&mut self, start: Vec2, off_the_middle: f64) {
        self.eases = 0.0;
        if off_the_middle <= self.radius {
            return;
        }
        self.eases = EASES_BY;
        self.wide_radius = wide_radius_for(off_the_middle, self.radius);
        let further = self.wide_radius - self.radius;
        self.first_center = start - Vec2::from_angle(self.start_angle) * self.wide_radius;
        self.center = self.first_center
            + Vec2::from_angle(self.start_angle + self.spin * self.eases) * further;
        self.last_center = self.center
            - Vec2::from_angle(self.start_angle + self.spin * (self.sweep - self.eases)) * further;
    }
    /// It ends `off` px off its lane's line, more than nothing toward the high side of that street, and begins as much
    /// further on or sooner: the answer, in px further on. A half turn has no such choice.
    pub fn land_off_its_line(&mut self, off: f64) -> f64 {
        if self.is_about_face() {
            return 0.0;
        }
        let by = off - self.off_its_line;
        self.off_its_line = off;
        self.entry_along += by;
        self.center += self.ground.of_seen(world(self.entry.runs_up, by, 0.0));
        by * self.entry.direction
    }
    pub fn off_its_line(&self) -> f64 {
        self.off_its_line
    }
    /// How far over from its lane's line toward the middle of the road it ends, nothing for the curb's side.
    pub fn lands_over_by(&self) -> f64 {
        maxf(0.0, -self.off_its_line * self.exit_curb)
    }
    /// It begins where the car is already, for one that learns late that it has to turn. False where that is tighter than
    /// the tightest circle of these streets. A half turn has no slack to give.
    pub fn tighten_to(&mut self, along: f64, across: f64) -> bool {
        if self.is_about_face() {
            return false;
        }
        let left = (self.exit_line - along).abs();
        let tighter = self.ground.length_of_seen(self.entry.runs_up, left);
        if tighter < self.tightest {
            return false;
        }
        self.radius = tighter;
        self.entry_along = along;
        self.begin_at(across);
        true
    }
    /// It goes round on a circle of `radius` that begins `along` its street, or from a place off that by as much as the turn
    /// ends off its line.
    fn lay_on_a_circle(&mut self, radius: f64, along: f64, across: f64) {
        self.radius = radius;
        let on_its_line = self.exit_line
            - self.entry.direction * self.ground.seen_length(self.entry.runs_up, radius);
        self.entry_along = if (along - on_its_line).abs() < ROUNDED_BY {
            along
        } else {
            on_its_line
        };
        self.begin_at(across);
    }
    /// Whether there is a circle to drive at all: none for a half turn in the street from the very middle of its road.
    pub fn has_a_circle(&self) -> bool {
        self.radius > 0.0
    }
    /// How long the arc is on the ground, which is what the wheels roll.
    pub fn length(&self) -> f64 {
        self.radius * (self.sweep - 2.0 * self.eases) + self.wide_radius * 2.0 * self.eases
    }
    fn turned_after(&self, distance: f64) -> f64 {
        let on_the_wide = self.wide_radius * self.eases;
        if distance < on_the_wide {
            return distance / self.wide_radius;
        }
        let on_the_tight = (self.sweep - 2.0 * self.eases) * self.radius;
        if self.eases == 0.0 || distance <= on_the_wide + on_the_tight {
            return self.eases + (distance - on_the_wide) / self.radius;
        }
        self.sweep - self.eases + (distance - on_the_wide - on_the_tight) / self.wide_radius
    }
    pub fn entry_along(&self) -> f64 {
        self.entry_along
    }
    pub fn entry(&self) -> LaneOfATurn {
        self.entry
    }
    pub fn exit(&self) -> LaneOfATurn {
        self.exit
    }
    pub fn junction(&self) -> Option<Cell> {
        self.junction
    }
    pub fn travelled(&self) -> f64 {
        self.travelled
    }
    pub fn travel_on(&mut self, by: f64) {
        self.travelled += by;
    }
    /// It is as far as `covered` says.
    pub fn is_at(&mut self, covered: f64) {
        self.travelled = covered;
    }
    pub fn is_about_face(&self) -> bool {
        self.exit.runs_up == self.entry.runs_up
    }
    pub fn is_in_the_street(&self) -> bool {
        self.is_about_face() && self.junction.is_none()
    }
    /// Where the car is seen `distance` px along the arc.
    pub fn point_at(&self, distance: f64) -> Vec2 {
        let turned = self.turned_after(distance);
        let out = Vec2::from_angle(self.start_angle + self.spin * turned);
        if self.eases > 0.0 && turned < self.eases {
            return self.ground.seen(self.first_center + out * self.wide_radius);
        }
        if self.eases > 0.0 && turned > self.sweep - self.eases {
            return self.ground.seen(self.last_center + out * self.wide_radius);
        }
        self.ground.seen(self.center + out * self.radius)
    }
    /// Which way it is seen pointing there.
    pub fn heading_at(&self, distance: f64) -> Vec2 {
        self.tangent_seen_at(distance).normalized()
    }
    /// How far it is seen to go for each px its wheels roll there: 1 across the picture, less up it.
    pub fn seen_pace_at(&self, distance: f64) -> f64 {
        self.tangent_seen_at(distance).length()
    }
    fn tangent_seen_at(&self, distance: f64) -> Vec2 {
        let angle = self.start_angle + self.spin * self.turned_after(distance);
        self.ground
            .seen(Vec2::new(-angles::sin(angle), angles::cos(angle)) * self.spin)
    }
    /// Where a car on this turn is `on` px further: round the rest of its arc, then straight down its lane; and its heading.
    pub fn place_further_on(&self, on: f64) -> Vec2 {
        let at = self.travelled + on;
        let length = self.length();
        if at < length {
            self.point_at(at)
        } else {
            self.lands_at() + self.landing_heading() * (at - length)
        }
    }
    pub fn heading_further_on(&self, on: f64) -> Vec2 {
        self.heading_at(minf(self.travelled + on, self.length()))
    }
    pub fn lands_at(&self) -> Vec2 {
        self.point_at(self.length())
    }
    pub fn landing_heading(&self) -> Vec2 {
        self.heading_at(self.length())
    }
    /// px of the rest of the arc, then of its lane, before the box of `car` covers `here`, `within` at most, infinite for
    /// never: the arc carries the box off its old line, over somebody beside it and away from somebody further on.
    pub fn covered_after(
        &self,
        car: &VehicleFootprint,
        here: Vec2,
        within: f64,
        widths: f64,
    ) -> f64 {
        let length = self.length();
        let mut at = self.travelled;
        while at < length && at - self.travelled <= within {
            if CarStrike::covers(car, self.point_at(at), self.heading_at(at), here, widths) {
                return at - self.travelled;
            }
            at += 1.0;
        }
        let heading = self.landing_heading();
        let line = self.exit_line + self.off_its_line;
        let across = if self.exit.runs_up {
            here.x()
        } else {
            here.y()
        } - line;
        let ahead = (here - self.lands_at()).dot(heading);
        let on = CarStrike::straight_on_until(car, self.exit.runs_up, ahead, across, widths);
        let after = length - self.travelled + on;
        if after <= within {
            after
        } else {
            f64::INFINITY
        }
    }
    /// How far along the lane it goes into it lands, growing the way that lane goes: a turn is a placement into somebody
    /// else's queue. And the room it needs behind that.
    pub fn landing(&self) -> f64 {
        let end = self.lands_at();
        let along = if self.exit.runs_up { end.y() } else { end.x() };
        along * self.exit.direction
    }
    pub fn room_behind_landing(&self) -> f64 {
        self.room_behind
    }
    /// What the others read of it. Made anew where the body is told of it, as it commits to it and where the arc begins;
    /// in between only [`TurnNow::covered`] grows.
    pub fn now(&self) -> TurnNow {
        TurnNow {
            junction: self.junction.unwrap_or(NO_JUNCTION),
            entry: world(self.entry.runs_up, self.entry_along, self.entry_across),
            entry_heading: self.heading_at(0.0),
            exit: self.lands_at(),
            exit_heading: self.landing_heading(),
            exit_lane: self.exit.key(),
            exit_corridor: self.exit.corridor,
            length: self.length(),
            covered: self.travelled,
            radius: self.radius,
            room_behind: self.room_behind,
        }
    }
}

/// The radius of the circle a half turn in the street begins and ends on, `off` px of ground from the middle of its road
/// and with the circle of `radius` round that middle: the one that has come over to it once it has turned by [`EASES_BY`].
fn wide_radius_for(off: f64, radius: f64) -> f64 {
    let share = angles::cos(EASES_BY);
    (off - radius * share) / (1.0 - share)
}

fn curb_side(street: &StreetSection, lane: i64) -> f64 {
    street
        .lane(lane)
        .expect("a lane of its own street")
        .curb_side()
}

/// The near edge of a corridor's road, coming at it along `direction`.
fn carriageway_edge(street: &StreetSection, band: i64, direction: f64) -> f64 {
    let offset = if direction > 0.0 {
        street.road_start()
    } else {
        street.road_end()
    };
    street.start_px(band) + street.px_of(offset)
}

/// Lays arcs for whoever is no car of the crowd: `ports::Turns`. Made once a city.
#[derive(Clone, Debug)]
pub struct Arcs {
    lattice: StreetLattice,
    ground: UnshortenedGround,
    /// A turn laid again has its circle from its [`TurnNow`], so any vehicle will do for it.
    any: VehicleFootprint,
}

impl Arcs {
    pub fn new(lattice: &StreetLattice) -> Self {
        Self {
            lattice: lattice.clone(),
            ground: *lattice.ground_rule().drawn(),
            any: VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR),
        }
    }
    fn lays(&self) -> Lays<'_> {
        Lays {
            lattice: &self.lattice,
            ground: &self.ground,
            vehicle: &self.any,
        }
    }
    /// The long vehicle's turn that `turn` stands for, `arc` being what it would be for any other. `None` for one on a circle.
    fn long_again(&self, arc: &CarTurn, turn: &TurnNow) -> Option<LongTurn> {
        if arc.is_about_face() || turn.radius > 0.0 {
            return None;
        }
        let entry = arc.entry();
        let line = if entry.runs_up {
            turn.entry.x()
        } else {
            turn.entry.y()
        };
        Some(self.long(entry, line, arc.exit(), turn.exit_corridor))
    }
    /// The turn of a vehicle longer than a road is wide, from the lane `line` px across its street.
    fn long(&self, entry: LaneOfATurn, line: f64, exit: LaneOfATurn, corridor: i64) -> LongTurn {
        let street = self.lattice.streets(entry.runs_up);
        let joins = self.lattice.streets(exit.runs_up);
        LongTurn::new(
            &self.ground,
            entry.runs_up,
            entry.direction,
            line,
            CrowdLanes::lane_center(joins, corridor, exit.lane),
            exit.direction,
            exit.direction != curb_side(street, entry.lane),
        )
    }
}

impl Turns for Arcs {
    /// `None` for a vehicle that is past where its arc would begin.
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        let up = asked.heading.y().abs() > asked.heading.x().abs();
        let out_up = asked.out.y != 0;
        let (along, across, ahead) = if up {
            (asked.at.y(), asked.at.x(), asked.heading.y())
        } else {
            (asked.at.x(), asked.at.y(), asked.heading.x())
        };
        let direction = signf(ahead);
        let turning = f64::from(asked.out.x + asked.out.y);
        let (corridor, band) = if up {
            (asked.junction.x, asked.junction.y)
        } else {
            (asked.junction.y, asked.junction.x)
        };
        let entry = LaneOfATurn {
            runs_up: up,
            corridor: i64::from(corridor),
            lane: CrowdLanes::road_lane(self.lattice.streets(up), direction),
            direction,
        };
        if is_for(&asked.vehicle) {
            let exit = LaneOfATurn {
                runs_up: out_up,
                corridor: i64::from(band),
                lane: CrowdLanes::road_lane(self.lattice.streets(out_up), turning),
                direction: turning,
            };
            let turn = self.long(entry, across, exit, i64::from(band));
            let now = turn.now(asked.junction, entry, exit)?;
            let begins = if up { now.entry.y() } else { now.entry.x() };
            return ((begins - along) * direction >= 0.0).then_some(now);
        }
        let lays = Lays {
            lattice: &self.lattice,
            ground: &self.ground,
            vehicle: &asked.vehicle,
        };
        let turn = lays.into_an_arm(entry, across, i64::from(band), turning);
        ((turn.entry_along() - along) * direction >= 0.0).then(|| turn.now())
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        let arc = CarTurn::again(self.lays(), turn);
        match self.long_again(&arc, turn) {
            Some(long) => long.along(covered),
            None => (arc.point_at(covered), arc.heading_at(covered)),
        }
    }
    fn places_of_a_long_turn(&self, turn: &TurnNow) -> Vec<Vec2> {
        let arc = CarTurn::again(self.lays(), turn);
        self.long_again(&arc, turn)
            .map_or_else(Vec::new, LongTurn::into_points)
    }
}

#[cfg(test)]
mod tests;
