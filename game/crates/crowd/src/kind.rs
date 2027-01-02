//! What sets a walker and a car apart. The shared body holds its kind in a box and lends itself to it as a
//! [`ports::LaneBody`]; the root's kit ([`ports::MakesBodies`]) puts the two together.

use base::{Cell, Color, GroundShape, Random, Vec2};
use facts::{CityNow, HeldFor, Mover, Moves, WorldMap};
use ports::{
    CrowdSeen, HerOnTheStreet, KeptBy, LaneBody, LaneNow, PastHerAnswer, RoadBefore, Streets,
};

#[cfg(test)]
mod tests;

/// What sets a walker and a car apart: the body asks this at the points where the two differ. The body is lent for the
/// call, so a kind keeps its own state and never the body. What a kind has nothing to say to has a body here that says
/// nothing.
pub trait LaneKind {
    // ---- what it is
    /// What stops it on the ground, bodies of today included, going the way it goes.
    fn mover(&self) -> Mover;
    fn shape(&self) -> GroundShape;
    /// It goes along streets that run so from now on: its sizes are those of one that does.
    fn run_along(&mut self, runs_up: bool);
    /// From its middle to its front.
    fn nose(&self) -> f64;
    /// The speeds it is given one of, px a second.
    fn speeds(&self) -> (f64, f64);
    /// The ground its body takes along its lane, front and back.
    fn stride_length(&self) -> f64;
    /// The room its picture takes to each side of its place along a street, so that none is set down half in the picture.
    fn picture_reach(&self, runs_up: bool) -> f64;
    /// The colors it is given one of, in the order a draw counts them.
    fn coats(&self) -> &[Color];
    /// As [`ClearRuns::clear_run`] wants it.
    fn clear_ground_kind(&self, runs_up: bool) -> i64;
    /// It does something about what is ahead from so many tiles off, and it looks from its lane's line and not from where
    /// it stands.
    fn acts_within_tiles(&self) -> u32 {
        1
    }
    fn scans_from_its_lane(&self) -> bool {
        false
    }

    // ---- its picture
    /// It is dressed anew from this roll, as it is set down: what its picture goes on from ([`CrowdSeen::dress`],
    /// [`CrowdSeen::way`], where its stride begins). Whatever moves in its picture it draws of generators of its own.
    fn dress(&mut self, seen: &mut CrowdSeen, roll: i64) {
        seen.dress = roll;
    }
    /// It comes in anew at the field's edge, where it may be somebody else to look at. It has its rolled coat again as this
    /// is asked.
    fn come_in_anew(&mut self, _seen: &mut CrowdSeen, _roll: i64) {}
    /// Where it was set down anew since this was asked last, its picture is at its beginning again. The body asks before
    /// anybody looks.
    fn begin_its_picture_anew(&mut self, _seen: &mut CrowdSeen) {}
    /// Its picture goes on by `covered`: its stride, its wheels, how it holds itself. The body calls it once the kind's call
    /// that said so ([`LaneBody::picture_goes_on`]) has returned, and for the steps gone by a plan. `is_seen` is whether the
    /// last picture had it: one nobody sees has its way made up for as it is seen again.
    fn go_on_in_its_picture(&mut self, _seen: &mut CrowdSeen, _covered: Vec2, _is_seen: bool) {}
    /// The end of a whole step: the way it is drawn in, whether it stands and how, by where it goes now
    /// ([`CrowdSeen::velocity`], and `lane` for what it steers across). `is_seen` is whether this picture has it.
    fn face_in_its_picture(&mut self, _seen: &mut CrowdSeen, _lane: &LaneNow, _is_seen: bool) {}

    // ---- where it may be
    /// Where across a street its lanes lie at this tile along it, in tiles.
    fn lane_offsets(&self, city: CityNow<'_>, lane: &LaneNow, along: i64) -> Vec<i64>;
    /// Why it may not be placed as it is by a recipe, `None` where it may.
    fn placement_problem(&self, _city: CityNow<'_>, _lane: &LaneNow) -> Option<&'static str> {
        None
    }
    fn may_stand_off_the_map(&self, _city: CityNow<'_>, _lane: &LaneNow, _tile: Cell) -> bool {
        false
    }
    fn may_be_placed_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool;
    /// As above for a place that is rolled, where a tile it may stand on is still a bad one to begin on.
    fn may_be_rolled_onto(&self, _city: CityNow<'_>, _lane: &LaneNow, _tile: Cell) -> bool {
        true
    }
    fn may_stand_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool;
    /// Whether one that goes so has to stop before `tile`.
    fn cannot_go_on(&self, city: CityNow<'_>, lane: &LaneNow, runs_up: bool, tile: Cell) -> bool;
    /// A street held for the day is shut to it, and so is the door of one whose people are turned back.
    fn is_shut_by_a_hold(&self) -> bool {
        true
    }
    fn is_shut_by_the_door(&self, _street: base::StreetId) -> bool {
        false
    }
    /// Whether the street at `tile` is shut to it today. The one reading of the day's holds.
    fn is_street_shut_at(&self, city: CityNow<'_>, tile: Cell) -> bool {
        if !city.is_held_at(tile) {
            return false;
        }
        let Some(street) = city.map.street_network().segment_containing(tile) else {
            return self.is_shut_by_a_hold();
        };
        let (holds, street) = (city.today.held_streets(), street.key());
        if !holds.is_crossable(street) {
            return self.is_shut_by_a_hold();
        }
        holds.is_for(street, HeldFor::Door) && self.is_shut_by_the_door(street)
    }
    /// Whether it may stand where it is. The one reading of what a body stands on.
    fn may_stand_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        let tile = city.world_to_tile(lane.place);
        if self.is_street_shut_at(city, tile) || !city.passable(tile, self.mover()) {
            return false;
        }
        if !city.in_bounds(tile) {
            return self.may_stand_off_the_map(city, lane, tile);
        }
        self.may_be_placed_on(city, lane, tile) && city.is_street(tile)
    }
    fn is_in_a_pocket(&self, _lane: &LaneNow, _streets: &Streets<'_>) -> bool {
        false
    }

    // ---- being set down
    /// Its answer to a hut in its way is drawn, the first draw a body takes.
    fn draw_its_answer_to_a_hut(&mut self, _draws: &mut Random) {}
    /// It chooses a street and a lane of the field; `roll` says whether the street runs up, where that is not weighed. It
    /// says what it chose with [`LaneBody::start_in_a_lane`].
    fn choose_a_lane(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, roll: f64);
    /// It chooses a lane of this one street.
    fn choose_a_lane_of(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _runs_up: bool,
        _corridor: i64,
    ) {
    }
    /// The line of the lane it is in, across the street, where it is.
    fn lane_center_here(&self, city: CityNow<'_>, lane: &LaneNow) -> f64;
    /// It comes in at the open end of a cut-out piece of the city, at this tile along the street. False where it cannot.
    fn enter_at_an_end(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        along: i64,
    ) -> bool;
    /// How far beyond the map it may stand as it comes in, 0 for no farther than its edge; and it is moved there where it
    /// would be seen to appear.
    fn entry_room(&self, _city: CityNow<'_>, _lane: &LaneNow, _at_the_foot: bool) -> f64 {
        0.0
    }
    fn hide_its_entry(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>) {}
    fn has_left_the_map(&self, city: CityNow<'_>, lane: &LaneNow, limit: f64) -> bool;
    /// Whether it has room where it was rolled: in its lane, from who crosses it, and ahead.
    fn has_room_here(&self, _body: &dyn LaneBody, _streets: &Streets<'_>) -> bool {
        true
    }
    fn is_clear_of_crossing_traffic(&self, _body: &dyn LaneBody, _streets: &Streets<'_>) -> bool {
        true
    }
    /// Whether one set down here can get away from here. Of the ground alone, which stands still, so that a survey
    /// ([`crate::Places`]) asks it too.
    fn can_go_on_from_here(&self, _city: CityNow<'_>, _lane: &LaneNow) -> bool {
        true
    }
    /// What it does once it is set down: it goes behind the last of its lane, and takes its place and the box it stands
    /// in.
    fn join_the_back_of_the_queue(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>) {}
    fn claim_the_road_here(&mut self, _body: &dyn LaneBody, _streets: &mut Streets<'_>) {}
    fn hold_the_box_here(&mut self, _body: &dyn LaneBody, _streets: &mut Streets<'_>) {}
    /// It is about to be set down anew or taken out: whatever it holds is given back, a place at a curb, in a line, on a
    /// road, and what it knew of her and the road is forgotten.
    fn on_recycled(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>);

    // ---- its step
    /// Before its step. True where it has moved already, or stands, and there is no more of this step for it.
    fn begin_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) -> bool;
    /// As [`ports::CrowdBody::is_kept`].
    fn is_kept(&self) -> KeptBy {
        KeptBy::default()
    }
    /// Whether it stands before a car has changed outside its own step.
    fn hear_of_the_cars(&mut self, _streets: &Streets<'_>) {}
    /// How fast it goes in this step, and how it is seen to go.
    fn paced(&self, _lane: &LaneNow, _streets: &Streets<'_>, speed: f64) -> f64 {
        speed
    }
    fn paced_velocity(&self, _lane: &LaneNow, _streets: &Streets<'_>, moving: Vec2) -> Vec2 {
        moving
    }
    /// Its step, which stands in the list of moves, is kept clear of the figures of the events, or held short of them.
    fn give_way_on_the_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    );
    /// The way it is turned on the arc of its turn, and the share of its speed it is seen at there, since the camera
    /// shortens what runs up the picture. Asked only while [`LaneNow::is_in_the_arc`]: the kind holds the arc, the body
    /// its value.
    fn heading_in_the_arc(&self) -> Vec2 {
        Vec2::default()
    }
    fn pace_seen_in_the_arc(&self) -> f64 {
        1.0
    }
    /// After its step, before it looks ahead. `covered` is the ground the step took it over, nothing for one held where it
    /// stands.
    fn after_the_step(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _covered: Vec2,
    ) {
    }
    /// It looks ahead from a new tile; and nothing was found there.
    fn on_a_new_look(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>, _at: Cell) {}
    fn on_a_clear_road(&mut self) {}
    /// Whether somebody who keeps their place stands on the road before it.
    fn is_blocked_by_a_figure(&self, _lane: &LaneNow, _moves: &Moves) -> bool {
        false
    }
    /// What it does where it cannot go on: turns, turns round, goes round.
    fn divert(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64);
    fn has_nowhere_to_turn(&self) -> bool {
        false
    }
    fn on_turned_round(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>);
    /// The body is on its lane's line again.
    fn forget_the_detour(&mut self) {}
    /// How many steps like the last one it may take unasked while nobody sees it, and how many of those need nothing of
    /// it. The body cuts the first number to the ground it knows and to the figures of the events on its way
    /// (`Body::lay_a_plan`), so what is said here is what the kind alone knows: 0 where anything of its own runs down or
    /// waits, else as many as may be. A walker far off goes on by that (`ports::CrowdBody::goes_on_quietly`).
    fn steps_ahead(&mut self, _lane: &LaneNow, _streets: &Streets<'_>) -> u32 {
        0
    }
    fn is_quiet_for(&self, _lane: &LaneNow, _streets: &Streets<'_>) -> u32 {
        0
    }
    fn let_steps_pass(&mut self, _steps: u32) {}

    // ---- what the keeper tells it, before the step
    /// How it goes past her, whose way it may already change: keeping over for her moves where its turn begins, which others
    /// read in the same step. The answer is kept and given back as [`LaneKind::past_her`] until the next.
    fn go_past_her(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &Streets<'_>,
        _her: &HerOnTheStreet,
    ) -> PastHerAnswer {
        PastHerAnswer::NOTHING
    }
    fn be_told_of_her(&mut self, _answer: PastHerAnswer) {}
    fn past_her(&self) -> PastHerAnswer {
        PastHerAnswer::NOTHING
    }
    fn be_told_of_the_people(&mut self, _road: RoadBefore) {}
    /// Whether the junction is free but for people, and whether its light is red.
    fn be_told_of_the_junction(&mut self, _is_free_but_for_people: bool, _is_red: bool) {}
    fn waits_for_people(&self) -> bool {
        false
    }
    /// It has stood its time before the junction ahead already, longer than anybody at the curb has waited. Nothing to a
    /// kind that waits for no turn.
    fn has_stood_its_time_already(&mut self, _body: &dyn LaneBody) {}
    /// Whether it has the turn over the people at the curb, and how long it has stood before the junction.
    fn has_its_turn(&self) -> bool {
        false
    }
    fn has_stood(&self) -> f64 {
        0.0
    }
    /// How far the road before it is free of the events' figures, looked at as far as `reach`, infinite for all of it.
    fn road_before_a_figure(&self, _lane: &LaneNow, _moves: &Moves, _reach: f64) -> f64 {
        f64::INFINITY
    }
    /// Whether it sounds its horn for her at `her`, on its way within this many seconds.
    fn sounds_its_horn_at(&mut self, _body: &dyn LaneBody, _her: Vec2, _seconds: f64) -> bool {
        false
    }
    /// It keeps out of the way of somebody at `at` who goes `going`; and it was pushed and goes on `away` for so long.
    fn make_way_for(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _at: Vec2,
        _going: Vec2,
    ) {
    }
    fn step_aside(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _away: Vec2,
        _distance: f64,
        _seconds: f64,
    ) {
    }
    /// It stands in the line of the hut ahead of it, goes in and comes out.
    fn keep_in_the_huts_line(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _delta: f64,
    ) {
    }
    fn is_held_at_a_hut(&self) -> bool {
        false
    }
}
