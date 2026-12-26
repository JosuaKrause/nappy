//! How much of the street the pictures of a few rows cover.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/simulation/views/dog_walker_look.gd`, `src/events/simulation/views/leaf_blower_look.gd`, `src/events/simulation/views/loose_dog_look.gd`, `src/events/simulation/views/rat_look.gd`, `src/events/simulation/views/steam_look.gd`,
//! `src/events/simulation/views/figure_look.gd`.

use crate::event_def;
use crate::{PictureSizes, event_pictures};
use base::{Rect, Vec2, angles, eight_direction, floats, floats::deg_to_rad};

/// How far ahead of him the dog walks, in px of a street running across, which the camera shortens the other ways.
const AHEAD: f64 = 27.0;

/// How far to his right the dog walks for each of the eight ways he may go, so that he never hides it.
const ASIDE: &[f64] = &[4.0, 5.0, 9.0, 4.0, 4.0, 9.0, 14.0, 9.0];

/// The pictures the leaf blower's box is measured on, each with the point of it that stands at his feet: the man, his
/// long shadow and the air he blows.
const BLOWER: &[(&str, Vec2)] = &[
    ("illustrated/sweeper/stand_east_0", Vec2::new(29.0, 37.0)),
    (
        "illustrated/long-shadows/sweeper_stand_east_0",
        Vec2::new(31.0, 16.0),
    ),
    ("illustrated/sweeper/air_east_0", Vec2::new(61.0, 46.0)),
];

/// Half as wide as somebody of the crowd is drawn, and how high he stands over his place.
const WALKER_HALF_WIDTH: f64 = 9.0;
const WALKER_HEIGHT: f64 = 38.0;

/// The car's pictures its clearance is measured on: the straight views alone, since none comes in mid-turn.
const CAR_FROM_THE_FRONT: &str = "illustrated/crowd-car/car_front_body";
const CAR_FROM_THE_SIDE: &str = "illustrated/crowd-car/car_side_body";

/// How far south of a car's middle its picture ends on a street that runs up: where its nearest tire touches the road, and
/// the empty rows under that.
const CAR_REACHES_SOUTH: f64 = 22.54 + 2.0;

/// Where each child of the pack runs, behind the first and beside its line.
const PACK_SLOTS: &[Vec2] = &[
    Vec2::new(0.0, 0.0),
    Vec2::new(-13.0, 10.0),
    Vec2::new(-21.0, -9.0),
    Vec2::new(-31.0, 4.0),
    Vec2::new(-40.0, -12.0),
];

/// The dog_walker_look_box about his feet that his dog, its long shadow and the leash are drawn in, whichever way he goes and
/// while the dog comes round.
pub fn dog_walker_look_box(sizes: &PictureSizes) -> Rect {
    let dog = sizes
        .figures(event_def::Look::DogWalker)
        .get(1)
        .expect("the table has the man and his dog");
    let its = dog.body.merge(dog.shadow);
    let mut whole = Rect::default();
    for sector in 0..ASIDE.len() {
        whole = whole.merge(Rect::at(its.position + beside_him(sector), its.size));
    }
    whole
}

/// The leaf_blower_look_box about his feet that he, his shadow and the air are drawn in, whichever way he faces.
pub fn leaf_blower_look_box(sizes: &PictureSizes) -> Rect {
    let mut whole = Rect::default();
    for &(picture, at) in BLOWER {
        whole = whole.merge(Rect::at(-at, event_pictures::native_size(sizes, picture)));
    }
    whole
}

/// The loose_dog_look_box about its feet the leash is drawn in, whichever way the dog came: `trails` px all round.
pub fn loose_dog_look_box(trails: f64) -> Rect {
    Rect::new(-trails, -trails, trails * 2.0, trails * 2.0)
}

/// How far the picture of somebody of the crowd, or of a car, reaches past its place along the street it goes on, in px:
/// sideways, or up the picture on one that runs up. Whoever is set down leaves so much inside the map, so the draws of a
/// morning go by it, and what is seen whole of a walker is measured by it. The crowd is handed `sizes` when it is made. The
/// old `AgentLook.entry_clearance()` of the two looks of the crowd.
pub fn crowd_picture_clearance(sizes: &PictureSizes, is_a_car: bool, runs_up: bool) -> f64 {
    match (is_a_car, runs_up) {
        (false, false) => WALKER_HALF_WIDTH,
        (false, true) => WALKER_HEIGHT,
        (true, false) => event_pictures::native_size(sizes, CAR_FROM_THE_SIDE).x() * 0.5,
        (true, true) => {
            let high = event_pictures::native_size(sizes, CAR_FROM_THE_FRONT).y();
            floats::maxf(CAR_REACHES_SOUTH, high - CAR_REACHES_SOUTH)
        }
    }
}

/// The box one picture fills about its feet, in px.
pub const BOX: Rect = Rect::new(-15.0, -15.0, 30.0, 25.0);

/// The box one picture fills about the grate's middle, in px.
pub const STEAM_LOOK_BOX: Rect = Rect::new(-24.0, -74.0, 48.0, 84.0);

/// **Who runs behind the first figure of a row drawn as `look`**, where `PACK_SLOTS` puts a child: the other
/// children, the policeman `trails` px behind the robber, nobody for any other.
pub fn followers(look: event_def::Look, trails: f64) -> Vec<Vec2> {
    if look == event_def::Look::Schoolchildren {
        PACK_SLOTS[1..].to_vec()
    } else if look == event_def::Look::StreetChase {
        vec![Vec2::new(-trails, 0.0)]
    } else {
        Vec::new()
    }
}

/// Where his dog walks from him while he goes the way of `sector`.
fn beside_him(sector: usize) -> Vec2 {
    let way = eight_direction::way(sector as i64);
    way * AHEAD * ground_seen(way) + Vec2::new(-way.y(), way.x()) * ASIDE[sector]
}

/// How much of the map a px of ground is, going `way`: the camera looks down at the street from 40 degrees over it and
/// so shortens it up and down the screen.
fn ground_seen(way: Vec2) -> f64 {
    1.0 / Vec2::new(way.x(), way.y() / angles::sin(deg_to_rad(40.0))).length()
}

#[cfg(test)]
mod tests;
