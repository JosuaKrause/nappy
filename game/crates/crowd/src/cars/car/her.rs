//! What she means to a car on the way it drives from here, and its horn.

use super::super::strike::CarStrike;
use super::super::turn::CarTurn;
use super::{Car, SheIs};
use crate::kind::LaneKind;
use base::crowd_numbers::{CAR_ACCELERATE, CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT};
use base::floats::{ceili, fmod, maxf, minf};
use base::vehicle_touch::{MOVES_FROM, SEES_HER_COME, TOUCHES_WITHIN};
use base::{HerGround, Rect, Vec2, tuning};
use facts::{CityNow, CrowdLanes, DrivenWay};
use ports::{
    Berth, BerthAsk, Brakes, HerCrossing, HerOnTheStreet, LaneNow, PastHerAnswer, Streets,
};

/// How many times as wide as the car its horn's band is, so that somebody about to step into its path hears it before she
/// is in it.
const HORN_WIDTHS: f64 = 2.0;

/// How it comes down from its speed for her.
const BRAKES: Brakes = Brakes::Braking {
    hard: tuning::CAR_BRAKE,
    gently: CAR_ZEBRA_APPROACH_BRAKE,
    crawl: CRAWLS_AT,
};

/// How far a car going `speed` drives in `seconds` if it speeds up to `own` and holds that: the reach of its horn while it
/// speeds up, so that a car pulling off warns her as long before its strike as one at its speed.
pub(super) fn travel_speeding_up(seconds: f64, speed: f64, own: f64) -> f64 {
    if speed >= own {
        return speed * seconds;
    }
    let speeding = (own - speed) / CAR_ACCELERATE;
    if seconds <= speeding {
        return speed * seconds + CAR_ACCELERATE * seconds * seconds * 0.5;
    }
    (own * own - speed * speed) / (2.0 * CAR_ACCELERATE) + own * (seconds - speeding)
}

impl Car {
    /// One that is not speeding up does not begin to while its way touches her within the reach speeding up would have in her
    /// street's horn; one already speeding up goes on, but until it has come to its speed it stands again for her where it
    /// would soon be.
    pub(super) fn way_past(
        &mut self,
        lane: &LaneNow,
        streets: &Streets<'_>,
        her: &HerOnTheStreet,
    ) -> PastHerAnswer {
        self.her = Some(SheIs {
            ground: her.ground,
            going: her.going,
        });
        // Most cars near her drive over none of her ground and not at her, and their way is not laid.
        let mut ahead = self.ground_ahead(lane);
        if !her.is_near(ahead) {
            self.over_for_her = 0.0;
            return PastHerAnswer::NOTHING;
        }
        self.keep_over_for(lane, streets, &her.ground, her.going);
        let speed = lane.speed;
        let queues = !self.is_in_the_arc(lane)
            && lane.gap_ahead < f64::INFINITY
            && lane.leader_speed < MOVES_FROM;
        if queues {
            ahead = Rect::at(lane.place, Vec2::ZERO)
                .expand(lane.place + self.heading(lane) * lane.gap_ahead)
                .grow(self.nose());
        }
        let seconds = if self.speeding_up {
            SEES_HER_COME
        } else {
            her.horn_seconds
        };
        let reach = travel_speeding_up(seconds, speed, lane.cruise);
        let sets_off = (!self.speeding_up || self.has_only_begun)
            && ahead.grow(her.comes_to()).has_point(her.ground.middle())
            && !self.sizes.touch.is_out_of_reach(
                lane.place,
                &her.ground,
                reach + her.going.length() * SEES_HER_COME,
                TOUCHES_WITHIN,
            );
        let turns = self.turn.is_some() || lane.has_just_turned_in;
        let near: Vec<HerCrossing> = her
            .crossings
            .iter()
            .filter(|crossing| {
                crossing.seconds_until_hers(turns) < f64::INFINITY
                    && ahead.intersects(her.leans_over(crossing))
            })
            .copied()
            .collect();
        if near.is_empty() && !sets_off {
            return if queues {
                PastHerAnswer::BEHIND_ONE_THAT_STANDS
            } else {
                PastHerAnswer::NOTHING
            };
        }
        let way = self.its_way(lane);
        let mut answer = streets.past_her.of(&way, BRAKES, her, &near);
        // One that has no pace at all stands whatever else is asked.
        if sets_off && answer.pace > 0.0 {
            answer.may_set_off = streets.past_her.may_set_off(&way, her, reach);
        }
        answer
    }
    /// It keeps over for her at the curb beside its way: in its lane as far as it drives straight on, and in the one it turns
    /// into by where its arc ends, until the arc has begun.
    fn keep_over_for(
        &mut self,
        lane: &LaneNow,
        streets: &Streets<'_>,
        her: &HerGround,
        going: Vec2,
    ) {
        let is_in_the_arc = self.is_in_the_arc(lane);
        let runs = if is_in_the_arc {
            0.0
        } else if self.turn.is_none() {
            self.sizes.straight_ahead.at(lane.runs_up)
        } else {
            self.run_up(lane)
        };
        let asked = |runs_up: bool, offset: i64, line: f64, at: Vec2, heading: Vec2, runs: f64| {
            let street = self.sizes.street(runs_up);
            BerthAsk {
                her: *her,
                going,
                vehicle: self.sizes.streets.car,
                lane: street.lane(offset).expect("a car is in a lane of its road"),
                runs_up,
                line,
                at,
                heading,
                runs,
            }
        };
        let here = asked(
            lane.runs_up,
            lane.lane,
            lane.center,
            lane.place,
            self.heading(lane),
            runs,
        );
        let over = streets.past_her.berth_beside(&here);
        let turn = self.turn.as_ref();
        let landing = turn
            .filter(|turn| !is_in_the_arc && !turn.is_about_face())
            .map(|turn| {
                let exit = turn.exit();
                let street = self.sizes.street(exit.runs_up);
                let there = asked(
                    exit.runs_up,
                    exit.lane,
                    CrowdLanes::lane_center(street, exit.corridor, exit.lane),
                    turn.lands_at(),
                    turn.landing_heading(),
                    tuning::CAR_ZEBRA_SIGHT,
                );
                -there.lane.curb_side() * streets.past_her.berth_beside(&there)
            });
        self.over_for_her = over;
        self.berth.keeps = over;
        if let Some(off) = landing {
            self.end_the_turn_off_its_line(lane, streets.city, off);
        }
    }
    /// The turn it has not begun ends `off` px off its lane's line, where it has the straight for that and sweeps nothing but
    /// road; else it stays as it was.
    fn end_the_turn_off_its_line(&mut self, lane: &LaneNow, city: CityNow<'_>, off: f64) {
        let run_up = self.run_up(lane);
        let Some(mut turn) = self.turn.take() else {
            return;
        };
        let was = turn.off_its_line();
        if off != was {
            let further_on = turn.land_off_its_line(off);
            let has_room = run_up + further_on > 0.0
                && self.the_ground_a_turn_sweeps_is_clear(&turn, lane, city);
            if has_room {
                self.run_up_grew += further_on;
            } else {
                turn.land_off_its_line(was);
            }
            self.turn_is_news = true;
        }
        self.turn = Some(turn);
    }
    /// px it may go of a half turn in the street before it would come over her, infinite for all of it and for any other
    /// turn: that arc comes to within a hair of both curbs, and her ground reaches out over the one she stands at. One that
    /// stood on its arc does not set off while it touches her; one that drives when she walks into it goes on where only
    /// that takes it away from her.
    pub(super) fn room_to_turn_round_beside_her(&self, lane: &LaneNow) -> f64 {
        let (Some(her), Some(turn)) = (self.her, self.turn.as_ref()) else {
            return f64::INFINITY;
        };
        if !turn.is_in_the_street() {
            return f64::INFINITY;
        }
        let here = turn.travelled();
        if here == 0.0 {
            return if self.would_turn_into_her(turn) {
                maxf(0.0, self.run_up(lane) - 1.0)
            } else {
                f64::INFINITY
            };
        }
        let gap_at = |at: f64, her: &HerGround| {
            let (place, heading) = (turn.point_at(at), turn.heading_at(at));
            self.sizes.touch.gap_in_a_turn(place, heading, her)
        };
        let between = gap_at(here, &her.ground);
        if between <= 0.0 && (self.has_only_begun || lane.speed < MOVES_FROM) {
            return 0.0;
        }
        let clear = minf(Berth::KEEPS_CLEAR, between) - 0.01;
        let length = turn.length();
        let mut on = DrivenWay::PLACES_EVERY;
        while here + on < length {
            let walked = her.going * minf(on / tuning::CAR_TURN_SPEED, SEES_HER_COME);
            let there = her.ground.moved_to(her.ground.middle() + walked);
            if gap_at(here + on, &there) < clear {
                return maxf(0.0, on - 2.0 * DrivenWay::PLACES_EVERY);
            }
            on += DrivenWay::PLACES_EVERY;
        }
        f64::INFINITY
    }
    /// Whether a half turn in the street comes too near her somewhere on its arc, however she turns her stroller where she
    /// stands, or where she walks to next.
    pub(super) fn would_turn_into_her(&self, turn: &CarTurn) -> bool {
        let Some(her) = self.her else {
            return false;
        };
        let touch = &self.sizes.touch;
        let walks = her.going.length() * SEES_HER_COME;
        let stands = her.ground.turned_every_way();
        let length = turn.length();
        let begins = turn.point_at(0.0);
        if touch.is_out_of_reach(begins, &stands, length + walks, Berth::KEEPS_CLEAR) {
            return false;
        }
        let steps = ceili(walks / stands.reach());
        let places = ceili(length / DrivenWay::PLACES_EVERY) + 1;
        (0..=steps).any(|step| {
            let walked = her.going * SEES_HER_COME * step as f64 / maxf(1.0, steps as f64);
            let there = stands.moved_to(stands.middle() + walked);
            (0..places).any(|place| {
                let at = minf(place as f64 * DrivenWay::PLACES_EVERY, length);
                touch.gap_in_a_turn(turn.point_at(at), turn.heading_at(at), &there)
                    < Berth::KEEPS_CLEAR
            })
        })
    }
    /// Which way across its street its lane's curb lies, 1 or -1.
    pub(super) fn curb_side(&self, lane: &LaneNow) -> f64 {
        let street = self.sizes.street(lane.runs_up);
        street
            .lane(lane.lane)
            .expect("a car is in a lane of its road")
            .curb_side()
    }
    /// Ground that holds all it will drive over, without laying its arc: no place of an arc is further than half its length
    /// from one of its ends.
    pub(super) fn ground_ahead(&self, lane: &LaneNow) -> Rect {
        let here = Rect::at(lane.place, Vec2::ZERO);
        let heading = self.heading(lane);
        let nose = self.nose();
        let Some(turn) = &self.turn else {
            let straight = self.sizes.straight_ahead.at(lane.runs_up);
            return here.expand(lane.place + heading * straight).grow(nose);
        };
        let lands = turn.lands_at();
        let arc = turn.length() - turn.travelled();
        let run_up = self.straight_left(lane);
        here.expand(lane.place + heading * run_up)
            .expand(lands)
            .expand(lands + turn.landing_heading() * tuning::CAR_ZEBRA_SIGHT)
            .grow(nose + arc * 0.5)
    }
    /// px of the straight before its arc, none once it is on it.
    fn straight_left(&self, lane: &LaneNow) -> f64 {
        if self.is_in_the_arc(lane) {
            0.0
        } else {
            self.run_up(lane)
        }
    }
    /// The places its whole body goes over from here on: straight on over the junction it comes to, or its straight, its arc
    /// and the lane it lands in.
    pub(super) fn its_way(&mut self, lane: &LaneNow) -> DrivenWay {
        let mut way = DrivenWay::new(&self.sizes.streets.car);
        if lane.has_just_turned_in {
            way.turns_onto(lane.runs_up);
        }
        let heading = self.heading(lane);
        let from = lane.place - Berth::toward_the_middle(heading) * self.berth.over;
        let run_up = self.run_up(lane);
        let is_in_the_arc = self.is_in_the_arc(lane);
        let side = self.curb_side(lane);
        let Some(turn) = &mut self.turn else {
            let straight = self.sizes.straight_ahead.at(lane.runs_up);
            self.berth.lay(&mut way, from, heading, straight, 1.0);
            return way;
        };
        if turn.exit().runs_up != lane.runs_up {
            way.turns_onto(turn.exit().runs_up);
        }
        if !is_in_the_arc {
            self.berth.lay(&mut way, from, heading, run_up, 1.0);
            // The arc begins as far over as it is by then.
            turn.begin_at(lane.center - side * self.berth.over_after(run_up));
            self.turn_is_news = true;
        }
        let left = turn.length() - turn.travelled();
        for place in 0..ceili(left / DrivenWay::PLACES_EVERY) {
            let on = place as f64 * DrivenWay::PLACES_EVERY;
            way.passes(turn.place_further_on(on), turn.heading_further_on(on));
        }
        let (lands, heading) = (turn.lands_at(), turn.landing_heading());
        way.goes_straight(lands, heading, tuning::CAR_ZEBRA_SIGHT);
        way
    }
    /// px it goes before its box, `widths` car's widths across, covers somebody `ahead` px before its middle and `across` px
    /// beside its line, infinite for not within `within`: straight on, or its straight, its arc and the lane it lands in.
    pub(super) fn way_to(
        &self,
        lane: &LaneNow,
        ahead: f64,
        across: f64,
        within: f64,
        widths: f64,
    ) -> f64 {
        let car = &self.sizes.streets.car;
        let straight = CarStrike::straight_on_until(car, lane.runs_up, ahead, across, widths);
        let if_within = |way: f64| if way <= within { way } else { f64::INFINITY };
        let Some(turn) = &self.turn else {
            return if_within(straight);
        };
        let run_up = self.straight_left(lane);
        if straight <= run_up {
            return if_within(straight);
        }
        if Vec2::new(ahead, across).length() > within + car.reach() * widths {
            return f64::INFINITY;
        }
        let forward = self.heading(lane);
        let here = lane.place + forward * ahead + Vec2::new(-forward.y(), forward.x()) * across;
        run_up + turn.covered_after(car, here, within - run_up, widths)
    }
    /// Its horn is timed by how far its way goes before the horn's band covers her; while it speeds up, by the way it covers
    /// speeding up. One too slow to strike counts from its middle, or a queue that rolls to a stand beside her would sound at
    /// every stop. One that stands for her sounds once it has stood a horn's length, and so on in turns.
    pub(super) fn sounds_it(&self, lane: &LaneNow, her: Vec2, seconds: f64) -> bool {
        let forward = self.heading(lane);
        let offset = her - lane.place;
        let ahead = offset.dot(forward);
        let across = offset.dot(Vec2::new(-forward.y(), forward.x()));
        let speed = lane.speed;
        let reach = travel_speeding_up(seconds, speed, lane.cruise);
        let way_to_horn = self.way_to(lane, ahead, across, reach, HORN_WIDTHS);
        let can_strike = speed >= tuning::CAR_STRIKE_MIN_SPEED;
        if self.speeding_up
            && (can_strike || self.way_to(lane, ahead, across, reach, 1.0) < f64::INFINITY)
        {
            return way_to_horn <= reach;
        }
        let counted = if can_strike {
            way_to_horn
        } else {
            let car = &self.sizes.streets.car;
            let straight =
                CarStrike::straight_on_until(car, lane.runs_up, ahead, across, HORN_WIDTHS);
            if way_to_horn == straight && way_to_horn < f64::INFINITY {
                ahead
            } else {
                way_to_horn + self.nose()
            }
        };
        if counted <= speed * seconds {
            return true;
        }
        self.stood_for_her > 0.0 && fmod(self.stood_for_her, 2.0 * seconds) >= seconds
    }
}
