//! **What the police and the army put across a street, rendered from models**: the pieces of a roadblock
//! (`piece()`), the booth of a checkpoint (`booth()`) and its boom (`boom()`), each picture with the point of
//! its canvas that lies on the middle of its ground, and the same point of its long shadow. At 25 px to a
//! metre, beside her (`art/illustrated/barrier-kit/`; `docs/GRAPHICS.md`, "What the police and the army put
//! across a street").
//!
//! Data, with no scene: the pictures are named and never loaded.
//!
//! Replaces `src/events/data/barrier_kit.gd`.

use crate::{event_def, sidewalk_filling};
use base::Vec2;

/// Whose roadblock it is (`force_on()`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Force {
    Police,
    Army,
}

/// The parts a roadblock is laid out of (`RoadblockPieces`): the upper or left sidewalk's, the far one's, the
/// road's with its sign, an alley mouth's, and the road's with no sign, for the one that leaves a sidewalk
/// free. *("there are two kinds of roadblocks. one that is open and one that is closing the street", inbox
/// #1491 in silky-lemur.)*
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Piece {
    Sidewalk,
    SidewalkBeyond,
    Road,
    Alley,
    RoadOpen,
}

/// The atlas group that holds every picture here and its shadow.
pub const PAGE: &str = "barrier_kit";

const FOLDER: &str = "illustrated/barrier-kit/";

/// The first day the roadblocks are the army's: the morning it arrives (`docs/NARRATIVE.md`). The escape comes
/// after it.
pub const ARMY_FROM_DAY: i64 = 13;

/// Seconds each picture of a boom stands while its arm goes up or comes down.
pub const BOOM_STEP_SECONDS: f64 = 0.05;

/// Where a boom's picture on a street running across is cut in three, in px below the middle of the road: above
/// the first cut stand the cabinet at the upper curb, the signal beside it and the arm that turns on it, once
/// it is up; between the two hangs the lowered arm over the upper lane; below the second lie the arm's end and
/// the fork it rests in at the lower curb.
pub const BOOM_CUTS: &[f64] = &[-45.0, 3.0];

/// The upper left corner, from the middle of the road, of what stands before the booth in a boom's picture on a
/// street running up: the cabinet, the short arm and the counterweight it carries, with whatever else of the
/// picture lies right of it and below.
pub const BOOM_FOOT: Vec2 = Vec2::new(63.0, -26.0);

/// How far below the middle of the road that part stands, in px, where the weight's ground ends toward the
/// viewer; and the arm itself, over the road and before the railings beside either booth. **The booth's guard
/// is drawn with his booth, so this part goes over him wherever the two meet**, though he stands nearer: the
/// weight ends short of him in every picture (`tests/test_barrier_kit.gd`).
pub const BOOM_FOOT_STANDS: f64 = 14.0;

pub const BOOM_ARM_STANDS: f64 = 1.0;

/// Seconds a booth's door stands open for the guard who comes out of it.
pub const DOOR_OPEN_SECONDS: f64 = 0.7;

/// Whose roadblocks stand on `day`.
pub fn force_on(day: i64) -> Force {
    todo!()
}

/// The picture of `of_it` on a street running up the screen where `runs_up`. The army's two sidewalks have the
/// same one.
pub fn piece(force: Force, of_it: Piece, runs_up: bool) -> Picture {
    todo!()
}

/// The booth on `place`, its door open where it is and shows, its lamps lit where there is power.
///
/// Where a caller has none of its own: `open` is `false`, `powered` is `true`.
pub fn booth(place: sidewalk_filling::Place, open: bool, powered: bool) -> Picture {
    todo!()
}

/// How many pictures a boom's arm takes from lowered (0) to raised (the last).
pub fn boom_steps() -> i64 {
    todo!()
}

/// The boom at `step`, over the road of a street running up the screen where `runs_up`, its lamps lit where
/// there is power.
///
/// Where a caller has none of its own: `powered` is `true`.
pub fn boom(runs_up: bool, step: i64, powered: bool) -> Picture {
    todo!()
}

/// Every picture a row drawn as `look` can show, whichever force's it is; empty for a look that is drawn
/// another way.
pub fn drawn_as(look: event_def::Look) -> Vec<Picture> {
    todo!()
}

/// The picture that stands for a row drawn as `look` at any size, in a thought or a badge, for a roadblock of
/// `force`: the open one is told by a sidewalk's barrier and the closing one by the road's with its sign.
///
/// Where a caller has none of its own: `force` is `Force::Police`.
pub fn icon(look: event_def::Look, force: Force) -> &'static str {
    todo!()
}

/// One picture of the kit.
#[derive(Clone, Debug)]
pub struct Picture {
    named: &'static str,
    middle: Vec2,
    middle_of_the_shadow: Vec2,
    shadow_named: &'static str,
}

impl Picture {
    /// Where a caller has none of its own: `shadow_of` is `""`.
    pub fn new(
        named: &'static str,
        on_the_picture: Vec2,
        on_the_shadow: Vec2,
        shadow_of: &'static str,
    ) -> Self {
        todo!()
    }

    pub fn picture(&self) -> String {
        todo!()
    }

    /// The same one with its lamps out, for a city with no power: a booth or a boom, whose shadow is the same.
    pub fn without_power(&self) -> Self {
        todo!()
    }

    pub fn shadow(&self) -> String {
        todo!()
    }

    /// The point of its canvas, from the top left, that lies on the middle of its ground.
    pub fn middle(&self) -> Vec2 {
        todo!()
    }

    /// The same point of its shadow's canvas.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        todo!()
    }
}
