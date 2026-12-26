//! **The fire in the openings of a front put together from `CityKit`**: for each part that burns the loop of
//! pictures it burns with (`Loop`), and where the part's ground point lies on them. The pictures are
//! `art/illustrated/front-fire/` (`docs/GRAPHICS.md`, "The fire in the new fronts").
//!
//! **Data, with no scene and no choice**: the pictures are named and never loaded. Which windows burn, with
//! which flame, and in what order they are drawn is the house's fire's, and the step that draws one has it in
//! docs/todo/2026-12-14-sandy-penguin/plan.md (section 13).
//!
//! **A loop is laid with its point on the ground point of the part it burns in**, over the whole part: the
//! light on the wall, the burnt frame, the fire in the room and the flame are one picture. The burnt frame has
//! the low soot of a floor under the roof's ledge, since a fire's own smoke stands where the rest would be, so
//! **one loop serves a window on every floor**, that of a house of one floor among them, and one behind a fire
//! escape's landing, over which the escape is laid again. A window of a ground floor has loops of its own: the
//! fire in the room, the bars before it, and before them the flame that licks out between them, in one picture
//! as well.
//!
//! **Heavy stone stays whole round its fire.** A window with stone laid round it burns with loops that have no
//! frame, no sill and no soot of their own, only the light, the room and the flame, so the burnt stone under
//! them shows; and an entrance's loop is what its doorway shows and nothing of the stone (`entrance()`).
//!
//! The models' own numbers lie beside the pictures (`places.json`, `places_stone.json`), and the suite holds
//! this table to them.
//!
//! Replaces `src/city/kit_fire.gd`.

use crate::city_kit;
use base::Vec2;

/// How a window burns: with one of two tall flames, which rise over the window of the floor above, with a small
/// one that stays inside its bay and a little to the east of it, or only in the room.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Flame {
    Tall,
    TallToo,
    Small,
    Inside,
}

/// The windows that burn each in its own way: one of an upper floor, a tall one, and one of a ground floor
/// behind its bars; and the first and the third again where stone is laid round them (`CityKit::surround()`) or
/// an entrance belongs to them (`CityKit::Part::window_place()`), whatever that stone is.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Opening {
    Plain,
    Tall,
    Barred,
    InStone,
    BarredInStone,
}

/// The atlas page all of its pictures are on.
pub const ATLAS_GROUP: &str = "front_fire";

/// How many pictures every loop has. The last goes on into the first.
pub const FRAMES: i64 = 8;

const FOLDER: &str = "illustrated/front-fire/";

/// How far over the wall's head the middle of a burning hole in the roof lies, in px, where nothing on the roof
/// is in its way.
pub const HOLE_OVER_THE_HEAD: f64 = 48.0;

/// From where to where the middle of the hole lies east of a top window's bay for its tall flames to run into
/// the fire on the roof, with some px to spare: they lean east, so it reaches into the next bay.
const MEETS_FROM: f64 = 8.0;

const MEETS_TO: f64 = 96.0;

const FLAMES: &[(Flame, &str)] = &[
    (Flame::Tall, "a"),
    (Flame::TallToo, "b"),
    (Flame::Small, "c"),
    (Flame::Inside, "alight"),
];

const WINDOW_POINTS: &[(Flame, Vec2)] = &[
    (Flame::Tall, Vec2::new(-1.0, 149.0)),
    (Flame::TallToo, Vec2::new(-1.0, 149.0)),
    (Flame::Small, Vec2::new(-1.0, 99.0)),
    (Flame::Inside, Vec2::new(-1.0, 71.0)),
];

const TALL_WINDOW_POINTS: &[(Flame, Vec2)] = &[
    (Flame::Tall, Vec2::new(-1.0, 140.0)),
    (Flame::TallToo, Vec2::new(-1.0, 140.0)),
    (Flame::Small, Vec2::new(-1.0, 90.0)),
    (Flame::Inside, Vec2::new(-1.0, 70.0)),
];

const WINDOW_IN_STONE_POINTS: &[(Flame, Vec2)] = &[
    (Flame::Tall, Vec2::new(-1.0, 149.0)),
    (Flame::TallToo, Vec2::new(-1.0, 149.0)),
    (Flame::Small, Vec2::new(-1.0, 99.0)),
    (Flame::Inside, Vec2::new(-1.0, 70.0)),
];

const ENTRANCES: &[(city_kit::Entrance, &str)] = &[
    (city_kit::Entrance::WithAVase, "vase"),
    (city_kit::Entrance::FramingTheWindow, "framed"),
    (city_kit::Entrance::UnderAFace, "face"),
];

const ENTRANCE_POINTS: &[(city_kit::Entrance, Vec2)] = &[
    (city_kit::Entrance::WithAVase, Vec2::new(-48.0, 51.0)),
    (city_kit::Entrance::FramingTheWindow, Vec2::new(-47.0, 50.0)),
    (city_kit::Entrance::UnderAFace, Vec2::new(-47.0, 42.0)),
];

/// A window of `CityKit::window()`.
pub fn window(which: Opening, flame: Flame) -> Loop {
    todo!()
}

/// Whether a window that shows `look` is left out of a fire: its boards, or the cage round its cooling machine
/// on a ground floor, stand out past the burnt frame, so a loop laid over them would show them unburnt at its
/// edges.
pub fn leaves_out(look: city_kit::WindowLook, on_the_ground_floor: bool) -> bool {
    todo!()
}

/// The flame a window right under the roof has beside a burning hole there, `hole_from_the_bay` px east of the
/// west end of the window's bay: `flame`, or the small one where a tall one would run over the fire in the hole
/// and the two would read as one. It holds for the top floor of every house, whose head is as near to its
/// windows on one floor as on three.
pub fn beside_the_hole(flame: Flame, hole_from_the_bay: f64) -> Flame {
    todo!()
}

/// A house's door, whichever `CityKit::door()` it is.
pub fn door() -> Loop {
    todo!()
}

/// A shop, whatever it sells and however it stands (`CityKit::shop()`).
pub fn shop() -> Loop {
    todo!()
}

/// What is open between the two columns of `CityKit::portico()`: the hall burning behind its doors. The portico
/// itself stands before it and is no part of the loop.
pub fn porch() -> Loop {
    todo!()
}

/// The hall burning behind the doors of `CityKit::entrance()`, one leaf gone and none of the boards yet that
/// are nailed across the burnt one's doorway afterwards. The stone round the doorway is no part of the loop.
pub fn entrance(which: city_kit::Entrance) -> Loop {
    todo!()
}

/// A burning hole in the roof, with its smoke. Its point is the middle of the hole.
pub fn roof() -> Loop {
    todo!()
}

/// A loop: the name its pictures share, and the point on each that is put in place.
#[derive(Clone, Debug)]
pub struct Loop {
    /// Starts as `""`.
    name: &'static str,
    /// Starts as `Vec2::ZERO`.
    point: Vec2,
}

impl Loop {
    pub fn new(name: &'static str, point: Vec2) -> Self {
        todo!()
    }

    /// The region of picture number `frame`, counted round the loop.
    pub fn picture(&self, frame: i64) -> String {
        todo!()
    }

    /// Where the ground point of what burns lies on every one of its pictures, in px from the top left corner.
    pub fn ground_point(&self) -> Vec2 {
        todo!()
    }
}
