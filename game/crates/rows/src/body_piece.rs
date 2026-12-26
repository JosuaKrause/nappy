//! Replaces `src/events/data/parts/body_piece.gd`.

use base::{GroundShape, Rect, Vec2};

/// **One solid piece of a row's body**: the ground it covers as seen on each kind of street, from the scene's
/// own middle. A value: nothing changes it once it exists, so every row and copy that holds it shares it.
///
/// **Almost every row is one piece at the origin** (`whole()`), which is what `BodySpec::pieces()` answers for
/// a row that declares none. The list exists for the one scene that leaves real ground open inside its own
/// span: a crash is two cars across the road, and a body spanning the whole street would be a wall where the
/// picture shows a way through on each sidewalk.
///
/// **The pieces are a subset of the body's shape.** `EventDef::validate()` refuses a piece reaching past the
/// shape's own reach, so `BodySpec::obstructs_within()` stays an upper bound on every body the row puts down,
/// and every planner can read that one disc without knowing pieces exist.
///
/// **Two grounds, because a scene has a picture for each kind of street**, and the camera shortens what lies up
/// the screen: a car across a street running up is as long as it is, and one across a street running across is
/// not.
#[derive(Clone, Debug)]
pub struct BodyPiece {
    /// Its middle and its shape on a street running up the screen, and on one running across it. Starts as
    /// `Vec2::ZERO`.
    middle_up: Vec2,
    shape_up: Option<GroundShape>,
    /// Starts as `Vec2::ZERO`.
    middle_across: Vec2,
    shape_across: Option<GroundShape>,
    /// Whether it lies as its street does, along the row's own spine, rather than as it is seen. Starts as
    /// `false`.
    lies_as_its_street: bool,
}

impl BodyPiece {
    /// The one piece of a row that declares none: `shape` at the origin, its spine the row's.
    pub fn whole(shape: GroundShape) -> Self {
        todo!()
    }

    /// A piece solid on the rectangle `up` on a street running up the screen and `across` on one running across
    /// it, both as seen, from the scene's middle.
    pub fn covering(up: Rect, across: Rect) -> Self {
        todo!()
    }

    /// Somebody who stands at `up` on a street running up the screen and at `across` on one running across it,
    /// solid `radius` round his feet.
    pub fn somebody_at(up: Vec2, across: Vec2, radius: f64) -> Self {
        todo!()
    }

    /// Where its middle is from the scene's, on a street running up the screen where `runs_up`.
    pub fn middle_on(&self, runs_up: bool) -> Vec2 {
        todo!()
    }

    /// The `GroundShape` it collides and casts its shadow as there.
    pub fn shape_on(&self, runs_up: bool) -> GroundShape {
        todo!()
    }

    /// Whether its spine is the row's own on its street (`whole()`). Any other lies as it is seen.
    pub fn lies_as_its_street(&self) -> bool {
        self.lies_as_its_street
    }

    /// The furthest it reaches from the scene's own middle, on the worse of the two streets: what
    /// `BodySpec::solid_reach()` maximises and what `EventDef::validate()` holds inside the body's own reach.
    pub fn reach(&self) -> f64 {
        todo!()
    }
}
