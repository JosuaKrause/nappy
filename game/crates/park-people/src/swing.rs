//! **A child on the playground's swing and the one who pushes it, as pictures and as moments**: the name of each picture,
//! the point of it that lies on the ground, and how long each is held in one swing there and back. The pictures are
//! `art/illustrated/park-swings/`, rendered as one movement: the child, the seat and its two chains turn together about
//! the beam.
//!
//! **It swings as a real one of its length does**: 1.7 m from the beam to the seat take [`THERE_AND_BACK`] seconds, slow
//! at both ends. The pictures are as many equal parts of that time, so the slowness is in the pictures and not in the
//! clock.
//!
//! Replaces `src/city/park_swing.gd`.

use base::{Vec2, angles};

/// One swing there and back, in seconds.
pub(crate) const THERE_AND_BACK: f64 = 2.6;
/// How much quicker or slower one child's swing is than another's.
pub(crate) const PACE: Vec2 = Vec2::new(0.96, 1.06);
/// The pictures of one swing, from the farthest back on.
const PICTURES: i64 = 32;
/// How long the empty seat takes to lose two thirds of its way to either side once whoever had it has gone, in seconds.
const DIES_DOWN: f64 = 2.6;
/// What who pushes does, from the moment the seat is the farthest back: the picture, and up to what share of the swing.
/// The hands meet the back there and go with it, and hang for the rest.
const PUSHES: [(usize, f64); 9] = [
    (3, 0.03),
    (4, 0.09),
    (5, 0.17),
    (6, 0.25),
    (1, 0.31),
    (0, 0.78),
    (1, 0.86),
    (2, 0.96),
    (3, 1.0),
];

pub(crate) const SEAT_GROUND: Vec2 = Vec2::new(6.0, 40.0);
pub(crate) const CHILD_GROUND: Vec2 = Vec2::new(9.0, 32.0);
pub(crate) const CHILD_SHADOW_GROUND: Vec2 = Vec2::new(33.0, 4.0);
pub(crate) const PUSHER_GROUND: Vec2 = Vec2::new(8.0, 17.0);
pub(crate) const PUSHER_SHADOW_GROUND: Vec2 = Vec2::new(17.0, 2.0);

/// How high over the ground point the middle of the head is in every picture of who swings, in px.
const SWINGS_HEAD: [i64; 32] = [
    32, 32, 32, 31, 29, 28, 26, 24, 23, 21, 19, 18, 17, 16, 16, 15, 15, 15, 16, 16, 17, 18, 19, 20,
    21, 23, 25, 27, 28, 30, 31, 32,
];
/// The same for who pushes.
const PUSHES_HEAD: [i64; 7] = [16, 16, 17, 17, 15, 13, 15];

/// The poses of who swings, one for each picture of a swing.
pub(crate) const SWINGS: [&str; 32] = [
    "swings_0",
    "swings_1",
    "swings_2",
    "swings_3",
    "swings_4",
    "swings_5",
    "swings_6",
    "swings_7",
    "swings_8",
    "swings_9",
    "swings_10",
    "swings_11",
    "swings_12",
    "swings_13",
    "swings_14",
    "swings_15",
    "swings_16",
    "swings_17",
    "swings_18",
    "swings_19",
    "swings_20",
    "swings_21",
    "swings_22",
    "swings_23",
    "swings_24",
    "swings_25",
    "swings_26",
    "swings_27",
    "swings_28",
    "swings_29",
    "swings_30",
    "swings_31",
];
/// The poses of who pushes.
pub(crate) const PUSHING: [&str; 7] = [
    "pushes_0", "pushes_1", "pushes_2", "pushes_3", "pushes_4", "pushes_5", "pushes_6",
];
/// The empty seat on its way to rest, by the picture of the seat it hangs in.
pub(crate) const LEFT: [&str; 17] = [
    "left_0", "left_1", "left_2", "left_3", "left_4", "left_5", "left_6", "left_7", "left_8",
    "left_9", "left_10", "left_11", "left_12", "left_13", "left_14", "left_15", "left_16",
];
/// The seat on its chains, by where it hangs.
const SEATS: [&str; 17] = [
    "illustrated/park-swings/seat_0",
    "illustrated/park-swings/seat_1",
    "illustrated/park-swings/seat_2",
    "illustrated/park-swings/seat_3",
    "illustrated/park-swings/seat_4",
    "illustrated/park-swings/seat_5",
    "illustrated/park-swings/seat_6",
    "illustrated/park-swings/seat_7",
    "illustrated/park-swings/seat_8",
    "illustrated/park-swings/seat_9",
    "illustrated/park-swings/seat_10",
    "illustrated/park-swings/seat_11",
    "illustrated/park-swings/seat_12",
    "illustrated/park-swings/seat_13",
    "illustrated/park-swings/seat_14",
    "illustrated/park-swings/seat_15",
    "illustrated/park-swings/seat_16",
];

/// One pose and how long it is held.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Held {
    pub pose: &'static str,
    pub seconds: f64,
}

/// One round of who swings, from the farthest back, `pace` times as long as [`THERE_AND_BACK`].
pub(crate) fn swinging(pace: f64) -> Vec<Held> {
    SWINGS
        .iter()
        .map(|&pose| Held {
            pose,
            seconds: THERE_AND_BACK * pace / PICTURES as f64,
        })
        .collect()
}

/// The same round of who pushes.
pub(crate) fn pushing(pace: f64) -> Vec<Held> {
    let mut from = 0.0;
    PUSHES
        .iter()
        .map(|&(picture, until)| {
            let seconds = THERE_AND_BACK * pace * (until - from);
            from = until;
            Held {
                pose: PUSHING[picture],
                seconds,
            }
        })
        .collect()
}

/// **The seat swings out by itself once whoever swung in `pose` has gone**: from where it hung, at the pace it had, less
/// far each time ([`DIES_DOWN`]), until it hangs still for good. The first picture is `pose`'s own, held for what is left
/// of it.
pub(crate) fn swinging_out(pose: &str) -> Vec<Held> {
    let mut found = Vec::new();
    let from = number_of(pose);
    let mut number = hangs_at(from);
    let mut held = 0.0;
    let mut passed = 1;
    while angles::exp(-seconds_of(passed) / DIES_DOWN) * PICTURES as f64 / std::f64::consts::TAU
        > 0.5
    {
        let hangs = seat_after(from, passed);
        if hangs != number {
            found.push(Held {
                pose: LEFT[number as usize],
                seconds: held,
            });
            number = hangs;
            held = 0.0;
        }
        held += seconds_of(1);
        passed += 1;
    }
    found.push(Held {
        pose: LEFT[number as usize],
        seconds: held,
    });
    found.push(Held {
        pose: LEFT[(PICTURES / 4) as usize],
        seconds: f64::INFINITY,
    });
    found
}

/// Which of the seat's pictures is the nearest to where it hangs `passed` pictures of a swing after `from`.
fn seat_after(from: i64, passed: i64) -> i64 {
    let tau = std::f64::consts::TAU;
    let ahead = -angles::cos(tau * (from + passed) as f64 / PICTURES as f64)
        * angles::exp(-seconds_of(passed) / DIES_DOWN);
    // The arc cosine of `-ahead`, which `base` has as an arc tangent: the two differ in the last digit at most, and the
    // number of a picture is rounded from it. There are 32 poses to leave from, and each is held to the old game.
    let arc = angles::atan2(((1.0 + ahead) * (1.0 - ahead)).sqrt(), -ahead);
    (arc * PICTURES as f64 / tau).round() as i64
}

fn seconds_of(pictures: i64) -> f64 {
    THERE_AND_BACK * pictures as f64 / PICTURES as f64
}

/// Whether the seat in `pose` hangs straight down, the lowest it comes, where whoever is on it steps off.
pub(crate) fn hangs_straight(pose: &str) -> bool {
    hangs_at(number_of(pose)) == PICTURES / 4
}

/// The seat on its chains in `pose`, with somebody on it or not.
pub(crate) fn seat(pose: &str) -> &'static str {
    SEATS[hangs_at(number_of(pose)) as usize]
}

/// The number of the seat's picture for the picture `number` of a swing: on the way back it hangs where it hung on the
/// way there.
fn hangs_at(number: i64) -> i64 {
    number.min(PICTURES - number)
}

/// Where the middle of the head is in `pose`, from the ground point.
pub(crate) fn head_at(pose: &str) -> Vec2 {
    let number = number_of(pose) as usize;
    let height = if pose.starts_with("swings") {
        SWINGS_HEAD[number]
    } else {
        PUSHES_HEAD[number]
    };
    Vec2::new(0.0, -height as f64)
}

/// The number at the end of a pose of the swings, `swings_5` is 5.
fn number_of(pose: &str) -> i64 {
    pose.split_once('_')
        .and_then(|(_, number)| number.parse().ok())
        .expect("a pose of the swings ends in its number")
}

#[cfg(test)]
mod tests;
