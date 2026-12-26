//! Replaces `src/ground_rule.gd`.

use crate::words::{fixed, float_in};
use crate::{OrderedMap, UnshortenedGround, tuning};

/// The least either setting may be: a little under the 0.423 of its length a stride up the screen shows at in
/// the parents' pictures, which are rendered from 25 degrees where the cars' are from 40.
pub const LEAST: f64 = 0.4;

/// **The setting that gives the two shares**, by its name, which is the flag's own without its dashes and the
/// page's parameter, with how its value is written: the same list `CitySizes::SETTINGS` is for the city's
/// sizes.
pub const SETTINGS: &[(&str, &str)] = &[(
    "up-the-screen",
    "two numbers from 0.4 to 1, the speeds and the distances, as 0.643,1",
)];

/// **How a length running up the screen counts beside one running across it**, for one run: the one object that
/// holds the shares, made once from the run's configuration (`RunConfig::ground_rule()`) and handed out by the
/// map (`WorldMap::ground_rule()`). A reader names what its length is of and never reads a share.
///
/// - **The share of speeds** (`travel()`): how fast a mover goes up and down the screen beside sideways. She
///   walks by it.
/// - **The share of distances** (`reach()`): how far a reach goes up and down the screen beside sideways. The
///   one length held over it is how near she comes to a dog that is quiet until she has seen it
///   (`EventSeenWarning`); every other reach is a circle on the screen.
/// - **The pictures' share** (`drawn()`, `tuning::PICTURES_UP_THE_SCREEN`): what the camera the cars are
///   rendered from shows, which a shape that has to match a picture is seen through. It is no setting.
///
/// The first two are settings of the run, each from `LEAST` to 1 (`--up-the-screen <speeds> <distances>`). At 1
/// a px up the screen counts as a px across it.
///
/// Never changes once made. Numbers only: no map and nothing that moves.
#[derive(Clone, Debug)]
pub struct GroundRule {
    speeds: f64,
    distances: f64,
    travel: UnshortenedGround,
    reach: UnshortenedGround,
    drawn: UnshortenedGround,
    /// What the setting said that makes no rule (`read()`), or `""`. Starts as `""`.
    refusal: String,
}

impl GroundRule {
    pub fn new(speeds: f64, distances: f64) -> Self {
        Self {
            speeds,
            distances,
            travel: UnshortenedGround::new(speeds),
            reach: UnshortenedGround::new(distances),
            drawn: UnshortenedGround::new(tuning::PICTURES_UP_THE_SCREEN),
            refusal: String::new(),
        }
    }

    /// The rule the game ships.
    pub fn shipped() -> Self {
        Self::new(
            tuning::SPEEDS_UP_THE_SCREEN,
            tuning::DISTANCES_UP_THE_SCREEN,
        )
    }

    /// **The shipped rule, or the one `asked` names in its place**: `asked` maps a name of `SETTINGS` to the
    /// words it was given. A value that makes no rule leaves the shipped one and says why (`refusal()`).
    pub fn read(asked: &OrderedMap<String, String>) -> Self {
        let mut rule = Self::shipped();
        for (setting, form) in SETTINGS {
            let Some(said) = asked.get(&(*setting).to_owned()) else {
                continue;
            };
            let share = |word: &str| float_in(word).filter(|share| (LEAST..=1.0).contains(share));
            let shares: Option<Vec<f64>> = said.split(',').map(share).collect();
            match shares.as_deref() {
                Some([speeds, distances]) => rule = Self::new(*speeds, *distances),
                _ => rule.refusal = format!("{setting} '{said}' is not {form}"),
            }
        }
        rule
    }

    /// Why the rule asked for is not this one, in one line, or `""` where it is or none was (`read()`).
    pub fn refusal(&self) -> &str {
        &self.refusal
    }

    /// The ground a mover covers: for a step, and for a length held against a mover's speed and a time.
    pub fn travel(&self) -> &UnshortenedGround {
        &self.travel
    }

    /// The ground a reach is held over: for how far something is heard, noticed or caught from.
    pub fn reach(&self) -> &UnshortenedGround {
        &self.reach
    }

    /// The ground the pictures show: for a shape that has to match one, as the arc of a car's turn does.
    pub fn drawn(&self) -> &UnshortenedGround {
        &self.drawn
    }

    /// Whether `other` has the same two settings.
    pub fn same_as(&self, other: &GroundRule) -> bool {
        self.speeds == other.speeds && self.distances == other.distances
    }

    /// The two settings as `--up-the-screen` takes them, the speeds and then the distances.
    pub fn words(&self) -> String {
        format!("{} {}", fixed(self.speeds, 3), fixed(self.distances, 3))
    }
}

#[cfg(test)]
mod tests;
