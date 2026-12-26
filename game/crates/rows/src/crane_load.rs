//! **What hangs from the hook of the crane that shuts a street** (`StreetFilling::crane()`): the water tank
//! with its ropes, and the shadow it draws over the street, each a loop of pictures of a model that swings
//! (`art/illustrated/crane-load/`; `docs/GRAPHICS.md`, "The crane"). One loop is one swing, as long as a
//! pendulum on a rope of that length takes, and goes over into itself.
//!
//! *(Inbox #2800 in brisk-alpaca: "Have the water tower swing a bit or something like that"; inbox #2824 in
//! bouncy-bunny: "we could also make the movement even more subtle".)*
//!
//! The pictures hold numbers in place of colors (`AtlasLibrary::material_of()`). Data, with no scene: they are
//! named and never loaded.
//!
//! Replaces `src/events/data/crane_load.gd`.

use base::Vec2;

const FOLDER: &str = "illustrated/crane-load/";

const PICTURES: i64 = 84;

/// The tank, its slings, the hook and the ropes.
pub fn tank() -> Loop {
    todo!()
}

/// What it shades of the street, but for what the crane's own shadow covers already.
pub fn shadow() -> Loop {
    todo!()
}

/// One swing, in seconds.
pub fn lasts() -> f64 {
    todo!()
}

/// The pictures of one loop and where the middle of the street lies on them.
#[derive(Clone, Debug)]
pub struct Loop {
    named: &'static str,
    page: &'static str,
    middle: Vec2,
}

impl Loop {
    pub fn new(named: &'static str, page_of_it: &'static str, on_the_picture: Vec2) -> Self {
        todo!()
    }

    /// The number of its picture at `seconds` on the crane's clock, from 0.
    pub fn number_at(&self, seconds: f64) -> i64 {
        todo!()
    }

    pub fn picture(&self, number: i64) -> String {
        todo!()
    }

    /// The atlas group that holds them all.
    pub fn page(&self) -> &'static str {
        todo!()
    }

    /// The point of every canvas, from the top left, that lies on the middle of the street.
    pub fn middle(&self) -> Vec2 {
        todo!()
    }
}
