//! One event of a day as it was decided: the row, the place, and what the draw said of it.
//!
//! Replaces `src/events/model/event_plan.gd`.

use std::cell::OnceCell;

use base::floats::{ceili, clampf, maxf, minf};
use base::polygons::closest_on_segment;

use crate::below::*;

/// How far apart the points of a beat are at which it is asked how loud it is.
const BEAT_SAMPLE_STEP: f64 = 16.0;

/// What the manager needs to spawn one instance. An `AHEAD_OF_PLAYER` plan has no position: the day decides that
/// one more cat is owed and the director decides where, later, out of where the player turns out to walk.
/// `is_placed()` is the question everything that reasons about geometry has to ask first.
#[derive(Clone, Debug)]
pub struct EventPlan {
    row: Rc<EventDef>,
    /// The row the plan was made with, as its maker handed it: what `row` is fitted from when the plan's place moves
    /// (`move_to()`). None for a plan of something that stands already, whose row is never fitted again.
    declared: Option<Rc<EventDef>>,
    position: Vec2,
    path: Vec<Vec2>,
    /// Which way it is drawn facing, for a stationary event whose siting decided that.
    facing: Vec2,
    /// The ground its body keeps her off (`shut_ground()`) and the ground it covers (`body_ground()`), none until
    /// asked where it stands now. All three follow from the row, the place, the route and the facing, and are asked of
    /// many plans in every step, so they are worked out once and forgotten with a change of those.
    shut_ground: OnceCell<ShutGround>,
    body_ground: OnceCell<ShutGround>,
    /// Where its body stands (`body_at()`).
    body_stands_at: OnceCell<Vec2>,
    /// The shared boom state a `checkpoint_gate` plan's instance draws raised or lowered from — `GateState`, built
    /// once per street door and carried here by `RegionPlanner._add_door_bodies`.
    gate_state: Option<GateId>,
    /// `MastSites.Site.id` for a mast's own plan (its ordinary broadcast and, on `DawnMasts.CURFEW_ANNOUNCE_DAY`,
    /// its curfew announcement too), `""` for everything else — the question `EventManager.silence_mast()` and the
    /// broadcast clock's own sync ask before touching a plan.
    mast_id: String,
    /// Dawn silenced it: a mast silenced on an earlier day, or an announcement of one.
    silent_from_dawn: bool,
    /// Counts the changes of its place or its body (`version()`).
    version: i64,
    /// A plan that comes again (`repeats()`): seconds from one of its instances coming to the next
    /// (`EventDef.comes_again_every()`, the row's unless a placement gives this plan its own, as each of the
    /// building's vents has its own period).
    repeat_every: f64,
    /// Seconds from the start of the walk to its first instance coming (`come_first_in()`), so plans that come
    /// again on clocks of their own start out of step.
    first_comes_in: f64,
    /// Whether this plan's instance is put where she stands each time it comes, rather than at `placed_at()` — the
    /// explosion outside, whose charge stands where she is wherever in the building she has got to.
    at_her: bool,
    /// The age each of its instances arrives at: 0 for one that comes and gives its notice, the row's
    /// `telegraphs_for()` for one whose notice is already over when it comes (the explosion outside: what the
    /// windows say is that it has already happened).
    arrives_aged: f64,
    /// Whether its row is set off by a place (`EventDef.is_set_off_by_a_place()`), read once: every reading of the
    /// streaming's distance asks it.
    set_off_by_a_place: bool,
    /// The ground whose every crossing onto sends a fresh one (`come_whenever_she_steps_on()`), empty for a plan
    /// set off by how near she comes to where it starts, or by no place at all.
    stepped_on: Rect,
    /// Whether its row ends the day and does not pursue (`EventDef.ends_the_day()`, `EventDef.pursues()`), read
    /// once: the walk asks `keeps_its_field_clear()` of every plan it holds each time it sends a row ahead of her,
    /// and what is left of the question is the role, which a judge gives later.
    lethal_and_standing: bool,
    /// True for something the *run* left here rather than something today rolled — a burnt-out shell, a barricade.
    permanent: bool,
    /// What the day placed this for, against today's corridor.
    role: BlockerRole,
    /// Whether this body is a region door's (`is_door()`).
    is_door: bool,
    /// Whether this body is the region wall's own (`is_in_the_wall()`).
    in_the_wall: bool,
    /// Whether this body is one of the day's seals (`is_a_fixed_part()`).
    is_a_seal: bool,
    /// The ground none of its instances comes on while she is on it, and how long after she has left it a first one
    /// that fell due there comes (`stay_off()`).
    stays_off: Rect,
    comes_after_it: f64,
}

impl EventPlan {
    /// Goes up when a reading of the route lines past the plan no longer holds: it stands somewhere else, or it became a
    /// door's or a mast's. Whoever keeps such a reading keeps this beside it and reads again when it differs. Turning
    /// the plan (`face()`) does not raise it, as in the old game. The old `line_version()`.
    pub fn version(&self) -> i64 {
        self.version
    }

    /// Dawn's silence: the day begins with it silent (`PlanToday::of()`). What silences it while she walks is
    /// `PlanToday::silence()`.
    pub fn silence_from_dawn(&mut self) {
        self.silent_from_dawn = true;
    }

    pub fn is_silent_from_dawn(&self) -> bool {
        self.silent_from_dawn
    }

    /// How far past a group's spread its animals' pictures reach, in px: a squirrel sitting up is under thirty px
    /// tall and wide, so half of that and some air. What a flock's ground is asked with (`flock_ground()`).
    pub const AMBIENT_ROOM: f64 = 16.0;

    /// The old default of `route`: `PackedVector2Array()`.
    pub fn new(definition: &Rc<EventDef>, at: Vec2, route: &[Vec2]) -> Self {
        Self {
            row: definition.on_the_street_at(at),
            declared: Some(Rc::clone(definition)),
            path: route.to_vec(),
            repeat_every: definition.comes_again_every(),
            set_off_by_a_place: definition.is_set_off_by_a_place(),
            lethal_and_standing: definition.ends_the_day() && !definition.pursues(),
            ..Self::blank(definition, at)
        }
    }

    /// The plan of something that stands at `at` facing `facing` with none of its own: `row` as its event holds it,
    /// fitted to no street and no vehicle anew, so that the ground is the one that event stands on
    /// (`EventSpawner.use_row_listener()`).
    pub fn as_it_stands(row: &Rc<EventDef>, at: Vec2, facing: Vec2) -> Self {
        Self {
            facing,
            ..Self::blank(row, at)
        }
    }

    /// Whether this plan's instance comes again once it is done (`comes_again_every()`, or on her next step onto
    /// its ground, `comes_whenever_she_steps_on_it()`).
    pub fn repeats(&self) -> bool {
        self.repeat_every > 0.0 || self.comes_whenever_she_steps_on_it()
    }

    /// Makes a plan a place sets off come each time she steps onto `ground` (world space), from its start, rather
    /// than once she is near where it starts: the masked man, whom the door she takes to the middle of his stairs
    /// sends down from the top of them. The ground may be anywhere on the map, in another part of the building
    /// included.
    pub fn come_whenever_she_steps_on(&mut self, ground: Rect) {
        self.stepped_on = ground;
    }

    /// Whether each step of hers onto a piece of ground sends a fresh one (`come_whenever_she_steps_on()`).
    pub fn comes_whenever_she_steps_on_it(&self) -> bool {
        self.stepped_on.has_area()
    }

    /// Whether going from `was` to `now` is a step onto the ground that sends it: onto it from off it.
    pub fn is_stepped_onto(&self, was: Vec2, now: Vec2) -> bool {
        self.stepped_on.has_point(now) && !self.stepped_on.has_point(was)
    }

    /// False for an event the day has planned but not sited.
    pub fn is_placed(&self) -> bool {
        self.position != Vec2::INF
    }

    /// The id of the row this plan places (`EventDef.id()`).
    pub fn row_id(&self) -> String {
        self.row.id().to_string()
    }

    /// Whether `other` places the same row as this plan.
    pub fn is_the_same_row_as(&self, other: &EventPlan) -> bool {
        self.row.id() == other.row.id()
    }

    /// Where the day placed this plan, `Vector2.INF` while it is unsited (`is_placed()`). Its instance may have
    /// moved since: `where_it_stands_now()` answers where it is.
    pub fn placed_at(&self) -> Vec2 {
        self.position
    }

    /// Where its body stands, as far as the lattice says: `BodyStance.stands_without_a_map()` of where it was
    /// placed. Every reading of its geometry here asks it, and so do the day's disc readings of a body
    /// (`RouteSidewalkRule`, `RouteGroundRule`, `DoorClearanceRule`, `EventScheduler.blocked_by()`, the roadblock
    /// phase, the day-13 swap), so a roadblock's band is read where it is drawn and solid, leaving the far sidewalk
    /// whole.
    pub fn body_at(&self) -> Vec2 {
        *self
            .body_stands_at
            .get_or_init(|| BodyStance::stands_without_a_map(&self.row, self.position))
    }

    /// Whether this body is one of a region door's: a `checkpoint_hut` or the `checkpoint_gate` at a street door's
    /// mouth.
    pub fn is_door(&self) -> bool {
        self.is_door
    }

    /// Makes this body a region door's. Called by `RegionPlanner._add_door_bodies()` as it makes each one, and by
    /// nothing else.
    pub fn stand_as_a_door(&mut self) {
        self.is_door = true;
        self.version += 1;
    }

    /// Whether this body is the region wall's own: the hard seal `RegionPlanner` stands across a wall street or an
    /// alley mouth. Structure the boundary is made of, so day 13's task never takes one in place of a roadblock the
    /// day placed, nor replaces one (`ResistanceDirector. _place_the_roadblock_near()`).
    pub fn is_in_the_wall(&self) -> bool {
        self.in_the_wall
    }

    /// Makes this body the region wall's. Called for each of the day's region plan's wall bodies as the dawn is
    /// handed them (the dawn's `Standing`, for `DayPlanner._plan_a_day()`), by `SceneRecipeRuntime` for each of a
    /// recipe's barriers, which stand in the wall a recipe selects, and by nothing else.
    pub fn stand_in_the_wall(&mut self) {
        self.in_the_wall = true;
    }

    /// Whether this plan is one of the city's fixed parts rather than one of the day's events: the region wall's
    /// body (`is_in_the_wall()`), a door's (`is_door()`), a seal (`stand_as_a_seal()`), a loudspeaker mast
    /// (`mast_id()`) or an ambient row (a playground).
    pub fn is_a_fixed_part(&self) -> bool {
        self.is_door
            || self.in_the_wall
            || self.is_a_seal
            || !self.mast_id.is_empty()
            || self.row.is_ambient()
    }

    /// Makes this body one of the day's seals. Called for each seal as the dawn is handed it (the dawn's `Standing`,
    /// for `DayPlanner`), and by nothing else.
    pub fn stand_as_a_seal(&mut self) {
        self.is_a_seal = true;
    }

    /// Whether this plan stands at one point rather than moving along a route (`walks()`).
    pub fn stands_still(&self) -> bool {
        self.path.len() < 2
    }

    /// The ground a flock of this plan stands on, a world rect round its middle: the flock's spread and `room` for
    /// its animals' own pictures. An empty rect for a plan that is no flock.
    pub fn flock_ground(&self, room: f64) -> Rect {
        if self.row.flock().count() <= 1 {
            return Rect::default();
        }
        Rect::at(self.position, Vec2::ZERO).grow(self.row.flock().spread() + room)
    }

    /// The row this plan places: what its pictures are, asked of her view before day 13's task takes its section
    /// (`ResistanceDirector._place_the_roadblock_near()`), and whether it spans the street
    /// (`DayLocations.assign()`).
    pub fn row(&self) -> &Rc<EventDef> {
        &self.row
    }

    /// The route its body walks: a mover's beat or its run, empty for one that stands.
    pub fn walks(&self) -> &[Vec2] {
        &self.path
    }

    /// Stands the plan where `sited` was judged: takes its place, its route, its facing and its role. What her
    /// walk's siting tells a beat once a location takes it. For a plan the walk already holds, the streaming is
    /// told of the move (`EventStreaming.move_the_body()`), or its pick of the plans near her still has it where it
    /// stood (`PlansWithinReach`).
    pub fn stand_where(&mut self, sited: &EventPlan) {
        self.move_to(sited.position);
        self.path.clone_from(&sited.path);
        self.facing = sited.facing;
        self.role = sited.role;
    }

    /// Records where a plan that comes where she stands last came (`come_where_she_stands()`): the explosion
    /// outside's charge, which `EventStreaming` brings back on her spot each time.
    pub fn came_at(&mut self, at: Vec2) {
        self.move_to(at);
    }

    /// Turns the plan to face `direction`: a crew faces the wall it pastes, the plan builder backs a lorry in and
    /// heads a parked van along its street, the region planner sets a door body's axis.
    pub fn face(&mut self, direction: Vec2) {
        self.facing = direction;
        self.forget_its_ground();
    }

    /// Gives it the role a judge decided (`StreetInvalidation.room()`), which is where it went.
    pub fn give_role(&mut self, given: BlockerRole) {
        self.role = given;
    }

    /// The role the day placed this for (`give_role()`; `GameEnums.BlockerRole.NONE` until one is given): the
    /// telemetry map colours a plan by it, `keeps_its_field_clear()` asks it, and `owed_to_her_walk()` copies it
    /// onto the plan it makes.
    pub fn role(&self) -> BlockerRole {
        self.role
    }

    /// Whether this event keeps any ground clear of it (`clearance()` above zero for a figure of any width): it has
    /// a body that stands in the way or it ends the day. The row's own answer, so it is the same for the plan's
    /// life.
    pub fn keeps_ground_clear_of_it(&self) -> bool {
        self.row.obstructs_within() > 0.0 || self.row.ends_the_day()
    }

    /// How far from this event a point has to be to stand clear of it, for a figure `her_reach` across: its body
    /// and her whole shape, the field it carries where it carries one (a car crash's, there to stop her walking
    /// past it), and a hard fail's catch, measured to her centre as the park cordon tests her centre (a body stops
    /// her shape, a catch does not); 0 for an event that neither stands in the way nor ends the day.
    pub fn clearance(&self, her_reach: f64) -> f64 {
        if !self.keeps_ground_clear_of_it() {
            return 0.0;
        }
        let mut reach = self.row.obstructs_within() + her_reach;
        if self.row.has_a_field() {
            reach = maxf(reach, self.row.field_reach());
        }
        if self.row.ends_the_day() {
            reach = maxf(reach, self.row.lethal_reach());
        }
        reach
    }

    /// Whether this event's field touches `rect` at all: grown by `field_reach()` rather than `outer radius` alone,
    /// so a segment's own `half_length` is not dropped from the streaming question the way it would be from a
    /// disc's.
    pub fn reaches(&self, rect: Rect) -> bool {
        self.has_a_point_in(rect.grow(self.row.field_reach()))
    }

    /// Whether this event spoils the calm `ground` (world space): placed, and its field reaching it. The one
    /// statement of the spoil rule; `DayEvents` asks it once per row and calm area. An `AMBIENT` row does not
    /// spoil. A playground is a permanent feature of the map, not something that went wrong today: it makes a park
    /// *contested*, which is the point, and it leaves the far side of the block calm.
    pub fn spoils(&self, ground: Rect) -> bool {
        !self.row.is_ambient() && self.is_placed() && !self.permanent && self.reaches(ground)
    }

    /// Whether this event blocks the way: placed, not a region door's body (`is_door()`), and either a body she
    /// cannot pass (`obstructs_within()`) or a catch that shuts ground (`catch_shuts_within()`). A firefight in
    /// progress is not something she walks through to reach the park behind it; a door is a crossing she walks
    /// through. What the day's reach (`DayReach`) stands as discs (`blocking_radius()`).
    pub fn obstructs(&self) -> bool {
        self.is_placed() && !self.is_door && self.blocking_radius() > 0.0
    }

    /// The disc this event blocks the way with: the wider of its body and the ground its catch shuts where it holds
    /// its place (`EventDef.catch_shuts_within()`).
    pub fn blocking_radius(&self) -> f64 {
        maxf(self.row.obstructs_within(), self.row.catch_shuts_within())
    }

    /// The ground it keeps her off where it stands, what every rule that reads a body asks how far a point is from
    /// (`ShutGround`): the rectangle a parked vehicle is solid on, a burnt-out car's own in a row that closes a
    /// street (`shuts_a_rectangle()`), and for every other body the disc it blocks the way with
    /// (`blocking_radius()`) where its body stands (`body_at()`). Nothing for a plan with no place or no body.
    pub fn shut_ground(&self) -> &ShutGround {
        self.shut_ground.get_or_init(|| {
            if !self.is_placed() {
                ShutGround::nothing()
            } else if self.stands_on_its_ground() {
                ShutGround::rect(self.stance().parked_ground())
            } else if self.shuts_a_rectangle() {
                self.body_ground().clone()
            } else {
                ShutGround::disc(self.body_at(), self.blocking_radius())
            }
        })
    }

    /// The ground its body covers where it stands (`BodyStance.ground_it_covers()`), in the pieces it is solid in:
    /// nothing for a plan with no place, for a row with no body and for one that walks.
    pub fn body_ground(&self) -> &ShutGround {
        self.body_ground.get_or_init(|| {
            if self.is_placed() && self.stands_still() {
                self.stance().ground_it_covers()
            } else {
                ShutGround::nothing()
            }
        })
    }

    /// The ground it is seen to stand on while it stands still: its body's (`body_ground()`), or for a row with no
    /// body the ground its shadow falls from (`ground_shape()`), as wide as its flock spreads where it is one.
    /// Nothing for a plan with no place, for one whose row walks or runs and for a row with no picture.
    pub fn standing_ground(&self) -> ShutGround {
        let seen = match self.ground_shape() {
            Some(shape) if !self.row.has_a_body() && self.is_placed() && !self.row.moves() => shape,
            Some(_) | None => return self.body_ground().clone(),
        };
        ShutGround::disc(self.body_at(), seen.reach() + self.row.flock().spread())
    }

    /// Whether this plan and `other` would stand in each other, one of them a parked vehicle, which is longer than
    /// the spacing the day keeps between two middles (`EventScheduler.EVENT_SPACING_ANY`): the ground of the two
    /// bodies overlaps (`body_ground()`), or a vehicle keeps her off where the other's middle stands or its walk
    /// sets out, or that walk turns or ends in it.
    pub fn shares_ground_with(&self, other: &EventPlan) -> bool {
        (self.stands_on_its_ground() || other.stands_on_its_ground())
            && (self.body_ground().overlaps(other.body_ground())
                || self.keeps_off(other)
                || other.keeps_off(self))
    }

    /// Whether it is a parked vehicle or fills its sidewalk, which keeps her off a rectangle and no disc
    /// (`shut_ground()`).
    pub fn stands_on_its_ground(&self) -> bool {
        self.row.body().stands_on_its_ground()
    }

    /// Whether the ground it shuts is a rectangle and no disc: a parked vehicle's, and a burnt-out car's, which
    /// lies in a row of them from house to house whose circles would leave a hole between two.
    pub fn shuts_a_rectangle(&self) -> bool {
        self.stands_on_its_ground() || self.row.body().is_one_of_a_row()
    }

    /// Whether she cannot stand at `at` for its body, or for the route it walks.
    pub fn keeps_her_off(&self, at: Vec2) -> bool {
        if self.shuts_a_rectangle() {
            return self.shut_ground().is_within(at, tuning::PLAYER_BODY_RADIUS);
        }
        self.distance_from(at) < self.blocking_radius() + tuning::PLAYER_BODY_RADIUS
    }

    /// How far round where it holds its place its catch shuts the ground (`EventDef.catch_shuts_within()`): what
    /// the walk ground holds her off for.
    pub fn catch_shuts_within(&self) -> f64 {
        self.row.catch_shuts_within()
    }

    /// The box round everything `distance_from()` and `gap_to()` measure from and the ground its body covers: its
    /// route's points, or the one place it stands with its body (`body_ground()`), and the rectangle it keeps her
    /// off (`shut_ground()`) where it is solid on one.
    pub fn bounds(&self) -> Rect {
        let around = box_round(&self.ends());
        let ground = if self.stands_on_its_ground() {
            self.shut_ground()
        } else {
            self.body_ground()
        };
        if ground.is_empty() {
            around
        } else {
            around.merge(ground.bounds(0.0))
        }
    }

    /// Whether its body goes over `ground` on the route it walks, or sets out on it; for one that stands, whether
    /// the place it was put at lies there. As wide as the ground its shadow falls from. Asked of a body of the
    /// city's own that is to stand on nobody's way (`TakenGround.lets_a_body_stand()`): a beat is walked as it was
    /// drawn, and goes round nothing.
    pub fn goes_over(&self, ground: Rect) -> bool {
        if !self.is_placed() {
            return false;
        }
        let shadow = self.ground_shape().map_or(0.0, |shape| shape.reach());
        let asked = ground.grow(maxf(self.solid_reach(), shadow));
        let ends = self.ends();
        (0..ends.len()).any(|i| {
            let leg = Rect::at(ends[i], Vec2::ZERO).expand(ends[i.saturating_sub(1)]);
            leg.grow(0.5).intersects(asked)
        })
    }

    /// Distance from a point to the nearest part of this event — the point it stands at, or the nearest point of
    /// the route it will travel. A fire engine two streets away that is going to come down *this* one has to be in
    /// the world before it sets off, or its whole telegraph is spent somewhere nobody could see it.
    pub fn distance_from(&self, at: Vec2) -> f64 {
        if !self.is_placed() {
            return f64::INFINITY;
        }
        if self.path.len() < 2 {
            return self.body_at().distance_to(at);
        }
        self.path.windows(2).fold(f64::INFINITY, |best, leg| {
            minf(best, at.distance_to(closest_on_segment(at, leg[0], leg[1])))
        })
    }

    /// The closest endpoint-to-route distance between two events. Two routes are measured from both sides so either
    /// route's closest endpoint can decide the gap. Crossing interiors are not detected; the answer is the nearest
    /// waypoint-to-route distance.
    pub fn gap_to(&self, other: &EventPlan) -> f64 {
        if self.path.len() < 2 {
            return other.distance_from(self.body_at());
        }
        if other.path.len() < 2 {
            return self.distance_from(other.body_at());
        }
        let from_here = self.path.iter().fold(f64::INFINITY, |gap, &point| {
            minf(gap, other.distance_from(point))
        });
        other.path.iter().fold(from_here, |gap, &point| {
            minf(gap, self.distance_from(point))
        })
    }

    /// Whether a row is one the zero-cost line has to get past, stated once here
    /// and read by every rule in this section. A line along a route is a walk from the doorstep to the calm that
    /// never enters a placed row's reach.
    pub fn counts_against_the_line(&self) -> bool {
        self.is_placed()
            && !self.is_door
            && self.mast_id.is_empty()
            && !self.row.is_a_mast()
            && self.row.has_a_line_to_avoid()
    }

    /// Whether a row denies a point, under the beat-opening reading. A pacing row denies only the ground its beat
    /// never leaves free — *"time pass, don't route around them"* — so a point it is ever more than its reach away
    /// from can be walked past by waiting.
    pub fn denies(&self, at: Vec2, reach: f64) -> bool {
        if self.walks_a_beat() {
            return self
                .path
                .iter()
                .all(|&point| at.distance_to(point) <= reach);
        }
        at.distance_to(self.body_at()) <= reach
            || self.stands_on_its_ground() && self.shut_ground().is_within(at, 0.0)
    }

    /// Whether this plan walks a beat: its row paces (`RouteSpec.paces_a_beat()`) and a beat is laid, so what it
    /// denies is the ground the beat never leaves free (`denies()`), and the street it paces is one the line rule
    /// lets her pass him on by its far sidewalk (`RouteLineRule`).
    pub fn walks_a_beat(&self) -> bool {
        self.row.paces_a_beat() && self.path.len() >= 2
    }

    /// Whether a row's own reach gets anywhere near a rect at all — the cheap filter before the tile work. Grown by
    /// the line reading's plain disc rather than `field_reach()`, and asked of every corner of a beat as well as of
    /// where the row stands, since a pacing row's denied ground is inside each of those discs.
    pub fn reach_touches(&self, rect: Rect, reach: f64) -> bool {
        self.has_a_point_in(rect.grow(reach))
            || self.stands_on_its_ground()
                && self
                    .shut_ground()
                    .bounds(tuning::PLAYER_BODY_RADIUS)
                    .touches(rect)
    }

    /// Whether it is loud anywhere on `ground` (a world rect): where its body stands (`body_at()`), or a point of
    /// the beat it paces, is within `EventDef.loud_within()` of the rect, the distance measured to the rect itself,
    /// so a row diagonal from a corner is measured to the corner (`reach_touches()` grows the rect square and would
    /// refuse it up to 41% further out than it is heard). False for a row that is never loud.
    pub fn is_loud_on(&self, ground: Rect) -> bool {
        let reach = self.row.loud_within();
        if reach <= 0.0 {
            return false;
        }
        is_within(self.body_at(), ground, reach)
            || self.path.windows(2).any(|leg| {
                let steps = ceili(leg[0].distance_to(leg[1]) / BEAT_SAMPLE_STEP);
                (0..=steps).any(|step| {
                    let share = step as f64 / steps.max(1) as f64;
                    is_within(leg[0].lerp(leg[1], share), ground, reach)
                })
            })
    }

    /// A box every rect `reach_touches()` answers true for meets: the box round where it stands and each corner of
    /// its route, grown by `reach` and a pixel (the edge a point on it counts or does not count by). A rect that
    /// does not meet it is not touched, so a caller with many rects asks `reach_touches()` of only the rects that
    /// do (`RectBuckets`), and the answers are the ones asking every rect gives.
    pub fn reach_box(&self, reach: f64) -> Rect {
        let around = self
            .path
            .iter()
            .fold(Rect::at(self.body_at(), Vec2::ZERO), |around, &point| {
                around.expand(point)
            })
            .grow(reach + 1.0);
        if self.stands_on_its_ground() {
            around.merge(self.shut_ground().bounds(tuning::PLAYER_BODY_RADIUS + 1.0))
        } else {
            around
        }
    }

    /// Whether the clearance rule is about this placement: a lethal event with nothing else inside its whole field
    /// — `EventDef.field_reach()`, not `outer radius` alone, since a segment's field reaches `half_length` further
    /// along its own spine than a disc's would. The rule is now stated over the ground she is being guided along,
    /// and off it there is an exemption, which was the player's own call when the two collided.
    pub fn keeps_its_field_clear(&self) -> bool {
        self.lethal_and_standing && self.role != BlockerRole::Wall
    }

    /// Whether its body holds a walker at its door (`EventDef.detains_her()`): the door bodies the crowd's walkers
    /// are held at (`Crowd`).
    pub fn detains_her(&self) -> bool {
        self.row.detains_her()
    }

    /// How far round where it stands its body stops her (`EventDef.obstructs_within()`), or 0: the discs a siting
    /// reads off the wall and the doors (`DayStreets.siting_region()`).
    pub fn obstructs_within(&self) -> f64 {
        self.row.obstructs_within()
    }

    /// Whether walking into its reach ends her day (`EventDef.ends_the_day()`).
    pub fn ends_the_day(&self) -> bool {
        self.row.ends_the_day()
    }

    /// Whether it is a door's boom, solid only while lowered (`EventDef.is_a_boom()`): the door's line runs through
    /// it.
    pub fn is_a_boom(&self) -> bool {
        self.row.is_a_boom()
    }

    /// Whether it is a door's hut, armed again once she has walked away (`EventDef.detains_again()`): a gatehouse
    /// of its door.
    pub fn detains_again(&self) -> bool {
        self.row.detains_again()
    }

    /// Which way it is drawn facing, as its siting decided: along its street for a parked vehicle, with the traffic
    /// beside it, and for a door's bodies, so a door's line is read off them.
    pub fn faces(&self) -> Vec2 {
        self.facing
    }

    /// Whether its body is one the map records for the whole day (`EventDef.stands_as_a_fixed_body()`): standing,
    /// solid, and no door's.
    pub fn stands_as_a_fixed_body(&self) -> bool {
        self.row.stands_as_a_fixed_body()
    }

    /// Its row's ground shape (`EventDef.ground_shape()`), or none for a row with no picture.
    pub fn ground_shape(&self) -> Option<GroundShape> {
        self.row.ground_shape()
    }

    /// How far round its centre its body stops her (`EventDef.solid_reach()`).
    pub fn solid_reach(&self) -> f64 {
        self.row.solid_reach()
    }

    /// Whether its row stands from dawn where its ambient source puts it (`EventDef.is_ambient()`), never
    /// appearing: the dev rig's `--spawn event` passes over it.
    pub fn is_ambient(&self) -> bool {
        self.row.is_ambient()
    }

    /// Whether its row paces a beat (`RouteSpec.paces_a_beat()`), whether or not a beat is laid (`walks_a_beat()`).
    pub fn paces_a_beat(&self) -> bool {
        self.row.paces_a_beat()
    }

    /// Whether its row comes after her (`EventDef.pursues()`), however its chase starts.
    pub fn pursues(&self) -> bool {
        self.row.pursues()
    }

    /// How close she comes before it notices her (`EventDef.notice_within()`), or 0 for a row that does not wait
    /// for her.
    pub fn notice_within(&self) -> f64 {
        self.row.notice_within()
    }

    /// How far from its centre its row is heard (`EventDef.heard_within()`): its field's outer edge as a disc, the
    /// distance the dev rig stands her off it by.
    pub fn heard_within(&self) -> f64 {
        self.row.heard_within()
    }

    /// How far from its centre her own centre has to come for a hold of its to begin
    /// (`EventDef.detain_distance()`): a door's hut takes her in from there.
    pub fn detain_distance(&self) -> f64 {
        self.row.detain_distance()
    }

    /// How long its row's telegraph lasts, in seconds (`EventDef.telegraphs_for()`).
    pub fn telegraphs_for(&self) -> f64 {
        self.row.telegraphs_for()
    }

    /// Makes it a loudspeaker mast's own plan, known by `id` (`mast_id()`): what the day's task, its red arrow and
    /// the blackout find a mast by. A scene recipe's runtime calls it for each mast it stands.
    pub fn stand_as_a_mast(&mut self, id: &str) {
        self.mast_id = id.to_string();
        self.version += 1;
    }

    /// The id of the mast this is the plan of (`stand_as_a_mast()`), `""` for every other plan.
    pub fn mast_id(&self) -> &str {
        &self.mast_id
    }

    /// Which `EventDef.SpawnMode` its row is sited in on `day` (`EventDef.spawn_mode_on()`).
    pub fn spawn_mode_on(&self, day: i64) -> SpawnMode {
        self.row.spawn_mode_on(day)
    }

    /// Whether the director sends its row ahead of her on an ordinary day (`EventDef.is_sent_ahead()`).
    pub fn is_sent_ahead(&self) -> bool {
        self.row.is_sent_ahead()
    }

    /// Whether a place sets its row off (`EventDef.is_set_off_by_a_place()`): the masked man.
    pub fn is_set_off_by_a_place(&self) -> bool {
        self.set_off_by_a_place
    }

    /// Whether its row is a one-shot, a set piece a day owes once (`EventDef.is_a_one_shot()`).
    pub fn is_a_one_shot(&self) -> bool {
        self.row.is_a_one_shot()
    }

    /// The id of the row its live event calls in once it is first seen (`EventDef.calls_in()`), or "" for a row
    /// that calls none: the burning building's entering fire engine.
    pub fn calls_in(&self) -> String {
        self.row.calls_in().to_string()
    }

    /// How far round where it stands its field reaches, the stretch a siting keeps clear of the fields of others
    /// (`EventDef.field_reach()`).
    pub fn field_reach(&self) -> f64 {
        self.row.field_reach()
    }

    /// How far round where it stands a route's line is kept clear of it (`EventDef.line_reach()`).
    pub fn line_reach(&self) -> f64 {
        self.row.line_reach()
    }

    /// Whether it takes a whole section of its street when it is placed (`EventDef.spans_the_street()`).
    pub fn spans_the_street(&self) -> bool {
        self.row.spans_the_street()
    }

    /// Whether the dawn hands it to her walk, to be sited on her way with no position
    /// (`EventDef.is_handed_to_her_walk()`).
    pub fn is_handed_to_her_walk(&self) -> bool {
        self.row.is_handed_to_her_walk()
    }

    /// Whether her walk places it rather than the dawn or a unit's draw (`EventDef.is_sited_from_her_walk()`).
    pub fn is_sited_from_her_walk(&self) -> bool {
        self.row.is_sited_from_her_walk()
    }

    /// Whether it is a set piece sited on her way (`EventDef.is_a_set_piece_on_her_way()`).
    pub fn is_a_set_piece_on_her_way(&self) -> bool {
        self.row.is_a_set_piece_on_her_way()
    }

    /// Whether her walk stands it at a building's front (`EventDef.stands_at_a_front()`).
    pub fn stands_at_a_front(&self) -> bool {
        self.row.stands_at_a_front()
    }

    /// Whether its row is a loudspeaker mast (`EventDef.is_a_mast()`).
    pub fn is_a_mast(&self) -> bool {
        self.row.is_a_mast()
    }

    /// Makes it come again `seconds` after each of its instances came, on its own clock (`comes_again_every()`), in
    /// place of its row's: each of the building's vents has its own period.
    pub fn come_again_every(&mut self, seconds: f64) {
        self.repeat_every = seconds;
    }

    /// Seconds from one of its instances coming to the next, on its own clock: its row's
    /// (`EventDef.comes_again_every()`) unless a placement gave it its own (`come_again_every()`). 0 for a plan
    /// that does not come again on a clock.
    pub fn comes_again_every(&self) -> f64 {
        self.repeat_every
    }

    /// Seconds in which nothing of it is there between one of its instances and the next: what its clock leaves
    /// (`comes_again_every()`) when the warning and the time it lasts are over. `INF` for a plan that does not come
    /// again on a clock.
    pub fn rests_for(&self) -> f64 {
        if self.repeat_every <= 0.0 {
            return f64::INFINITY;
        }
        maxf(
            self.repeat_every - self.row.telegraphs_for() - self.row.lasts_for(),
            0.0,
        )
    }

    /// Makes its first instance come `seconds` from the start (`first_comes_in()`), so plans that come again on
    /// clocks of their own start out of step: the building's vents, its explosions.
    pub fn come_first_in(&mut self, seconds: f64) {
        self.first_comes_in = seconds;
    }

    /// Seconds from the start of the walk to its first instance coming (`come_first_in()`), 0 for a plan whose
    /// instance may be in the world at once.
    pub fn first_comes_in(&self) -> f64 {
        self.first_comes_in
    }

    /// Makes each of its instances come where she stands rather than where it was placed
    /// (`comes_where_she_stands()`): the explosion outside, whose charge is wherever in the building she has got
    /// to.
    pub fn come_where_she_stands(&mut self) {
        self.at_her = true;
    }

    /// Whether each of its instances comes where she stands rather than where it was placed
    /// (`come_where_she_stands()`).
    pub fn comes_where_she_stands(&self) -> bool {
        self.at_her
    }

    /// Keeps it off `area` while she is on it (`stays_off()`). Its first instance, falling due there, waits and
    /// comes `seconds` after she has left (`comes_after_it()`), so every walk has one; a later one is left out. The
    /// next comes at its own time either way. The explosion outside, which leaves her alone on the stairs the
    /// masked man chases her down.
    pub fn stay_off(&mut self, area: Rect, seconds: f64) {
        self.stays_off = area;
        self.comes_after_it = seconds;
    }

    /// Whether it does not come with her standing at `at` (`stay_off()`).
    pub fn stays_off(&self, at: Vec2) -> bool {
        self.stays_off.has_point(at)
    }

    /// Seconds after she has left the ground it stays off until a first instance that fell due there comes
    /// (`stay_off()`).
    pub fn comes_after_it(&self) -> f64 {
        self.comes_after_it
    }

    /// Makes each of its instances arrive `seconds` into its life (`arrives_aged()`), its first included: the
    /// explosion outside, whose notice is already over when it comes.
    pub fn arrive_aged(&mut self, seconds: f64) {
        self.arrives_aged = seconds;
    }

    /// The age each of its instances arrives at (`arrive_aged()`): 0 for one that comes and gives its notice.
    pub fn arrives_aged(&self) -> f64 {
        self.arrives_aged
    }

    /// Makes it a feature the run left here, which the day may not tidy away: a scar.
    pub fn make_permanent(&mut self) {
        self.permanent = true;
    }

    /// Makes this the plan of a checkpoint's boom, whose state is the gate numbered `gate`.
    /// Old name: `stand_as_the_boom_of`, which was handed the state itself.
    pub fn stand_as_the_boom_of(&mut self, gate: GateId) {
        self.gate_state = Some(gate);
    }

    /// The gate whose boom this is; none for every other plan.
    pub fn gate(&self) -> Option<GateId> {
        self.gate_state
    }

    /// A plan of `row` at `at` that nothing else was said of.
    fn blank(row: &Rc<EventDef>, at: Vec2) -> Self {
        Self {
            row: Rc::clone(row),
            declared: None,
            position: at,
            path: Vec::new(),
            facing: Vec2::RIGHT,
            shut_ground: OnceCell::new(),
            body_ground: OnceCell::new(),
            body_stands_at: OnceCell::new(),
            gate_state: None,
            mast_id: String::new(),
            silent_from_dawn: false,
            version: 0,
            repeat_every: 0.0,
            first_comes_in: 0.0,
            at_her: false,
            arrives_aged: 0.0,
            set_off_by_a_place: false,
            stepped_on: Rect::default(),
            lethal_and_standing: false,
            permanent: false,
            role: BlockerRole::None,
            is_door: false,
            in_the_wall: false,
            is_a_seal: false,
            stays_off: Rect::default(),
            comes_after_it: 0.0,
        }
    }

    /// Stands it at `at`, its row fitted to the street there.
    fn move_to(&mut self, at: Vec2) {
        self.version += 1;
        self.position = at;
        self.body_stands_at.take();
        self.forget_its_ground();
        if let Some(declared) = &self.declared {
            self.row = declared.on_the_street_at(at);
        }
    }

    fn forget_its_ground(&mut self) {
        self.shut_ground.take();
        self.body_ground.take();
    }

    fn stance(&self) -> BodyStance {
        BodyStance::by_the_lattice(&self.row, self.position, self.facing)
    }

    /// The points its walk sets out from, turns at and ends at; for one with no walk, where its body stands.
    fn ends(&self) -> Vec<Vec2> {
        if self.path.len() >= 2 {
            self.path.clone()
        } else {
            vec![self.body_at()]
        }
    }

    /// Whether its body or a point of its route lies in `area`.
    fn has_a_point_in(&self, area: Rect) -> bool {
        area.has_point(self.body_at()) || self.path.iter().any(|&point| area.has_point(point))
    }

    /// Whether this one, a parked vehicle, keeps her off where `other` stands or sets out, or lies where its walk turns
    /// or ends.
    fn keeps_off(&self, other: &EventPlan) -> bool {
        if !self.stands_on_its_ground() {
            return false;
        }
        let ends = other.ends();
        self.keeps_her_off(ends[0])
            || ends[1..]
                .iter()
                .any(|&end| self.shut_ground().is_within(end, 0.0))
    }
}

/// The box round `points`, of which there is one at least.
fn box_round(points: &[Vec2]) -> Rect {
    points
        .iter()
        .fold(Rect::at(points[0], Vec2::ZERO), |around, &point| {
            around.expand(point)
        })
}

/// Whether `point` is within `reach` of `rect`, measured to the rect itself.
fn is_within(point: Vec2, rect: Rect, reach: f64) -> bool {
    let end = rect.end();
    let nearest = Vec2::new(
        clampf(point.x(), rect.position.x(), end.x()),
        clampf(point.y(), rect.position.y(), end.y()),
    );
    point.distance_to(nearest) <= reach
}

#[cfg(test)]
mod tests;
