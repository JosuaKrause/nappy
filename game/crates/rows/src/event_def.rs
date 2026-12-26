//! Replaces `src/events/data/event_def.gd`.

use crate::{
    BodySpec, ChargerTiming, EventDraft, FieldSpec, FlockSpec, HoldSpec, LethalSpec, LookSpec,
    NoticeSpec, PursuitSpec, RouteSpec, TakeSpec, ThoughtSpec, WarningSpec, placement_ground,
    pursuit_spec,
};
use base::{EventKind, GroundShape, StreetLattice, TileType, Vec2, VehicleFootprint, tuning};
use std::rc::Rc;

/// How the instance is drawn. Data rather than a script per event, since most events differ only in their
/// numbers.
///
/// **One look per row, and every look is a thing rather than a category.** A category is something one more row
/// can always be put into, until a man shouting, a street musician, a poster crew, a protest and the robbery
/// that ends the day are one `person.svg`, and a delivery van, a fire engine, a police car and the unmarked van
/// are one van. The entity itself carries most of the visual vocabulary, so a shared picture makes a complaint
/// about one row indistinguishable from a complaint about another.
///
/// A look is the name of one picture, and `tests/test_events_catalogue.gd` holds both halves of the rule: **no
/// two rows share a look**, and **no two looks share a silhouette**. There is no generic look to reach for, so
/// adding an event costs a drawing.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Look {
    /// Invisible — something else already draws it (a park's playground frame).
    None,
    /// ---- act I ---- Crouched, then stretched out flat. The crouch is the telegraph.
    Cat,
    /// A single side-on silhouette, mirrored east and west. No crouch of its own —
    Mouse,
    /// it is already still, being small, and the dash is the whole event. A long coat, a raised arm, a beard.
    /// One shape where a passer-by is two.
    Yeller,
    /// A person, a dog, and the taut lead between them.
    DogWalker,
    /// Tables across the pavement, with people at them.
    Cafe,
    /// Shutter up, hazards on. The plain van.
    DeliveryVan,
    /// The guitar and the open case.
    Busker,
    /// Municipal barriers, repeated across what they close.
    Roadworks,
    /// The longest silhouette in the game, and the only red one.
    FireEngine,
    /// The fire of the building it stands at, or flames where it stands.
    BurningBuilding,
    /// Charred brick and window holes with nothing behind them.
    BurntShell,
    /// A dog running with the lead still trailing behind it.
    LooseDog,
    /// A market trestle, repeated across the pavement it takes.
    Stall,
    /// A groundskeeper and the nozzle that makes the noise.
    LeafBlower,
    /// A flock going up all at once.
    Birds,
    /// A kid on a bike, leaning into it. Act I's first lethal thing.
    Cyclist,
    IceCreamVan,
    /// A box lorry: the biggest silhouette in act I, and a wall.
    Lorry,
    /// Stretched out flat and coming at you. The one thing running is for.
    ChargingDog,
    /// Another mother with a pram, palette-shifted. Strolling, then talking.
    ChattingMother,
    /// ---- acts II-IV ---- Low and pale where everything else in act II is a tall dark box.
    PoliceCar,
    /// The poster is the event; the man holding it is scenery.
    PosterCrew,
    /// The same crew at a free-standing advertising column, which is what a
    PosterCrewSquare,
    /// square has instead of a wall. Its own look, since two rows that draw the same man are one look. What the
    /// police or the army hold a street with (`BarrierKit`), a sidewalk left free.
    Roadblock,
    /// No windows, no livery, a door standing open. The one with a hole in it.
    UnmarkedVan,
    /// A man in a hood, drawn from his model (`ModelledFigure::robber()`): he waits, warns her
    Robber,
    /// standing or walking at her, sprints, reaches for her and walks off. The same dark box as the unmarked
    /// van, with mesh over every window.
    RiotVan,
    /// Olive, and the only canvas back in the game.
    ArmyTruck,
    /// Whatever was on the street, stacked by somebody.
    Barricade,
    /// A rank of placards, as wide as the ground it takes.
    Protest,
    /// People behind cover, not a building on fire.
    Firefight,
    /// ---- seal pictures (off the day's route tree; see SealPlanner) ---- A trunk down kerb to kerb, roots at
    /// one end and crown at the other.
    FallenTree,
    /// Two cars locked together, glass and an onlooker on each pavement.
    CarAccident,
    /// A skip across its sidewalk. Half of a soft seal.
    Skip,
    /// Poles and boards closing the footway. The other half of a soft seal.
    Scaffolding,
    /// A hole a burst main washed out, between two rows of barricades (`StreetLoop`).
    BurstMain,
    /// A lorry parked across its sidewalk with its ramp down.
    MovingVan,
    /// A car burnt to the shell, `BURNT_SHELL`'s charred palette at vehicle scale.
    BurntOutCar,
    /// A frontage spilled into the street, brick and a fallen beam.
    CollapsedFrontage,
    /// Two rows of mesh fence wall to wall, the paving relaid between them (`StreetLoop`).
    WorksFence,
    /// ---- the region door's own structure (see RegionPlanner) ---- The guard's hut at a region door, doorway
    /// facing the carriageway.
    CheckpointHut,
    /// The boom over the roadway between a door's two huts.
    CheckpointGate,
    /// ---- the finale ---- A hole in the road where an off-screen burst landed. Ground, not an object:
    ImpactCrater,
    /// the only look in the catalogue drawn flat and centred rather than standing on its own feet, and the only
    /// one with no shadow, because it *is* a shadow. A masked man on foot, coming. The same two postures a
    /// roadblock's guards
    MaskedPursuer,
    /// take when they leave the post, on a body that was never a barrier. A vent letting go. Nobody is in it
    /// and it is still somewhere to wait out.
    Steam,
    /// A pole and horns, standing on a street. `loudspeaker` and
    LoudspeakerMast,
    /// `curfew_announce` are two things the same mast does, not two masts — see `FigureLook::_draw_mast()` for
    /// the lamp that says whether it is live and the arcs that say it is speaking right now. ---- the story's
    /// own figure ---- The neighbor down the hall, in work clothes: steel-blue coveralls with a
    Neighbor,
    /// reflective band and a dark work cap — the face on the wanted notice. ---- the region door's own guard,
    /// off his post ---- The guard a door sets on her when she stays across its line — the
    DoorGuard,
    /// same man in the same two postures as `MASKED_PURSUER` and a heated roadblock's guard, badged by his side
    /// view. ---- the resistance's own robber, sent after her ---- The man a handed-over task sets on her — the
    /// alley robber himself, only
    RobberGivingChase,
    /// ever drawn coming (he never waits), badged by his side view, since `ROBBER`'s badge is already the front
    /// diagonal of the lunge. ---- the resistance's own guard, sent after her from the van ---- The guard the
    /// van's task sets on her — the same man as `DOOR_GUARD`
    VanGuardGivingChase,
    /// and `MASKED_PURSUER`, only ever drawn coming, badged by his back view, the one picture of him neither of
    /// theirs already stands for. ---- the pursuer on foot a torn poster sends, or an investigating car lets
    /// out ---- A policeman on foot, through day 8: a peaked cap and a baton, drawn
    PolicemanGivingChase,
    /// from his model (`ModelledFigure::policeman()`): his palm raised through a notice, running once he
    /// chases, reaching for her at the end and walking off. Badged by the lunge's own silhouette. The same
    /// pursuer from day 9, once guards are in the city: the
    GuardsmanGivingChase,
    /// checkpoint guard himself, drawn from his model as `DOOR_GUARD` is, badged by the lunge's front diagonal,
    /// the one picture of the guard no other look already stands for. ---- the escape city's explosion, drawn
    /// only in its badge ---- A burst on the ground and its mushroom of smoke: the screen-edge badge of
    Explosion,
    /// an explosion about to go off out of her sight. Nothing of it is drawn on the street, where it is only
    /// ever heard (and lit); what it leaves there is the crater, a row of its own. ---- the roadblock that
    /// shuts its whole street ---- The same barriers from wall to wall with their sign, which the other has not
    ClosingRoadblock,
    /// (`BarrierKit::Piece::ROAD`): a street shut, nobody past. ---- the escape's explosion's crater ---- The
    /// hole an off-screen burst leaves in the road, one lane wide: `IMPACT_CRATER`'s
    LaneCrater,
    /// ground drawn a tile across, flat, centred and unshadowed like it, so a car comes past it in the street's
    /// other lane. ---- the squirrels on the lawn of a park she has not used ---- Three russet squirrels on the
    /// grass, sitting up on their haunches while they
    Squirrels,
    /// forage and when they see her come, and bounding off across the ground once they go, tails streaming.
    /// Badged by the sitting side view. ---- the schoolchildren running down her sidewalk ---- Five children
    /// running in a loose pack, smaller than a walker, each with a
    Schoolchildren,
    /// bright satchel bouncing on the back, two pictures alternating down the pack. Badged by the first child's
    /// side view. ---- the robber chased by a policeman, down her sidewalk on day 3 ---- The alley robber
    /// running upright with a snatched red handbag under one arm,
    StreetChase,
    /// glancing back, and the policeman a torn poster sends later running after him in his own pictures, along
    /// the ground the robber ran. Badged by the robber's side view. ---- the food cart at the kerb of her
    /// sidewalk ---- A dark green two-wheeled cart with a steaming pan and the vendor behind it,
    FoodCart,
    /// under a yellow and green striped umbrella: its side on an east-west street, its end on a north-south
    /// one, its long side along the kerb either way. Badged by the side view. ---- the repair van across its
    /// sidewalk, its manhole open ---- A utility crew's van on the sidewalk and its site behind it: an open
    /// manhole behind a
    RepairVan,
    /// yellow and red barrier, a worker at his work, orange cones, and a row of cones on the road. Three
    /// vehicles of one look (`LookSpec::in_variants()`), drawn from their models (`VehicleKit`): the sewer
    /// crew's gray-green van and the man climbing in the manhole, the cable crew's white and blue van, its drum
    /// and the man who feeds the cable down, the power crew's yellow van, its open cabinet and the man with a
    /// wrench. Badged by the sewer crew's side view. ---- the rat that crosses the escape's basement ---- A
    /// sewer rat at a run, from its model (`RatLook`): what crosses before her in the building
    Rat,
}

/// Where AMBIENT instances come from. Ambient events are features of the map, not rolls.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum AmbientSource {
    None,
    /// One per playground.
    Playground,
    /// One group on the lawn of each park she has not settled in this act.
    ParkLawn,
}

/// Where an instance comes from.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum SpawnMode {
    /// Placed on a tile when the day is planned, and streamed into the world when the player comes near it.
    /// Almost everything: an event that is *somewhere* is half of what makes a route a decision, because it can
    /// be routed around.
    Map,
    /// Placed in front of the player, while she walks, by `EventDirector`. For the few events whose whole
    /// content is *the moment it happens to you*: a cat bolting out of a doorway is nothing if it does it two
    /// blocks away. The day owes it rather than placing it: the scheduler counts the day's moments
    /// (`PlacementDensity::moments_on()`) instead of putting one on a tile.
    AheadOfPlayer,
    /// Sited on her own line, ahead of her, by `EventDirector` like `AHEAD_OF_PLAYER`, but travelling *down*
    /// that line toward her rather than crossing it: a bike on the sidewalk she is walking, coming the other
    /// way. `MAP` sites it at dawn, before the day knows where she goes; a crossing `AHEAD_OF_PLAYER` row is
    /// gone in three seconds and asks her to react, not to plan. This one is a road she answers with a route
    /// decision (cross, or turn), which is why it does not stop or steer for her the way a pursuer does: it is
    /// traffic, not an ambush.
    TowardPlayer,
}

/// Which lane of a two-tile sidewalk an event wants. Almost nothing cares, and `ANY` is the default. A few
/// things do, because the lane makes sense of the thing: a van is parked beside a road rather than *in a
/// traffic lane*, and a lorry reversing into a yard has to be backing into a building. Where across the
/// sidewalk a body then stands is `SidewalkStance`'s.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Pavement {
    Any,
    /// Against the kerb, with the carriageway on the other side of it: where a food cart stands, leaving her
    /// the frontage lane. A body stands on the tile it is put on.
    AtTheKerb,
    /// Against the frontage, with a building wall behind it. Where a lorry backs in.
    AgainstTheBuilding,
    /// The frontage lane of an east-west street's north sidewalk, in front of the south face of the lot behind
    /// it, the one face of a building the city draws. Where a fire catches, so the building it burns is the one
    /// drawn burnt afterwards (`burning_building`'s own `_pavement_side`), and where a poster crew pastes
    /// (`SitedGround` asks it for a row whose `OnHerWay::pastes_a_front()` is set).
    AtTheFront,
    /// **Parked beside a road**: placed on the tile against the kerb, where `AT_THE_KERB` is, and standing
    /// across its sidewalk so that she fits past on neither side (`SidewalkStance`). Every vehicle parked along
    /// its street.
    Parked,
}

/// **How much of a street a row takes up when a street draws it** (`UnitRoom`, `MarbleDraw`), of the player's
/// three sizes (inbox #1466 in silky-lemur: a marble that takes the whole street ends its draw, one that takes
/// a segment leaves at least two more draws, and one smaller than a segment is followed by another small one):
/// one sidewalk location or one whole section. Nothing a street draws **on a day** takes the whole street: the
/// rows that would, the police patrol and the military convoy, are sent ahead of her by the director
/// (`is_sent_ahead()`) and drawn by no unit; the escape's truck takes a section.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum StreetShare {
    ALocation,
    ASection,
}

/// **A part one row plays in a system beside the catalogue**, which that system finds it by rather than by its
/// id: a renamed or derived row keeps its role.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Role {
    None,
    /// Exempt from the cost rule's wall and friction placement: `EventScheduler::role_for` answers `NONE` for
    /// it before the cost check runs, so `RowGround::_times_for_role()` neither pulls it off the corridor nor
    /// weights it onto one, and it lands on whatever tile the roll picks, as an ambient event or a scar does.
    /// `pigeon_flock` is the row it exists for: a 42-over-168px field crosses
    /// `EventScheduler::WALL_WORTH_OF_COST` and would otherwise be pulled off every route like any other
    /// expensive row, though flocks are scenery.
    Scenery,
    /// **The loudspeaker mast**, which the masts' sites (`MastSites`), the day's masts and the resistance's
    /// mast task find by this role (`EventCatalogue::mast()`). The curfew announcement shares a mast's foot and
    /// is not one.
    Mast,
}

/// The progress at which a `HUNTS` row stops being a place and starts being a hunter. Its own number rather
/// than the patrol's `HEAT_INVESTIGATES_LEVEL`, so the two rungs of the ladder land in different moments and
/// each reads as its own step. `tuning::RESISTANCE_GOAL - 1` is one task's worth of progress left before the
/// goal.
pub const HEAT_HUNTS_LEVEL: i64 = tuning::RESISTANCE_GOAL - 1;

/// How close she has to come before it takes an interest, in px, as written: the hunting roadblock's guard's
/// one radius, and the hunting vans' before they let their men out. Drawn at the run's
/// `ChargerTiming::notice()` of this, 225px as shipped, since the player found 180px way too small for a
/// charger to notice her within (curly-moose #803). Over `pursuit::standoff(tuning::PURSUER_SPEED, 54)`
/// (159px, against the van's own inner radius), since under the stand-off the whole notice is spent standing
/// still; a van never notices her past its 250px field (`at_heat()`), where it would decide about her before
/// she can feel it.
pub const HEAT_HUNTS_WITHIN: f64 = 180.0;

/// The progress at which a pressing row stops merely running its route and starts investigating: stopping near
/// her and letting a pursuer on foot out (`EventDef::investigates()`, read off its `HuntSpec`). As close to
/// half way through `tuning::RESISTANCE_GOAL` as a whole task lets it land (`roundi(5 / 2.0)`): the first half
/// of the subquest is the city being denser, the second is it being interested.
pub const HEAT_INVESTIGATES_LEVEL: i64 = 3;

/// How close she has to come, along a clear line, before an investigating car stops and its man gets out, in
/// px, as written. Drawn at the run's `ChargerTiming::notice()` of this, as every charger's notice is
/// (curly-moose #803), and **never past the patrol's own 185px outer radius** (`at_heat()`), so it decides
/// about her only once she can feel it: 185px as shipped. Wider than the man's stand-off (143px), so he usually
/// gets out with room to hold his ground and give the notice he owes her
/// (`PursuitSpec::Start::SetsOffBesideHer` covers him when she is nearer). Once he is back in, the car
/// stands for her while she is in its lane within the radius it stopped at
/// (`EventCarDriving::stand_for_her()`), so stopped however far out, it never pulls away into her.
pub const HEAT_INVESTIGATE_WITHIN: f64 = 150.0;

/// What the intensity of a pressing row is multiplied by at full heat: the patrol's 10/s at the centre becomes
/// 13.5/s. The smaller of the two multipliers, since an intensity rise is the one the player feels without
/// seeing anything change.
pub const HEAT_PRESSES_INTENSITY: f64 = 1.35;

/// What the population of a pressing row is multiplied by at full heat: its cap and its weight in the day's
/// bags (`UnitFills`, `DawnMoments`, `EventDirector`). `police_patrol` is capped at twelve a day cold, so
/// nineteen hot, and drawn 1.6 times as often: on an 11x11 lattice a patrol on one block in six rather than one
/// in ten.
///
/// **Population is the axis that changes a route rather than a meter.** More patrols is more ground to plan
/// around, and it costs nothing in fairness because each individual patrol is exactly the event it was.
pub const HEAT_PRESSES_POPULATION: f64 = 1.6;

/// Authored data for one kind of event. See docs/EVENTS.md.
///
/// Defs are constructed in code by `EventCatalogue` rather than saved as .tres files: they are reviewable in a
/// diff, they can be validated on load, and the fairness contract can be asserted over the whole catalogue in a
/// test. Nothing here needs an editor to tune.
#[derive(Clone, Debug)]
pub struct EventDef {
    /// What the catalogue wrote: every setting and every part of it.
    draft: EventDraft,
    /// Whether no lane of its sidewalk is left for her, and how far from its tile's middle it stands: worked out of its
    /// body and its lane when it is built.
    shuts_its_sidewalk: bool,
    off_its_tile_by: f64,
    /// Whether it costs her anything to keep to the far lane of its street, and how far that counts from: worked out of
    /// its field when it is built.
    has_a_line_to_avoid: bool,
    line_reach: f64,
    /// What walking straight through it costs, in points of her meter.
    walk_through_cost: f64,
}

impl EventDef {
    /// A row built from `draft`'s settings and parts, which `EventDraft::build()` hands it: the one way a row
    /// is made. A part is a value nothing changes, so the row holds the draft's by reference, and a copy of the
    /// row is a `redraft()`.
    pub fn new(draft: &EventDraft) -> Self {
        todo!()
    }

    /// **A new draft holding every setting and part of this row**: how every copy of a row is made. The row
    /// keeps the draft it was built from (`_draft`), so a copy is a copy of that draft: one list of settings
    /// (`EventDraft::copy()`) and none to keep in step here. The copy changes the parts it differs in on the
    /// draft and builds it again (`draft.field(def.field().at_peak(rate))`); the parts it keeps are the row's
    /// own values, shared, which nothing changes. A row is never changed after it is built.
    pub fn redraft(&self) -> EventDraft {
        todo!()
    }

    pub fn id(&self) -> &'static str {
        todo!()
    }

    pub fn lattice(&self) -> &StreetLattice {
        todo!()
    }

    /// Whether it is a row of `kind`: what the catalogue picks the day's rows of one kind by.
    pub fn is_of_kind(&self, kind: EventKind) -> bool {
        todo!()
    }

    /// How it is drawn, for the code inside the events folder that runs one look (`LookSpec`).
    pub fn look(&self) -> &LookSpec {
        todo!()
    }

    /// What makes an ambient row's instances (`AmbientSource`): `NONE` for any other row.
    pub fn ambient_source(&self) -> AmbientSource {
        todo!()
    }

    /// What the run log calls `count` of it: `_noun` for one, `_noun_plural` for more.
    pub fn noun_for(&self, count: i64) -> String {
        todo!()
    }

    /// Its body (`BodySpec`), for the code in the events folder that runs one ability: a copy that changes it
    /// asks it for a new value (`draft.body(def.body().reshaped(shape))`).
    pub fn body(&self) -> &BodySpec {
        todo!()
    }

    /// **The row as it stands on the street at `at`**: a body that takes its length from its street
    /// (`BodySpec::spanning()`: the roadblock, the closing roadblock, a door's boom, the road's barrier of a
    /// region's wall) is as long as the street at `at` is wide, and the row is its copy with that body. Itself
    /// for a row whose body takes its length from no street, for `at` on no one street (a junction box, a
    /// block, ground with no place yet), and for a street the row is already as long for. **The row as the
    /// catalogue holds it is the one for the widest street**, so what is asked of the row before it stands
    /// anywhere (a placement's room, a rule's clearance) is the conservative reading, and a plan holds the copy
    /// for the street it stands on (`EventPlan`). A copy per direction is made once and kept.
    ///
    /// **A row drawn as one of several vehicles is one of them there** (`LookSpec::variant_at()` of its tile),
    /// so what the dawn reads, what is solid and what is drawn are one vehicle's; before it stands anywhere its
    /// body is as long and as wide as any of them.
    pub fn on_the_street_at(self: &Rc<Self>, at: Vec2) -> Rc<Self> {
        todo!()
    }

    /// **The row as the one at `place` of several that stand in a row from `first` on**: the vehicles it may
    /// be, in turn from the one the tile under `first` picks, so no two beside each other are the same one.
    /// Itself for a row that is drawn as one thing.
    pub fn in_a_row_from(self: &Rc<Self>, first: Vec2, place: i64) -> Rc<Self> {
        todo!()
    }

    /// Its ground shape: the datum its shadow and its solid body are both derived from, or `None` for a row
    /// with no picture.
    pub fn ground_shape(&self) -> GroundShape {
        todo!()
    }

    /// Whether it has a body at all (`BodySpec::has_a_body()`): something she is stopped by, rather than a
    /// figure she walks up to or a picture flat on the ground.
    pub fn has_a_body(&self) -> bool {
        todo!()
    }

    /// **Whether it takes the ground it stands on**: a body that closes it, or a field that charges anywhere
    /// near it. A fixed part that takes none (the squirrels on a lawn: no body, a field of peak 0) is held on
    /// no location (`DawnAmbient`), so the draw is not kept off ground that nothing of it closes or prices.
    pub fn takes_its_ground(&self) -> bool {
        todo!()
    }

    /// The furthest any actual body of this row reaches from its own centre (`BodySpec::solid_reach()`): where
    /// her centre comes to rest, which is less than `obstructs_within()` for a row solid in pieces.
    pub fn solid_reach(&self) -> f64 {
        todo!()
    }

    /// Whether its body is solid only in the pieces it declares (`BodySpec::declared_pieces()`), so the ground
    /// between them inside its shape is open: the crash's two cars, with its debris and both pavements
    /// walkable. False for a row solid all across its shape, or with no body. A body that declares pieces is
    /// taken as one with gaps between them, so a row whose pieces tiled its shape whole would answer true too.
    pub fn is_solid_in_parts(&self) -> bool {
        todo!()
    }

    /// **Whether it shuts a street by its noise**: it leaves ground free beside its bodies
    /// (`is_solid_in_parts()`), and its field over that ground is what keeps her from walking past
    /// *(PLAYTEST-01 12: "block off all other roads with events that cause excitement overload"; PLAYTEST-63:
    /// "it should emanate an excitement field that prevents the player from walking past it")*. The crash.
    /// Asked of a row that seals a street (`SealPlanner`).
    pub fn shuts_a_street_by_its_noise(&self) -> bool {
        todo!()
    }

    /// Whether it moves along a route of its own (`RouteSpec::moves()`).
    pub fn moves(&self) -> bool {
        todo!()
    }

    /// How fast it moves along its route, in px/s, or 0 for a row that stays where it is placed
    /// (`RouteSpec::speed()`).
    pub fn speed(&self) -> f64 {
        todo!()
    }

    /// **How often the row is drawn against the others**, its `_weight`: in a unit's bag, before the view's own
    /// weight for its role and the row's weight on the unit's ground (`UnitFills`).
    pub fn drawn_as_often(&self) -> f64 {
        todo!()
    }

    /// **How many times its `_weight` the row weighs on `ground`** (`UnitFills`): what the catalogue set
    /// (`EventDraft::weighed_on()`), else one where the row's `_placement` holds a tile of that ground
    /// (`PlacementGround::holds()`), else nothing.
    pub fn weight_on(&self, ground: placement_ground::Kind) -> f64 {
        todo!()
    }

    /// **Whether the row is weighed on ground none of its `_placement` tiles lies on**, which `validate()`
    /// refuses: a weight there would read as a row drawn on that ground and draw nothing. Public so a test can
    /// ask it of a bad row, as `is_a_one_shot_off_her_way()` is, since `validate()`'s refusal is a
    /// `push_error`, which fails the whole run.
    pub fn is_weighed_on_ground_it_cannot_stand_on(&self) -> bool {
        todo!()
    }

    /// **The most of the row a day stands** (`_max_per_day`) where something counts it across the day: the
    /// moments the dawn owes her (`DawnMoments`), the director's marbles and the rows of a scene recipe that no
    /// unit draws (`SceneRecipeRuntime`). A unit's draw counts nothing across the day; it holds one of a row in
    /// the unit (`MarbleDraw`).
    pub fn most_in_a_day(&self) -> i64 {
        todo!()
    }

    /// Its field (`FieldSpec`), for the code in the events folder that runs one ability: a copy that changes it
    /// asks it for a new value (`draft.field(def.field().at_peak(rate))`).
    pub fn field(&self) -> &FieldSpec {
        todo!()
    }

    /// Seconds it lasts at full strength: 0 for a row that lasts the whole day. For a pursuer, the length of
    /// the chase, counted from the moment it notices her.
    pub fn lasts_for(&self) -> f64 {
        todo!()
    }

    /// Which `SpawnMode` this row is sited in on `day`: its own spawn mode through the day switch's
    /// `after_day()`, the switch's own past it. Every reader that sites an event by its day asks this.
    pub fn spawn_mode_on(&self, day: i64) -> SpawnMode {
        todo!()
    }

    /// Whether `day` is past the day this row's siting switches (`_from_day_after`): false for a row with no
    /// switch. `charging_dog` is sprinkled into the route only once its first siting has switched.
    pub fn is_past_its_switch_on(&self, day: i64) -> bool {
        todo!()
    }

    /// A `MAP` placement's own answer to `_notice_on(day)`: a derived copy, since the catalogue's rows are
    /// shared by every day of the run and a placement past the switch cannot set the shared row's notice. An
    /// instance asks the def it was handed. This row itself for every row whose notice does not change by day.
    pub fn for_day(self: &Rc<Self>, day: i64) -> Rc<Self> {
        todo!()
    }

    /// Whether the director sends it ahead of her on an ordinary day (`EventDraft::sent_ahead()`).
    pub fn is_sent_ahead(&self) -> bool {
        todo!()
    }

    /// Whether a place sets it off (`_set_off_within`): not in the world until she comes near where it starts,
    /// then warned of first and created there.
    pub fn is_set_off_by_a_place(&self) -> bool {
        todo!()
    }

    /// How near she comes to where it starts before it is set off, in px, or 0 for a row no place sets off.
    pub fn sets_off_within(&self) -> f64 {
        todo!()
    }

    /// Whether the director warns of it first in the lane of the road beside her when it sends it ahead of her
    /// (`SentAhead::is_warned_first()`, a row of the road, `keeps_to_the_carriageway()`): the convoy.
    pub fn is_warned_in_its_lane(&self) -> bool {
        todo!()
    }

    /// **Whether it keeps to the carriageway as it goes**: a row of the road (`_placement` names `ROAD`), the
    /// patrol and the convoy, whose route worked out as it goes drives from junction box to junction box
    /// (`WayOn`). Any other walks.
    pub fn keeps_to_the_carriageway(&self) -> bool {
        todo!()
    }

    /// **The copy the director sends** (`EventDraft::sent_ahead()`): one created at once comes `TOWARD_PLAYER`,
    /// down her sidewalk on foot (the dog walker) or down the carriageway beside her (the patrol), with no
    /// badge (`telegraphs_its_coming()` false: a row the director creates at once just out of sight is met as
    /// it comes, which the rule gives both anyway, each slower than a walk and neither lethal, PLAYTEST-145
    /// 18-23); one warned of first is its `as_warned_first()` copy, still `MAP`, since its 300px field is wider
    /// than a `TOWARD_PLAYER` row may be (the convoy). Validated as it is made. Itself for a row the director
    /// does not send.
    pub fn as_sent_ahead(self: &Rc<Self>) -> Rc<Self> {
        todo!()
    }

    /// **The copy of a row that comes quietly at first** (`WarningSpec::from_the_moment_she_sees_it()`), made
    /// as `as_sent_ahead()` makes its copy: the row's id, picture, field, body and route kept, built and
    /// validated again. Its noise begins `seconds` after she sees the whole of it, or once it is within `near`
    /// px of her, and what she calls it is `called`, since a thing not yet loud is thought of in other words.
    /// The catalogue's row has no such warning, so what reads the row (the day's placements and densities,
    /// `walk_through_cost()`, `docs/COSTS.md`) is never moved by it; the one sender that asks for it is the
    /// director, for the dog walker of lesson (3).
    pub fn as_coming_quietly(
        self: &Rc<Self>,
        seconds: f64,
        near: f64,
        called: &'static str,
    ) -> Rc<Self> {
        todo!()
    }

    /// How the row warns of its coming, for the code inside the events folder that runs it (`WarningSpec`).
    pub fn warning(&self) -> &WarningSpec {
        todo!()
    }

    /// How the row travels, for the code inside the events folder that walks it (`RouteSpec`).
    pub fn route(&self) -> &RouteSpec {
        todo!()
    }

    /// How many creatures the row is and how far they spread, for the code inside the events folder that wheels
    /// them (`FlockSpec`).
    pub fn flock(&self) -> &FlockSpec {
        todo!()
    }

    /// What it leaves at, which is its own speed if it had one. See `EventInstance::_be_done`.
    pub fn departure_speed(&self) -> f64 {
        todo!()
    }

    /// How it comes after her (`PursuitSpec`), or `None` for a row that does not pursue (`pursues()` says
    /// which): for the code in the events folder that runs the chase and its warning.
    pub fn pursuit(&self) -> &PursuitSpec {
        todo!()
    }

    /// How it notices her (`NoticeSpec`), or `None` for a row with no wait (`waits_for_her()` says which): for
    /// the code in the events folder that runs the wait.
    pub fn notice(&self) -> &NoticeSpec {
        todo!()
    }

    /// Whether this copy is a vehicle that stops for her and lets men out (`_hunting` with
    /// `HuntSpec::lets_out()`), which `EventInvestigation` runs.
    ///
    /// **A vehicle that investigates: once it notices her it stops and lets men out on foot, who pursue her;
    /// the vehicle itself never chases** (merry-stork). Heated copies carry it, each made by `at_heat()`, with
    /// a `_notice` it notices her within, along a clear line as every notice is (`EventInvestigation`):
    ///
    /// - **`police_patrol`'s heated copy past `HEAT_INVESTIGATES_LEVEL`**, a car that drives: it drives its
    ///   route until it notices her, and stops on its route at once, **never inside a junction box**: noticed
    ///   with its body in one, it drives on until the body is clear of it and stops there. It lets one man out;
    ///   once he is back in, the car drives on along its route as a patrol does, and the end of its route is
    ///   where it leaves. Its man's catch costs her and never ends the day by itself
    ///   (`PursuitSpec::stop_excitement()`).
    /// - **`abduction`, a car that drives, at every heat**: it stops on its route as the patrol does (never
    ///   inside a junction box, and only where its man gets out no nearer her than his least gap,
    ///   `gets_out_no_nearer_than()`) and lets one man out, whose errand below the hunting rung is a passer-by
    ///   and comes for her from it; once he is back in, the van drives on.
    /// - **`night_raid`'s hunting copy**, a van parked on the sidewalk: it stops nowhere, since it never moves,
    ///   and lets two men out, whose catch ends the day; men who give up walk back, and the van stands where it
    ///   stood. No vehicle chases her like a running man; the van keeps whatever catch it has cold.
    ///
    /// **It is not a pursuer**, so `validate()` refuses the two together: the vehicle stands, as a car stands
    /// for her, while its men (`EventCatalogue::man_out_of()`, put down at its door on her side by
    /// `EventManager`; in play guardsmen but for the unmarked van's man on day 8, since the patrol car lets its
    /// man out from day 9 at the earliest and the hunting vans theirs from day 10) pursue her under the pursuit
    /// contract and walk back to it when they are done. While a car stands for them it is not driving, so it
    /// neither warns nor strikes.
    pub fn investigates(&self) -> bool {
        todo!()
    }

    /// **Whether the men this copy lets out cost her a stop and never end the day**: its live hunt (`_hunting`)
    /// is the patrol rung's pressing one (`HuntSpec::presses()`), as the patrol car's is, where the hunting
    /// vans' men end the day. What `EventCatalogue::man_out_of()` reads to choose the man; false for a copy
    /// with no live hunt.
    pub fn presses_by_its_men(&self) -> bool {
        todo!()
    }

    /// **Whether the men this copy lets out get out no nearer her than their least gap**: its live hunt
    /// (`_hunting`) keeps it (`HuntSpec::keeping_his_least_gap()`). What `EventCatalogue::man_out_of()` reads
    /// to give the man his gap; false for a copy with no live hunt.
    pub fn keeps_its_mens_least_gap(&self) -> bool {
        todo!()
    }

    /// **Whether the man this copy lets out warns by his raised hand alone**: its live hunt (`_hunting`) says
    /// so (`HuntSpec::warning_by_his_raised_hand_alone()`), as the unmarked van's and the escape van's do. What
    /// `EventCatalogue::man_out_of()` reads to give the man `WarningSpec::by_the_raised_hand_alone()`; false
    /// for a copy with no live hunt.
    pub fn its_man_warns_by_his_raised_hand_alone(&self) -> bool {
        todo!()
    }

    /// **Whether a catch by the men this copy lets out is this copy's**: its live hunt says so
    /// (`HuntSpec::naming_its_mens_catch()`), as the unmarked van's and the escape van's do. What
    /// `EventCatalogue::man_out_of()` reads to name the man's catch by this row's id; false for a copy with no
    /// live hunt.
    pub fn names_its_mens_catch(&self) -> bool {
        todo!()
    }

    /// What the men this copy lets out are counted as (`HuntSpec::counting_its_men_as()`), or `""` when they
    /// are counted by their own row.
    pub fn counts_its_men_as(&self) -> String {
        todo!()
    }

    /// How many men this copy lets out once it stops for her (`HuntSpec::lets_out()`), or 0.
    pub fn lets_out(&self) -> i64 {
        todo!()
    }

    /// Whether she bumps into its figure as into a walker of the crowd (`BodySpec::walked_into()`).
    pub fn is_bumped_into(&self) -> bool {
        todo!()
    }

    /// How far round its position its body stops her (`BodySpec::obstructs_within()`), or 0 for a row that
    /// stops nothing: what the walked-sidewalk rule reads of a body (`RouteSidewalkRule`).
    pub fn obstructs_within(&self) -> f64 {
        todo!()
    }

    /// **Whether this row is a one-shot not sited from her walk**, which `validate()` refuses: a one-shot is a
    /// set piece, which has to be met wherever she goes, so one without `_on_her_way` would stand in one place
    /// and be met only if she walked there. Public so a test can ask it of a bad row, since `validate()`'s
    /// refusal is a `push_error`, which fails the whole run.
    pub fn is_a_one_shot_off_her_way(&self) -> bool {
        todo!()
    }

    /// **Whether a unit's draw can draw the row on `day`** (`DawnDraw`, and a scene recipe's placement, which
    /// lays a row as the day does): a recurring row placed on the map, so one a day's dawn gives a marble in
    /// its view's bag. The moments' rows (director-sited), the rows the director sends ahead of her
    /// (`is_sent_ahead()`) and the one-shots are not, and neither is the row the roadblock phase stands that
    /// day, `beside_the_routes` (its id, `""` for none: the phase's alone,
    /// `ResistanceSteps::guarded_row_on()`).
    pub fn is_drawn_by_units(&self, day: i64, beside_the_routes: &'static str) -> bool {
        todo!()
    }

    /// **Whether a recurring row the day draws is handed to her walk to site** (`_on_her_way`, the sidewalk
    /// poster crew): a unit draws it like any other and hands it on with no position for the walk to put on her
    /// way (`MarbleDraw::draw()`). Asked too by the park spoilers, which offer none such, since a park it
    /// spoiled would be left empty.
    pub fn is_handed_to_her_walk(&self) -> bool {
        todo!()
    }

    /// Whether her walk places the row rather than the dawn or a unit's draw (`_on_her_way`).
    pub fn is_sited_from_her_walk(&self) -> bool {
        todo!()
    }

    /// Whether her walk stands it at a building's front it pastes (`OnHerWay::pastes_a_front()`).
    pub fn stands_at_a_front(&self) -> bool {
        todo!()
    }

    /// Whether it is the set piece a run owes: a one-shot her walk places.
    pub fn is_a_set_piece_on_her_way(&self) -> bool {
        todo!()
    }

    /// Whether it is a loudspeaker mast (`Role::Mast`).
    pub fn is_a_mast(&self) -> bool {
        todo!()
    }

    /// Whether it is scenery (`Role::Scenery`): a row that is part of the street's furniture, never a wall or a
    /// piece of friction the day places for its cost.
    pub fn is_scenery(&self) -> bool {
        todo!()
    }

    /// Whether it is a one-shot (`game_enums::EventKind::OneShot`): a set piece a day owes once.
    pub fn is_a_one_shot(&self) -> bool {
        todo!()
    }

    /// Whether the row stands on a tile of `kind` (`_placement`).
    pub fn stands_on(&self, tile: TileType) -> bool {
        todo!()
    }

    /// The kinds of tile the row stands on (`_placement`), as a copy, so nothing writes the row through it.
    pub fn ground_kinds(&self) -> Vec<placement_ground::Kind> {
        todo!()
    }

    /// The lane of the sidewalk the row wants (`_pavement_side`).
    pub fn sidewalk_lane(&self) -> Pavement {
        todo!()
    }

    /// **Whether the row leaves her a lane of its sidewalk on purpose**: the food cart at the curb, the poster
    /// crew at the wall. A body that stands still on a sidewalk and does not say so has to shut it
    /// (`SidewalkStance::refusal_of()`), so a strip she fits through beside a van is a row refused on load and
    /// never a surprise on the street.
    pub fn leaves_a_lane(&self) -> bool {
        todo!()
    }

    /// **Whether a body of it leaves her no way past on a sidewalk**, standing as it does there
    /// (`SidewalkStance`), on either kind of street: asked before the row has a street, so a row that shuts one
    /// kind is taken for one that shuts its sidewalk. False for a row with no standing body.
    pub fn shuts_its_sidewalk(&self) -> bool {
        todo!()
    }

    /// How far, at most, a body of it stands from the middle of the sidewalk tile it is placed on
    /// (`SidewalkStance::moved_px()`), in px: what a room kept round a tile has to add to hold for the body. 0
    /// for a row that stands where it is put.
    pub fn stands_off_its_tile_by(&self) -> f64 {
        todo!()
    }

    /// Whether no corner of a sidewalk takes it, which belongs to two streets at once, since the row is made
    /// for one: a spread laid along its street's axis (`BodySpec::Lie::SPREAD`), and what fills its sidewalk.
    pub fn takes_no_corner(&self) -> bool {
        todo!()
    }

    /// Whether the row is people standing in ranks along their street (`BodySpec::Lie::ALONG`): the protest's
    /// placards and the firefight's two sides, a crowd as wide as the crossing it stands on.
    pub fn stands_in_ranks(&self) -> bool {
        todo!()
    }

    /// Whether the row is a vehicle parked along its street, headed the way the traffic of the lane beside it
    /// goes (`BodySpec::Lie::PARKED_ALONG`), wherever it is placed (`PlanBuilder::parked_heading()`).
    pub fn is_parked_along_its_street(&self) -> bool {
        todo!()
    }

    /// Whether it leaves the building it stands against burnt: its scar is the burnt shell's
    /// (`EventCatalogue::BURNT_SHELL_ID`), so the front it catches on has to be one that can be drawn burnt.
    pub fn burns_its_front(&self) -> bool {
        todo!()
    }

    /// The id of the row it calls in the moment it is first seen (`Aftermath::calls_in()`), or "" for a row
    /// that calls none: the burning building calls the fire engine in.
    pub fn calls_in(&self) -> String {
        todo!()
    }

    /// **The first day the row may be used as a seal**, which ordinary availability (`available_on()`) cannot
    /// say for a `SCRIPTED` row: its `_scripted_day` is a day nobody plays, `barricade`'s own is 0, so the
    /// ordinary scheduler never rolls it, on purpose. A `SCRIPTED` row's own day is the first day of its act
    /// (`_act_tag`, the act the row belongs to narratively), the smallest way to give it a day at all. Every
    /// other row's is its `_first_day`.
    pub fn own_first_day(&self) -> i64 {
        todo!()
    }

    /// Its notice radius, or 0 for a row with no wait: the number every "how close before it notices" rule
    /// reads.
    pub fn notice_within(&self) -> f64 {
        todo!()
    }

    /// Its chase speed, or 0 for a row that does not pursue.
    pub fn chase_speed(&self) -> f64 {
        todo!()
    }

    /// Whether its pursuer, cold or hunting, leaves its body standing when he sets off
    /// (`PursuitSpec::leaves_its_body_standing()`): the roadblock's, whose cold row carries it on its hunt.
    pub fn leaves_its_body(&self) -> bool {
        todo!()
    }

    /// Whether its pursuer walks round buildings toward her once he is after her
    /// (`PursuitSpec::walks_round_buildings()`): the roadblock's hunting copy, whose posted guard follows her
    /// round a corner. False for a row that does not pursue.
    pub fn walks_round_buildings(&self) -> bool {
        todo!()
    }

    /// Whether it pursues with a chase that begins in `start`'s way.
    pub fn starts_by(&self, start: pursuit_spec::Start) -> bool {
        todo!()
    }

    /// How this row answers to the resistance.
    ///
    /// **The city gets worse the further into the subquest you are**, and this is the whole of how a row says
    /// so. `RunState::resistance().progress()` is an integer 0..`tuning::RESISTANCE_GOAL`, and `at_heat()`
    /// below turns a level into a **derived copy** of the row with its numbers moved, so nothing downstream of
    /// the day's plan has to know that heat exists: an `EventInstance` asks its peak, `pursues()` and the rest
    /// of whichever copy the day handed it.
    ///
    /// **It is a field rather than a switch set per placement**, as the blocking role is:
    /// `EventScheduler::role_for` derives a role from the def, so no two placements of one row can disagree
    /// about what it is, and heat is no difficulty dial hidden inside the placement code.
    ///
    /// **The set of shapes is finite on purpose.** Progress has a known ceiling, so every heated shape of every
    /// row exists at boot and `EventCatalogue::all()` validates all of them. A def that mutated mid-run would
    /// be checked in the shape it booted in, and the fairness contract would not be stated about the dangerous
    /// one.
    ///
    /// **A row answers to heat exactly when it says how it hunts** (`_hunts`, a `HuntSpec` that carries its
    /// rung): `HuntSpec::pressing()` is the rung of more of them, more expensive to stand near, that
    /// investigates past a threshold and never ends the day, and `HuntSpec::letting_out()` and
    /// `HuntSpec::pursuing()` are the lethal rung. A row without one answers to nothing: everything in act I, a
    /// cat does not care who you know.
    pub fn answers_to_heat(&self) -> bool {
        todo!()
    }

    /// What the row holds her for, for the code inside the events folder that runs a hold (`HoldSpec`).
    pub fn hold(&self) -> &HoldSpec {
        todo!()
    }

    /// How close her own centre has to come to this instance's centre for the conversation to start: the hold's
    /// reach past the solid edge she cannot walk through. The one form
    /// `CheckpointController::check_detentions()` and `CheckpointController::_release_finished_holds()` both
    /// measure.
    pub fn detain_distance(&self) -> f64 {
        todo!()
    }

    /// **Whether this row would rather stand beside a garbage-sack pile** (`GarbageSacks::alley_pile_tiles()`):
    /// where the location it is drawn at reaches a pile, the location weighs more (`LocationGround::scale()`)
    /// and the row is offered the tiles beside the pile first. Whether it is *drawn at all* is its weight's
    /// question, never this one's.
    pub fn is_drawn_to_sack_piles(&self) -> bool {
        todo!()
    }

    /// **Whether this row takes a whole section of a street** when it is placed, its two sidewalk locations
    /// with it (`DayLocations::assign()`), rather than one sidewalk location.
    pub fn spans_the_street(&self) -> bool {
        todo!()
    }

    /// **What the row takes of a street**, read off its ground, never set: a section where it stands on the
    /// carriageway (it spans the street), else one sidewalk location, whatever its path along it. A row a
    /// street draws takes a section only while the street has that much room left (`UnitRoom`).
    pub fn takes_of_a_street(&self) -> StreetShare {
        todo!()
    }

    /// The row's catch, for the code inside the events folder that runs it (`LethalSpec`).
    pub fn lethal(&self) -> &LethalSpec {
        todo!()
    }

    /// **The distance that ends the day**: the catch's own reach where it sets one (a roadblock's guard catches
    /// at a man's reach, not at his band's core), the field's own core otherwise. Every caller asks this, so
    /// none has to know which kind of row it holds.
    pub fn lethal_reach(&self) -> f64 {
        todo!()
    }

    /// **How far round where it holds its place its catch shuts the ground** to her centre: its catch
    /// (`lethal_reach()`) for a row that ends the day and does not move along a route of its own (`moves()`),
    /// and 0 for every other row. A pursuer waiting at its post counts: it notices her before she could come
    /// within its catch, so no walk crosses that ground clear of its chase. A row that moves is somewhere else
    /// by the time a route or a walk gets there. The one statement of the ground a deadly event shuts: the
    /// day's discs (`EventPlan::blocking_radius()`) and the escape's walk (`WalkGround::held_by()`) ask it.
    pub fn catch_shuts_within(&self) -> f64 {
        todo!()
    }

    /// What `pursuit::standoff()` is stated over for this row: its `PursuitSpec::lunge_reach()` where it
    /// sets one, the catch (`lethal_reach()`) otherwise.
    pub fn standoff_reach(&self) -> f64 {
        todo!()
    }

    /// **How near her this man may be put down**, in px, or 0 for a man who may get out anywhere
    /// (`PursuitSpec::least_gap()`): what the vehicle that lets him out asks before it stops for her.
    pub fn gets_out_no_nearer_than(&self) -> f64 {
        todo!()
    }

    /// Whether its lunge is measured from inside its own catch, which would leave her less than
    /// `PursuitSpec::PURSUIT_REACTION` of the pursuer's approach between its lunge and the moment it takes her:
    /// the contract `pursuit::standoff()` keeps. `validate()` refuses it; a predicate so a test can ask
    /// without raising the error.
    pub fn lunge_is_inside_the_catch(&self) -> bool {
        todo!()
    }

    /// Whether the man who takes a passer-by runs at one at a pace outside the band every pursuer on foot is
    /// held to (`tuning::pursuit_speed_floor()` to `tuning::pursuit_speed_ceiling()`, `TakeSpec::runs_at()`):
    /// below it a walker walking away is never caught, above it he is a man who cannot be outrun and is drawn
    /// as the one who can be. `validate()` refuses it; a predicate so a test can ask without raising the error.
    pub fn runs_at_a_passer_by_outside_the_band(&self) -> bool {
        todo!()
    }

    /// **Whom the men this copy lets out come after, when it is a passer-by and not her**: how they take one
    /// (`TakeSpec`), or `None` for a copy whose men come for her or that lets nobody out. Read off its live
    /// hunt (`_hunting`), so the cold unmarked van takes and its rung's copy, whose hunt leaves it out, does
    /// not. What `EventCatalogue::man_out_of()` reads to make the man who takes.
    pub fn takes_a_passer_by_by(&self) -> Option<TakeSpec> {
        todo!()
    }

    /// **Of how many of this row's vehicles one comes for her**, as one in this many (`HuntSpec::one_in()`),
    /// read off its live hunt: 2 for the unmarked van from the hunting rung, where `EventDirector` sends the
    /// row's cold copy, whose man takes a passer-by, for the other; 1 for a row whose every vehicle does what
    /// the row does (the cold row, the escape's van, every other row).
    pub fn comes_for_her_one_in(&self) -> i64 {
        todo!()
    }

    /// The name its charges are counted under when it is not its own id, or `""` for a row counted under its
    /// own.
    pub fn charges_counted_as(&self) -> String {
        todo!()
    }

    /// **The id a day lost to this row's own catch or strike is named by**: the id its row drafted as the one
    /// it is named by (`EventDraft::catch_named_as()`), otherwise its own `id()`. The one place the rule is
    /// stated; `EventInstance::loss_cause()` and the loss line's table ask it.
    pub fn loss_named_as(&self) -> String {
        todo!()
    }

    /// The thought the row declares (`ThoughtSpec`).
    pub fn thought(&self) -> &ThoughtSpec {
        todo!()
    }

    /// This row as it is at a given resistance level, which is `self` for almost everything.
    ///
    /// `level` is `RunState::resistance().progress()`, clamped here rather than by the caller: it can reach
    /// five over the five tasks while `tuning::RESISTANCE_GOAL` is the four that qualify, and full heat is the
    /// qualification rather than the last errand.
    ///
    /// **A derived copy, never a mutation.** The catalogue's rows are shared by every day of the run and
    /// validated once at boot. `EventCatalogue::at_heat()` caches these, so a level costs one copy per row per
    /// run rather than one per placement.
    pub fn at_heat(self: &Rc<Self>, level: i64, chargers: &ChargerTiming) -> Rc<Self> {
        todo!()
    }

    pub fn available_on(&self, day: i64) -> bool {
        todo!()
    }

    /// Checks the telegraph fairness contract from docs/EVENTS.md.
    ///
    /// AMBIENT events are exempt: each stands from dawn where its ambient source puts it, never drawn from a
    /// bag, so there is no moment it appears and nothing to warn about.
    pub fn validate(&self) -> Option<bool> {
        todo!()
    }

    /// Shortest warning this row may fairly give, held against `warning_time()`.
    ///
    /// **A row warned of before it exists (`warns_before_it_exists()`) is owed
    /// `tuning::OFFSCREEN_WARNING_MIN`**, a flat second to react, whatever its field and its speed (the
    /// cyclist, the fire engine and day 13's column alike; PLAYTEST-145). Its place follows her until it
    /// exists, so walking during the badge does not take her out of its field. Every other row is owed the time
    /// to walk out of its own field, `tuning::required_telegraph_time()`.
    ///
    /// A pursuer's is a different quantity, `tuning::PURSUIT_MIN_NOTICE`: there is no walking out of something
    /// that follows, so its telegraph buys the time to see it coming and change what you are doing. One that
    /// sets off beside her is owed the badge's heads-up instead, `tuning::OFFSCREEN_WARNING_MIN`.
    pub fn minimum_telegraph(&self) -> f64 {
        todo!()
    }

    /// How far ahead of her line `EventDirector` has to site a crossing `AHEAD_OF_PLAYER` row so it reaches the
    /// middle of its run at the moment she reaches it, rather than at whatever moment
    /// `tuning::AHEAD_LEAD_DISTANCE`, a flat two seconds of walking, happens to land it.
    ///
    /// That flat lead is right for anything that starts moving the instant it is sited. For anything a row that
    /// holds still through its telegraph the crossing only starts once the telegraph is over, so the lead
    /// prices the time until the row is at the middle of its own run in walking distance. The half crossing it
    /// prices is the widest street of the city (`StreetLattice::widest_street_px()`), since the lead is settled
    /// before the street is known and has to be enough on any.
    pub fn ahead_of_player_lead(&self) -> f64 {
        todo!()
    }

    /// **How much longer a crossing that holds still crouches when its run is shorter than the one its lead was
    /// timed for** (`ahead_of_player_lead()`, a half crossing as long as the widest street is wide): a run of
    /// `run` px, cut where a solid stands nearer, reaches the middle sooner by the run it lost, so it holds
    /// that much longer and still reaches the middle when she does. Zero for a run as long as the timed one,
    /// and for a row that does not hold still.
    pub fn crouch_for_a_run(&self, run: f64) -> f64 {
        todo!()
    }

    /// **The nearest to her line a crossing that holds still may crouch**, in px, so she walking on is outside
    /// its field (`heard_within()`) for the whole crouch. A run that starts `run` px off her line reaches the
    /// middle when she does (`crouch_for_a_run()`), so she is `WALK_SPEED * run / speed` short of the middle as
    /// it runs, and `run * sqrt(1 + (WALK_SPEED / speed)²)` from the crouch at her nearest; this is that
    /// distance held at the field's edge. Zero for a row that does not hold still.
    pub fn nearest_crouch(&self) -> f64 {
        todo!()
    }

    /// Seconds from the moment this row becomes visible to the earliest it can reach her, on the worst heading
    /// the game can give it: what the fairness contract holds against `minimum_telegraph()`.
    ///
    /// **For a row in the world while it telegraphs, that is `telegraphs_for()`**: it is seen when it appears,
    /// and nothing it does inside the telegraph can end the day or charge her at full strength.
    ///
    /// **For a row warned of before it exists** (`warns_before_it_exists()`) **it is its badge to its reach**:
    /// its badge alone (`warned_for()`) plus the time the thing then takes to reach her from where it is
    /// created. Created closest (`offscreen::min_boundary()`, just out of sight on the view's short axis) and
    /// reaching her with her walking into it: at its lethal reach for a row that ends the day, and at its
    /// field's forward reach for any other. A field that already covers her where it is created adds nothing.
    /// **A row that comes at her from a place** (the masked man) is created as far from her as its place sets
    /// it off (`_created_at_the_nearest()`).
    pub fn warning_time(&self) -> f64 {
        todo!()
    }

    /// How long this row's badge is up alone, with nothing in the world, before it is placed just out of sight
    /// (`PendingWarning`), for a row warned of before it exists. A pursuer's is its notice
    /// (`WarningSpec::badge_notice()`), since its telegraph is the approach she then watches; anything else's
    /// is its telegraph. `validate()` holds it to `tuning::WARNING_ALONE_MAX`.
    pub fn warned_for(&self) -> f64 {
        todo!()
    }

    /// Whether it holds still through its telegraph (`WarningSpec::holds_still()`): a crouching cat is not
    /// walking.
    pub fn holds_still(&self) -> bool {
        todo!()
    }

    /// Whether it waits for her (`_notice`): a place until she comes within its notice of it, its telegraph and
    /// duration measured from that moment rather than from its birth.
    pub fn waits_for_her(&self) -> bool {
        todo!()
    }

    /// **Whether its warning emits only a telegraph's share of its peak**: its telegraph, and its wait where it
    /// has one. True for a row that does not wait and for one whose wait is quiet (`NoticeSpec::is_quiet()`,
    /// birds pecking on a pavement); false for one whose waiting is itself the threat, which emits at full
    /// strength through its wait and its notice alike.
    pub fn warns_quietly(&self) -> bool {
        todo!()
    }

    /// Whether this row is warned of before it exists rather than created at once: its screen-edge badge goes
    /// up with nothing in the world, and its instance is created where the badge points once `warned_for()` is
    /// over (see `PendingWarning`). Two kinds are: a `TOWARD_PLAYER` row on foot that `telegraphs_its_coming()`
    /// (`cyclist`), which the director warns of down her line, and a row warned first
    /// (`WarningSpec::warned_first()`), which the caller that sends it warns of. A road-going `TOWARD_PLAYER`
    /// copy (the patrol the director sends ahead of her) is created at once instead; see docs/EVENTS.md,
    /// "Everything arrives from off screen".
    pub fn warns_before_it_exists(&self) -> bool {
        todo!()
    }

    /// **The nearest to her this row is ever created arriving from off screen**: just out of sight, never
    /// nearer than `offscreen::min_boundary()` (the view's half height), whatever she is facing and in either
    /// control scheme; and a row created at once down a lane of the road (the patrol the director sends,
    /// `PendingWarning::in_its_lane()`) never nearer than `offscreen::min_lead()` at its own closing speed and
    /// notice either, since nothing warns of it first and the camera may be led away from it. `validate()`
    /// holds a `TOWARD_PLAYER` row's field short of it.
    pub fn nearest_it_is_created(&self) -> f64 {
        todo!()
    }

    /// Whether the director sends this row down her own line on foot: a `TOWARD_PLAYER` row whose ground is not
    /// the road (`cyclist`, `loose_dog`), created just out of sight on her sidewalk
    /// (`PendingWarning::down_her_line()`), under a warning first when it `telegraphs_its_coming()`, at once
    /// when it does not.
    pub fn comes_down_her_line(&self) -> bool {
        todo!()
    }

    /// Whether the director sends it toward her, on whatever ground (`_spawn_mode` `TOWARD_PLAYER`): down her
    /// sidewalk on foot (`comes_down_her_line()` answers for that half) or down the carriageway beside her
    /// (`keeps_to_the_carriageway()`).
    pub fn comes_toward_her(&self) -> bool {
        todo!()
    }

    /// Whether the row's own siting is on the map (`_spawn_mode` `MAP`), before any switch by day:
    /// `spawn_mode_on()` answers for a day.
    pub fn is_placed_on_the_map(&self) -> bool {
        todo!()
    }

    /// **How old an instance of this row is at `point` of its beat** (0 at the beat's start, short of 1 at its
    /// end), its telegraph spent: what a row the director sends ahead of her down her line is created at, the
    /// point drawn (`EventDirector::age_it_is_sent_at()`). Its telegraph alone for a row that does not pulse.
    pub fn age_at_a_point_of_its_beat(&self, point: f64) -> f64 {
        todo!()
    }

    /// A copy of this row that enters the world only under a warning that runs first
    /// (`WarningSpec::warned_first()`), for a row otherwise placed some other way: day 13's column of
    /// `military_convoy` (a `MAP` place planned at dawn) and `charging_dog` sent at her down her heading
    /// (`EventSpawner::as_warned()`). Its badge alone is at most `tuning::WARNING_ALONE_MAX`: a non-pursuer's
    /// telegraph is cut to it, and a pursuer keeps its badge notice (`WarningSpec::badge_notice()`). The copy
    /// is validated as it is made, so it is held to the flat minimum a warning first owes.
    pub fn as_warned_first(self: &Rc<Self>) -> Rc<Self> {
        todo!()
    }

    /// The field's own furthest reach from this row's centre: what every "how far" rule needs instead of
    /// `heard_within()` alone, since a segment's field is a capsule and a moving point's forward reach outgrows
    /// its resting radius (`EventPlan::keeps_its_field_clear()`'s clearance, the streaming rect,
    /// `ExcitementSource::expected_gross_at()`'s early-out).
    ///
    /// The spine half-length plus `heard_within()` for a segment its field is priced from (`datum()`); this
    /// does not grow with speed. A row whose field is priced from its centre (`FieldSpec::from_its_centre()`,
    /// the fire engine) is a point, whatever its body. Otherwise `heard_within() * field::scale(e)`, `e` from
    /// whichever speed the row's own motion uses: its chase speed for a pursuer, its route's speed for an
    /// ordinary moving row, zero (the plain disc) for anything standing still.
    ///
    /// **Not `is_lethal_at()`'s business.** Lethal is contact, not noise: a circle of `lethal_reach()` about
    /// the centre, with no eccentricity, and for a pursuer only where the straight line to her crosses no
    /// building (docs/EVENTS.md, "Solid things are solid", and `EventInstance::is_lethal_at()`).
    pub fn field_reach(&self) -> f64 {
        todo!()
    }

    /// What walking straight through the middle of one costs, in points of a hundred-point meter: the field
    /// integrated along the line, less the walking decay over the same time. Cached, because
    /// `EventLook::_wants_a_mark()` asks it on every `EventLook::draw()`.
    pub fn walk_through_cost(&self) -> f64 {
        todo!()
    }

    /// What a row emits at a point, from its data alone.
    ///
    /// One disc for almost everything: all of its peak is at the centre and falls away from there.
    ///
    /// **That is false for a flock.** A flock is `flock().count()` birds sharing the intensity between them and
    /// wheeling inside `flock().spread()`, so the field is tighter and *quieter along a line through it*;
    /// priced as a disc, `pigeon_flock` reads substantially higher than a real instance costs. The birds are
    /// placed evenly round the wheel at its mean reach, since what a row costs is the average over where they
    /// might be.
    ///
    /// **This is the def's own model and not the instance's**: this one is a line through a flock at full
    /// strength, and what an instance charges depends on when the birds left the ground.
    /// `tests/test_events_scenery.gd` walks the instance for the part this cannot see.
    pub fn emission_at(&self, at: Vec2) -> f64 {
        todo!()
    }

    /// What a row emits at a distance from its centre (`FieldSpec::emission_at_distance()`): **every price in
    /// the game goes through here**: the cost table's integral, the placement rules that read it, and an
    /// event's `ExcitementSource::contribution_at()`, which is what the baby is actually charged.
    /// `at_intensity` is the peak the *caller* is carrying rather than the catalogued one.
    ///
    /// Where a caller has none of its own: `at_intensity` is `-1.0`.
    pub fn emission_at_distance(&self, at_distance: f64, at_intensity: f64) -> f64 {
        todo!()
    }

    /// Whether the row is a stationary solid body the pavement does not pin to an edge (`_pavement_side` `ANY`)
    /// and that does not span the street: the body a pavement band's middle is where it stands, and its lane's
    /// line in the road (`BodyStance::of()`). A row that spans the street stands at its kerb
    /// (`stands_at_its_kerb()`) or on the middle of its street (`stands_mid_street()`) instead; no two of the
    /// three ever hold together.
    pub fn stands_on_its_band_middle(&self) -> bool {
        todo!()
    }

    /// Whether a sidewalk's lane the row wants says where across the sidewalk its body stands: parked beside a
    /// road, or backing into a building (`SidewalkStance`). Read by `BodyStance::stands_without_a_map()`, since
    /// such a row is put on no ground but a sidewalk beside a road or a wall. A row that leaves her a lane
    /// stands on the tile it is put on.
    pub fn stands_by_its_lane(&self) -> bool {
        todo!()
    }

    /// Whether the row's body stands on the kerb beside the carriageway lane it is placed in rather than on the
    /// lane (`StreetLattice::curb_beside()`): a stationary solid body that spans the street
    /// (`spans_the_street()`) and that `_pavement_side` does not pin, the roadblock. From the kerb its band
    /// reaches across its own sidewalk and the road and stops at the far kerb, so the far sidewalk stays whole
    /// (on a road wider than a sidewalk it stands half its run in from its own frontage, so that the band
    /// starts at the frontage and ends at the far kerb). A region wall's bodies are pinned
    /// (`SealPlanner::sealed_variant()`) and stand where they are put. Read by
    /// `BodyStance::stands_without_a_map()`, the one place that moves a body there.
    pub fn stands_at_its_kerb(&self) -> bool {
        todo!()
    }

    /// Whether the row's body stands on the middle of the street its lane is in
    /// (`StreetLattice::street_middle_beside()`): a stationary unpinned body that spans the street and closes
    /// it, the closing roadblock, whose band then covers both sidewalks. Read by
    /// `BodyStance::stands_without_a_map()`.
    pub fn stands_mid_street(&self) -> bool {
        todo!()
    }

    /// **Whether the row has no marble on the route** (`UnitFills`): it stands only in alleys
    /// (`stands_only_in_alleys()`), and no route goes through an alley (`RouteTree`); or it closes its whole
    /// street (`stands_mid_street()`, the closing roadblock), and every street of her routes keeps a sidewalk
    /// open (`OneSidewalkOpenRule`), so no unit there could stand it and a marble of it would only come back
    /// empty (inbox #1185 in gentle-owl: a view's bag holds every event possible in that view). **The rule
    /// leads and this follows**: the rule refuses from the band's geometry, and this restates the refusal for
    /// the bag, so a band narrowed to leave a sidewalk open is a change to both.
    /// `tests/test_one_sidewalk_open_rule.gd` keeps them in step: every catalogue row that stands mid street is
    /// refused alone on a street of her routes.
    pub fn stands_off_the_route(&self) -> bool {
        todo!()
    }

    /// Whether the row stands in alleys and on no other ground: the robber and the mouse. Such a row has no
    /// marble on the route (`stands_off_the_route()`), since no route goes through an alley. Stated over the
    /// ground the row lists rather than its id, so a row that shares the shape inherits the answer.
    pub fn stands_only_in_alleys(&self) -> bool {
        todo!()
    }

    /// Whether the row carries a field at all (a peak above zero): a silent body bills nothing round it, so
    /// standing clear of it is standing clear of its body.
    pub fn has_a_field(&self) -> bool {
        todo!()
    }

    /// **The peak of its field at its centre**, before a phase damps it (`FieldSpec::peak_through()`): its
    /// peak, swelled toward the field's multiplier over its `_duration` and beating with its pulse.
    /// `into_its_burst` is how long its burst has been running (`EventInstance::current_intensity()` hands its
    /// notice's run less its telegraph), which the swell is measured on; `age` is its own clock, which the
    /// pulse beats on; `beat` (`< 0.0` means "not given") replaces the pulse's reading with a multiplier the
    /// caller worked out (`EventInstance::caret_intensity_over_horizon()`).
    ///
    /// Where a caller has none of its own: `beat` is `-1.0`.
    pub fn peak_through(&self, age: f64, into_its_burst: f64, beat: f64) -> f64 {
        todo!()
    }

    /// How many seconds one beat of its pulse lasts, or 0 for a row that does not pulse.
    pub fn pulses_every(&self) -> f64 {
        todo!()
    }

    /// The peak rate of its field at its centre, before a swell, a pulse or a phase moves it, or 0 for a row
    /// with no field: what the share it emits now is measured against.
    pub fn peak(&self) -> f64 {
        todo!()
    }

    /// The rate of its field's louder core, or 0 for a row with none.
    pub fn core_rate(&self) -> f64 {
        todo!()
    }

    /// Where its field's louder core has fallen to nothing, or 0 for a row with none.
    pub fn core_reach(&self) -> f64 {
        todo!()
    }

    /// **The shape its field is priced from** (`EventInstance::field_shape()`), and the reach a long body gives
    /// it (`field_reach()`): its body's shape, or none — a point at its centre — for a row whose field is
    /// priced from its centre (`FieldSpec::from_its_centre()`, the fire engine), for a parked vehicle or for
    /// one that has no shape. What fills its sidewalk is priced from its centre too, so how long a thing is
    /// carries its noise no further.
    pub fn datum(&self) -> Option<GroundShape> {
        todo!()
    }

    /// Whether what its field lands on her ignores every wall between, where every other field stops at one:
    /// the explosion outside the building.
    pub fn passes_walls(&self) -> bool {
        todo!()
    }

    /// What one of its flock's birds emits at `at_distance` from the bird, carrying `share` of the peak over a
    /// field that ends at `outer` (`FieldSpec::bird_emission_at()`). Each bird is its own point, so a flock is
    /// priced as the sum of these, by the row (`emission_at()`) and by its live event alike.
    pub fn bird_emission_at(&self, at_distance: f64, share: f64, outer: f64) -> f64 {
        todo!()
    }

    /// A straight-line distance from a live instance's node beyond which its field is exactly zero, whatever
    /// its intensity, speed, heading or the way its shape lies, so an event's source
    /// (`EventExcitement::_field()`) can answer zero for a far source without working the field out: the
    /// field's own (`FieldSpec::silent_beyond()`, worked out once) and the body's reach round it. A flock and a
    /// guard walking away from his barrier centre their fields elsewhere, so the instance does not ask this for
    /// them.
    ///
    /// **Not `field_reach()`**, which is the field's own extent for the planners; this is the looser figure
    /// nothing can be past and still charge her. The body's reach is asked on every call, since it is one read
    /// of the row's shape, which is never changed once the row is built.
    pub fn silent_beyond(&self) -> f64 {
        todo!()
    }

    /// The same exemptions asked of the **def** alone, for the one caller that has no placement to ask about:
    /// `EventScheduler::role_for()` decides a role before any tile is chosen. Everything a placement adds is
    /// the caller's own question, asked by `EventPlan::counts_against_the_line()`: *is it actually standing
    /// anywhere*, and *is it a region door* (`EventPlan::is_door()`), since what makes a door a door is
    /// `RegionPlanner` standing it at one rather than any field on the def. No row the catalogue places is a
    /// door.
    ///
    /// **A row the day sites from her own walk is a sixth kind outside the line, and the only one exempt
    /// because closing the way is the point** (PLAYTEST-119 24). Day 3's fire is put on the branch she is
    /// walking so that the street she is on stops being a way through, and the engine parks across from it for
    /// the rest of the day, so asking whether a line survives along that sidewalk would refuse every site the
    /// design exists to make. Nothing physical closes it: the fire has no body (PLAYTEST-144 12), and the
    /// engine it calls parks on the carriageway, so the street's way through is the engine's field, a cost and
    /// not a closure. A one-shot carrying this flag is never placed at dawn (`DawnOneShots` plans it with no
    /// position), so nothing else in the day is judged differently because of it. **A recurring row carrying it
    /// is not exempt**: a poster crew closes nothing, and it is drawn at a location and judged as any other
    /// before it is handed to her walk with no position (`MarbleDraw::draw()`).
    pub fn has_a_line_to_avoid(&self) -> bool {
        todo!()
    }

    /// Whether the row's reach (`line_reach()`) is at least the far lane's, so the lane she would use to get
    /// past is itself billed. The far lane is the line a stroller needs across a sidewalk, measured between the
    /// two lanes of one on the street where they are nearest (`StreetLattice::nearest_far_lane_px()`), since
    /// the row is asked before it has a street: a sidewalk of two tiles means its centre is one tile (32px)
    /// from the near one, and a free tile is a line because a tile is wider than the 28px stroller (`2 *
    /// PLAYER_BODY_RADIUS`).
    pub fn reaches_the_far_lane(&self) -> bool {
        todo!()
    }

    /// **Whether a row that comes down a sidewalk toward her on foot, slower than she walks, is heard at the
    /// far column of her line** (`_way_across_reach_bound()`): it is sent ahead of her or comes down her line,
    /// does not keep to the carriageway, and its line reach is not under the bound. `validate()` refuses it.
    pub fn is_heard_at_the_far_column(&self) -> bool {
        todo!()
    }

    /// How far a row denies ground: **the disc it charges for**, `obstructs_within()` wherever it has a body,
    /// the larger of the two where both apply. A row that neither charges nor obstructs (the `playground`
    /// ambient, at intensity 0) is not something a line has to avoid.
    ///
    /// **Charging for is not the same as being heard on.** A walk through ground where a row emits less than
    /// `tuning::EXCITEMENT_DECAY_WALKING` nets the meter *down*, so it is ground a route does not have to be
    /// planned around and the placement rules in `EventScheduler` have no business refusing a placement over
    /// it. The disc is therefore where the emission crosses that rate, not `heard_within()`, where it stops
    /// reaching at all; the same distinction `DawnSpoilers::_denial_radius()` makes about calm ground, at a
    /// different rate and with a different zero. A row quieter than the rate everywhere denies **nothing**
    /// here, where it still denies its own inner disc to a pram trying to settle.
    ///
    /// **A lethal row keeps its whole `heard_within()`**: nothing about being quiet at the rim makes walking
    /// into it survivable.
    ///
    /// The plain disc rather than `field_reach()`'s forward-stretched ellipse, which differs only for a mobile
    /// row and only ahead of it. A flock would need its own answer, since its intensity is shared between
    /// bodies and the closed form below reads it far too wide; `pigeon_flock` is `Role::Scenery` and
    /// `EventPlan::counts_against_the_line()` is done with it before this is asked.
    ///
    /// **A parked vehicle's is only the disc it charges for**: its body is a rectangle no disc stands for,
    /// which the plan denies beside it (`EventPlan::denies()`).
    pub fn line_reach(&self) -> f64 {
        todo!()
    }

    /// **How far from its centre the row is loud**: over the walking decay at the top of its pulse
    /// (`reach_above(tuning::EXCITEMENT_DECAY_WALKING)`), the distance at which walking through it raises the
    /// meter. Zero for a row quieter than the decay everywhere. The plain disc, as `line_reach()` is, which
    /// states its reach over this.
    pub fn loud_within(&self) -> f64 {
        todo!()
    }

    /// How far from the centre a row still emits more than `rate`, over both parts of its field
    /// (`FieldSpec::reach_above()`): the field itself, and the core where it has one.
    pub fn reach_above(&self, rate: f64) -> f64 {
        todo!()
    }

    /// **Whether its coming gets a badge at the screen edge**, for her walking at `walk_speed`: lethal always,
    /// and otherwise only what she cannot outwalk (a thing slower than a walk is one she can turn round and
    /// leave). **A thing that comes all at once** (`comes_all_at_once()`) is one she cannot outwalk either: its
    /// noise is on her the moment it is there, so its badge is the only notice of it she gets — the escape
    /// city's explosion *(minty-lemur #785: explosions off screen with a warning sign showing the explosion)*.
    /// A thing that does not telegraph its coming (`telegraphs_its_coming()`) is outside the badge.
    pub fn announces_its_coming(&self, walk_speed: f64) -> bool {
        todo!()
    }

    /// **Whether it comes all at once**: warned of before it exists and standing where it comes, so there is no
    /// approach for her to watch — the escape city's explosion. Its badge is the whole of its notice: it gets
    /// one whatever its speed (`announces_its_coming()`), and a place puts its badge up only where her moving
    /// during it cannot bring the place into her sight (`SetOffWatch`).
    pub fn comes_all_at_once(&self) -> bool {
        todo!()
    }

    /// How fast it comes at her under its own steam: its chase speed for a pursuer, otherwise its route's speed
    /// (`RouteSpec::speed()`). What the badge starts a thing that arrives under its warning closing at.
    pub fn approach_speed(&self) -> f64 {
        todo!()
    }

    /// How far from its centre its field reaches her at all: where the badge measures the gap to.
    pub fn heard_within(&self) -> f64 {
        todo!()
    }

    /// How far from its centre its core reaches: the span a dog walker's dog is led ahead at is a share of it.
    pub fn core_within(&self) -> f64 {
        todo!()
    }

    /// Whether walking into its reach ends her day (`LethalSpec::ends_the_day()`): a place that ends the day. A
    /// car's strike is its driving's (`EventCarDriving`), not this.
    pub fn ends_the_day(&self) -> bool {
        todo!()
    }

    /// Whether it stands from dawn where its ambient source puts it (`game_enums::EventKind::Ambient`), never
    /// drawn from a bag and never appearing: the fairness contract exempts it, and nothing marks it. A
    /// playground stays all day; the squirrels leave as she comes.
    pub fn is_ambient(&self) -> bool {
        todo!()
    }

    /// Whether it is a car that drives (`_vehicle`), whose strike is its driving's.
    pub fn drives(&self) -> bool {
        todo!()
    }

    /// **The ground the car that drives covers at every heading** (`VehicleSpec::ground()`); `None` for every
    /// other row.
    pub fn vehicle_ground(&self) -> Option<VehicleFootprint> {
        todo!()
    }

    /// Whether that ground is its model's own (`VehicleSpec::has_its_real_size()`).
    pub fn drives_at_its_real_size(&self) -> bool {
        todo!()
    }

    /// **Its ground shape as seen heading along `heading`**: a car that drives at its real size is seen longer
    /// across the screen than up it (`VehicleFootprint::shape_along()`), and every other row has the one shape
    /// (`ground_shape()`).
    pub fn ground_shape_along(&self, heading: Vec2) -> GroundShape {
        todo!()
    }

    /// The ground its corners are laid for (`WayOn::through()`): its own at its real size, and the one size of
    /// all the others.
    pub fn turns_on(&self) -> VehicleFootprint {
        todo!()
    }

    /// Whether it is a car on a call, given whether it `stands_for_her` with its men out
    /// (`VehicleSpec::answers_a_call()`).
    pub fn answers_a_call(&self, stands_for_her: bool) -> bool {
        todo!()
    }

    /// Whether it comes after her (`_pursuit`), however its chase starts.
    pub fn pursues(&self) -> bool {
        todo!()
    }

    /// **Whether it is a man who comes after a passer-by and not after her**
    /// (`PursuitSpec::after_a_passer_by()`): the man a van that takes lets out, who runs at the nearest
    /// passer-by once his notice is over (`EventGrab`) and never ends her day.
    pub fn is_after_a_passer_by(&self) -> bool {
        todo!()
    }

    /// Whether it stops where its route ends and stands there for the rest of the day
    /// (`RouteSpec::parking_where_it_arrives()`): day 10's neighbor home before she reached them.
    pub fn parks_where_it_arrives(&self) -> bool {
        todo!()
    }

    /// Whether it was sent at her: it comes after her (`_pursuit`, however its chase starts), or the caller
    /// that sends it warns of it first (`WarningSpec::warned_first()`). The park cordon walks out everyone in
    /// the closed park but such a row, a car and the ambient ground.
    pub fn was_sent_at_her(&self) -> bool {
        todo!()
    }

    /// Whether it paces a beat (`RouteSpec::pacing()`): it walks its route to and fro and neither departs nor
    /// expires, where an ordinary mover walks its way once.
    pub fn paces_a_beat(&self) -> bool {
        todo!()
    }

    /// The id of the row it leaves where it ends (`Aftermath::leaves_behind()`), or "" for a row that leaves
    /// nothing: the escape's explosion leaves its crater in the road.
    pub fn leaves_behind(&self) -> String {
        todo!()
    }

    /// The row it leaves where it ends (`Aftermath::left_behind()`), or `None` for a row that leaves nothing:
    /// the catalogue's own row, the one `EventCatalogue::by_id()` answers for its id.
    pub fn left_behind(self: &Rc<Self>) -> Rc<Self> {
        todo!()
    }

    /// The id of the scar it leaves on the run where it happens (`Aftermath::scar_id()`), or "" for a row that
    /// leaves none: the burning building's burnt shell, the roadblock's barricade.
    pub fn scar_id(&self) -> String {
        todo!()
    }

    /// The picture it is drawn as, which is the silhouette its badge carries (`EventPictures::icon_for()`;
    /// `LookSpec::picture()`).
    pub fn picture(&self) -> Look {
        todo!()
    }

    /// **How far from her its own place has to be before nothing it draws can be in her view**:
    /// `tuning::OUT_OF_SIGHT`, and as much again as what it trails reaches behind it
    /// (`LookSpec::trails_behind()`), since a figure drawn that far back toward her is that much nearer. Where
    /// a departure ends (`EventDeparture::leave()`), how near her the streaming keeps a live one in the world
    /// (`EventStreaming`), and how far off a row sent down her line may be retired (`EventUnreachable`), each
    /// asked of the row rather than worked out from its look.
    pub fn out_of_sight_beyond(&self) -> f64 {
        todo!()
    }

    /// Whether it is a flock of bodies wheeling over one place (`FlockSpec::is_a_flock()`).
    pub fn is_a_flock(&self) -> bool {
        todo!()
    }

    /// Whether it holds her when she comes to it (`HoldSpec::detains_her()`): a chatting mother's conversation,
    /// a door's hut. What the crowd's walkers are held at.
    pub fn detains_her(&self) -> bool {
        todo!()
    }

    /// How long a hold of hers lasts, in seconds (`HoldSpec::detains_for()`), or 0 for a row that holds nobody.
    pub fn detains_for(&self) -> f64 {
        todo!()
    }

    /// Whether it is a door's hut: armed again once she has been let out and has walked away, where a chatting
    /// mother's conversation is spent for good (`HoldSpec::again()`).
    pub fn detains_again(&self) -> bool {
        todo!()
    }

    /// Whether it is a door's boom, solid only while lowered (`BodySpec::is_a_boom()`).
    pub fn is_a_boom(&self) -> bool {
        todo!()
    }

    /// **Whether its body is recorded on the ground for the whole day**: a standing body that stops her (a
    /// `ground_shape()` and `has_a_body()`), that does not move (`moves()`), since a mover is somewhere else by
    /// the time a route gets there (a moving wall pins her, so the catalogue exempts anything mobile from being
    /// solid at all), and is no door's: a hut that holds her (`detains_her()`) or the boom (`is_a_boom()`), a
    /// crossing the day keeps open, answered for a walker by `WalkerDoorHold` at a hut and for a car by
    /// `Crowd::_stop_for_gates()` at the boom, which detains nobody, so it is named by its own flag rather than
    /// by its hold. The rows whose ground the map's record of blocked tiles holds
    /// (`EventSpawner::footprint_of()` asks it), and the bodies the route rig keeps clear of before they are
    /// streamed in.
    pub fn stands_as_a_fixed_body(&self) -> bool {
        todo!()
    }

    /// Whether several of it count as the strongest one only: the pieces of a street being held, whose fields
    /// do not add up (`FieldSpec::as_one_barrier()`).
    pub fn counts_as_one_barrier(&self) -> bool {
        todo!()
    }

    /// How long its telegraph lasts, in seconds (`WarningSpec::telegraphs_for()`).
    pub fn telegraphs_for(&self) -> f64 {
        todo!()
    }

    /// Whether its coming is announced: the screen-edge badge and warning-first placement are for a thing that
    /// telegraphs its coming (`WarningSpec::telegraphs_its_coming()`).
    pub fn telegraphs_its_coming(&self) -> bool {
        todo!()
    }

    /// **Whether the man it is warns by his raised hand alone while he stands for his notice**
    /// (`WarningSpec::by_the_raised_hand_alone()`): no mark over her head and no doubled red caret until he
    /// charges. The man an unmarked van lets out, the escape van's included
    /// (`its_man_warns_by_his_raised_hand_alone()`).
    pub fn warns_by_the_raised_hand_alone(&self) -> bool {
        todo!()
    }

    /// Seconds from one of its instances coming to the next, kept on its own clock, or 0 for a row that does
    /// not come again on a clock (`_repeat_every`). A plan made of it starts from this.
    pub fn comes_again_every(&self) -> f64 {
        todo!()
    }
}
