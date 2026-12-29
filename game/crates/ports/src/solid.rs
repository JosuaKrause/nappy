//! What is solid near her.
//!
//! **Who fills the list, and on which step** (task 3 of stage 0). Her slide is handed one [`SolidNearHer`] a step, made
//! by the root right before [`crate::StepPart::Her`] from six owners, each asked for what lies within reach of the
//! place she stands at. All six answer with where their things stood **after the step before**, as the old game's
//! bodies did: the events and the cordon step after her, so she slides along where they were.
//!
//! | Owner | What | When it changes |
//! |---|---|---|
//! | the city (houses, the sea wall, the edge) | outlines and rectangles | never in a day; a door opened for the escape |
//! | street things (props, closure markers, street fillings) | rectangles, round posts | at dawn, and when the ground is filled anew |
//! | the garbage (`city-dressing`: a large heap, which alone of all garbage stops her) | rectangles, each drawn out to the wall the heap leans on | at dawn, and when a heap gives way to a plan |
//! | the parks (trees by their trunk, benches, the fence, the fountain) | round trunks, rectangles | at dawn |
//! | the live events | an event's solid part, turned with it | each events' step; none for one hidden or on its way out |
//! | the cordon (the tape of a closed stretch; its poles and officers have no body) | rectangles | each step of the resistance, and gone as it comes down |
//!
//! `city-dressing` answers for its heaps itself, since [`crate::Dressing::laid`] gives the street things a picture and a
//! place and not the wall. What it writes of a heap on [`facts::Today`] is for the crowd and for whoever chases her; her
//! slide does not read that.
//!
//! The crowd is in none of them: `Crowd` moves her and a walker apart by itself. The escape's building hands its walls
//! and shut doors in the first owner's place and has no other.

use base::{GroundShape, Rect, Vec2};

/// One solid thing: its shape round `at`, turned by `axis`.
#[derive(Clone, Debug, PartialEq)]
pub struct Solid {
    pub at: Vec2,
    /// The way its long side runs, of length 1. A disc's is east.
    pub axis: Vec2,
    pub shape: SolidShape,
    /// Whose it is, so that a slide can say what it met.
    pub of: SolidOf,
}

/// The four kinds of shape the old game's bodies had.
#[derive(Clone, Debug, PartialEq)]
pub enum SolidShape {
    /// Half its sides.
    Rectangle(Vec2),
    Disc(f64),
    /// Half the length between its two round ends, and their radius.
    Capsule(f64, f64),
    /// An outline round `at`, bent outward everywhere, its corners in order, clockwise on the screen: like the old game's
    /// engine, the slide knows no side of one that is listed the other way round. A house of another form is several.
    Outline(Vec<Vec2>),
    /// The ground under an event, as the row gives it.
    Ground(GroundShape),
}

/// Whose a solid thing is.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SolidOf {
    City,
    /// A prop, a marker of a closure, a filling, a heap of garbage.
    StreetThing,
    Park,
    Event(facts::EventId),
    Cordon,
}

/// What an owner of solid things answers.
pub trait SolidThings {
    /// Puts on `out` every solid thing of its own that reaches into `within`, in an order that is the same every run.
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer);
}

/// The list her slide is handed.
pub type SolidNearHer = Vec<Solid>;

/// An owner whose things are given.
#[derive(Clone, Debug, Default)]
pub struct FakeSolidThings(pub Vec<(Rect, Solid)>);

impl SolidThings for FakeSolidThings {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        out.extend(
            self.0
                .iter()
                .filter(|(reach, _)| reach.intersects(within))
                .map(|(_, solid)| solid.clone()),
        );
    }
}

/// Her slide, which the part `slide` implements and `her` is handed.
pub trait Slide {
    /// Moves her circle, [`base::tuning::PLAYER_BODY_RADIUS`] round `from`, by `by`, along whatever stands in the way, and
    /// with it the stroller's, [`base::her_numbers::PRAM_BODY_RADIUS`] round this place beside hers, `None` while the baby
    /// is on her arm and there is none. `along_from` is how far off straight into a wall the way has to be for her to go
    /// along it rather than stand still, in radians: the world's ([`facts::WorldMap::goes_along_a_wall_from`]).
    fn slide(
        &self,
        from: Vec2,
        stroller: Option<Vec2>,
        by: Vec2,
        solid: &SolidNearHer,
        along_from: f64,
    ) -> Slid;
    /// Moves her by `by` until the first touch, as a shove does.
    fn push(&self, from: Vec2, stroller: Option<Vec2>, by: Vec2, solid: &SolidNearHer) -> Slid;
}

/// Where a slide ended.
#[derive(Clone, Debug, PartialEq)]
pub struct Slid {
    pub to: Vec2,
    /// What she met on the way, once for each time she was turned off it, first met first: the same thing twice where she
    /// went along it and met it again.
    pub met: Vec<Contact>,
}

/// Something solid that stopped or turned her in a step: what a walker nobody steers reads to find its way off it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Contact {
    pub of: SolidOf,
    /// Where they touched, on its edge.
    pub at: Vec2,
    /// Away from it, toward her, of length 1.
    pub normal: Vec2,
}

/// A slide that goes the whole way or, where she or the stroller would end in something solid, not at all, and then says
/// what was met, as if straight on.
#[derive(Clone, Copy, Debug, Default)]
pub struct FakeSlide;

impl Slide for FakeSlide {
    fn slide(
        &self,
        from: Vec2,
        stroller: Option<Vec2>,
        by: Vec2,
        solid: &SolidNearHer,
        _along_from: f64,
    ) -> Slid {
        let to = from + by;
        let met: Vec<Contact> = solid
            .iter()
            .filter(|thing| thing.holds(to) || stroller.is_some_and(|off| thing.holds(to + off)))
            .map(|thing| Contact {
                of: thing.of,
                at: to,
                normal: by.normalized() * -1.0,
            })
            .collect();
        let to = if met.is_empty() { to } else { from };
        Slid { to, met }
    }
    fn push(&self, from: Vec2, stroller: Option<Vec2>, by: Vec2, solid: &SolidNearHer) -> Slid {
        self.slide(from, stroller, by, solid, 0.0)
    }
}

impl Solid {
    /// Whether `place` lies in it, for a fake: a rectangle is taken as unturned, everything else by the disc round it.
    fn holds(&self, place: Vec2) -> bool {
        let off = place - self.at;
        let farthest = |points: &[Vec2]| {
            points
                .iter()
                .map(|point| point.length())
                .fold(0.0, f64::max)
        };
        match &self.shape {
            SolidShape::Rectangle(half) => off.x().abs() < half.x() && off.y().abs() < half.y(),
            SolidShape::Disc(radius) => off.length() < *radius,
            SolidShape::Capsule(half, radius) => off.length() < half + radius,
            SolidShape::Outline(corners) => off.length() < farthest(corners),
            SolidShape::Ground(shape) => off.length() < shape.reach(),
        }
    }
}
