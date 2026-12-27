//! What she can see ahead and what each thing is to her way.
//!
//! Replaces `src/player/hints/seen_things.gd` and `src/player/hints/seen_thing.gd`.

use crate::{
    Around,
    far_sidewalk::{FarSidewalk, HerPlace, her_place},
    frame::HintFrame,
    her_way::{HerWay, STEP_PX, axis_of},
    nearest_crossing::NearestCrossing,
    way_back::NO_BOX,
};
use base::{TileType, Vec2, floats::ceili, tuning};
use facts::{EventId, WorldMap};
use ports::EventNow;
use rows::{EventDef, seen_case};
use std::rc::Rc;

/// How often it looks, in seconds.
const LOOK_EVERY_SECONDS: f64 = 0.1;
/// How closely her heading lies along the street line she last looked along for that look to hold: a diagonal is no
/// turn yet.
const STILL_FACING_COSINE: f64 = 0.5;
/// How closely a thing lies along her facing to be ahead.
const AHEAD_COSINE: f64 = 0.3;
/// The least her heading leans off the street's line to lead her off to a side.
const A_LEAN: f64 = 0.15;
/// How far over the edge of her sidewalk a body in the road only touches it, in px.
const TOUCHING: f64 = 0.5;

/// **One thing in sight and what it is**: the event, its case, how far from her it stands, the way her way ran at
/// its nearest point when it was sorted and the street across her way there.
#[derive(Clone, Debug)]
pub(crate) struct SeenThing {
    pub id: EventId,
    pub row: Rc<EventDef>,
    pub case: seen_case::Kind,
    pub distance: f64,
    pub way: Vec2,
    pub street: FarSidewalk,
}

impl SeenThing {
    /// The key of what she calls it.
    pub(crate) fn called(&self) -> &'static str {
        self.row.thought().called_as()
    }
}

/// **What is found in her view**, looked at ten times a second, and the one place a thing's case is decided. **A
/// thing is named only while she sees it** whole, ahead of her and on her own side of the street she walks, and not
/// one she is already walking away from. Nothing is offered before her own first step of the walk. A thing spoken
/// for is offered no more that walk.
///
/// It holds the leave to cross as well, which one thought gives and the crosswalk's hint asks about.
#[derive(Clone, Debug)]
pub(crate) struct SeenThings {
    walked: bool,
    last_frame: Option<HintFrame>,
    since_look: f64,
    looked_along: Vec2,
    spent: Vec<EventId>,
    found: Vec<Rc<SeenThing>>,
    /// The thing the last thought to cross spoke for while its leave lasts, and where she stood as it went up.
    leave: Option<(Rc<SeenThing>, Vec2)>,
}

impl Default for SeenThings {
    fn default() -> Self {
        Self {
            walked: false,
            last_frame: None,
            since_look: LOOK_EVERY_SECONDS,
            looked_along: Vec2::ZERO,
            spent: Vec::new(),
            found: Vec::new(),
            leave: None,
        }
    }
}

impl SeenThings {
    /// Starts a walk afresh: nothing seen, nothing spent, no leave.
    pub(crate) fn begin_walk(&mut self) {
        self.walked = false;
        self.last_frame = None;
        self.since_look = LOOK_EVERY_SECONDS;
        self.spent.clear();
        self.found.clear();
        self.leave = None;
    }

    /// Looks at what is in her view, if it is time or she has turned to another street line: what the last look
    /// found was sorted against the way she faced then. The look is made once a step.
    pub(crate) fn look(
        &mut self,
        around: &Around<'_>,
        crossings: &mut NearestCrossing,
        frame: &HintFrame,
    ) {
        if self.last_frame.is_some_and(|last| last.tick == frame.tick) {
            return;
        }
        self.last_frame = Some(*frame);
        if frame.walking {
            self.walked = true;
        }
        self.since_look += frame.delta;
        if self.since_look < LOOK_EVERY_SECONDS
            && frame.heading.dot(self.looked_along) >= STILL_FACING_COSINE
        {
            return;
        }
        self.since_look = 0.0;
        self.looked_along = axis_of(frame.heading);
        self.found.clear();
        if self.walked {
            self.look_at_what_is_in_view(around, crossings, frame);
        }
    }

    fn look_at_what_is_in_view(
        &mut self,
        around: &Around<'_>,
        crossings: &mut NearestCrossing,
        frame: &HintFrame,
    ) {
        let way = her_way(around, frame);
        for event in around.rows_in_sight() {
            if !event.row.thought().raises()
                || !around.sees_plainly(event)
                || !is_ahead(event.body_place, frame)
            {
                continue;
            }
            if let Some(thing) = sort(around, crossings, event, way) {
                self.found.push(Rc::new(thing));
            }
        }
    }

    /// The nearest thing a case names that has not been spent and that she still sees ahead of her on this step.
    pub(crate) fn nearest(&self, around: &Around<'_>) -> Option<Rc<SeenThing>> {
        let mut best: Option<&Rc<SeenThing>> = None;
        for thing in &self.found {
            if self.spent.contains(&thing.id) || !self.is_seen_ahead(around, thing) {
                continue;
            }
            if best.is_none_or(|best| thing.distance < best.distance) {
                best = Some(thing);
            }
        }
        best.map(Rc::clone)
    }

    /// Whether `thing` could still go up as it stands, from under the exclamation mark: she sees it ahead, and the
    /// last look still named it by the same case.
    pub(crate) fn is_still_named(&self, around: &Around<'_>, thing: &SeenThing) -> bool {
        self.found
            .iter()
            .find(|found| found.id == thing.id)
            .is_some_and(|found| found.case == thing.case && self.is_seen_ahead(around, found))
    }

    fn is_seen_ahead(&self, around: &Around<'_>, thing: &SeenThing) -> bool {
        let (Some(event), Some(frame)) = (around.event(thing.id), self.last_frame.as_ref()) else {
            return false;
        };
        around.sees_plainly(event)
            && is_ahead(event.body_place, frame)
            && !is_left_behind(around, event, thing.way, frame)
    }

    /// Marks `thing` as spoken for: it is offered no more this walk.
    pub(crate) fn spend(&mut self, thing: EventId) {
        if !self.spent.contains(&thing) {
            self.spent.push(thing);
        }
    }

    /// Gives `thing` back, as its thought was taken down before she could see it.
    pub(crate) fn give_back(&mut self, thing: EventId) {
        self.spent.retain(|spent| *spent != thing);
    }

    /// Remembers that a thought to cross went up for `thing` with her at `from`.
    pub(crate) fn give_leave(&mut self, thing: Rc<SeenThing>, from: Vec2) {
        self.leave = Some((thing, from));
    }

    /// **Whether she crosses as the last thought to cross told her to**: on the carriageway of the street that thing
    /// stands on, headed for the far sidewalk. The leave is for that one crossing.
    pub(crate) fn sent_her_across(&mut self, around: &Around<'_>, frame: &HintFrame) -> bool {
        self.end_the_leave(around, frame);
        self.leave.as_ref().is_some_and(|(thing, _)| {
            her_place(&thing.street, around.city, frame) == HerPlace::CrossingIt
        })
    }

    /// Drops the leave once she stands on the far sidewalk of its street, or, while she is not on her way over, once
    /// its thing is gone or behind her or she is farther from where its thought went up than a crosswalk is looked
    /// for.
    pub(crate) fn end_the_leave(&mut self, around: &Around<'_>, frame: &HintFrame) {
        let Some((thing, from)) = &self.leave else {
            return;
        };
        let place = her_place(&thing.street, around.city, frame);
        if place == HerPlace::AcrossIt
            || (place == HerPlace::OnHerSide
                && (around
                    .event(thing.id)
                    .is_none_or(|event| is_behind(event, thing.way, frame))
                    || !NearestCrossing::reaches(
                        around.city.world_to_tile(*from),
                        around.city.world_to_tile(frame.position),
                    )))
        {
            self.leave = None;
        }
    }
}

/// Whether `event` is behind her along `way`, the way it was sorted on.
pub(crate) fn is_behind(event: &EventNow, way: Vec2, frame: &HintFrame) -> bool {
    (event.body_place - frame.position).dot(way) < 0.0
}

/// Whether any of the thing is still in her view: what a thought about it that stands is held to.
pub(crate) fn is_in_sight(around: &Around<'_>, id: EventId) -> bool {
    around.event(id).is_some_and(|event| !event.is.inside) && around.is_in_sight(id)
}

/// **Her way**: her own sidewalk straight on as she faces, as far as the tutorial route runs on a walk that has
/// one.
pub(crate) fn her_way(around: &Around<'_>, frame: &HintFrame) -> HerWay {
    let straight = HerWay::straight_on(around.city, frame.position, frame.heading);
    around
        .route
        .map_or(straight, |route| straight.as_far_as_on(route, around.city))
}

/// Whether a thing at `at` is ahead of her. What is round a corner she has not turned is not.
pub(crate) fn is_ahead(at: Vec2, frame: &HintFrame) -> bool {
    let to_it = at - frame.position;
    to_it.length() < 1.0 || to_it.normalized().dot(frame.heading) >= AHEAD_COSINE
}

/// **Whether a district door she may walk through is one she is walking to**: she sees the whole of it, ahead of
/// her, on her own sidewalk of the street she walks.
pub(crate) fn is_a_door_on_her_way(
    around: &Around<'_>,
    door: &EventNow,
    frame: &HintFrame,
) -> bool {
    let at = door.body_place;
    if !around.sees_plainly(door) || !is_ahead(at, frame) {
        return false;
    }
    let way = her_way(around, frame);
    is_on_her_sidewalk(around, at, way) && !is_left_behind(around, door, way.direction(), frame)
}

/// **Whether her heading leads her away from a thing ahead** on the street she goes down in the direction `along`:
/// followed as far as abreast of it, her heading takes her off her sidewalk over the curb or onto open ground, or,
/// where she is off it already, to the side of the line down the street that the thing is not on. Walls hold her on
/// her sidewalk, and nor does it lead away from a body that lies where she would come to.
pub(crate) fn is_left_behind(
    around: &Around<'_>,
    event: &EventNow,
    along: Vec2,
    frame: &HintFrame,
) -> bool {
    let city = around.city;
    let here = frame.position;
    let forward = frame.heading.dot(along);
    let ahead = (event.body_place - here).dot(along);
    if forward <= 0.0 || ahead <= 0.0 {
        return false;
    }
    let mut aside = frame.heading - along * forward;
    if aside.length() < A_LEAN {
        return false;
    }
    let carried = ahead * aside.length() / forward;
    aside = aside.normalized();
    let mut is_off = !is_a_sidewalk_down(around, here, along);
    if is_off
        && (nearest_of_the_body(around, event, here + along * ahead) - here).dot(aside) > TOUCHING
    {
        return false;
    }
    let mut walked = 0.0;
    while walked < carried {
        let next = (walked + STEP_PX).min(carried);
        if !city.is_walkable(city.world_to_tile(here + aside * next)) {
            break;
        }
        walked = next;
        is_off = is_off || !is_a_sidewalk_down(around, here + aside * walked, along);
    }
    let abreast = here + aside * walked + along * ahead;
    is_off
        && nearest_of_the_body(around, event, abreast).distance_to(abreast)
            >= tuning::PLAYER_BODY_RADIUS
}

/// Whether `at` is on a sidewalk she can follow in the direction `along`: a street's that runs that way, or a
/// junction's corner square.
fn is_a_sidewalk_down(around: &Around<'_>, at: Vec2, along: Vec2) -> bool {
    let city = around.city;
    let tile = city.world_to_tile(at);
    let runs = city.map.street_runs_along(tile);
    city.tile_at(tile) == TileType::Sidewalk
        && (runs == base::Cell::ZERO || along.dot(runs.to_vec2()).abs() > 0.5)
}

/// The point of the event's solid body nearest `point`, on the ground it keeps her off for a parked vehicle; its
/// middle for a thing with none.
fn nearest_of_the_body(around: &Around<'_>, event: &EventNow, point: Vec2) -> Vec2 {
    let at = event.body_place;
    let Some((shape, _)) = &event.solid else {
        return at;
    };
    if shape.is_rect() {
        let ground = event.solid_box.unwrap_or_default();
        return point.clamp(ground.position, ground.end());
    }
    let axis = around
        .events
        .seen(event.id)
        .map_or(event.facing, |seen| seen.axis);
    shape.nearest_to(point, at, axis)
}

/// How far a thing's center stands from her line and still stands on her own sidewalk: half the sidewalk and half a
/// lane's slack.
fn on_her_sidewalk_px(around: &Around<'_>, direction: Vec2) -> f64 {
    let street = around
        .city
        .map
        .lattice()
        .streets(direction.y().abs() > direction.x().abs());
    (street.sidewalk_px() + street.far_lane_px()) * 0.5
}

/// What `event` is against `way`; `None` for a thing no case names.
fn sort(
    around: &Around<'_>,
    crossings: &mut NearestCrossing,
    event: &EventNow,
    way: HerWay,
) -> Option<SeenThing> {
    if !is_on_her_side(around, event, way) {
        return None;
    }
    let at = event.body_place;
    let direction = way.direction();
    let street = FarSidewalk::new(around.city, on_a_sidewalk_by(around, at, way), direction);
    let case = case_of(around, crossings, event, &street);
    if case == seen_case::Kind::None {
        return None;
    }
    Some(SeenThing {
        id: event.id,
        row: Rc::clone(&event.row),
        case,
        distance: event.place.distance_to(way.start()),
        way: direction,
        street,
    })
}

/// The point of `way` whose street a thing at `at` is judged against: the nearest one, or, for a thing in a
/// junction's box, where no sidewalk runs, the first on a sidewalk.
fn on_a_sidewalk_by(around: &Around<'_>, at: Vec2, way: HerWay) -> Vec2 {
    let city = around.city;
    match way.first_sidewalk(city) {
        Some(first) if city.junction_box_at(city.world_to_tile(at)) != NO_BOX => first,
        _ => way.nearest_to(at),
    }
}

/// **Whether the thing stands on her side of the street `way` runs along**: its middle on her own sidewalk, its
/// solid body reaching over that sidewalk wherever its middle is, or its middle on open ground right beside it.
fn is_on_her_side(around: &Around<'_>, event: &EventNow, way: HerWay) -> bool {
    let at = event.body_place;
    if is_on_her_sidewalk(around, at, way) {
        return true;
    }
    let nearest = nearest_of_the_body(around, event, way.nearest_to(at));
    let half = around
        .city
        .map
        .lattice()
        .streets(way.direction().y().abs() > way.direction().x().abs())
        .sidewalk_px()
        * 0.5;
    if way.distance_to(nearest) < half - TOUCHING && is_on_her_sidewalk(around, nearest, way) {
        return true;
    }
    way.covers(at) && is_in_the_open_beside(around, at, way.nearest_to(at))
}

/// Whether `at` stands on ground that is no street's with nothing but such ground, or the sidewalk, between it and
/// the point of her sidewalk abreast of it: no carriageway to cross and no wall.
fn is_in_the_open_beside(around: &Around<'_>, at: Vec2, on_her_sidewalk: Vec2) -> bool {
    let city = around.city;
    if city.is_street(city.world_to_tile(at)) {
        return false;
    }
    let steps = ceili(at.distance_to(on_her_sidewalk) / STEP_PX);
    for i in 0..=steps {
        let share = i as f64 / steps.max(1) as f64;
        let tile = city.world_to_tile(at.lerp(on_her_sidewalk, share));
        if !city.is_walkable(tile) || city.is_carriageway(tile) {
            return false;
        }
    }
    true
}

/// Whether `at` stands on her own sidewalk of the street `way` runs along, as far as the way goes. Her line has to
/// run on down that street as far as abreast of it.
fn is_on_her_sidewalk(around: &Around<'_>, at: Vec2, way: HerWay) -> bool {
    let city = around.city;
    let tile = city.world_to_tile(at);
    if !way.covers(at)
        || (city.tile_at(tile) != TileType::Sidewalk && city.junction_box_at(tile) == NO_BOX)
        || way.distance_to(at) > on_her_sidewalk_px(around, way.direction())
    {
        return false;
    }
    let along = way.direction();
    let abreast = way.start() + along * (at - way.start()).dot(along);
    if !city.is_street(city.world_to_tile(abreast)) {
        return false;
    }
    let runs = city.map.street_runs_along(tile);
    runs == base::Cell::ZERO || runs == way.street_runs()
}

/// The case of a thing on her own side of `street` whose row raises a thought: none where its noise does not reach
/// her way, *cross* where its row says crossing is an answer and the crossing answers, *keep away* otherwise.
fn case_of(
    around: &Around<'_>,
    crossings: &mut NearestCrossing,
    event: &EventNow,
    street: &FarSidewalk,
) -> seen_case::Kind {
    let lane = street.farthest_lane_abreast_of(event.body_place);
    if around.events.loudest_at(event.id, lane) <= tuning::EXCITEMENT_DECAY_WALKING {
        return seen_case::Kind::None;
    }
    if event.row.thought().may_be_crossed_for()
        && crossing_answers(around, crossings, event, street)
    {
        return seen_case::Kind::Cross;
    }
    seen_case::Kind::KeepAway
}

/// Whether crossing the street is the answer: a walk past on the far sidewalk raises her meter no higher than it
/// began, that sidewalk is open abreast of the noise, and a crosswalk is near.
fn crossing_answers(
    around: &Around<'_>,
    crossings: &mut NearestCrossing,
    event: &EventNow,
    street: &FarSidewalk,
) -> bool {
    if !street.has_a_far_side() {
        return false;
    }
    let along = street.along_of(event.body_place);
    let lane = street.farthest_far_lane_from(event.body_place);
    let heard = event.row.heard_within();
    let from = (along - heard).max(0.0);
    let to = (along + heard).max(tuning::TILE_SIZE as f64);
    if street.pass_net_beside(around, event.id, lane, from, to) > 0.0 {
        return false;
    }
    street.is_a_way_across(around, crossings, from, to)
}

/// **Whether crossing is still the answer to `thing`, sorted *cross***: the three facts that made it *cross*, asked
/// again of the street it was sorted on, abreast of where the thing stands now. Her heading is never asked.
pub(crate) fn is_still_to_cross_for(
    around: &Around<'_>,
    crossings: &mut NearestCrossing,
    thing: &SeenThing,
) -> bool {
    let Some(event) = around.event(thing.id) else {
        return false;
    };
    let street = &thing.street;
    let at = event.body_place;
    if street.stands_across(at)
        || !(street.is_on_her_side(at)
            || is_in_the_open_beside(around, at, street.farthest_lane_abreast_of(at)))
    {
        return false;
    }
    if around
        .events
        .loudest_at(event.id, street.farthest_lane_abreast_of(at))
        <= tuning::EXCITEMENT_DECAY_WALKING
    {
        return false;
    }
    crossing_answers(around, crossings, event, street)
}

#[cfg(test)]
mod tests;
