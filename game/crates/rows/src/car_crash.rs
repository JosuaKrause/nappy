//! **The car crash as its models have it, on each kind of street** (`on()`): two cars nose to nose, each lying
//! along the street it drove on, what lies on the road round them, their steam, the two drivers out of their
//! cars and arguing beside them, and somebody looking on from each sidewalk. The pictures are at 25 px to a
//! metre (`art/illustrated/car-crash/`; `docs/GRAPHICS.md`, "Car-accident seal").
//!
//! **The cars shut the road and each sidewalk stays open** ("the car crash single pedestrian lane on each side
//! is fine", the playtest amber-lemur): the ground of the cars reaches from curb to curb, less than she needs
//! left over, and onto neither sidewalk (`cars()`). Everybody stands clear of them and of the way past, and is
//! solid where his feet are (`people()`): who looks on stands on the side of the houses, where no street tree,
//! lamp or mailbox does, and takes the lane there, so that whoever of the crowd comes past has the one along
//! the curb.
//!
//! The people and the steam go by one clock, the scene's own: the argument and what those looking on do take
//! 9.8 seconds, the steam 2.4.
//!
//! Data, with no scene: the pictures are named and never loaded.
//!
//! Replaces `src/events/data/car_crash.gd`.

use crate::{BodyPiece, PlacePerson};
use base::{Rect, Vec2};
use std::sync::LazyLock;

/// The atlas group that holds every picture here and its shadow.
pub const PAGE: &str = "car_crash";

const FOLDER: &str = "illustrated/car-crash/";

/// How long a picture shows, in seconds.
pub const STEP: f64 = 0.05;

/// How much of the ground somebody stands on, in px from the middle of his feet.
const A_STANCE: f64 = 8.0;

/// The pictures of the steam's loop, and for how many steps each shows: a puff rises 31 px in a loop, 13 px a
/// second.
const STEAM: i64 = 24;

const A_PUFF_HOLDS: i64 = 2;

/// Where the feet are on the canvas of everybody's pictures, and on the one of their shadows.
const FEET: Vec2 = Vec2::new(21.0, 39.0);

const FEET_OF_THE_SHADOW: Vec2 = Vec2::new(35.0, 4.0);

/// The red car's driver points at the other car, at his own, throws up his arms, then folds them and shakes his
/// head.
const RED: &[i64] = &[
    2, 11, 3, 4, 2, 7, 3, 5, 2, 7, 4, 22, 6, 3, 5, 15, 6, 4, 0, 45, 1, 10, 0, 16, 6, 4, 5, 18, 6,
    4, 0, 10, 1, 7, 3, 4,
];

/// The blue car's driver listens and shakes his head, then spreads his hands and points back.
const BLUE: &[i64] = &[
    0, 15, 1, 7, 2, 5, 1, 7, 2, 6, 0, 34, 3, 4, 4, 16, 5, 15, 3, 4, 6, 25, 7, 22, 1, 6, 2, 5, 1, 4,
    0, 21,
];

/// Somebody films with a phone, following to both sides, and looks at the picture.
const FILMS: &[i64] = &[0, 52, 1, 30, 0, 34, 2, 36, 0, 18, 3, 26];

/// Somebody holds a hand to the mouth and shakes the head.
const SHOCKED: &[i64] = &[0, 46, 1, 9, 0, 5, 2, 9, 1, 9, 0, 52, 3, 40, 0, 26];

/// The ground of each car as seen, its tires and sills, from the middle of the road: the red one's, then the
/// blue one's.
const CARS_UP: &[Rect] = &[
    Rect::new(-5.0, -2.0, 56.0, 43.0),
    Rect::new(-51.0, -41.0, 53.0, 51.0),
];

const CARS_ACROSS: &[Rect] = &[
    Rect::new(-63.0, -3.0, 66.0, 36.0),
    Rect::new(-15.0, -33.0, 78.0, 34.0),
];

/// Where everybody stands: the red car's driver, the blue one's, who films and who holds a hand to the mouth.
const PEOPLE_UP: &[Vec2] = &[
    Vec2::new(24.0, -62.0),
    Vec2::new(-3.0, -64.0),
    Vec2::new(-112.0, 14.0),
    Vec2::new(112.0, -12.0),
];

const PEOPLE_ACROSS: &[Vec2] = &[
    Vec2::new(102.0, 14.0),
    Vec2::new(75.0, 12.0),
    Vec2::new(6.0, 94.0),
    Vec2::new(30.0, -98.0),
];

/// The scene on a street running up the screen and the one on a street running across it, each made at its first ask
/// and lent from then on: a look asks for one in every picture.
static UP: LazyLock<Scene> = LazyLock::new(on_a_street_up);
static ACROSS: LazyLock<Scene> = LazyLock::new(on_a_street_across);

/// The scene on a street running up the screen where `runs_up`, and on one running across it otherwise.
pub fn on(runs_up: bool) -> &'static Scene {
    if runs_up { &UP } else { &ACROSS }
}

/// The two cars, each solid on its own ground.
pub fn cars() -> Vec<BodyPiece> {
    CARS_UP
        .iter()
        .zip(CARS_ACROSS)
        .map(|(&up, &across)| BodyPiece::covering(up, across))
        .collect()
}

/// Everybody round them, each solid where he stands.
pub fn people() -> Vec<BodyPiece> {
    PEOPLE_UP
        .iter()
        .zip(PEOPLE_ACROSS)
        .map(|(&up, &across)| BodyPiece::somebody_at(up, across, A_STANCE))
        .collect()
}

/// A round written as pictures and how long each shows, one entry for each step.
fn step_by_step(held: &[i64]) -> Vec<i64> {
    held.as_chunks::<2>()
        .0
        .iter()
        .flat_map(|&[shown, steps]| (0..steps).map(move |_| shown))
        .collect()
}

fn on_a_street_up() -> Scene {
    let mut scene = Scene::new("up", PEOPLE_UP, Vec2::new(27.0, 71.0));
    scene.middle = Vec2::new(55.0, 65.0);
    scene.middle_of_the_shadow = Vec2::new(64.0, 47.0);
    scene.middle_of_the_road = Vec2::new(55.0, 115.0);
    scene.front = 10.0;
    scene.mark = Vec2::new(-34.0, -22.0);
    scene
}

fn on_a_street_across() -> Scene {
    let mut scene = Scene::new("across", PEOPLE_ACROSS, Vec2::new(43.0, 64.0));
    scene.middle = Vec2::new(78.0, 57.0);
    scene.middle_of_the_shadow = Vec2::new(85.0, 34.0);
    scene.middle_of_the_road = Vec2::new(178.0, 35.0);
    scene.front = 10.0;
    scene.mark = Vec2::new(32.0, -16.0);
    scene
}

/// The scene on one kind of street. A place is in px from the middle of the road, x to the right and y down.
#[derive(Clone, Debug)]
pub struct Scene {
    way: &'static str,
    middle: Vec2,
    middle_of_the_shadow: Vec2,
    middle_of_the_road: Vec2,
    front: f64,
    mark: Vec2,
    steam: PlacePerson,
    people: Vec<PlacePerson>,
    feet: Vec<Vec2>,
}

impl Scene {
    pub fn new(way: &'static str, feet: &[Vec2], steam_middle: Vec2) -> Self {
        let puffs: Vec<i64> = (0..STEAM)
            .flat_map(|n| (0..A_PUFF_HOLDS).map(move |_| n))
            .collect();
        let steam = PlacePerson::new(
            format!("{FOLDER}{way}_steam"),
            steam_middle,
            &puffs,
            STEP,
            0,
        );
        let rounds: [&[i64]; 4] = [RED, BLUE, FILMS, SHOCKED];
        let who = ["red", "blue", "phone", "mouth"];
        let people = feet
            .iter()
            .zip(rounds)
            .zip(who)
            .map(|((&at, round), name)| {
                PlacePerson::new(
                    format!("{FOLDER}people/{way}_{name}"),
                    FEET - at,
                    &step_by_step(round),
                    STEP,
                    0,
                )
                .with_shadows(FEET_OF_THE_SHADOW - at)
            })
            .collect();
        Self {
            way,
            middle: Vec2::ZERO,
            middle_of_the_shadow: Vec2::ZERO,
            middle_of_the_road: Vec2::ZERO,
            front: 0.0,
            mark: Vec2::ZERO,
            steam,
            people,
            feet: feet.to_vec(),
        }
    }

    /// The picture of the two cars, and its point on the middle of the road.
    pub fn picture(&self) -> String {
        format!("{FOLDER}{}", self.way)
    }

    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    /// Their long shadow, and the same point of it.
    pub fn shadow(&self) -> String {
        format!("{}_shadow", self.picture())
    }

    pub fn middle_of_the_shadow(&self) -> Vec2 {
        self.middle_of_the_shadow
    }

    /// What lies on the road, under everybody's feet: the marks of the wheels, water and oil, glass and what
    /// came off.
    pub fn on_the_road(&self) -> String {
        format!("{}_road", self.picture())
    }

    pub fn middle_of_the_road(&self) -> Vec2 {
        self.middle_of_the_road
    }

    /// How far below the middle of the road the cars are sorted among whoever walks: at the foot of the blue
    /// one, the further up the screen, so that whoever stands on the road before it is in front of it. The red
    /// one ends lower, where nobody is.
    pub fn front(&self) -> f64 {
        self.front
    }

    /// Where the caret over the scene has its foot (`EventLook::_mark_foot()`): over the blue car, clear of
    /// everybody's head.
    pub fn mark_foot(&self) -> Vec2 {
        self.mark
    }

    /// The steam that rises from the hoods, in pictures of its own.
    pub fn steam(&self) -> &PlacePerson {
        &self.steam
    }

    /// Everybody round the cars: the red car's driver, the blue one's and the two who look on.
    pub fn people(&self) -> &[PlacePerson] {
        &self.people
    }

    /// Where the feet of each of them are, index for index.
    pub fn feet(&self) -> &[Vec2] {
        &self.feet
    }

    /// Every picture of the scene, shadows apart.
    pub fn pictures(&self) -> Vec<String> {
        let mut found = vec![self.picture(), self.on_the_road()];
        found.extend(self.steam.pictures());
        for one in &self.people {
            found.extend(one.pictures());
        }
        found
    }
}

#[cfg(test)]
mod tests;
