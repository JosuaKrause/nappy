//! Replaces `src/events/data/sidewalk_filling.gd`.

use crate::{PlacePerson, event_def};
use base::{OrderedMap, Vec2};

/// The four sidewalks: above and below the road of a street running across the screen, left and right of one
/// running up.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Place {
    Upper,
    Lower,
    Left,
    Right,
}

/// The atlas group that holds every picture here and its shadow.
pub const PAGE: &str = "sidewalk_fillings";

const FOLDER: &str = "illustrated/sidewalk-fillings/";

/// **What fills a sidewalk from the houses to the curb, rendered from a model, one row a thing** (`of()`): how
/// long it is along its street, and for each of the four sidewalks a street has (`Place`) the picture it is
/// drawn from there, its long shadow and where the middle of its ground lies on both. The pictures are at 25 px
/// to a metre, beside her (`art/illustrated/sidewalk-fillings/`; `docs/GRAPHICS.md`, "What fills a sidewalk").
///
/// **As wide as its sidewalk, whatever that is** (`half_extents()`): nobody gets past one, so its body leaves
/// no strip at either side (inbox #2736 in amber-marten), and its length alone is written here.
///
/// **A thing need not have a picture for every place** (`stands_at()`): the seal that puts it down knows where
/// it goes. **One with a front has two for each** (`turns()`): the market stall's seller looks along the
/// sidewalk, one way or the other. One that leans on a house, or hangs from its window, says so
/// (`Picture::leans_on_a_front()`, `Picture::hangs_from_a_window()`), and is put down only where there is one:
/// the dumpster on the upper sidewalk has its chute where it is turned to the house, up the screen, and stands
/// there without one where it is turned any other way.
///
/// **Who is there moves** (`Picture::people()`): the restaurant's guests and waiter, the stall's seller and the
/// dug-up sidewalk's workers are pictures of their own laid on the picture of the place without them. The
/// restaurant and the stall stand for themselves elsewhere by a picture with everybody in it (`icon()`).
///
/// Data, with no scene: the pictures are named and never loaded.
#[derive(Clone, Debug)]
pub struct SidewalkFilling {
    look: event_def::Look,
    /// How long its ground is along a street running across and along one running up, in px as seen.
    long_across: f64,
    long_up: f64,
    pictures: OrderedMap<Place, Picture>,
    /// Its pictures turned to the right or down the screen, on the places where that shows another one than
    /// `_pictures` has for the left and up: all of them for a thing with a front, the upper sidewalk's for the
    /// dumpster; empty for every other.
    pictures_turned: OrderedMap<Place, Picture>,
    /// The picture that stands for it where nobody could move, or empty for the one of the upper sidewalk.
    /// Starts as `""`.
    whole: &'static str,
    /// How far what is drawn of it stands from the middle of its ground, in px: to either side on a street
    /// running across, and toward the top and the bottom of the screen on one running up. Starts as `0.0`.
    drawn_across: f64,
    /// Starts as `Vec2::ZERO`.
    drawn_up: Vec2,
    /// Whether nothing of it ever passes its house's corner (`keeping_to_its_house()`). Starts as `false`.
    keeps_to_its_house: bool,
}

impl SidewalkFilling {
    /// Where a caller has none of its own: `turned` is `{}`, `whole` is `""`.
    pub fn new(
        look_of_it: event_def::Look,
        long_across: f64,
        long_up: f64,
        pictures: &OrderedMap<Place, Picture>,
        turned: &OrderedMap<Place, Picture>,
        whole: &'static str,
    ) -> Self {
        todo!()
    }

    /// The same, its pictures standing `across` px to either side of the middle of its ground on a street
    /// running across, and `up` px toward the top of the screen and `down` px toward the bottom on one running
    /// up: the solid pixels of the widest and the tallest picture it has, rounded to the px (the soft edge of a
    /// picture, half opaque or less, is not counted).
    pub fn drawn_to(self, across: f64, up: f64, down: f64) -> Self {
        todo!()
    }

    /// The same, of a thing nothing of which passes its house's corner into the crossing street
    /// (`keeps_to_its_house()`).
    pub fn keeping_to_its_house(self) -> Self {
        todo!()
    }

    /// The row named `thing`.
    pub fn of(thing: &str) -> Self {
        todo!()
    }

    /// The row the game draws `look_of_it` from, or `None` for a look that is drawn another way.
    pub fn drawn_as(look_of_it: event_def::Look) -> Option<Self> {
        todo!()
    }

    /// Half its ground as seen, along its street by across it, on a sidewalk `sidewalk_px` wide of a street
    /// running up the screen where `runs_up`.
    pub fn half_extents(&self, runs_up: bool, sidewalk_px: f64) -> Vec2 {
        todo!()
    }

    /// Whether a place where it would pass its house's corner is refused it: every one but the market stall,
    /// which only keeps off the corner itself.
    pub fn keeps_to_its_house(&self) -> bool {
        self.keeps_to_its_house
    }

    /// **How far from the middle of its ground it reaches toward each end of its street**, on its ground or in
    /// what is drawn of it, whichever is further, in px: `x` toward the low end (the left on a street running
    /// across, the top of the screen on one running up), `y` toward the high end. On a street running up what
    /// stands high is drawn up the screen past its own ground, so it reaches further toward that end than
    /// toward the other.
    pub fn reach_along_its_street(&self, runs_up: bool) -> Vec2 {
        todo!()
    }

    /// Whether it has a picture for `place`.
    pub fn stands_at(&self, place: Place) -> bool {
        todo!()
    }

    /// Its picture on `place`, turned `toward`, and on a place it has none for the one of the upper sidewalk,
    /// which faces her.
    ///
    /// Where a caller has none of its own: `toward` is `Vec2::LEFT`.
    pub fn at(&self, place: Place, toward: Vec2) -> Picture {
        todo!()
    }

    /// Whether it has a front, which looks along its street one way or the other.
    pub fn turns(&self) -> bool {
        todo!()
    }

    /// The picture that stands for it at any size, in a badge or a thought.
    pub fn icon(&self) -> &'static str {
        todo!()
    }

    /// Everybody who is there on any of its places.
    pub fn people(&self) -> Vec<PlacePerson> {
        todo!()
    }

    /// Every picture it is drawn from and the one that stands for it, shadows and people apart.
    pub fn pictures(&self) -> Vec<String> {
        todo!()
    }
}

/// Its picture on one sidewalk, with the point of each canvas that lies on the middle of its ground.
#[derive(Clone, Debug)]
pub struct Picture {
    named: &'static str,
    middle: Vec2,
    middle_of_the_shadow: Vec2,
    /// Starts as `false`.
    leans: bool,
    /// Starts as `false`.
    hangs: bool,
    people: Vec<PlacePerson>,
    /// Starts as `false`.
    is_left_alone_at_times: bool,
}

impl Picture {
    pub fn new(named: &'static str, on_the_picture: Vec2, on_the_shadow: Vec2) -> Self {
        todo!()
    }

    /// The same picture of a thing that stands against a house.
    pub fn against_a_house(self) -> Self {
        todo!()
    }

    /// The same picture of a thing that hangs from a window over its middle.
    pub fn below_a_window(self) -> Self {
        todo!()
    }

    /// The same picture with those people on it, in the order they are drawn.
    pub fn with(self, people: &[PlacePerson]) -> Self {
        todo!()
    }

    /// The same with nobody there at half of the places it stands at.
    pub fn with_at_times(self, people: &[PlacePerson]) -> Self {
        todo!()
    }

    /// Who is there, in the order they are drawn: nobody for most things.
    pub fn people(&self) -> &[PlacePerson] {
        todo!()
    }

    /// Whether they are there at half of the places alone.
    pub fn is_left_alone_at_times(&self) -> bool {
        todo!()
    }

    /// Whether it makes sense only with a house at its back, all along it.
    pub fn leans_on_a_front(&self) -> bool {
        todo!()
    }

    /// Whether its middle has to be a window's.
    pub fn hangs_from_a_window(&self) -> bool {
        todo!()
    }

    pub fn picture(&self) -> String {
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
