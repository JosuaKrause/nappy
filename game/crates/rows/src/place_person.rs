//! Replaces `src/events/data/place_person.gd`.

use base::Vec2;

/// **Somebody who stays at one place in the street and moves there**: pictures rendered from their model, laid
/// on the picture of the place, and a round that says which of them shows in each of its steps. The dug-up
/// sidewalk's workers (`SiteCrew`), the restaurant's guests and waiter and the market stall's seller
/// (`SidewalkPeople`) are such.
///
/// The time is the place's own and handed in, so a place whose clock stands still shows everybody holding
/// still.
///
/// Data, with no scene: the pictures are named and never loaded.
#[derive(Clone, Debug)]
pub struct PlacePerson {
    named: String,
    middle: Vec2,
    shown: Vec<i64>,
    step: f64,
    begins: i64,
    /// Starts as `Vec2::INF`.
    middle_of_the_shadow: Vec2,
}

impl PlacePerson {
    /// Pictures `named` with a number after it, whose point `middle_of_the_ground` lies on the middle of the
    /// place's ground; which of them shows in each step of a round, `step` seconds long; and how many steps
    /// into it they are when it begins.
    ///
    /// Where a caller has none of its own: `begins` is `0`.
    pub fn new(
        named: String,
        middle_of_the_ground: Vec2,
        shown_in_a_round: &[i64],
        step: f64,
        begins: i64,
    ) -> Self {
        todo!()
    }

    /// The same person with a shadow of its own under each picture, that point of its canvas on the middle of
    /// the ground.
    pub fn with_shadows(self, on_the_shadow: Vec2) -> Self {
        todo!()
    }

    pub fn has_shadows(&self) -> bool {
        todo!()
    }

    /// The point of the pictures' canvas, from the top left, that lies on the middle of the place's ground.
    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    /// The same point of the shadows' canvas.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        self.middle_of_the_shadow
    }

    /// Their picture `now` seconds into the place's day.
    pub fn picture(&self, now: f64) -> String {
        todo!()
    }

    /// The shadow that lies under it, for somebody who has one (`has_shadows()`).
    pub fn shadow(&self, now: f64) -> String {
        todo!()
    }

    /// Every picture of theirs, shadows apart.
    pub fn pictures(&self) -> Vec<String> {
        todo!()
    }

    /// How many steps have begun `now` seconds into the place's day.
    pub fn step_at(&self, now: f64) -> i64 {
        todo!()
    }

    /// How long a round is, in seconds.
    pub fn round_seconds(&self) -> f64 {
        todo!()
    }
}
