//! **What she means to a vehicle on the way it will drive from here** ([`DrivenWay`]): how fast it may go, whether it
//! holds before the junction, how far it may go for somebody on the road in front of it, whether one that stands may set
//! off, and how far over in its lane it keeps for somebody at the curb.
//!
//! **One question: could she touch it at a place of its way before it could stand?** It is asked of the ground she may
//! go over, never of a street, a light or a turn. For each of her grounds a place is reached no sooner than she can
//! touch the vehicle there, no sooner than she can be on that ground, and no sooner than she has the right to it. The
//! pace alone keeps her from being struck by a vehicle that drives; the hold is the courtesy.
//!
//! **One that stands asks another question: does its way touch her where she is, or where she walks to next?** No right
//! and no light is in that.
//!
//! It keeps nothing from one question to the next. Replaces `src/world/way_past_her.gd` and the asking half of
//! `src/world/lane_berth.gd`.

use base::floats::{clampf, maxf, minf};
use base::vehicle_footprint::CROWD_CAR;
use base::vehicle_touch::{self, Touched};
use base::{HerGround, StreetLane, Vec2, VehicleFootprint, tuning};
use facts::{DrivenWay, WayPiece};
use ports::{Berth, BerthAsk, Brakes, HerCrossing, HerOnTheStreet, PastHer, PastHerAnswer};

/// How much sooner she could touch a vehicle a px further round its arc, at the most, turned about into px along it for
/// a second: its middle goes on a px, its nose swings with it, and she runs.
const NEARS_HER_AT: f64 = tuning::RUN_SPEED / 2.0;
/// How often the place of a straight piece that holds its pace down most is looked for by halves.
const HALVINGS: u32 = 6;
/// How many of the steps she walks its way is asked about once: at a run she covers less in them than a vehicle and she
/// are wide.
const WALKS_PAST_ITS_WAY: usize = 3;
/// The px between a vehicle's other side and the middle of the road as it keeps over for her.
const OFF_THE_MIDDLE: f64 = 1.0;

/// The speed past which nothing here holds a vehicle: the fastest car's.
fn fastest() -> f64 {
    tuning::CAR_SPEED.y()
}

/// The fastest it stands from in `seconds`, noticing her included; nothing where there is no time for more.
fn stands_in(brakes: Brakes, seconds: f64) -> f64 {
    if seconds <= Brakes::NOTICES_WITHIN {
        return 0.0;
    }
    match brakes {
        Brakes::Braking { hard, crawl, .. } => crawl + hard * (seconds - Brakes::NOTICES_WITHIN),
        Brakes::StandsAtOnce { .. } => f64::INFINITY,
    }
}

/// The speed it stands from at once, the slowest it goes past her at.
fn slowest(brakes: Brakes) -> f64 {
    match brakes {
        Brakes::Braking { crawl, .. } | Brakes::StandsAtOnce { crawl, .. } => crawl,
    }
}

/// In how many seconds it stands from `speed`, noticing her included.
fn stands_after(brakes: Brakes, speed: f64) -> f64 {
    match brakes {
        Brakes::Braking { hard, crawl, .. } => {
            Brakes::NOTICES_WITHIN + maxf(0.0, speed - crawl) / hard
        }
        Brakes::StandsAtOnce { .. } => Brakes::NOTICES_WITHIN,
    }
}

/// The fastest it stands from within `road` px, noticing her included.
fn stands_within(brakes: Brakes, road: f64) -> f64 {
    match brakes {
        Brakes::Braking { hard, crawl, .. } => {
            if road <= 0.0 {
                return 0.0;
            }
            let notices = hard * Brakes::NOTICES_WITHIN;
            (notices * notices + crawl * crawl + 2.0 * hard * road).sqrt() - notices
        }
        Brakes::StandsAtOnce { drives_on, .. } => {
            if road > drives_on {
                f64::INFINITY
            } else {
                0.0
            }
        }
    }
}

/// The speed it may have `road` px before it goes at `speed`, coming down gently.
fn comes_down_to(brakes: Brakes, speed: f64, road: f64) -> f64 {
    let gently_from =
        |gently: f64, speed: f64, road: f64| (speed * speed + 2.0 * gently * road).sqrt();
    match brakes {
        Brakes::Braking { gently, .. } => gently_from(gently, speed, road),
        Brakes::StandsAtOnce {
            drives_on,
            gently,
            crawl,
        } => {
            if crawl > 0.0 && speed <= 0.0 && road > drives_on {
                gently_from(gently, crawl, road - drives_on)
            } else {
                maxf(speed, stands_within(brakes, road))
            }
        }
    }
}

/// Whether a vehicle at the beginning of `way` touches her within its first `road` px, where she is or where she walks
/// to before it has seen her come.
fn meets_her(way: &DrivenWay, her: &HerGround, going: Vec2, road: f64) -> bool {
    // Most who are asked about are to one side of all it drives over, and stay there.
    if way.stays_clear_of(her, going, road) {
        return false;
    }
    if way.touches(her, road, her.middle(), her.stroller()) {
        return true;
    }
    let Some(first) = way.pieces().first() else {
        return false;
    };
    let here = first.there();
    let walked = here.where_she_walks(her, going);
    let comes_to_it = !here.is_out_of_reach(
        her,
        going.length() * vehicle_touch::SEES_HER_COME,
        vehicle_touch::TOUCHES_WITHIN,
    );
    let steps = walked.len() / 2;
    (0..steps).any(|step| {
        let (middle, stroller) = (walked[2 * step], walked[2 * step + 1]);
        // She walks into it where it stands within any of the steps; its way is wider than several of them.
        let is_asked = step % WALKS_PAST_ITS_WAY == WALKS_PAST_ITS_WAY - 1 || step == steps - 1;
        comes_to_it && here.side_touched(her, middle, stroller) == Touched::FrontOrSide
            || is_asked && way.touches(her, road, middle, stroller)
    })
}

/// Whether she goes away from its line where it is, clear of its side already.
fn walks_off(way: &DrivenWay, her: &HerGround, going: Vec2) -> bool {
    let Some(here) = way.pieces().first() else {
        return false;
    };
    let side = here.heading().orthogonal();
    here.there().clear_beside(her) > 0.0
        && (her.middle() - here.place(0.0)).dot(side) * going.dot(side) > 0.0
}

/// The least seconds before some of her is on the ground of `crossing`, nothing where her middle is over it.
fn is_on_it_in(crossing: &HerCrossing, her: &HerGround, going: Vec2) -> f64 {
    let to_it = crossing.nearest_to(her.middle()) - her.middle();
    if to_it == Vec2::ZERO {
        return 0.0;
    }
    let way = maxf(0.0, to_it.length() - her.reach());
    her.seconds_to_reach(way, to_it.normalized(), going)
}

/// Whether she is so far from every place between `first` and `last` px along `piece` that the fastest car stands
/// before she could be there at a run.
fn is_too_far_off(
    piece: &WayPiece,
    first: f64,
    last: f64,
    reach: f64,
    brakes: Brakes,
    her: &HerGround,
) -> bool {
    let along = (her.middle() - piece.place(0.0)).dot(piece.heading());
    let level = clampf(along, first, last);
    let gap = piece.place(level).distance_to(her.middle()) - reach - her.reach();
    gap > 0.0 && stands_in(brakes, gap / tuning::RUN_SPEED) >= fastest()
}

/// What one vehicle's question is worked out with.
struct Question<'a> {
    way: &'a DrivenWay,
    brakes: Brakes,
    her: &'a HerGround,
    going: Vec2,
    pace: f64,
    holds: bool,
    /// Whether she could touch it at a place of its way before it could stand from any speed there.
    has_no_pace: bool,
    room: f64,
    /// The least seconds before she could touch it at a place of an arc, worked out once for all her crosswalks.
    touched: Vec<(&'a WayPiece, f64)>,
}

impl<'a> Question<'a> {
    fn touched_at(&mut self, place: &'a WayPiece) -> f64 {
        let known = self
            .touched
            .iter()
            .find(|(piece, _)| std::ptr::eq(*piece, place));
        if let Some(&(_, soonest)) = known {
            return soonest;
        }
        let soonest = place
            .there()
            .seconds_until_touched(self.her, self.going, 0.0);
        self.touched.push((place, soonest));
        soonest
    }

    /// The speed it may have for every place between `first` and `last` px along `piece`: she is there sooner the
    /// further on it is and it stands sooner the nearer, so the place that holds it down most is where the two meet.
    /// `at_last` are the seconds at `last`.
    fn tightest(
        &self,
        piece: &WayPiece,
        first: f64,
        last: f64,
        at_last: f64,
        sooner_no: f64,
    ) -> f64 {
        let brakes = self.brakes;
        let there = piece.there();
        let (mut near, mut far) = (first, last);
        let before = piece.begins_after();
        if stands_in(brakes, at_last) >= stands_within(brakes, before + far) {
            return stands_in(brakes, at_last);
        }
        let halvings = if far > near { HALVINGS } else { 0 };
        for _ in 0..halvings {
            let between = (near + far) * 0.5;
            let seconds = there.seconds_until_touched(self.her, self.going, between);
            if stands_in(brakes, maxf(sooner_no, seconds))
                >= stands_within(brakes, before + between)
            {
                near = between;
            } else {
                far = between;
            }
        }
        stands_within(brakes, before + near)
    }

    /// Whether, coming to a stand `on` px along `piece`, it stands before she could be in front of its middle there.
    fn stands_before_her(&self, piece: &WayPiece, on: f64, sooner_no: f64) -> bool {
        let seconds = piece
            .there()
            .seconds_until_in_front(self.her, self.going, on);
        stands_in(self.brakes, maxf(sooner_no, seconds))
            >= stands_within(self.brakes, piece.begins_after() + on)
    }

    /// The speed it may have with her behind it from the first of the places `over` along `piece` on: she runs faster
    /// than any car drives, so it stands before she could be in front of its middle, or it is off that ground by then.
    fn before_she_is_in_front(&self, piece: &WayPiece, over: Vec2, sooner_no: f64) -> f64 {
        let (mut near, mut far) = (over.x(), over.y());
        if self.stands_before_her(piece, far, sooner_no) {
            return f64::INFINITY;
        }
        let halvings = if far > near { HALVINGS } else { 0 };
        for _ in 0..halvings {
            let between = (near + far) * 0.5;
            if self.stands_before_her(piece, between, sooner_no) {
                near = between;
            } else {
                far = between;
            }
        }
        stands_within(self.brakes, piece.begins_after() + near)
    }

    /// One of her crosswalks.
    fn ask(&mut self, crossing: &HerCrossing) {
        let (way, brakes, her, going) = (self.way, self.brakes, self.her, self.going);
        let ground = crossing.ground_with(her);
        let mut comes_over_it = f64::INFINITY;
        // She may lean over its edge, so a vehicle still coming to it counts from as far off as her ground reaches.
        let leans_over = crossing
            .ground
            .grow(her.reach() + HerOnTheStreet::STANDS_SHORT);
        let pieces = way.pieces_near(leans_over);
        for piece in &pieces {
            let over = piece.there().over(ground, piece.length());
            if over.x() <= over.y() {
                comes_over_it = piece.begins_after() + over.x();
                break;
            }
        }
        if comes_over_it == f64::INFINITY {
            return;
        }
        let hers_in = crossing.seconds_until_hers(way.is_turning_onto(crossing.road_runs_up));
        if hers_in == f64::INFINITY {
            return;
        }
        // Hers so late that the fastest car stands in time: nothing of it holds anybody yet.
        if hers_in > 0.0 && stands_in(brakes, hers_in) >= fastest() {
            return;
        }
        // The least seconds before she can be on this ground, worked out once a place needs it.
        let mut sooner_no = -1.0;
        let reach = way.vehicle().reach();
        let mut is_past_her = true;
        let mut has_no_pace = false;
        // How far along its way the places of an arc begin that can hold it down more than those before did.
        let mut goes_on_at = 0.0;
        for piece in pieces {
            let is_a_place = piece.length() == 0.0;
            if is_a_place && piece.begins_after() < goes_on_at {
                continue;
            }
            let there = piece.there();
            let over = there.over(leans_over, piece.length());
            if over.x() > over.y() {
                continue;
            }
            // It goes past her nearest as its nose comes level with her, and no nearer after that.
            let half = there.half_extents();
            let along = (her.middle() - piece.place(0.0)).dot(piece.heading());
            let level = clampf(along - half.x() + half.y(), over.x(), over.y());
            let is_past = there.is_past(her, over.x());
            if !is_past {
                is_past_her = false;
                if is_too_far_off(piece, over.x(), level, reach, brakes, her) {
                    continue;
                }
            }
            if sooner_no < 0.0 {
                sooner_no = maxf(hers_in, is_on_it_in(crossing, her, going));
            }
            if is_past {
                let before = self.before_she_is_in_front(piece, over, sooner_no);
                self.pace = minf(self.pace, before);
                continue;
            }
            let touched = if is_a_place {
                self.touched_at(piece)
            } else {
                there.seconds_until_touched(her, going, level)
            };
            let soonest = maxf(sooner_no, touched);
            has_no_pace = has_no_pace || soonest <= Brakes::NOTICES_WITHIN;
            let road = piece.begins_after() + level;
            self.pace = minf(
                self.pace,
                comes_down_to(brakes, stands_in(brakes, soonest), road),
            );
            if is_a_place {
                let needs = stands_after(brakes, minf(self.pace, fastest()));
                goes_on_at = if soonest < f64::INFINITY {
                    piece.begins_after() + (soonest - needs) * NEARS_HER_AT
                } else {
                    0.0
                };
                continue;
            }
            let at_first = stands_within(brakes, piece.begins_after() + over.x());
            if maxf(stands_in(brakes, soonest), at_first) < minf(self.pace, fastest()) {
                let tightest = self.tightest(piece, over.x(), level, soonest, sooner_no);
                self.pace = minf(self.pace, tightest);
            }
        }
        if is_past_her || hers_in > 0.0 {
            return;
        }
        self.holds = self.holds || crossing.wants_to_cross;
        self.has_no_pace = self.has_no_pace || has_no_pace;
        if crossing.steps_out && !walks_off(way, her, going) {
            let short_of_it = maxf(0.0, comes_over_it - HerOnTheStreet::STANDS_SHORT);
            self.room = minf(self.room, short_of_it);
        }
    }
}

/// How far over a car on `vehicle`'s ground may be: as far as its lane has room, and one wider than the crowd's cars
/// over the middle too, by what one of theirs leaves of the other lane. A fire truck nearly fills its lane and would
/// have none.
fn spare_for(vehicle: &VehicleFootprint, lane: &StreetLane, runs_up: bool) -> f64 {
    let in_its_lane = Berth::spare_in(lane, vehicle.half_width(runs_up));
    let theirs = VehicleFootprint::of(CROWD_CAR).half_width(runs_up);
    if vehicle.half_width(runs_up) <= theirs {
        in_its_lane
    } else {
        in_its_lane + Berth::spare_in(lane, theirs) + OFF_THE_MIDDLE
    }
}

/// What she means to a vehicle. It holds nothing.
#[derive(Clone, Copy, Debug, Default)]
pub struct WayPastHer;

impl PastHer for WayPastHer {
    fn of(
        &self,
        way: &DrivenWay,
        brakes: Brakes,
        her: &HerOnTheStreet,
        near: &[HerCrossing],
    ) -> PastHerAnswer {
        let mut question = Question {
            way,
            brakes,
            her: &her.ground,
            going: her.going,
            pace: f64::INFINITY,
            holds: false,
            has_no_pace: false,
            room: f64::INFINITY,
            touched: Vec::new(),
        };
        let mut steps_out = false;
        for crossing in near {
            question.ask(crossing);
            steps_out = steps_out || crossing.steps_out;
        }
        // It goes past somebody at the curb whom its way leaves clear, as slowly as it goes at all: she could touch it
        // there by stepping out, and does not. Held by what she could do, it would stand for as long as she does.
        if !steps_out
            && slowest(brakes) > 0.0
            && (question.has_no_pace || question.pace < slowest(brakes))
            && !meets_her(way, &her.ground, her.going, way.length())
        {
            question.pace = maxf(question.pace, slowest(brakes));
            question.has_no_pace = false;
        }
        PastHerAnswer {
            room: question.room,
            pace: question.pace,
            holds_before_the_junction: question.holds || question.has_no_pace,
            may_set_off: true,
            is_worked_out: true,
        }
    }

    fn may_set_off(&self, way: &DrivenWay, her: &HerOnTheStreet, road: f64) -> bool {
        !meets_her(way, &her.ground, her.going, road)
    }

    /// As much as leaves [`Berth::KEEPS_CLEAR`] between its side and her ground however she turns her stroller, and no
    /// more than the lane has. She counts from where she is and from where she comes to, along the street and across it:
    /// it slows for somebody who runs up on it before she is level, and once it stands it cannot steer.
    fn berth_beside(&self, asked: &BerthAsk) -> f64 {
        let her = &asked.her;
        let ahead = (her.middle() - asked.at).dot(asked.heading);
        let long = asked.vehicle.half_length(asked.runs_up) + her.reach();
        let comes = asked.going * vehicle_touch::SEES_HER_COME;
        if asked.runs <= 0.0
            || ahead > asked.runs + long
            || ahead + maxf(0.0, comes.dot(asked.heading)) < -long
        {
            return 0.0;
        }
        let across = |place: Vec2| if asked.runs_up { place.x() } else { place.y() };
        let curb_side = asked.lane.curb_side();
        let off_the_line = (across(her.middle()) - asked.line) * curb_side;
        if off_the_line <= 0.0 {
            return 0.0;
        }
        let off_the_line = maxf(0.0, off_the_line + minf(0.0, across(comes) * curb_side));
        let wide = asked.vehicle.half_width(asked.runs_up);
        let wanted =
            Berth::KEEPS_CLEAR + vehicle_touch::TOUCHES_WITHIN + her.reach() + wide - off_the_line;
        clampf(
            wanted,
            0.0,
            spare_for(&asked.vehicle, &asked.lane, asked.runs_up),
        )
    }
}

#[cfg(test)]
mod tests;
