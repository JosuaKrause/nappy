//! Replaces `src/events/data/parts/body_spec.gd`.

use crate::BodyPiece;
use crate::{SidewalkFilling, StreetLoop};
use base::{GroundShape, StreetSection, Vec2};

/// **How a row's body and its picture lie on the street it stands on**, the one choice a body makes between
/// them (`lies()`): a body lies one way, so two cannot be written.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Lie {
    /// As it faces: nothing said.
    AsItFaces,
    /// Drawn as a spread across its street (`as_a_spread()`): segments or a whole scene fitted across the
    /// body's reach, laid along whichever axis `BodyStance::lies_vertically_at()` picks for the street it
    /// stands on (`SpreadLook::_draw_spread`, and `SpreadLook::_draw_wide_scene` for the seal pictures wide
    /// enough to span the street, each with an authored east-west asset, `EventPictures::wide_scene_texture`).
    /// A junction has no single street for the spread's axis, so `RowGround::tiles_for()` offers a spread no
    /// corner.
    Spread,
    /// Along its street without being drawn as a spread (`along_its_street()`): a protest's rank of placards
    /// and a firefight's cover. Their drawn box and their solid body's spine follow the street's axis
    /// (`EventFootprints::drawn_box_of()`, `BodyStance::spine_along()`); they never ask the spread's corner
    /// question.
    Along,
    /// Across its street (`across_its_street()`): a stationary vehicle left broadside across the carriageway,
    /// the burnt-out car, where the moving van stands along its sidewalk, and a door's boom, whose lowered arm
    /// is a capsule across the carriageway (`checkpoint_gate`). Decides which view it shows on a street
    /// (`BodyStance::spine_along()`) and so which way its body lies. **Only on a street**: on a junction or
    /// ground with no street the lay follows the body's facing, which for a boom is the street's own
    /// along-axis, so a boom is stood on ground that has its street (`tests/east_west_street.gd`,
    /// `tests/north_south_street.gd`) and never on open ground.
    Across,
    /// Parked along its street, headed the way the traffic of the lane beside its curb goes
    /// (`parked_along_its_street()`), as every parked vehicle stands (inbox #2332 in pebbly-otter): the
    /// delivery van, the ice cream van, the repair van, the moving van and the raid's van. Wherever it is
    /// placed it is headed so (`PlanBuilder::parked_heading()`), so the heading follows from where it stands.
    /// **Only the heading is said here**: the body stays its own shape, and a vehicle that closes its sidewalk
    /// closes it on every street alike.
    ParkedAlong,
}

/// **Which part of its street a body takes its length across from**, so that the body is as long as the street
/// it stands on is wide: the same row on a wider street is a longer body, and on a narrower one a shorter, with
/// no second row. A body that says none keeps the shape it was written with, wherever it stands (`spanning()`,
/// `on_a_street_of()`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Span {
    /// The shape as written, on every street.
    None,
    /// **Its own sidewalk and the road, and the far sidewalk left whole** (the roadblock): half of the street
    /// less a sidewalk's, either way from the kerb it stands on.
    KerbAndRoad,
    /// **The whole street, both sidewalks and the road** (the closing roadblock): half the street either way
    /// from its middle.
    WholeStreet,
    /// **The road** (a door's boom, the road's barrier of a region's wall): half the road either way from its
    /// middle, the shape's rounding kept.
    Road,
}

/// **When the row's body is solid to her.** Almost every body is a place, solid from its first frame for the
/// whole of its life; two rows are solid only part of the time, and a row is one or the other, never both.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum SolidWhen {
    /// From the instance's first frame: every body but the two below.
    Always,
    /// **The body arrives when the notice ends rather than with the instance** (`once_it_starts()`), for a row
    /// that turns on where she is already standing. Every other solid row is a *place*, on its tile before she
    /// gets near it. A vent on a timer closes ground she may be walking down at the moment it fires, and a body
    /// that appears around her is not something a telegraph can answer.
    ///
    /// So the notice runs with no body and the body goes down at the end of it, and the live event's body
    /// (`EventBody::come_down_clear_of_her()`) withholds it for as long as she is still inside the footprint:
    /// **a vent never turns on with her in it.** Nothing is placed and then moved, and withholding obstruction
    /// can only leave more ground reachable. Standing in a vent to keep it open costs the full field, so it is
    /// the most expensive way through rather than a way past.
    ///
    /// **A planner's own record does not know about this**: `EventManager` rasterises a row's body into
    /// `CityMap::obstructed_tiles` from the *plan*, before any instance exists, so a row solid this way reads
    /// as solid to the crowd and to route-clearing for the whole of its life. Use it on something placed where
    /// there is no lattice to clear, or accept that the ground is reserved the whole time.
    OnceItStarts,
    /// **A boom** (`while_lowered()`): a bar across a door's carriageway that the cars raise and lower
    /// (`Crowd::_stop_for_gates()`, through the `GateState` its instance carries), and that is solid to her
    /// **only while it is down**. `checkpoint_gate` is the one row that is one.
    ///
    /// It never detains: a lowered boom is a wall across the road and a raised one is ground she may walk
    /// under, at the price of the car that raised it and of the guard a walked crossing sets on her
    /// (`CheckpointController::_set_a_guard_on_her()`). The inspection is the huts' alone, and a hut never
    /// takes her in from the carriageway its own door's boom spans.
    ///
    /// Read in three more places, each because a boom is a door body that does not detain:
    /// `EventSpawner::footprint_of()` keeps it out of the crowd's per-tile record as it keeps the huts out (the
    /// cars' answer to it is the gate hold), `EventDirector` keeps the door's clear ground around it, and the
    /// live event's body lets its collision body follow the arm (`EventBody::follow_the_arm()`).
    WhileLowered,
}

/// **What the row's figure is to a crowd walker that meets it standing still** (inbox #905 in freckled-moose):
/// a walker may walk through a person or an animal standing still, and walks round an object or a vehicle. A
/// figure under way is given way to whatever it is, and a crowd car stands for any figure in its lane once it
/// has moved; this is only the walker's question about a figure that stands (`MoveProposal::is_walked_round()`,
/// which the live event marks from it with `MoveProposal::be_walked_round()`).
///
/// Every row declares it, and `EventDef::validate()` refuses one that does not: a default would have walkers
/// walk through a parked van, or round an invisible point, without anybody deciding either.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum StandsAs {
    /// Not declared: refused by `EventDef::validate()`.
    Undeclared,
    /// A person or an animal (`walked_through()`: a street musician, a policeman, a dog, a flock of pigeons):
    /// walked through while it stands, and given way to only while it moves.
    Somebody,
    /// An object or a vehicle (`walked_round()`: a cafe's tables, a stall, a van, a mast, the patrol car, the
    /// fire engine): walked round while it stands, as it is while it moves. One with a solid body is walked
    /// round by its tiles already (`CityMap::obstructed_tiles`); this also keeps a walker out of one that has
    /// none, a vehicle that drives.
    Something,
    /// Nothing a walker meets on the ground (`unmet()`): no picture of its own (`Look::None`), or a picture on
    /// a wall or flat on the ground (the fire on a facade, a burnt frontage, a crater, a steam vent). Walked
    /// through like a person while it stands; none of these moves.
    Nothing,
}

/// **Whether the row's figure, once it stands, stands there for good** (inbox #909 in freckled-moose): what
/// tells a crowd car behind it in its lane to turn round, as it does at a blocked street, rather than wait.
/// Behind a figure that has parked a car turns round; behind one that is only stopping (the patrol car at a red
/// light or while its man is out, a dog standing for its notice) it waits.
///
/// The row says whether its figure parks; the live event marks its move parked from this and its phase
/// (`MoveProposal::be_parked()`): a figure that never moves has parked from the start, and one that drives to
/// where it stops (`EventDef::parks_where_it_arrives()`) has parked once it is there. Every row declares it,
/// and `EventDef::validate()` refuses one that does not, and one whose declaration its motion contradicts: a
/// row that stops where it arrives parks, and a row that moves any other way, chases her or wheels as a flock
/// does not.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum WhenItStops {
    /// Not declared: refused by `EventDef::validate()`.
    Undeclared,
    /// It goes on (`going_on()`): a stand is a pause, and a car behind it waits for it to move (the patrol car,
    /// a dog, a cyclist, a pursuer, the column's trucks, anything that leaves or chases her).
    GoesOn,
    /// It parks (`parked()`): once it stands it stays for the rest of its time in the world, and a car behind
    /// it turns round (the fire engine at its fire, a van set up for the day, a stall, a barricade).
    Parks,
}

/// **The narrowest half-run a drawn body is given**, in px: a body smaller than this is still drawn and
/// footprinted at this width (`drawn_width()`), so the one statement of the floor is here.
pub const NARROWEST_HALF_RUN: f64 = 11.0;

/// **What a row is on the ground, as one value**: the ground shape its shadow and its solid body are both
/// derived from, whether it is solid (and so closes ground), the pieces it is solid in, when it is solid, what
/// a crowd walker takes it for while it stands, whether it parks once it stands, and how it lies on the street
/// it stands on. A row holds one (`EventDef::body()`); nothing changes it once it exists (a refinement returns
/// a new value), so a row's copies share it by reference, and the live body (`EventBody`) is handed it.
///
/// **The body is the shape.** A solid body's reach is its shape's (`obstructs_within()`), never a second number
/// chosen to match it, so a body whose radius disagrees with its shape cannot be written. A footprint is a
/// shape with nothing solid under it: a row with a look but no body, and a car that drives, whose body is laid
/// along its heading and closes no ground (`VehicleSpec`). See `docs/EVENTS.md`, "Solid things are solid".
///
/// **Anything that stands still is solid at the width it is drawn.** A rule rather than a list, or a delivery
/// van becomes scenery. The reach is half the silhouette, not a balance value, because
/// `SpreadLook::_draw_spread` draws a blocking object at exactly the width it obstructs. Four things are
/// exempt, each for its own reason: anything mobile (a moving wall on a two-tile sidewalk pins her against a
/// building), anything director-sited (`EventDef::validate()` refuses it: nothing checks that a thing sited out
/// of where she happens to be walking leaves a route to a park), anything with nothing drawn in the world (a
/// city-wide source, a playground the park already draws, the escape city's explosion, drawn only in its
/// badge), and a flock (`validate()` refuses it: several bodies wheeling inside one disc have no one silhouette
/// to be half of). And one constraint rather than an exemption: a lethal row's body has to fit inside its
/// lethal radius with her own body to spare.
#[derive(Clone, Debug)]
pub struct BodySpec {
    /// The ground shape its shadow and its solid body are both derived from, or `None` for a row with no
    /// picture.
    shape: Option<GroundShape>,
    /// Whether anything stops her here: a footprint has a shape and no body. Starts as `false`.
    solid: bool,
    /// Its ground where it stands on a street running up the screen, for a vehicle, whose length the camera
    /// shortens there (`vehicle()`); `None` for every body that is the same on both. `_shape` is the one on a
    /// street running across, the longer, so whatever reads one reach for the row reads the wider.
    shape_up: Option<GroundShape>,
    /// The vehicles it may be drawn as (`vehicle()`), empty for every other body.
    vehicles: Vec<&'static str>,
    /// What it stands as where it fills its sidewalk from the houses to the curb (`filling_a_sidewalk()`), by
    /// its name in `SidewalkFilling`; empty for every other body. Starts as `""`.
    fills_as: &'static str,
    /// What it stands as where it shuts its street from house to house (`filling_a_street()`), by its name in
    /// `StreetLoop`. Starts as `""`.
    loops_as: &'static str,
    /// What stands on the road along a parked vehicle's street side (`with_a_row_on_the_road()`), by its name
    /// in `VehicleFootprint`; empty for none. Starts as `""`.
    row_on_the_road: &'static str,
    /// The pieces its body is declared in, in the scene's own frame; empty means one piece at the origin
    /// (`BodyPiece`).
    declared: Vec<BodyPiece>,
    /// Who stands beside it (`with_people_beside()`), in the same frame.
    people_beside: Vec<BodyPiece>,
    /// Starts as `SolidWhen::Always`.
    solid_when: SolidWhen,
    /// Starts as `StandsAs::Undeclared`.
    stands_as: StandsAs,
    /// Starts as `WhenItStops::Undeclared`.
    when_it_stops: WhenItStops,
    /// Starts as `Lie::AsItFaces`.
    lie: Lie,
    /// Whether she bumps into its figure as into a walker of the crowd (`walked_into()`). Starts as `false`.
    is_walked_into: bool,
    /// Whether it keeps off the street trees' pits as well as the fixtures' feet (`keeping_off_tree_pits()`).
    /// Starts as `false`.
    keeps_off_tree_pits: bool,
    /// Starts as `Span::None`.
    span: Span,
    /// The pieces its body is made of with the default filled in: the declared ones, or one piece at the origin
    /// carrying the shape, none for a body with no shape. Worked out once when the value is made, since
    /// `EventLook::_draw_body_shadow()` asks on every draw of every visible event.
    laid: Vec<BodyPiece>,
    /// What `solid_reach()` answers, worked out once when the value is made, as `_laid` is: every event's box
    /// is asked on every tick. Starts as `0.0`.
    solid_reach: f64,
}

impl BodySpec {
    /// A row with nothing on the ground: no shape, nothing solid. It still says what a walker takes it for and
    /// whether it parks, like every body.
    pub fn none() -> Self {
        Self::blank().made()
    }

    /// A shape drawn and cast as a shadow, with nothing solid under it: a row with a look that stops nobody, a
    /// car that drives.
    pub fn footprint(shape: GroundShape) -> Self {
        Self {
            shape: Some(shape),
            solid: false,
            shape_up: None,
            vehicles: Default::default(),
            fills_as: "",
            loops_as: "",
            row_on_the_road: "",
            declared: Default::default(),
            people_beside: Default::default(),
            solid_when: SolidWhen::Always,
            stands_as: StandsAs::Undeclared,
            when_it_stops: WhenItStops::Undeclared,
            lie: Lie::AsItFaces,
            is_walked_into: false,
            keeps_off_tree_pits: false,
            span: Span::None,
            laid: Default::default(),
            solid_reach: 0.0,
        }
        .made()
    }

    /// A solid body of `shape`: she is stopped by it, and its reach is the shape's.
    pub fn solid(shape: GroundShape) -> Self {
        Self {
            shape: Some(shape),
            solid: true,
            shape_up: None,
            vehicles: Default::default(),
            fills_as: "",
            loops_as: "",
            row_on_the_road: "",
            declared: Default::default(),
            people_beside: Default::default(),
            solid_when: SolidWhen::Always,
            stands_as: StandsAs::Undeclared,
            when_it_stops: WhenItStops::Undeclared,
            lie: Lie::AsItFaces,
            is_walked_into: false,
            keeps_off_tree_pits: false,
            span: Span::None,
            laid: Default::default(),
            solid_reach: 0.0,
        }
        .made()
    }

    /// **A solid vehicle on the ground its model stands on** (`VehicleFootprint::of()`), a rectangle as seen on
    /// the street it is parked along (`shape_on()`). `drawn_as` names every vehicle the row may be drawn as;
    /// the ground is the longest's and the widest's of them.
    pub fn vehicle(drawn_as: &[&'static str]) -> Self {
        Self::blank().on_the_ground_of(drawn_as)
    }

    /// **A solid thing on all its sidewalk's width, from the houses to the curb** (`SidewalkFilling::of()`), a
    /// rectangle as seen on the street it stands on: `across_px` and `up_px` are how wide a sidewalk is on a
    /// street running across the screen and on one running up it.
    pub fn filling_a_sidewalk(thing: &'static str, across_px: f64, up_px: f64) -> Self {
        let mut spec = Self::blank();
        spec.fills_as = thing;
        spec.shape = Some(GroundShape::rect(
            SidewalkFilling::of(thing).half_extents(false, across_px),
        ));
        spec.shape_up = Some(GroundShape::rect(
            SidewalkFilling::of(thing).half_extents(true, up_px),
        ));
        spec.solid = true;
        spec.made()
    }

    /// **A solid thing on all its street's width, from house to house** (`StreetLoop::of()`), a rectangle round
    /// its own middle as seen on the street it stands on: `across_px` and `up_px` are how wide a street is that
    /// runs across the screen and one that runs up it.
    pub fn filling_a_street(thing: &'static str, across_px: f64, up_px: f64) -> Self {
        let mut spec = Self::blank();
        spec.loops_as = thing;
        spec.shape = Some(GroundShape::rect(
            StreetLoop::of(thing).half_extents(false, across_px),
        ));
        spec.shape_up = Some(GroundShape::rect(
            StreetLoop::of(thing).half_extents(true, up_px),
        ));
        spec.solid = true;
        spec.made()
    }

    /// **The same body, of what fills its sidewalk, as wide as `px`** wherever it stands: in the mouth of an
    /// alley, which is narrower than a sidewalk, so that it reaches from house to house and into neither.
    pub fn as_wide_as(&self, px: f64) -> Self {
        let mut next = self.clone();
        next.shape = Some(GroundShape::rect(
            SidewalkFilling::of(self.fills_as).half_extents(false, px),
        ));
        next.shape_up = Some(GroundShape::rect(
            SidewalkFilling::of(self.fills_as).half_extents(true, px),
        ));
        next.made()
    }

    /// The same body as `named` alone, one of the vehicles it may be (`vehicles()`).
    pub fn as_the_vehicle(&self, named: &'static str) -> Self {
        if !self.stands_on_its_ground() {
            self.drawn_as(&[named])
        } else {
            self.clone().on_the_ground_of(&[named])
        }
    }

    /// **The same body drawn as one of `vehicles`, and solid on the ground that one covers where it stands**
    /// (`BodyStance`), for a vehicle that does not park along its street: the truck backed into a building, of
    /// which the sidewalk holds the front, and the burnt-out cars of a hard seal. What the day's rules clear
    /// for it stays its own shape's.
    pub fn drawn_as(&self, these: &[&'static str]) -> Self {
        let mut next = self.clone();
        next.vehicles = these.to_vec();
        next.made()
    }

    /// **The same parked vehicle with a row of things on the road beside the curb**, along its street side: the
    /// repair van's cones (inbox #2572 in frosty-elk), named as their ground is in `VehicleFootprint`. She is
    /// stopped by the row as by the vehicle; a car's lane stays open, since its line and its sides pass the row
    /// (`StandingPiece::leaves_its_lane_open()`).
    pub fn with_a_row_on_the_road(&self, named: &'static str) -> Self {
        let mut next = self.clone();
        next.row_on_the_road = named;
        next.made()
    }

    /// The same body standing as `shape`, every other thing it says kept (solid stays solid, a footprint a
    /// footprint) but its span: what a copy placed where the ground is another width does (a seal's hard body,
    /// an alley's mouth wall), and a row of a different shape. A body given a shape of its own takes its length
    /// from no street.
    pub fn reshaped(&self, shape: GroundShape) -> Self {
        let mut next = self.clone();
        next.shape = Some(shape);
        next.shape_up = None;
        next.vehicles = Default::default();
        next.fills_as = "";
        next.loops_as = "";
        next.row_on_the_road = "";
        next.span = Span::None;
        next.made()
    }

    /// The same body, as long as the street it stands on is wide, in the way `span` says (`on_a_street_of()`):
    /// the shape it carries is the one for the street it is written for, and a plan fits it to the street it
    /// stands on.
    pub fn spanning(&self, span: Span) -> Self {
        let mut next = self.clone();
        next.span = span;
        next.made()
    }

    /// **The same body at the length a street of `street`'s width gives it**: a band of half the street less a
    /// sidewalk's for `Span::KerbAndRoad`, of half the street for `Span::WholeStreet`, and a capsule of half
    /// the road kept to its own rounding for `Span::Road`. Its pieces are things of a size of their own and
    /// stay as they are. Itself where it takes its length from no street, and for a street that gives the
    /// length it has, so a street the row was written for hands back the same value.
    pub fn on_a_street_of(&self, street: &StreetSection) -> Self {
        let Some(own) = self.shape else {
            return self.clone();
        };
        if self.span == Span::None {
            return self.clone();
        }
        let half_run = 0.5 * street.width_px();
        let shape = match self.span {
            Span::KerbAndRoad => GroundShape::band(half_run - 0.5 * street.sidewalk_px()),
            Span::WholeStreet => GroundShape::band(half_run),
            _ => {
                let rounding = own.rounding_radius();
                GroundShape::segment(
                    base::floats::maxf(0.0, 0.5 * street.road_px() - rounding),
                    rounding,
                )
            }
        };
        if base::floats::is_equal_approx(shape.reach(), own.reach()) {
            return self.clone();
        }
        let mut next = self.clone();
        next.shape = Some(shape);
        next.made()
    }

    /// Whether it takes its length from the street it stands on (`spanning()`).
    pub fn spans_a_street(&self) -> bool {
        self.span != Span::None
    }

    /// Which part of its street it takes its length from.
    pub fn spans(&self) -> Span {
        self.span.clone()
    }

    /// Whether it takes its length from the road alone (`Span::Road`: a door's boom, the road's barrier of a
    /// region's wall): a capsule as long as the road is wide and as deep along the street as its rounding, so a
    /// disc of its reach overstates it along the street by half the road less the rounding.
    pub fn spans_the_road(&self) -> bool {
        self.span == Span::Road
    }

    /// The same body solid in `pieces` only, inside its own shape and nowhere else.
    pub fn in_pieces(&self, pieces: &[BodyPiece]) -> Self {
        let mut next = self.clone();
        next.declared = pieces.to_vec();
        next.made()
    }

    /// **The same body with somebody standing at each of `people` beside it**: she is stopped by them as by it,
    /// and a walker of the crowd goes round them, since each takes the tile under his feet
    /// (`EventSpawner::footprint_of()`). What is asked of the body's own reach (`solid_reach()`) knows nothing
    /// of them.
    pub fn with_people_beside(&self, people: &[BodyPiece]) -> Self {
        let mut next = self.clone();
        next.people_beside = people.to_vec();
        next.made()
    }

    /// The same body, solid once its notice ends rather than from its first frame.
    pub fn once_it_starts(&self) -> Self {
        let mut next = self.clone();
        next.solid_when = SolidWhen::OnceItStarts;
        next.made()
    }

    /// The same body, a boom's: solid only while it is lowered.
    pub fn while_lowered(&self) -> Self {
        let mut next = self.clone();
        next.solid_when = SolidWhen::WhileLowered;
        next.made()
    }

    /// The same body, somebody a walker walks through while it stands.
    pub fn walked_through(&self) -> Self {
        let mut next = self.clone();
        next.stands_as = StandsAs::Somebody;
        next.made()
    }

    /// The same body, something a walker walks round while it stands.
    pub fn walked_round(&self) -> Self {
        let mut next = self.clone();
        next.stands_as = StandsAs::Something;
        next.made()
    }

    /// The same body, nothing a walker meets on the ground.
    pub fn unmet(&self) -> Self {
        let mut next = self.clone();
        next.stands_as = StandsAs::Nothing;
        next.made()
    }

    /// The same body, parked once it stands.
    pub fn parked(&self) -> Self {
        let mut next = self.clone();
        next.when_it_stops = WhenItStops::Parks;
        next.made()
    }

    /// The same body, going on once it stands.
    pub fn going_on(&self) -> Self {
        let mut next = self.clone();
        next.when_it_stops = WhenItStops::GoesOn;
        next.made()
    }

    /// The same body, of somebody who walks and is no danger to touch: **she bumps into him as into a walker of
    /// the crowd** (`EventBump`), moved apart and startled, and he is never solid.
    pub fn walked_into(&self) -> Self {
        let mut next = self.clone();
        next.is_walked_into = true;
        next.made()
    }

    /// **The same body, one that keeps off a street tree's pit as it keeps off a fixture's foot**
    /// (`FixtureGroundRule`): a roadblock's barriers, which would otherwise stand round a trunk at the curb. A
    /// parked vehicle keeps off both without saying so.
    pub fn keeping_off_tree_pits(&self) -> Self {
        let mut next = self.clone();
        next.keeps_off_tree_pits = true;
        next.made()
    }

    /// The same body, drawn as a spread across its street.
    pub fn as_a_spread(&self) -> Self {
        let mut next = self.clone();
        next.lie = Lie::Spread;
        next.made()
    }

    /// The same body, standing along its street without being drawn as a spread.
    pub fn along_its_street(&self) -> Self {
        let mut next = self.clone();
        next.lie = Lie::Along;
        next.made()
    }

    /// The same body, lying across its street.
    pub fn across_its_street(&self) -> Self {
        let mut next = self.clone();
        next.lie = Lie::Across;
        next.made()
    }

    /// The same body, a vehicle parked along its street, headed the way its lane's traffic goes.
    pub fn parked_along_its_street(&self) -> Self {
        let mut next = self.clone();
        next.lie = Lie::ParkedAlong;
        next.made()
    }

    /// Whether it has a body at all: something she is stopped by, rather than a figure she walks up to or a
    /// picture flat on the ground.
    pub fn has_a_body(&self) -> bool {
        self.obstructs_within() > 0.0
    }

    /// Its ground shape: the datum its shadow and its solid body are both derived from, or `None` for a row
    /// with no picture.
    pub fn ground_shape(&self) -> Option<GroundShape> {
        self.shape.clone()
    }

    /// Whether it is solid on the rectangle its model covers as seen on its street: a parked vehicle
    /// (`vehicle()`), what fills its sidewalk (`filling_a_sidewalk()`) or what shuts its whole street
    /// (`filling_a_street()`).
    pub fn stands_on_its_ground(&self) -> bool {
        self.shape_up.is_some()
    }

    /// What it stands as where it fills its sidewalk, by its name in `SidewalkFilling`; empty for every other
    /// body.
    pub fn fills_as(&self) -> &'static str {
        self.fills_as
    }

    /// Whether it fills its sidewalk and keeps to its house (`SidewalkFilling::keeps_to_its_house()`).
    pub fn keeps_to_its_house(&self) -> bool {
        !self.fills_as.is_empty() && SidewalkFilling::of(self.fills_as).keeps_to_its_house()
    }

    /// **How far from its middle a corner has to be, toward each end of its street, for a thing that keeps to
    /// its house** (`keeps_to_its_house()`): as far as it reaches on its ground or in what is drawn of it
    /// (`SidewalkFilling::reach_along_its_street()`); nothing either way for every other body.
    pub fn reach_from_a_corner(&self, runs_up: bool) -> Vec2 {
        if !self.keeps_to_its_house() {
            return Vec2::ZERO;
        }
        SidewalkFilling::of(self.fills_as).reach_along_its_street(runs_up)
    }

    /// What it stands as where it shuts its street from house to house, by its name in `StreetLoop`; empty for
    /// every other body.
    pub fn loops_as(&self) -> &'static str {
        self.loops_as
    }

    /// The vehicles it may be drawn as, by the names of `VehicleFootprint`, one of them once it stands on a
    /// street (`EventDef::on_the_street_at()`); empty for every body that is no vehicle's.
    pub fn vehicles(&self) -> &[&'static str] {
        &self.vehicles
    }

    /// What stands on the road along its street side, by its name in `VehicleFootprint`; empty for none.
    pub fn row_on_the_road(&self) -> &'static str {
        self.row_on_the_road
    }

    /// How far its body reaches from its middle along its street, one running up the screen where `runs_up`:
    /// half its length as seen for a vehicle, and all it reaches (`obstructs_within()`) for every other body.
    pub fn half_along_its_street(&self, runs_up: bool) -> f64 {
        if self.stands_on_its_ground() {
            f64::from(
                self.shape_on(runs_up)
                    .expect("it stands on its ground")
                    .rect_half_extents()
                    .x,
            )
        } else {
            self.obstructs_within()
        }
    }

    /// Its ground as seen on a street running up the screen where `runs_up`, and on one running across
    /// otherwise: the same shape on both for every body but a vehicle's.
    pub fn shape_on(&self, runs_up: bool) -> Option<GroundShape> {
        match self.shape_up {
            Some(up) if runs_up => Some(up),
            _ => self.shape,
        }
    }

    /// How far round its position its body stops her: its shape's reach when it is solid, 0 for a row that
    /// stops nothing. **It is the ground this row closes, which is not always the ground it is solid on**: a
    /// row solid in pieces puts its bodies down inside this disc and leaves the rest open (the crash), so *has
    /// a body* and *closes ground* differ for exactly one row and `solid_reach()` is the first of the two.
    /// Every planner reads this one: they clear, space and refuse ground, and an upper bound is the
    /// conservative answer.
    ///
    /// What shuts its whole street is written for both kinds of street, so this is the longer reach of the two.
    pub fn obstructs_within(&self) -> f64 {
        if !self.loops_as.is_empty() {
            return base::floats::maxf(
                self.shape.expect("a loop has a shape").reach(),
                self.shape_up.expect("a loop has a shape up").reach(),
            );
        }
        match self.shape {
            Some(shape) if self.solid => shape.reach(),
            _ => 0.0,
        }
    }

    /// The furthest any actual body of this row reaches from its own centre: `obstructs_within()` for every
    /// one-piece row, less for a row of several. **This is the "where is she stopped" reading of a body, and
    /// `obstructs_within()` is the "how much ground does this close" one.** Anything asking where her centre
    /// comes to rest (`EventDef::validate()`'s lethal-radius check) asks this; anything clearing or spacing
    /// ground asks `obstructs_within()`.
    pub fn solid_reach(&self) -> f64 {
        self.solid_reach
    }

    /// **How near its middle her own middle can come, less her body**: `solid_reach()` for every body but a
    /// parked vehicle's, which she can stand beside at half its width, on the street where that is least.
    pub fn nearest_side(&self) -> f64 {
        if !self.stands_on_its_ground() {
            return self.solid_reach();
        }
        self.half_across_its_street(true)
            .min(self.half_across_its_street(false))
    }

    /// **How far its body reaches from its middle across its street, in px**: its whole reach where it is laid
    /// across the street (a spread, a rank, a vehicle left broadside), and its rounding where its spine runs
    /// along it, as a parked vehicle's does. What says how much of its sidewalk it leaves (`SidewalkStance`). 0
    /// for a row that stops nothing. A vehicle's is half its width as seen on the street it is asked for, one
    /// running up the screen where `runs_up`.
    pub fn half_across_its_street(&self, runs_up: bool) -> f64 {
        if self.obstructs_within() <= 0.0 {
            return 0.0;
        }
        if self.stands_on_its_ground() {
            return f64::from(
                self.shape_on(runs_up)
                    .expect("it stands on its ground")
                    .rect_half_extents()
                    .y,
            );
        }
        let shape = self.shape.expect("what has a body has a shape");
        if self.lie == Lie::ParkedAlong || self.lie == Lie::AsItFaces {
            return shape.rounding_radius();
        }
        shape.reach()
    }

    /// **Half of what one of a row of them takes across its street**, one running up the screen where
    /// `runs_up`: for a burnt-out car, which is seen from an end on every street, half its width where they
    /// stand side by side and half its length as seen where they stand nose to tail. 0 for a body whose circle
    /// says it (`obstructs_within()`).
    pub fn half_of_a_place_in_a_row(&self, runs_up: bool) -> f64 {
        if !self.is_one_of_a_row() {
            return 0.0;
        }
        let ground = base::VehicleFootprint::of(self.vehicles[0]);
        if runs_up {
            ground.half_width(true)
        } else {
            ground.half_length(true)
        }
    }

    /// Whether it is one of a row of vehicles left across a street from house to house (the burnt-out cars),
    /// each solid on the ground its model covers.
    pub fn is_one_of_a_row(&self) -> bool {
        self.lie == Lie::Across && !self.vehicles.is_empty()
    }

    /// Whether it is somebody, a person or an animal, rather than an object or nothing on the ground.
    pub fn is_somebody(&self) -> bool {
        self.stands_as == StandsAs::Somebody
    }

    /// Whether it says it is solid and has no shape to be solid as, a body that would stop nobody while
    /// claiming to (`solid()` is handed a shape, which GDScript cannot refuse to be `None`);
    /// `EventDef::validate()` refuses it.
    pub fn is_solid_with_no_shape(&self) -> bool {
        self.solid && self.shape.is_none()
    }

    /// The pieces its body is made of, in the scene's own frame: the declared ones, or one piece at the origin
    /// carrying its shape. The one form a live event's body (`EventBody`), its shadow and `BodyStance`'s layout
    /// of a body (`pieces_at()`) are built from.
    pub fn pieces(&self) -> &[BodyPiece] {
        &self.laid
    }

    /// The pieces it declared, none for a body that is one piece at the origin.
    pub fn declared_pieces(&self) -> Vec<BodyPiece> {
        self.declared.clone()
    }

    /// Who stands beside it and stops her, each a piece at his feet; nobody for almost every row.
    pub fn people_beside(&self) -> &[BodyPiece] {
        &self.people_beside
    }

    /// When its body is solid to her: from its first frame, once it starts, or while a boom's arm is down.
    pub fn solid_from(&self) -> SolidWhen {
        self.solid_when.clone()
    }

    /// Whether it is a door's boom, solid only while lowered.
    pub fn is_a_boom(&self) -> bool {
        self.solid_when == SolidWhen::WhileLowered
    }

    /// Whether a crowd walker goes round its figure while it stands still, as round an object or a vehicle,
    /// rather than through it, as through a person or an animal.
    pub fn is_walked_round(&self) -> bool {
        self.stands_as == StandsAs::Something
    }

    /// Whether it keeps off a street tree's pit (`keeping_off_tree_pits()`, and every parked vehicle).
    pub fn keeps_off_tree_pits(&self) -> bool {
        self.keeps_off_tree_pits || self.stands_on_its_ground()
    }

    /// Whether she bumps into its figure as into a walker of the crowd (`walked_into()`).
    pub fn is_bumped_into(&self) -> bool {
        self.is_walked_into
    }

    /// Whether it says what a walker takes it for (every row does; `EventDef::validate()` asks).
    pub fn says_what_it_stands_as(&self) -> bool {
        self.stands_as != StandsAs::Undeclared
    }

    /// Whether its figure, once it stands, stands there for good: a crowd car behind it turns round rather than
    /// waits.
    pub fn parks(&self) -> bool {
        self.when_it_stops == WhenItStops::Parks
    }

    /// Whether it says whether it parks (every row does; `EventDef::validate()` asks).
    pub fn says_whether_it_parks(&self) -> bool {
        self.when_it_stops != WhenItStops::Undeclared
    }

    /// How it lies on its street: as a spread across it, along it, across it, parked along it with its lane's
    /// traffic, or as it faces.
    pub fn lies(&self) -> Lie {
        self.lie.clone()
    }

    /// **How wide its body's picture is drawn along its run, in px**: twice its reach, **floored at**
    /// `NARROWEST_HALF_RUN` a side. The one statement of the floor: the footprints and the spread's drawing ask
    /// it rather than each holding the number.
    pub fn drawn_width(&self) -> f64 {
        base::floats::maxf(NARROWEST_HALF_RUN, self.obstructs_within()) * 2.0
    }
}

impl BodySpec {
    fn made(mut self) -> Self {
        self.laid = if !self.declared.is_empty() {
            self.declared.clone()
        } else if let Some(shape) = self.shape {
            vec![BodyPiece::whole(shape)]
        } else {
            Vec::new()
        };
        self.solid_reach = self.furthest_reach();
        self
    }

    fn furthest_reach(&self) -> f64 {
        if self.shape.is_none() || self.obstructs_within() <= 0.0 {
            return 0.0;
        }
        if !self.loops_as.is_empty() {
            return self.obstructs_within();
        }
        self.laid.iter().fold(0.0, |furthest, piece| {
            base::floats::maxf(furthest, piece.reach())
        })
    }

    fn on_the_ground_of(mut self, drawn_as: &[&'static str]) -> Self {
        let mut across = Vec2::ZERO;
        let mut up = Vec2::ZERO;
        for name in drawn_as {
            let ground = base::VehicleFootprint::of(name);
            across = across.max(ground.shape(false).rect_half_extents());
            up = up.max(ground.shape(true).rect_half_extents());
        }
        self.vehicles = drawn_as.to_vec();
        self.shape = Some(GroundShape::rect(across));
        self.shape_up = Some(GroundShape::rect(up));
        self.solid = true;
        self.made()
    }

    fn blank() -> Self {
        Self {
            shape: None,
            solid: false,
            shape_up: None,
            vehicles: Vec::new(),
            fills_as: "",
            loops_as: "",
            row_on_the_road: "",
            declared: Vec::new(),
            people_beside: Vec::new(),
            solid_when: SolidWhen::Always,
            stands_as: StandsAs::Undeclared,
            when_it_stops: WhenItStops::Undeclared,
            lie: Lie::AsItFaces,
            is_walked_into: false,
            keeps_off_tree_pits: false,
            span: Span::None,
            laid: Vec::new(),
            solid_reach: 0.0,
        }
    }
}
