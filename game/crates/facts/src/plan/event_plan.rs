//! One event of a day as it was decided: the row, the place, and what the draw said of it.
//!
//! Replaces `src/events/model/event_plan.gd`.

use std::rc::Rc;

use crate::below::*;

/// What the manager needs to spawn one instance. An `AHEAD_OF_PLAYER` plan has no position: the day decides that
/// one more cat is owed and the director decides where, later, out of where the player turns out to walk.
/// `is_placed()` is the question everything that reasons about geometry has to ask first.
#[derive(Clone, Debug)]
pub struct EventPlan {
    row: Rc<EventDef>,
    /// The row the plan was made with, as its maker handed it: what `_def` is fitted from when the plan's place
    /// moves (`_fit_to_its_street()`).
    declared: Rc<EventDef>,
    position: Vec2,
    path: Vec<Vec2>,
    /// Which way it is drawn facing, for a stationary event whose siting decided that.
    facing: Vec2,
    /// The ground its body keeps her off (`shut_ground()`) and the ground it covers (`body_ground()`), none until
    /// asked where it stands now.
    shut_ground: ShutGround,
    body_ground: ShutGround,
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
    /// Goes up whenever what a reading of the plan's ground asks of it changes: where it stands, its route, its facing,
    /// its body, whether it is a door's or a mast's. Whoever keeps such a reading keeps this beside it and reads again
    /// when it differs. The old `line_version()`.
    pub fn version(&self) -> i64 {
        todo!()
    }

    /// Dawn's silence: the day begins with it silent (`PlanToday::of()`). What silences it while she walks is
    /// `PlanToday::silence()`.
    pub fn silence_from_dawn(&mut self) {
        todo!()
    }

    pub fn is_silent_from_dawn(&self) -> bool {
        todo!()
    }

    /// How far past a group's spread its animals' pictures reach, in px: a squirrel sitting up is under thirty px
    /// tall and wide, so half of that and some air. What a flock's ground is asked with (`flock_ground()`).
    pub const AMBIENT_ROOM: f64 = 16.0;

    /// The old default of `route`: `PackedVector2Array()`.
    pub fn new(definition: &Rc<EventDef>, at: Vec2, route: &[Vec2]) -> Self {
        todo!()
    }

    /// The plan of something that stands at `at` facing `facing` with none of its own: `row` as its event holds it,
    /// fitted to no street and no vehicle anew, so that the ground is the one that event stands on
    /// (`EventSpawner.use_row_listener()`).
    pub fn as_it_stands(row: &Rc<EventDef>, at: Vec2, facing: Vec2) -> Self {
        todo!()
    }

    /// Whether this plan's instance comes again once it is done (`comes_again_every()`, or on her next step onto
    /// its ground, `comes_whenever_she_steps_on_it()`).
    pub fn repeats(&self) -> bool {
        todo!()
    }

    /// Makes a plan a place sets off come each time she steps onto `ground` (world space), from its start, rather
    /// than once she is near where it starts: the masked man, whom the door she takes to the middle of his stairs
    /// sends down from the top of them. The ground may be anywhere on the map, in another part of the building
    /// included.
    pub fn come_whenever_she_steps_on(&mut self, ground: Rect) {
        todo!()
    }

    /// Whether each step of hers onto a piece of ground sends a fresh one (`come_whenever_she_steps_on()`).
    pub fn comes_whenever_she_steps_on_it(&self) -> bool {
        todo!()
    }

    /// Whether going from `was` to `now` is a step onto the ground that sends it: onto it from off it.
    pub fn is_stepped_onto(&self, was: Vec2, now: Vec2) -> bool {
        todo!()
    }

    /// False for an event the day has planned but not sited.
    pub fn is_placed(&self) -> bool {
        todo!()
    }

    /// The id of the row this plan places (`EventDef.id()`).
    pub fn row_id(&self) -> String {
        todo!()
    }

    /// Whether `other` places the same row as this plan.
    pub fn is_the_same_row_as(&self, other: &EventPlan) -> bool {
        todo!()
    }

    /// Where the day placed this plan, `Vector2.INF` while it is unsited (`is_placed()`). Its instance may have
    /// moved since: `where_it_stands_now()` answers where it is.
    pub fn placed_at(&self) -> Vec2 {
        todo!()
    }

    /// Where its body stands, as far as the lattice says: `BodyStance.stands_without_a_map()` of where it was
    /// placed. Every reading of its geometry here asks it, and so do the day's disc readings of a body
    /// (`RouteSidewalkRule`, `RouteGroundRule`, `DoorClearanceRule`, `EventScheduler.blocked_by()`, the roadblock
    /// phase, the day-13 swap), so a roadblock's band is read where it is drawn and solid, leaving the far sidewalk
    /// whole.
    pub fn body_at(&self) -> Vec2 {
        todo!()
    }

    /// Whether this body is one of a region door's: a `checkpoint_hut` or the `checkpoint_gate` at a street door's
    /// mouth.
    pub fn is_door(&self) -> bool {
        todo!()
    }

    /// Makes this body a region door's. Called by `RegionPlanner._add_door_bodies()` as it makes each one, and by
    /// nothing else.
    pub fn stand_as_a_door(&mut self) {
        todo!()
    }

    /// Whether this body is the region wall's own: the hard seal `RegionPlanner` stands across a wall street or an
    /// alley mouth. Structure the boundary is made of, so day 13's task never takes one in place of a roadblock the
    /// day placed, nor replaces one (`ResistanceDirector. _place_the_roadblock_near()`).
    pub fn is_in_the_wall(&self) -> bool {
        todo!()
    }

    /// Makes this body the region wall's. Called by `DayPlanner._plan_a_day()` for each of the day's region plan's
    /// wall bodies, by `SceneRecipeRuntime` for each of a recipe's barriers, which stand in the wall a recipe
    /// selects, and by nothing else.
    pub fn stand_in_the_wall(&mut self) {
        todo!()
    }

    /// Whether this plan is one of the city's fixed parts rather than one of the day's events: the region wall's
    /// body (`is_in_the_wall()`), a door's (`is_door()`), a seal (`stand_as_a_seal()`), a loudspeaker mast
    /// (`mast_id()`) or an ambient row (a playground).
    pub fn is_a_fixed_part(&self) -> bool {
        todo!()
    }

    /// Makes this body one of the day's seals. Called by `DayPlanner` for each seal it plans, and by nothing else.
    pub fn stand_as_a_seal(&mut self) {
        todo!()
    }

    /// Whether this plan stands at one point rather than moving along a route (`walks()`).
    pub fn stands_still(&self) -> bool {
        todo!()
    }

    /// The ground a flock of this plan stands on, a world rect round its middle: the flock's spread and `room` for
    /// its animals' own pictures. An empty rect for a plan that is no flock.
    pub fn flock_ground(&self, room: f64) -> Rect {
        todo!()
    }

    /// The row this plan places: what its pictures are, asked of her view before day 13's task takes its section
    /// (`ResistanceDirector._place_the_roadblock_near()`), and whether it spans the street
    /// (`DayLocations.assign()`).
    pub fn row(&self) -> &Rc<EventDef> {
        todo!()
    }

    /// The route its body walks: a mover's beat or its run, empty for one that stands.
    pub fn walks(&self) -> &[Vec2] {
        todo!()
    }

    /// Stands the plan where `sited` was judged: takes its place, its route, its facing and its role. What her
    /// walk's siting tells a beat once a location takes it. For a plan the walk already holds, the streaming is
    /// told of the move (`EventStreaming.move_the_body()`), or its pick of the plans near her still has it where it
    /// stood (`PlansWithinReach`).
    pub fn stand_where(&mut self, sited: &EventPlan) {
        todo!()
    }

    /// Records where a plan that comes where she stands last came (`come_where_she_stands()`): the explosion
    /// outside's charge, which `EventStreaming` brings back on her spot each time.
    pub fn came_at(&mut self, at: Vec2) {
        todo!()
    }

    /// Turns the plan to face `direction`: a crew faces the wall it pastes, the plan builder backs a lorry in and
    /// heads a parked van along its street, the region planner sets a door body's axis.
    pub fn face(&mut self, direction: Vec2) {
        todo!()
    }

    /// Gives it the role a judge decided (`StreetInvalidation.room()`), which is where it went.
    pub fn give_role(&mut self, given: BlockerRole) {
        todo!()
    }

    /// The role the day placed this for (`give_role()`; `GameEnums.BlockerRole.NONE` until one is given): the
    /// telemetry map colours a plan by it, `keeps_its_field_clear()` asks it, and
    /// `EventScheduler.owed_to_her_walk()` copies it onto the plan it makes.
    pub fn role(&self) -> BlockerRole {
        todo!()
    }

    /// Whether this event keeps any ground clear of it (`clearance()` above zero for a figure of any width): it has
    /// a body that stands in the way or it ends the day. The row's own answer, so it is the same for the plan's
    /// life.
    pub fn keeps_ground_clear_of_it(&self) -> bool {
        todo!()
    }

    /// How far from this event a point has to be to stand clear of it, for a figure `her_reach` across: its body
    /// and her whole shape, the field it carries where it carries one (a car crash's, there to stop her walking
    /// past it), and a hard fail's catch, measured to her centre as the park cordon tests her centre (a body stops
    /// her shape, a catch does not); 0 for an event that neither stands in the way nor ends the day.
    pub fn clearance(&self, her_reach: f64) -> f64 {
        todo!()
    }

    /// Whether this event's field touches `rect` at all: grown by `field_reach()` rather than `outer radius` alone,
    /// so a segment's own `half_length` is not dropped from the streaming question the way it would be from a
    /// disc's.
    pub fn reaches(&self, rect: Rect) -> bool {
        todo!()
    }

    /// Whether this event spoils the calm `ground` (world space): placed, and its field reaching it. The one
    /// statement of the spoil rule; `DayEvents` asks it once per row and calm area. An `AMBIENT` row does not
    /// spoil. A playground is a permanent feature of the map, not something that went wrong today: it makes a park
    /// *contested*, which is the point, and it leaves the far side of the block calm.
    pub fn spoils(&self, ground: Rect) -> bool {
        todo!()
    }

    /// Whether this event blocks the way: placed, not a region door's body (`is_door()`), and either a body she
    /// cannot pass (`obstructs_within()`) or a catch that shuts ground (`catch_shuts_within()`). A firefight in
    /// progress is not something she walks through to reach the park behind it; a door is a crossing she walks
    /// through. What the day's reach (`DayReach`) stands as discs (`blocking_radius()`).
    pub fn obstructs(&self) -> bool {
        todo!()
    }

    /// The disc this event blocks the way with: the wider of its body and the ground its catch shuts where it holds
    /// its place (`EventDef.catch_shuts_within()`).
    pub fn blocking_radius(&self) -> f64 {
        todo!()
    }

    /// The ground it keeps her off where it stands, what every rule that reads a body asks how far a point is from
    /// (`ShutGround`): the rectangle a parked vehicle is solid on, a burnt-out car's own in a row that closes a
    /// street (`shuts_a_rectangle()`), and for every other body the disc it blocks the way with
    /// (`blocking_radius()`) where its body stands (`body_at()`). Nothing for a plan with no place or no body.
    pub fn shut_ground(&self) -> ShutGround {
        todo!()
    }

    /// The ground its body covers where it stands (`BodyStance.ground_it_covers()`), in the pieces it is solid in:
    /// nothing for a plan with no place, for a row with no body and for one that walks.
    pub fn body_ground(&self) -> ShutGround {
        todo!()
    }

    /// The ground it is seen to stand on while it stands still: its body's (`body_ground()`), or for a row with no
    /// body the ground its shadow falls from (`ground_shape()`), as wide as its flock spreads where it is one.
    /// Nothing for a plan with no place, for one whose row walks or runs and for a row with no picture.
    pub fn standing_ground(&self) -> ShutGround {
        todo!()
    }

    /// Whether this plan and `other` would stand in each other, one of them a parked vehicle, which is longer than
    /// the spacing the day keeps between two middles (`EventScheduler.EVENT_SPACING_ANY`): the ground of the two
    /// bodies overlaps (`body_ground()`), or a vehicle keeps her off where the other's middle stands or its walk
    /// sets out, or that walk turns or ends in it.
    pub fn shares_ground_with(&self, other: &EventPlan) -> bool {
        todo!()
    }

    /// Whether it is a parked vehicle or fills its sidewalk, which keeps her off a rectangle and no disc
    /// (`shut_ground()`).
    pub fn stands_on_its_ground(&self) -> bool {
        todo!()
    }

    /// Whether the ground it shuts is a rectangle and no disc: a parked vehicle's, and a burnt-out car's, which
    /// lies in a row of them from house to house whose circles would leave a hole between two.
    pub fn shuts_a_rectangle(&self) -> bool {
        todo!()
    }

    /// Whether she cannot stand at `at` for its body, or for the route it walks.
    pub fn keeps_her_off(&self, at: Vec2) -> bool {
        todo!()
    }

    /// How far round where it holds its place its catch shuts the ground (`EventDef.catch_shuts_within()`): what
    /// the walk ground holds her off for.
    pub fn catch_shuts_within(&self) -> f64 {
        todo!()
    }

    /// The box round everything `distance_from()` and `gap_to()` measure from and the ground its body covers: its
    /// route's points, or the one place it stands with its body (`body_ground()`), and the rectangle it keeps her
    /// off (`shut_ground()`) where it is solid on one.
    pub fn bounds(&self) -> Rect {
        todo!()
    }

    /// Whether its body goes over `ground` on the route it walks, or sets out on it; for one that stands, whether
    /// the place it was put at lies there. As wide as the ground its shadow falls from. Asked of a body of the
    /// city's own that is to stand on nobody's way (`TakenGround.lets_a_body_stand()`): a beat is walked as it was
    /// drawn, and goes round nothing.
    pub fn goes_over(&self, ground: Rect) -> bool {
        todo!()
    }

    /// Distance from a point to the nearest part of this event — the point it stands at, or the nearest point of
    /// the route it will travel. A fire engine two streets away that is going to come down *this* one has to be in
    /// the world before it sets off, or its whole telegraph is spent somewhere nobody could see it.
    pub fn distance_from(&self, at: Vec2) -> f64 {
        todo!()
    }

    /// The closest endpoint-to-route distance between two events. Two routes are measured from both sides so either
    /// route's closest endpoint can decide the gap. Crossing interiors are not detected; the answer is the nearest
    /// waypoint-to-route distance.
    pub fn gap_to(&self, other: &EventPlan) -> f64 {
        todo!()
    }

    /// Whether a row is one the zero-cost line has to get past, stated once here
    /// and read by every rule in this section. A line along a route is a walk from the doorstep to the calm that
    /// never enters a placed row's reach.
    pub fn counts_against_the_line(&self) -> bool {
        todo!()
    }

    /// Whether a row denies a point, under the beat-opening reading. A pacing row denies only the ground its beat
    /// never leaves free — *"time pass, don't route around them"* — so a point it is ever more than its reach away
    /// from can be walked past by waiting.
    pub fn denies(&self, at: Vec2, reach: f64) -> bool {
        todo!()
    }

    /// Whether this plan walks a beat: its row paces (`RouteSpec.paces_a_beat()`) and a beat is laid, so what it
    /// denies is the ground the beat never leaves free (`denies()`), and the street it paces is one the line rule
    /// lets her pass him on by its far sidewalk (`RouteLineRule`).
    pub fn walks_a_beat(&self) -> bool {
        todo!()
    }

    /// Whether a row's own reach gets anywhere near a rect at all — the cheap filter before the tile work. Grown by
    /// the line reading's plain disc rather than `field_reach()`, and asked of every corner of a beat as well as of
    /// where the row stands, since a pacing row's denied ground is inside each of those discs.
    pub fn reach_touches(&self, rect: Rect, reach: f64) -> bool {
        todo!()
    }

    /// Whether it is loud anywhere on `ground` (a world rect): where its body stands (`body_at()`), or a point of
    /// the beat it paces, is within `EventDef.loud_within()` of the rect, the distance measured to the rect itself,
    /// so a row diagonal from a corner is measured to the corner (`reach_touches()` grows the rect square and would
    /// refuse it up to 41% further out than it is heard). False for a row that is never loud.
    pub fn is_loud_on(&self, ground: Rect) -> bool {
        todo!()
    }

    /// A box every rect `reach_touches()` answers true for meets: the box round where it stands and each corner of
    /// its route, grown by `reach` and a pixel (the edge a point on it counts or does not count by). A rect that
    /// does not meet it is not touched, so a caller with many rects asks `reach_touches()` of only the rects that
    /// do (`RectBuckets`), and the answers are the ones asking every rect gives.
    pub fn reach_box(&self, reach: f64) -> Rect {
        todo!()
    }

    /// Whether the clearance rule is about this placement: a lethal event with nothing else inside its whole field
    /// — `EventDef.field_reach()`, not `outer radius` alone, since a segment's field reaches `half_length` further
    /// along its own spine than a disc's would. The rule is now stated over the ground she is being guided along,
    /// and off it there is an exemption, which was the player's own call when the two collided.
    pub fn keeps_its_field_clear(&self) -> bool {
        todo!()
    }

    /// Whether its body holds a walker at its door (`EventDef.detains_her()`): the door bodies the crowd's walkers
    /// are held at (`Crowd`).
    pub fn detains_her(&self) -> bool {
        todo!()
    }

    /// How far round where it stands its body stops her (`EventDef.obstructs_within()`), or 0: the discs a siting
    /// reads off the wall and the doors (`DayStreets.siting_region()`).
    pub fn obstructs_within(&self) -> f64 {
        todo!()
    }

    /// Whether walking into its reach ends her day (`EventDef.ends_the_day()`).
    pub fn ends_the_day(&self) -> bool {
        todo!()
    }

    /// Whether it is a door's boom, solid only while lowered (`EventDef.is_a_boom()`): the door's line runs through
    /// it.
    pub fn is_a_boom(&self) -> bool {
        todo!()
    }

    /// Whether it is a door's hut, armed again once she has walked away (`EventDef.detains_again()`): a gatehouse
    /// of its door.
    pub fn detains_again(&self) -> bool {
        todo!()
    }

    /// Which way it is drawn facing, as its siting decided: along its street for a parked vehicle, with the traffic
    /// beside it, and for a door's bodies, so a door's line is read off them.
    pub fn faces(&self) -> Vec2 {
        todo!()
    }

    /// Whether its body is one the map records for the whole day (`EventDef.stands_as_a_fixed_body()`): standing,
    /// solid, and no door's.
    pub fn stands_as_a_fixed_body(&self) -> bool {
        todo!()
    }

    /// Its row's ground shape (`EventDef.ground_shape()`), or none for a row with no picture.
    pub fn ground_shape(&self) -> Option<GroundShape> {
        todo!()
    }

    /// How far round its centre its body stops her (`EventDef.solid_reach()`).
    pub fn solid_reach(&self) -> f64 {
        todo!()
    }

    /// Whether its row stands from dawn where its ambient source puts it (`EventDef.is_ambient()`), never
    /// appearing: the dev rig's `--spawn event` passes over it.
    pub fn is_ambient(&self) -> bool {
        todo!()
    }

    /// Whether its row paces a beat (`RouteSpec.paces_a_beat()`), whether or not a beat is laid (`walks_a_beat()`).
    pub fn paces_a_beat(&self) -> bool {
        todo!()
    }

    /// Whether its row comes after her (`EventDef.pursues()`), however its chase starts.
    pub fn pursues(&self) -> bool {
        todo!()
    }

    /// How close she comes before it notices her (`EventDef.notice_within()`), or 0 for a row that does not wait
    /// for her.
    pub fn notice_within(&self) -> f64 {
        todo!()
    }

    /// How far from its centre its row is heard (`EventDef.heard_within()`): its field's outer edge as a disc, the
    /// distance the dev rig stands her off it by.
    pub fn heard_within(&self) -> f64 {
        todo!()
    }

    /// How far from its centre her own centre has to come for a hold of its to begin
    /// (`EventDef.detain_distance()`): a door's hut takes her in from there.
    pub fn detain_distance(&self) -> f64 {
        todo!()
    }

    /// How long its row's telegraph lasts, in seconds (`EventDef.telegraphs_for()`).
    pub fn telegraphs_for(&self) -> f64 {
        todo!()
    }

    /// Makes it a loudspeaker mast's own plan, known by `id` (`mast_id()`): what the day's task, its red arrow and
    /// the blackout find a mast by. A scene recipe's runtime calls it for each mast it stands.
    pub fn stand_as_a_mast(&mut self, id: &str) {
        todo!()
    }

    /// The id of the mast this is the plan of (`stand_as_a_mast()`), `""` for every other plan.
    pub fn mast_id(&self) -> &str {
        todo!()
    }

    /// Which `EventDef.SpawnMode` its row is sited in on `day` (`EventDef.spawn_mode_on()`).
    pub fn spawn_mode_on(&self, day: i64) -> SpawnMode {
        todo!()
    }

    /// Whether the director sends its row ahead of her on an ordinary day (`EventDef.is_sent_ahead()`).
    pub fn is_sent_ahead(&self) -> bool {
        todo!()
    }

    /// Whether a place sets its row off (`EventDef.is_set_off_by_a_place()`): the masked man.
    pub fn is_set_off_by_a_place(&self) -> bool {
        todo!()
    }

    /// Whether its row is a one-shot, a set piece a day owes once (`EventDef.is_a_one_shot()`).
    pub fn is_a_one_shot(&self) -> bool {
        todo!()
    }

    /// The id of the row its live event calls in once it is first seen (`EventDef.calls_in()`), or "" for a row
    /// that calls none: the burning building's entering fire engine.
    pub fn calls_in(&self) -> String {
        todo!()
    }

    /// How far round where it stands its field reaches, the stretch a siting keeps clear of the fields of others
    /// (`EventDef.field_reach()`).
    pub fn field_reach(&self) -> f64 {
        todo!()
    }

    /// How far round where it stands a route's line is kept clear of it (`EventDef.line_reach()`).
    pub fn line_reach(&self) -> f64 {
        todo!()
    }

    /// Whether it takes a whole section of its street when it is placed (`EventDef.spans_the_street()`).
    pub fn spans_the_street(&self) -> bool {
        todo!()
    }

    /// Whether the dawn hands it to her walk, to be sited on her way with no position
    /// (`EventDef.is_handed_to_her_walk()`).
    pub fn is_handed_to_her_walk(&self) -> bool {
        todo!()
    }

    /// Whether her walk places it rather than the dawn or a unit's draw (`EventDef.is_sited_from_her_walk()`).
    pub fn is_sited_from_her_walk(&self) -> bool {
        todo!()
    }

    /// Whether it is a set piece sited on her way (`EventDef.is_a_set_piece_on_her_way()`).
    pub fn is_a_set_piece_on_her_way(&self) -> bool {
        todo!()
    }

    /// Whether her walk stands it at a building's front (`EventDef.stands_at_a_front()`).
    pub fn stands_at_a_front(&self) -> bool {
        todo!()
    }

    /// Whether its row is a loudspeaker mast (`EventDef.is_a_mast()`).
    pub fn is_a_mast(&self) -> bool {
        todo!()
    }

    /// Makes it come again `seconds` after each of its instances came, on its own clock (`comes_again_every()`), in
    /// place of its row's: each of the building's vents has its own period.
    pub fn come_again_every(&mut self, seconds: f64) {
        todo!()
    }

    /// Seconds from one of its instances coming to the next, on its own clock: its row's
    /// (`EventDef.comes_again_every()`) unless a placement gave it its own (`come_again_every()`). 0 for a plan
    /// that does not come again on a clock.
    pub fn comes_again_every(&self) -> f64 {
        todo!()
    }

    /// Seconds in which nothing of it is there between one of its instances and the next: what its clock leaves
    /// (`comes_again_every()`) when the warning and the time it lasts are over. `INF` for a plan that does not come
    /// again on a clock.
    pub fn rests_for(&self) -> f64 {
        todo!()
    }

    /// Makes its first instance come `seconds` from the start (`first_comes_in()`), so plans that come again on
    /// clocks of their own start out of step: the building's vents, its explosions.
    pub fn come_first_in(&mut self, seconds: f64) {
        todo!()
    }

    /// Seconds from the start of the walk to its first instance coming (`come_first_in()`), 0 for a plan whose
    /// instance may be in the world at once.
    pub fn first_comes_in(&self) -> f64 {
        todo!()
    }

    /// Makes each of its instances come where she stands rather than where it was placed
    /// (`comes_where_she_stands()`): the explosion outside, whose charge is wherever in the building she has got
    /// to.
    pub fn come_where_she_stands(&mut self) {
        todo!()
    }

    /// Whether each of its instances comes where she stands rather than where it was placed
    /// (`come_where_she_stands()`).
    pub fn comes_where_she_stands(&self) -> bool {
        todo!()
    }

    /// Keeps it off `area` while she is on it (`stays_off()`). Its first instance, falling due there, waits and
    /// comes `seconds` after she has left (`comes_after_it()`), so every walk has one; a later one is left out. The
    /// next comes at its own time either way. The explosion outside, which leaves her alone on the stairs the
    /// masked man chases her down.
    pub fn stay_off(&mut self, area: Rect, seconds: f64) {
        todo!()
    }

    /// Whether it does not come with her standing at `at` (`stay_off()`).
    pub fn stays_off(&self, at: Vec2) -> bool {
        todo!()
    }

    /// Seconds after she has left the ground it stays off until a first instance that fell due there comes
    /// (`stay_off()`).
    pub fn comes_after_it(&self) -> f64 {
        todo!()
    }

    /// Makes each of its instances arrive `seconds` into its life (`arrives_aged()`), its first included: the
    /// explosion outside, whose notice is already over when it comes.
    pub fn arrive_aged(&mut self, seconds: f64) {
        todo!()
    }

    /// The age each of its instances arrives at (`arrive_aged()`): 0 for one that comes and gives its notice.
    pub fn arrives_aged(&self) -> f64 {
        todo!()
    }

    /// Makes it a feature the run left here, which the day may not tidy away: a scar.
    pub fn make_permanent(&mut self) {
        todo!()
    }

    /// Makes this the plan of a checkpoint's boom, whose state is the gate numbered `gate`.
    /// Old name: `stand_as_the_boom_of`, which was handed the state itself.
    pub fn stand_as_the_boom_of(&mut self, gate: GateId) {
        todo!()
    }

    /// The gate whose boom this is; none for every other plan.
    pub fn gate(&self) -> Option<GateId> {
        self.gate_state
    }
}
