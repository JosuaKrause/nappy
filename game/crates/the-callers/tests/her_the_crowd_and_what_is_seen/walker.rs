//! `wait_at_the_curb.gd` and the hut's line of `walker_strategy.gd`, as a walker's kind asks them of [`Streets`].
use base::crowd_numbers as numbers;
use facts::GateId;
use ports::*;

#[derive(Default)]
struct Wait {
    place: Option<CurbPlace>,
    stands: bool,
    set_out: bool,
    waited: f64,
    heeds: bool,
    keeps_line: bool,
}

fn who(body: &dyn LaneBody) -> WalkerId {
    match body.id() {
        CrowdId::Walker(id) => id,
        CrowdId::Car(_) => unreachable!("a walker"),
    }
}

impl Wait {
    fn over(&self, body: &dyn LaneBody, streets: &Streets<'_>) -> WalkOver {
        let lane = body.lane();
        let lattice = streets.city.map.lattice();
        let road = numbers::box_index(
            lattice.cross_streets(lane.runs_up),
            lane.along(),
            lane.direction,
        );
        WalkOver {
            who: who(body),
            junction: numbers::junction_at(road, lane.corridor, lane.runs_up),
            road: road as i32,
            road_runs_up: !lane.runs_up,
            line: lane.across(),
            place: lane.place,
            going: lane.heading,
            pace: lane.speed,
            goes: body.now().velocity.dot(lane.heading).max(0.0),
            has_waited: self.waited,
        }
    }
    /// `curb_of()`, and the lane of his sidewalk he goes in, which is his file.
    fn curb(&self, body: &dyn LaneBody, over: &WalkOver) -> (Curb, u32) {
        let lane = body.lane();
        let at = Curb {
            runs_up: lane.runs_up,
            road: i64::from(over.road),
            street: lane.corridor,
            forward: lane.direction > 0.0,
            first_lane: lane.lane / 2 * 2,
        };
        (at, u32::from(lane.lane % 2 == 1))
    }
    fn holds(&self, body: &dyn LaneBody, streets: &Streets<'_>) -> bool {
        if self.keeps_line && streets.traffic.stands_before_a_car(who(body)) {
            return true;
        }
        self.stands
    }
    fn advance(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64) {
        let over = self.over(body, streets);
        let ((at, file), ahead) = (self.curb(body, &over), 40.0);
        if ahead > streets.curbs.reach(at) {
            return;
        }
        let is_red = streets.curbs.is_red(over.junction, over.road_runs_up);
        if self.place.is_none() {
            if !is_red || !self.heeds {
                // `not _curbs.has_somebody_in(curb, file)`: he walks on without a stop only where nobody stands there.
                let is_free = !streets.curbs.has_somebody_in(at, file);
                if is_free
                    && streets
                        .traffic
                        .has_a_gap(&over, streets.lights, &streets.moves.road)
                {
                    self.set_out_from_here(body, streets);
                    return;
                }
            }
            // `take()` answers NONE at a full curb, or one whose free places lie nearer the road than he is.
            {
                let place: Option<CurbPlace> = streets.curbs.take(who(body), at, file, ahead);
                self.place = place;
            }
        }
        // `has_somebody_before(curb, place)`: who stands behind another does not look for a gap.
        if self
            .place
            .is_some_and(|place| streets.curbs.has_somebody_before(at, place))
        {
            return;
        }
        // `_rests_at()`, and whether he goes round the one behind as he makes room.
        let rests = streets
            .curbs
            .stops_before(at, self.place.unwrap_or(CurbPlace { row: 0, file: 0 }));
        self.stands = ahead < rests
            || self
                .place
                .is_some_and(|place| streets.curbs.has_somebody_behind(at, place));
        self.waited += delta;
        if streets.traffic.has_a_gap(
            &self.over(body, streets),
            streets.lights,
            &streets.moves.road,
        ) {
            self.set_out_from_here(body, streets);
        }
    }
    fn set_out_from_here(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        streets.curbs.give_back(who(body));
        self.set_out = true;
        let over = self.over(body, streets);
        streets.traffic.sets_out(&over);
    }
}

/// `_consider_the_hut_ahead()`.
fn considers_the_hut(
    body: &mut dyn LaneBody,
    streets: &mut Streets<'_>,
    holds: &mut Option<GateId>,
    refused: &mut Option<GateId>,
) {
    let Some((hut, along)) = body.lane().hut_ahead else {
        return;
    };
    let me = InLine::Walker(who(body));
    if *holds != Some(hut) {
        if let Some(old) = holds.take() {
            streets.huts.leave(old, me);
        }
        // `committed() > WALKER_DOOR_QUEUE_MAX`: the line and whoever is inside.
        if streets.huts.committed(hut) > 2 {
            *refused = Some(hut);
            body.look_ahead_afresh();
            return;
        }
        *holds = Some(hut);
        streets.huts.join(hut, me);
    }
}
/// `_emerge_from_the_hut()`.
fn emerges(body: &mut dyn LaneBody, streets: &mut Streets<'_>, hut: GateId) {
    streets.huts.leave(hut, InLine::Walker(who(body)));
    let at = streets.huts.stands_at(hut);
    let along = if body.lane().runs_up { at.y() } else { at.x() };
    let to = along + 40.0 * body.lane().direction;
    body.stand_on_its_line(to, streets);
    // `reset_physics_interpolation()`: he is drawn here and not on a slide out of the hut.
    body.is_drawn_from_here();
    body.look_ahead_afresh();
}
