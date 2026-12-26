//! **What lies or stands across a whole street, rendered from a model, one row a thing** (`of()`): the picture
//! it is drawn from on a street running across the screen and on one running up, its long shadow, and where the
//! middle of the street lies on both. The pictures are at 25 px to a metre and reach from house wall to house
//! wall of the game's streets, 240 px on a street running across and 288 on one running up
//! (`art/illustrated/street-fillings/`; `docs/GRAPHICS.md`, "What shuts a whole street").
//!
//! On a street running across, a thing goes on under the roof of the house below, which hides its last 16 px.
//!
//! Data, with no scene: the pictures are named and never loaded.
//!
//! Replaces `src/events/data/street_filling.gd`.

use base::{Rect, Vec2};

/// The atlas group of the barriers of a closed street and its roadworks: the street's own kit, held for the
/// whole run, since any day may close a street.
const STREET_KIT: &str = "street_kit";

const FOLDER: &str = "illustrated/street-fillings/";

/// The row of barriers on a street running across, seen from its end: the lines of its canvas under the feet of
/// each of the sixteen trestles, two to a barrier, from the upper wall down. A trestle's piece reaches from the
/// feet of the one behind it to its own.
const UNDER_THE_TRESTLES: &[f64] = &[
    34.0, 54.0, 64.0, 84.0, 94.0, 114.0, 123.0, 144.0, 153.0, 174.0, 183.0, 203.0, 212.0, 233.0,
    242.0, 265.0,
];

/// The line of the same canvas on the middle of the street, and how far below it the nearer post of the sign
/// stands.
const MIDDLE_OF_THE_ROW: f64 = 148.0;

const FOOT_OF_THE_SIGN: f64 = 16.0;

/// The lines the sign takes, from over its plate to under its feet.
const LINES_OF_THE_SIGN: Vec2 = Vec2::new(98.0, 172.0);

/// Where the edge of its plate and the tip of its foot reach in among the trestles: on the row at the right end
/// and at the left one.
const THE_SIGN_AMONG_THE_TRESTLES_NEAR: &[Rect] = &[
    Rect::new(27.0, 99.0, 4.0, 18.0),
    Rect::new(27.0, 117.0, 3.0, 1.0),
    Rect::new(27.0, 159.0, 3.0, 7.0),
];

const THE_SIGN_AMONG_THE_TRESTLES_FAR: &[Rect] = &[
    Rect::new(17.0, 99.0, 4.0, 18.0),
    Rect::new(18.0, 117.0, 3.0, 1.0),
    Rect::new(18.0, 159.0, 3.0, 7.0),
];

/// The barriers of a closed street at one of its ends, with the sign behind them on the shut side: `at_a` the
/// upper or left end.
pub fn barrier(runs_up: bool, at_a: bool) -> Picture {
    todo!()
}

/// The road dug up from wall to wall.
pub fn roadworks(runs_up: bool) -> Picture {
    todo!()
}

/// The truck crane that lifts a water tank onto the house above, with what lies ready on either sidewalk. It
/// stands on a street running across alone. The tank that hangs from it is a loop of its own (`CraneLoad`).
pub fn crane() -> Picture {
    todo!()
}

/// Things that stand one nearer than the other in the same `columns` of a canvas, each with its feet on a line
/// of `lines_under`: a piece reaches from the feet of the one behind it to its own. `middle` is the line of the
/// canvas on the middle of the street.
///
/// **The one way a row that goes away from the camera is cut**, the barriers of a closed street and the
/// barricades beside a burst water main (`StreetLoop`) alike, each by the feet of its own trestles.
pub fn one_under_the_other(columns: Vec2, lines_under: &[f64], middle: f64) -> Vec<Piece> {
    todo!()
}

/// What is left of `parts` with `taken` cut out of them: beside each rectangle taken out of one, and over and
/// under it.
pub fn without(parts: &[Rect], taken: &[Rect]) -> Vec<Rect> {
    todo!()
}

/// One part of a picture that sorts among whoever walks by itself: what of the canvas it shows, and where on
/// the ground it stands.
#[derive(Clone, Debug)]
pub struct Piece {
    parts: Vec<Rect>,
    foot: f64,
}

impl Piece {
    pub fn new(parts_of_the_canvas: &[Rect], foot_of_it: f64) -> Self {
        todo!()
    }

    /// The parts of the canvas it shows, in its pixels, none over another; an empty rectangle for the whole of
    /// it.
    pub fn parts(&self) -> &[Rect] {
        todo!()
    }

    /// How far below the middle of the street it stands, in px (`DrawLayer`, "Within a layer, depth is the
    /// feet").
    pub fn foot(&self) -> f64 {
        todo!()
    }
}

/// Its picture on one kind of street, with the point of each canvas that lies on the middle of the street.
#[derive(Clone, Debug)]
pub struct Picture {
    named: &'static str,
    page: &'static str,
    middle: Vec2,
    middle_of_the_shadow: Vec2,
    pieces: Vec<Piece>,
    ground: Rect,
}

impl Picture {
    /// Where a caller has none of its own: `ground_of_it` is `Rect::new()`.
    pub fn new(
        named: &'static str,
        page_of_it: &'static str,
        on_the_picture: Vec2,
        on_the_shadow: Vec2,
        cut_into: &[Piece],
        ground_of_it: Rect,
    ) -> Self {
        todo!()
    }

    pub fn picture(&self) -> String {
        todo!()
    }

    pub fn shadow(&self) -> String {
        todo!()
    }

    /// The atlas group that holds both.
    pub fn page(&self) -> &'static str {
        todo!()
    }

    /// The point of its canvas, from the top left, that lies on the middle of the street.
    pub fn middle(&self) -> Vec2 {
        todo!()
    }

    /// The same point of its shadow's canvas.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        todo!()
    }

    /// The pieces it is stood in, the furthest first, each at its own foot. On a street running up it lies
    /// across the screen and is one piece. On a street running across it goes away from the camera, wall to
    /// wall, and she comes up to it from the side: every barrier's post, the sign and everything beside the
    /// trench is before or behind her by where it stands.
    pub fn pieces(&self) -> &[Piece] {
        todo!()
    }

    /// The ground it covers, in px from the middle of the street; empty for the barriers, whose body is the
    /// closure's own.
    pub fn ground(&self) -> Rect {
        todo!()
    }

    /// The ground it covers with the middle of its street at `middle`.
    pub fn ground_at(&self, middle_of_the_street: Vec2) -> Rect {
        todo!()
    }
}
