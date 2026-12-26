//! Replaces `src/events/data/place_person.gd`.

use base::Vec2;
use base::floats::floori;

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
        Self {
            named,
            middle: middle_of_the_ground,
            shown: shown_in_a_round.to_vec(),
            step,
            begins,
            middle_of_the_shadow: Vec2::INF,
        }
    }

    /// The same person with a shadow of its own under each picture, that point of its canvas on the middle of
    /// the ground.
    pub fn with_shadows(self, on_the_shadow: Vec2) -> Self {
        let mut person = self;
        person.middle_of_the_shadow = on_the_shadow;
        person
    }

    pub fn has_shadows(&self) -> bool {
        self.middle_of_the_shadow != Vec2::INF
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
        let round = self.shown.len() as i64;
        let mut at = (self.step_at(now) + self.begins) % round;
        if at < 0 {
            at += round;
        }
        self.numbered(self.shown[at as usize])
    }

    /// The shadow that lies under it, for somebody who has one (`has_shadows()`).
    pub fn shadow(&self, now: f64) -> String {
        self.picture(now) + "_shadow"
    }

    /// Every picture of theirs, shadows apart.
    pub fn pictures(&self) -> Vec<String> {
        let most = *self
            .shown
            .iter()
            .max()
            .expect("a round shows somebody in every place");
        (0..most + 1).map(|which| self.numbered(which)).collect()
    }

    /// How many steps have begun `now` seconds into the place's day.
    pub fn step_at(&self, now: f64) -> i64 {
        floori(now / self.step).max(0)
    }

    /// How long a round is, in seconds.
    pub fn round_seconds(&self) -> f64 {
        self.shown.len() as f64 * self.step
    }

    fn numbered(&self, which: i64) -> String {
        format!("{}_{which:03}", self.named)
    }
}

#[cfg(test)]
mod tests;
