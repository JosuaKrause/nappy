//! Replaces `src/events/data/street_loop.gd`.

use crate::{event_def, street_filling};
use base::{Rect, Vec2};

/// How long one picture stands: 20 a second, the pace of everything that moves by itself in a model's pictures.
pub const SECONDS_A_PICTURE: f64 = 0.05;

const FOLDER: &str = "illustrated/burst-water-main/";

const FENCE_FOLDER: &str = "illustrated/works-fence/";

/// How long the ground of the burst water main is, along a street running across and along one running up.
const MAIN_ACROSS: f64 = 226.0;

const MAIN_UP: f64 = 146.0;

const WATER_PICTURES: i64 = 48;

/// A row of barricades on a street running across, seen from its end: how wide its canvas is, the line of it on
/// the middle of the street, and the lines under the feet of each of its sixteen trestles, two to a barricade,
/// from the upper house down (`StreetFilling::one_under_the_other()`).
const ROW_WIDTH: f64 = 23.0;

const MIDDLE_OF_THE_ROW: f64 = 148.0;

const UNDER_THE_TRESTLES: &[f64] = &[
    34.0, 61.0, 70.0, 96.0, 106.0, 121.0, 130.0, 145.0, 153.0, 168.0, 177.0, 192.0, 202.0, 228.0,
    237.0, 264.0,
];

/// How long the ground of the fence round street works is, along a street running across and along one running
/// up.
const FENCE_ACROSS: f64 = 144.0;

const FENCE_UP: f64 = 93.0;

/// The fence on a street running across, seen from its end: how wide its canvas is, the line of it on the
/// middle of the street and the lines under its feet, where two panels meet, from the upper wall down.
const FENCE_CANVAS: Vec2 = Vec2::new(150.0, 281.0);

const MIDDLE_OF_THE_FENCE: f64 = 160.0;

const UNDER_THE_FEET: &[f64] = &[48.0, 104.0, 163.0, 222.0, 279.0];

/// The columns a row of its mesh and its feet take at either edge of the canvas, and what each of its two signs
/// takes of it.
const A_ROW_OF_MESH: f64 = 24.0;

const THE_SIGNS: &[Rect] = &[
    Rect::new(19.0, 67.0, 28.0, 72.0),
    Rect::new(103.0, 67.0, 28.0, 72.0),
];

/// The line of the same canvas on the far end of the works, against the upper wall.
const FAR_END_OF_THE_WORKS: f64 = 41.0;

/// **What shuts a street from house to house, rendered from a model**, one row a thing (`of()`): the burst
/// water main, whose water never stands still, and the fence round street works, which has nothing that moves.
/// A row says how long the ground it shuts is along its street, and for each of the four streets it may stand
/// on, one running across the screen or up it, with a road or without one, the parts it is drawn in
/// (`Loop::parts()`): what stands still, a picture each or a piece of one, and what moves, a loop of pictures
/// no larger than it needs; and its long shadow where it has one. The pictures are at 25 px to a metre, beside
/// her (`art/illustrated/burst-water-main/`, `art/illustrated/works-fence/`; `docs/GRAPHICS.md`, "The burst
/// water main" and "The fence round street works").
///
/// **Its place is the middle of the ground it shuts**: a rectangle as wide as its street, from the outer foot
/// of one row of barricades to the outer foot of the other (`half_extents()`), so that nobody walks through a
/// barricade.
///
/// The pictures that move hold numbers in place of colors (`AtlasLibrary::material_of()`); those that stand
/// still hold their colors.
///
/// Data, with no scene: the pictures are named and never loaded.
#[derive(Clone, Debug)]
pub struct StreetLoop {
    look: event_def::Look,
    icon: &'static str,
    /// How long its ground is along a street running across and along one running up, in px as seen.
    long_across: f64,
    long_up: f64,
    /// Its loops by the street: across, up, across with no road, up with no road.
    loops: Vec<Loop>,
}

impl StreetLoop {
    pub fn new(
        look_of_it: event_def::Look,
        icon_of_it: &'static str,
        long_across: f64,
        long_up: f64,
        loops: &[Loop],
    ) -> Self {
        todo!()
    }

    /// The row named `thing`.
    pub fn of(thing: &'static str) -> Self {
        todo!()
    }

    /// The row the game draws `look_of_it` from, or `None` for a look that is drawn another way.
    pub fn drawn_as(look_of_it: event_def::Look) -> Option<Self> {
        todo!()
    }

    /// Half its ground as seen, along its street by across it, on a street `street_px` wide from house to house
    /// that runs up the screen where `runs_up`.
    pub fn half_extents(&self, runs_up: bool, street_px: f64) -> Vec2 {
        todo!()
    }

    /// Its pictures on a street running up the screen where `runs_up`, one with no road where `is_paved`.
    pub fn on_a_street(&self, runs_up: bool, is_paved: bool) -> Loop {
        todo!()
    }

    /// The picture that stands for it in a thought bubble and in a badge, in its colors on the events' own
    /// page: the hole with its water, one panel of the fence with its banner and its plate. Those lay every
    /// picture as it is on its page, and no picture of numbers is one that can be laid so.
    pub fn icon(&self) -> &'static str {
        todo!()
    }

    /// Every picture it is drawn from in the street.
    pub fn pictures(&self) -> Vec<&'static str> {
        todo!()
    }
}

/// A part of it that is sorted by itself: one picture that stands still or a piece of one, or the pictures of a
/// round, all of one size.
#[derive(Clone, Debug)]
pub struct Part {
    pictures: Vec<&'static str>,
    middle: Vec2,
    piece: street_filling::Piece,
}

impl Part {
    pub fn new(
        pictures_of_it: &[&'static str],
        on_the_picture: Vec2,
        piece_of_it: street_filling::Piece,
    ) -> Self {
        todo!()
    }

    pub fn pictures(&self) -> &[&'static str] {
        todo!()
    }

    pub fn moves(&self) -> bool {
        todo!()
    }

    /// The picture at `seconds` on the thing's own clock, from 0.
    pub fn picture_at(&self, seconds: f64) -> String {
        todo!()
    }

    /// The point that lies on the middle of the thing's ground, from the top left of its canvas; off the canvas
    /// for a part that stands away from there.
    pub fn middle(&self) -> Vec2 {
        todo!()
    }

    /// What of its canvas it shows, and how far below the middle of the thing's ground it is sorted against her
    /// and everything else that stands on the street.
    pub fn piece(&self) -> street_filling::Piece {
        todo!()
    }
}

/// It on one kind of street.
#[derive(Clone, Debug)]
pub struct Loop {
    parts: Vec<Part>,
    /// Starts as `""`.
    shadow: &'static str,
    /// Starts as `Vec2::ZERO`.
    middle_of_the_shadow: Vec2,
}

impl Loop {
    /// Where a caller has none of its own: `shadow_of_it` is `""`, `on_the_shadow` is `Vec2::ZERO`.
    pub fn new(parts_of_it: &[Part], shadow_of_it: &'static str, on_the_shadow: Vec2) -> Self {
        todo!()
    }

    /// Its parts in the order they are drawn where they are sorted alike.
    pub fn parts(&self) -> &[Part] {
        todo!()
    }

    /// Its long shadow, one picture; empty for ground torn open, which casts none.
    pub fn shadow(&self) -> &'static str {
        todo!()
    }

    /// The point of its shadow's canvas, from the top left, that lies on the middle of the thing's ground.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        todo!()
    }

    /// One round of what moves, in seconds.
    pub fn lasts(&self) -> f64 {
        todo!()
    }

    /// Every picture of it, once.
    pub fn pictures(&self) -> Vec<&'static str> {
        todo!()
    }
}
