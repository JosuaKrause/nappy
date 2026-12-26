//! **Who is at the restaurant's tables and behind the market stall**: the guests talk, eat and drink, the
//! waiter waits and the seller sells, each in pictures rendered from their model and laid on the picture of the
//! empty place (`SidewalkFilling`), in a round of eight seconds. Each table begins its round somewhere else in
//! it, so no two of a restaurant move in step.
//!
//! They have no shadow of their own: the place's holds everybody's, and nobody leaves the spot. The two
//! sidewalks of a street show the same people the same way, so they share the pictures, but for the waiter of
//! the left one, before whose foot no chair stands.
//!
//! Data, with no scene: the pictures are named and never loaded.
//!
//! Replaces `src/events/data/sidewalk_people.gd`.

use crate::PlacePerson;
use base::Vec2;

/// The atlas group that holds every picture here.
pub const PAGE: &str = "sidewalk_people";

const FOLDER: &str = "illustrated/sidewalk-fillings/people/";

/// How long a picture shows, in seconds.
const STEP: f64 = 0.1;

/// Of somebody who tells with both hands, nods and listens.
const TALKS: &[i64] = &[
    0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 6, 5, 12, 7, 13, 14, 14, 14, 9, 15, 16, 17, 18,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 19, 20, 21, 22, 23, 0, 0, 0, 0, 0, 0,
    0, 0, 1, 24, 25, 26, 27, 27, 27, 27, 27, 27, 5, 28, 25, 29, 0, 0, 0, 0, 0, 0,
];

/// Of somebody who nods, answers and leans back.
const LISTENS: &[i64] = &[
    0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 2, 3, 4, 5, 6, 3, 2, 7, 8, 5, 9, 10, 0, 0, 0, 0, 2,
    11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 14, 23, 24, 25, 26, 0, 0, 1, 0, 0, 0, 0, 0, 2,
    27, 28, 29, 30, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 31, 32, 30, 33, 34, 35, 0, 0, 0,
];

/// Of somebody who looks round, takes the glass, drinks and sets it down where it stood.
const DRINKS: &[i64] = &[
    0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 2, 3, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 8, 9, 2,
    10, 11, 12, 13, 14, 14, 15, 16, 17, 18, 19, 20, 21, 22, 22, 22, 22, 22, 22, 23, 22, 22, 24, 25,
    26, 19, 27, 17, 28, 14, 14, 15, 29, 30, 31, 32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
];

/// Of somebody who eats, and looks up in between with the fork in the hand.
const EATS: &[i64] = &[
    0, 1, 2, 3, 4, 1, 0, 1, 2, 3, 5, 6, 7, 7, 7, 0, 8, 9, 10, 11, 12, 13, 13, 13, 13, 14, 15, 16,
    17, 18, 7, 7, 7, 7, 0, 19, 20, 21, 22, 23, 24, 25, 26, 26, 26, 26, 26, 26, 26, 26, 27, 26, 26,
    26, 26, 28, 29, 30, 22, 31, 32, 33, 0, 34, 35, 36, 3, 37, 38, 39, 0, 39, 38, 37, 3, 36, 35, 34,
    7, 7,
];

/// Of the waiter, who looks to both sides and bows a little.
const WAITS: &[i64] = &[
    0, 0, 0, 0, 0, 0, 1, 0, 2, 3, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 4, 3,
    2, 8, 9, 10, 11, 12, 12, 12, 12, 12, 12, 12, 13, 14, 15, 16, 17, 0, 1, 0, 0, 0, 2, 18, 19, 20,
    21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 21, 22, 23, 24, 0, 0, 0, 0, 0, 0,
];

/// Of the seller, who takes two pieces of fruit out of the crate, bags them and looks round.
const SELLS: &[i64] = &[
    0, 0, 0, 0, 0, 0, 1, 0, 0, 2, 3, 4, 5, 6, 7, 7, 8, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18,
    19, 20, 21, 22, 2, 23, 24, 25, 26, 7, 7, 8, 8, 27, 28, 29, 12, 30, 31, 15, 16, 17, 18, 32, 33,
    34, 2, 35, 36, 37, 38, 38, 38, 38, 38, 38, 38, 38, 38, 38, 38, 39, 40, 0, 0, 0, 0, 0, 0, 0, 0,
    0,
];

/// The guests and the waiter on both sidewalks of a street running across the screen, in the order they are
/// drawn, whoever sits further back first.
pub fn at_the_tables_across() -> Vec<PlacePerson> {
    vec![
        person("restaurant_across_waiter", Vec2::new(-29.0, 54.0), WAITS, 2),
        person(
            "restaurant_across_guest_g",
            Vec2::new(66.0, 45.0),
            DRINKS,
            47,
        ),
        person(
            "restaurant_across_guest_f2",
            Vec2::new(24.0, 46.0),
            LISTENS,
            33,
        ),
        person(
            "restaurant_across_guest_e",
            Vec2::new(-5.0, 45.0),
            TALKS,
            33,
        ),
        person("restaurant_across_guest_a", Vec2::new(65.0, 12.0), TALKS, 0),
        person(
            "restaurant_across_guest_b",
            Vec2::new(38.0, 12.0),
            LISTENS,
            0,
        ),
        person(
            "restaurant_across_guest_c",
            Vec2::new(-5.0, 12.0),
            DRINKS,
            4,
        ),
        person(
            "restaurant_across_guest_d",
            Vec2::new(-21.0, 12.0),
            EATS,
            22,
        ),
        person(
            "restaurant_across_guest_f",
            Vec2::new(-49.0, 12.0),
            LISTENS,
            22,
        ),
    ]
}

/// The same on the left sidewalk of a street running up the screen.
pub fn at_the_tables_on_the_left() -> Vec<PlacePerson> {
    vec![
        person("restaurant_up_guest_e", Vec2::new(-5.0, 57.0), TALKS, 22),
        person("restaurant_left_waiter", Vec2::new(24.0, 50.0), WAITS, 2),
        person("restaurant_up_guest_d", Vec2::new(-9.0, 35.0), EATS, 22),
        person("restaurant_up_guest_b", Vec2::new(-5.0, 22.0), LISTENS, 0),
        person("restaurant_up_guest_c", Vec2::new(29.0, 22.0), DRINKS, 4),
        person("restaurant_up_guest_a", Vec2::new(-6.0, -1.0), TALKS, 0),
    ]
}

/// The same on its right one.
pub fn at_the_tables_on_the_right() -> Vec<PlacePerson> {
    vec![
        person("restaurant_up_guest_e", Vec2::new(30.0, 57.0), TALKS, 22),
        person("restaurant_up_waiter", Vec2::new(-1.0, 50.0), WAITS, 2),
        person("restaurant_up_guest_d", Vec2::new(26.0, 35.0), EATS, 22),
        person("restaurant_up_guest_b", Vec2::new(30.0, 22.0), LISTENS, 0),
        person("restaurant_up_guest_c", Vec2::new(-9.0, 22.0), DRINKS, 4),
        person("restaurant_up_guest_a", Vec2::new(29.0, -1.0), TALKS, 0),
    ]
}

/// The seller of the stall whose counter looks `way` on the map, named as the stall's picture is.
pub fn behind_the_stall(way: &str) -> Vec<PlacePerson> {
    match way {
        "west" => vec![person("stall_west_seller", Vec2::new(27.0, 14.0), SELLS, 0)],
        "east" => vec![person("stall_east_seller", Vec2::new(-7.0, 14.0), SELLS, 0)],
        "north" => vec![person("stall_north_seller", Vec2::new(0.0, 30.0), SELLS, 0)],
        "south" => vec![person(
            "stall_south_seller",
            Vec2::new(20.0, 38.0),
            SELLS,
            0,
        )],
        _ => Vec::new(),
    }
}

/// The one whose pictures are called `named`, `middle` of their canvas on the middle of the ground, who goes through
/// `shown_in_a_round` from its entry `begins` on.
fn person(named: &str, middle: Vec2, shown_in_a_round: &[i64], begins: i64) -> PlacePerson {
    PlacePerson::new(
        format!("{FOLDER}{named}"),
        middle,
        shown_in_a_round,
        STEP,
        begins,
    )
}

#[cfg(test)]
mod tests;
