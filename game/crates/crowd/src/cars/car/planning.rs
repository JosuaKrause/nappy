//! How a car turns: where its arc goes, whether the ground it sweeps is road, whether the lane it lands in has room, and
//! what it does where the answer is no. It plans the whole of a turn before it begins it, and where none fits it stands.

use super::super::on_the_street::coordinate;
use super::super::turn::{CarTurn, INSIDE_THE_CURB, LaneOfATurn};
use super::{Car, TurnCandidate, TurnRefusal};
use crate::kind::LaneKind;
use base::crowd_numbers::{box_index, world};
use base::floats::{ceili, lerpf, maxf, roundi};
use base::{Cell, Vec2, tuning};
use facts::{CityNow, CrowdLanes, WorldMap};
use ports::{Berth, InALane, LaneBody, LaneNow, Streets, TurnNow};

/// A pose of the swept body every so many px the wheels roll, and the places of its ground asked in each, along and across,
/// its corners among them.
const SWEEP_STEP: f64 = 4.0;
const SAMPLES_ALONG: i64 = 5;
const SAMPLES_ACROSS: i64 = 3;

impl Car {
    fn its_lane(lane: &LaneNow) -> LaneOfATurn {
        LaneOfATurn {
            runs_up: lane.runs_up,
            corridor: lane.corridor,
            lane: lane.lane,
            direction: lane.direction,
        }
    }
    fn refusal_of(&self, which: TurnCandidate) -> TurnRefusal {
        self.refusals[which as usize]
    }
    /// The way round what shuts the road ahead, the best place first: the arm it picked, the other arm, a half turn in the
    /// middle of the junction's box or before its far curb, and one in the street short of what shuts it. A car that turned
    /// in no dead end would take its whole street with it.
    pub(super) fn plan_a_turn(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) {
        if self.turn.is_some() {
            return;
        }
        self.nowhere_to_turn = false;
        self.refusals = [TurnRefusal::NotTried; 4];
        // On ground it may not be on at all, a day that began behind a barrier: nothing legal to sweep.
        if !self.may_stand_here(streets.city, body.lane()) {
            body.ask_to_turn_round();
            return;
        }
        let up = body.lane().runs_up;
        let along = body.lane().along();
        let direction = body.lane().direction;
        let band = box_index(self.sizes.crossing(up), along, direction);
        if band < 0 {
            return;
        }
        let junction = Some(body.junction_ahead().0);
        let first = if body.draws().randf() < 0.5 {
            1.0
        } else {
            -1.0
        };
        if let Some(turning) = self.pick_an_arm(body.lane(), streets, band, first) {
            if self.try_an_arm(body, streets, TurnCandidate::NearArm, band, turning) {
                return;
            }
            let other = self.pick_an_arm(body.lane(), streets, band, -turning);
            if let Some(other) = other.filter(|other| *other != turning)
                && self.try_an_arm(body, streets, TurnCandidate::FarArm, band, other)
            {
                return;
            }
        }
        let which = TurnCandidate::BoxAboutFace;
        let before_the_curb = |reach| self.before_the_far_curb(up, direction, band, reach);
        let in_the_box = [
            (self.sizes.crossing(up).middle_px(band), junction),
            (
                before_the_curb(self.sizes.half_turn_in_a_box.at(up)),
                junction,
            ),
            (before_the_curb(self.sizes.half_turn.at(up)), None),
        ];
        for (at_along, junction) in in_the_box {
            if self.try_to_face_about(body, streets, which, at_along, junction) {
                return;
            }
            if self.refusal_of(which) != TurnRefusal::SweepBlocked {
                break;
            }
        }
        let blockage = self.distance_to_the_blockage(body.lane(), streets.moves);
        if blockage == f64::INFINITY {
            return;
        }
        // Not behind it: one that has come to rest where it braked to is a hair past that point.
        let ahead = maxf(0.0, blockage - self.sizes.half_turn.at(up));
        let turns_at = along + ahead * direction;
        let which = TurnCandidate::StreetAboutFace;
        if self.try_to_face_about(body, streets, which, turns_at, None) {
            return;
        }
        // One that still rolls asks again further on; one at rest has nowhere left to ask from.
        let lane = body.lane();
        if lane.speed >= tuning::CAR_STOPPED_SPEED
            || self.room_to_stop_in(lane, streets.moves) >= self.nose()
        {
            return;
        }
        // She stands where it would turn, and it waits for as long as she does.
        if self.refusal_of(which) == TurnRefusal::SheIsThere {
            self.waited_to_turn = 0.0;
            return;
        }
        // A lane that is taken empties, so it waits as long as the car in it takes to clear its gap, and no longer: a wait on
        // a car that stands itself is how a street locks.
        if self.refusals.contains(&TurnRefusal::LandingTaken) {
            self.waited_to_turn += delta;
            if self.waited_to_turn < self.sizes.least_gap.at(up) / tuning::CAR_TURN_SPEED {
                return;
            }
        }
        self.waited_to_turn = 0.0;
        // With no road the other way either it would only turn to and fro: it stands, and leaves once nobody sees it.
        if self.has_no_road_the_other_way(body.lane(), streets.city) {
            self.nowhere_to_turn = true;
            return;
        }
        body.ask_to_turn_round();
    }
    fn try_a_turn(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        which: TurnCandidate,
        turn: CarTurn,
    ) -> bool {
        let refusal = self.commit_to_a_turn(body, streets, turn);
        self.refusals[which as usize] = refusal;
        refusal == TurnRefusal::Fits
    }
    /// The arc into one arm, and where no road takes its body, the same ending as far over as its lane has room for.
    pub(super) fn try_an_arm(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        which: TurnCandidate,
        band: i64,
        turning: f64,
    ) -> bool {
        let entry = Self::its_lane(body.lane());
        let across = body.lane().across();
        let lays = self.sizes.streets.lays();
        let turn = lays.into_an_arm(entry, across, band, turning);
        let mut further_over = turn.clone();
        if self.try_a_turn(body, streets, which, turn) {
            return true;
        }
        if self.refusal_of(which) != TurnRefusal::SweepBlocked {
            return false;
        }
        let exit = further_over.exit();
        let joins = self
            .sizes
            .street(exit.runs_up)
            .lane(exit.lane)
            .expect("it joins a lane of the road");
        let half_wide = self.sizes.streets.car.half_width(exit.runs_up);
        let over = Berth::spare_in(&joins, half_wide);
        further_over.land_off_its_line(-joins.curb_side() * over);
        self.try_a_turn(body, streets, which, further_over)
    }
    pub(super) fn try_to_face_about(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        which: TurnCandidate,
        at_along: f64,
        junction: Option<Cell>,
    ) -> bool {
        let entry = Self::its_lane(body.lane());
        let across = body.lane().across();
        let lays = self.sizes.streets.lays();
        let turn = lays.about_face(entry, across, at_along, junction);
        self.try_a_turn(body, streets, which, turn)
    }
    /// Where a half turn in the junction of corridor `band` that takes `reach` begins for the car to stay before the far curb
    /// of the road there.
    pub(super) fn before_the_far_curb(
        &self,
        up: bool,
        direction: f64,
        band: i64,
        reach: f64,
    ) -> f64 {
        let crossing = self.sizes.crossing(up);
        crossing.middle_px(band) + direction * (crossing.road_px() * 0.5 - INSIDE_THE_CURB - reach)
    }
    /// It takes the turn if it fits: with a straight before it, over nothing but road it may drive on, into a lane that has a
    /// car's length free. None of this is asked again, and the room is held for as long as the turn lasts.
    fn commit_to_a_turn(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        mut turn: CarTurn,
    ) -> TurnRefusal {
        if !turn.has_a_circle() {
            return TurnRefusal::TooTight;
        }
        let lane = body.lane();
        let along = lane.along();
        let mut run_up = (turn.entry_along() - along) * lane.direction;
        if run_up > tuning::CAR_JUNCTION_SIGHT {
            return TurnRefusal::OutOfSight;
        }
        // Only the arc's own ground is swept: the straight before it is clear as far as the look says. Without this a car
        // stopped in mid-street would plan for the junction behind the barrier.
        if run_up > self.distance_to_the_blockage(lane, streets.moves) {
            return TurnRefusal::PastTheBlockage;
        }
        if run_up < 0.0 {
            if !turn.tighten_to(along, lane.across()) {
                return TurnRefusal::TooTight;
            }
            run_up = 0.0;
        }
        if !self.the_ground_a_turn_sweeps_is_clear(&turn, lane, streets.city) {
            return TurnRefusal::SweepBlocked;
        }
        if turn.is_in_the_street() && self.would_turn_into_her(&turn) {
            return TurnRefusal::SheIsThere;
        }
        if !self.the_exit_has_room_to_leave(&turn, lane, streets.city) {
            return TurnRefusal::ExitPlugged;
        }
        if !self.has_room_to_land(&turn, streets) {
            return TurnRefusal::LandingTaken;
        }
        body.take_the_turn(turn.now(), run_up);
        self.turn = Some(turn);
        self.waited_to_turn = 0.0;
        self.claim_the_turn(body.lane(), streets);
        TurnRefusal::Fits
    }
    /// The straight first, then the arc, then the lane: a step that goes over from one to the next is split between them.
    pub(super) fn follow_the_turn(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) {
        let mut travel = body.lane().speed * delta;
        let begins = body.lane().run_up > 0.0;
        if begins {
            travel = body.drive_the_run_up(travel, delta, streets);
            if body.lane().run_up > 0.0 {
                return;
            }
        }
        let Some(turn) = &mut self.turn else {
            return;
        };
        if begins {
            // The arc is put on the car and not the car on the arc.
            turn.begin_at(body.lane().across());
        }
        turn.travel_on(travel);
        let (covered, length) = (turn.travelled(), turn.length());
        if covered >= length {
            self.land_the_turn(body, streets);
            body.drive_on(covered - length, streets);
            return;
        }
        // The rest of what the body was told holds until another arc is laid.
        let told = body.lane().turn.filter(|_| !begins);
        let now = told.map_or_else(|| turn.now(), |told| TurnNow { covered, ..told });
        let at = turn.point_at(covered);
        let run_up = body.lane().run_up;
        body.change_the_turn(now, run_up);
        body.stand_at(at, streets);
    }
    /// It is in the lane it turned into, at the very point where its arc ended: nothing moves it from there, since the room
    /// was checked before the arc and held all along. Whoever is too near behind it is the queue's business.
    fn land_the_turn(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        let Some(turn) = self.turn.take() else {
            return;
        };
        let exit = turn.exit();
        streets.traffic.give_back(exit.key(), turn.landing());
        body.stand_at(turn.lands_at(), streets);
        let speed = body.lane().speed;
        let street = self.sizes.street(exit.runs_up);
        let center = CrowdLanes::lane_center(street, exit.corridor, exit.lane);
        self.run_along(exit.runs_up);
        body.turn_into(
            InALane {
                runs_up: exit.runs_up,
                corridor: exit.corridor,
                lane: exit.lane,
                direction: exit.direction,
                speed,
            },
            center,
            turn.entry().corridor,
        );
        self.berth = Berth::begin_at(turn.lands_over_by());
        if let Some(junction) = turn.junction().filter(|_| !turn.is_about_face()) {
            body.come_round_a_corner_in(junction);
        }
        body.drop_the_turn();
        body.look_ahead_afresh();
        self.claim_the_road_here(body, streets);
    }
    /// Whether every tile its body passes over on the arc is road it may drive on. A curve has no lane, so the sidewalk is
    /// refused here, which no lane has to be.
    pub(super) fn the_ground_a_turn_sweeps_is_clear(
        &self,
        turn: &CarTurn,
        lane: &LaneNow,
        city: CityNow<'_>,
    ) -> bool {
        let car = &self.sizes.streets.car;
        let share = |sample: i64, of: i64| lerpf(-1.0, 1.0, sample as f64 / (of - 1) as f64);
        let mut seen: Vec<Cell> = Vec::with_capacity(32);
        let length = turn.length();
        let steps = ceili(length / SWEEP_STEP).max(1);
        for step in 0..=steps {
            let at = length * step as f64 / steps as f64;
            let center = turn.point_at(at);
            let forward = turn.heading_at(at);
            for sample in 0..SAMPLES_ALONG * SAMPLES_ACROSS {
                let there = Vec2::new(
                    share(sample / SAMPLES_ACROSS, SAMPLES_ALONG),
                    share(sample % SAMPLES_ACROSS, SAMPLES_ACROSS),
                );
                let tile = city.world_to_tile(center + car.place_in_it(forward, there));
                if seen.contains(&tile) {
                    continue;
                }
                seen.push(tile);
                if self.cannot_drive_over(city, lane, tile) {
                    return false;
                }
            }
        }
        true
    }
    fn cannot_drive_over(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        self.is_shut_ground(city, lane, lane.runs_up, tile)
            || !city.passable(tile, self.sizes.bodies)
            || !Self::is_road(city, tile)
    }
    /// Whether there is as much road past the arc's end as a half turn takes: a car that can still turn round is never stuck,
    /// whatever it finds later.
    pub(super) fn the_exit_has_room_to_leave(
        &self,
        turn: &CarTurn,
        lane: &LaneNow,
        city: CityNow<'_>,
    ) -> bool {
        let forward = turn.landing_heading();
        let step = Cell::new(roundi(forward.x()) as i32, roundi(forward.y()) as i32);
        let exits_up = turn.exit().runs_up;
        let here = city.world_to_tile(turn.lands_at());
        let mover = self.sizes.along_the_street.at(exits_up);
        (1..=self.sizes.tiles_to_turn.at(exits_up)).all(|tiles| {
            let tile = here + step * tiles as i32;
            !self.is_shut_ground(city, lane, lane.runs_up, tile)
                && Self::is_road(city, tile)
                && city.passable(tile, mover)
        })
    }
    /// The whole stretch it needs, with the gap kept at both ends: where it lands, and further back where a half turn sweeps.
    pub(super) fn has_room_to_land(&self, turn: &CarTurn, streets: &Streets<'_>) -> bool {
        let exit = turn.exit();
        let clear = self.sizes.least_gap.at(exit.runs_up);
        let lands = turn.landing();
        let behind = lands - turn.room_behind_landing();
        let (at, heading) = (turn.lands_at(), turn.landing_heading());
        streets.traffic.has_room_at(exit.key(), lands, clear)
            && streets.traffic.has_room_at(exit.key(), behind, clear)
            && self.is_clear_of_a_long_car(at, heading, streets.moves)
    }
    /// The road it lands on is held for each step of the turn, since each step's index begins without it. Where that is
    /// stands in what the body was told of the turn.
    pub(super) fn claim_the_turn(&self, lane: &LaneNow, streets: &mut Streets<'_>) {
        if let (Some(turn), Some(told)) = (&self.turn, &lane.turn) {
            let exit = turn.exit();
            let lands = coordinate(told.exit, exit.runs_up) * exit.direction;
            streets.traffic.claim(told.exit_lane, lands);
        }
    }
    /// Which way it turns at the junction of corridor `band`, `first` tried first, `None` for neither. An arm it cannot get
    /// out of is none; one whose lane is taken is a bad one, and taken where the other is no better, since a car that turns
    /// nowhere drives into the barrier.
    fn pick_an_arm(
        &self,
        lane: &LaneNow,
        streets: &Streets<'_>,
        band: i64,
        first: f64,
    ) -> Option<f64> {
        let (up, across) = (lane.runs_up, lane.across());
        let tile_across = self.sizes.street(up).coordinate_at(across);
        if !streets.city.map.is_driveable(!up, band, tile_across) {
            return None;
        }
        let crossing = self.sizes.crossing(up);
        let is_open = |turning: &f64| {
            // Asked down the lane it would drive, from where that crosses its own.
            let onto = CrowdLanes::road_lane(crossing, *turning);
            let arm = CrowdLanes::lane_center(crossing, band, onto);
            let far = world(!up, *turning * lane.lookahead, 0.0);
            let tile = streets.city.world_to_tile(world(up, arm, across) + far);
            !self.cannot_go_on(streets.city, lane, !up, tile)
        };
        let mut open = [first, -first].into_iter().filter(is_open);
        let one = open.next()?;
        if self.has_room_to_turn(lane, streets, band, one) {
            return Some(one);
        }
        let other = open.next();
        other
            .filter(|other| self.has_room_to_turn(lane, streets, band, *other))
            .or(Some(one))
    }
    /// Whether the lane of that arm has a car's length to spare where it would land, near enough to choose by.
    fn has_room_to_turn(
        &self,
        lane: &LaneNow,
        streets: &Streets<'_>,
        band: i64,
        turning: f64,
    ) -> bool {
        let into = LaneOfATurn {
            runs_up: !lane.runs_up,
            corridor: band,
            lane: CrowdLanes::road_lane(self.sizes.crossing(lane.runs_up), turning),
            direction: turning,
        };
        let clear = self.sizes.least_gap.at(into.runs_up);
        let lands = lane.across() * turning;
        streets.traffic.has_room_at(into.key(), lands, clear)
    }
}
