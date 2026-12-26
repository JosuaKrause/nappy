//! **What moves behind the houses' windows**, for each kind the window it is seen in, one turn of its loop, and
//! which part of the window its pictures are (`art/illustrated/moving-rooms/`). Five kinds loop without a
//! break; a room's light alone has no loop and no pictures of its own, since it is the window's lit picture and
//! its dark one (`LightTurns` says when).
//!
//! **All but the cat, which one home has, are in both homes on a floor**, each with pictures of its own, and
//! behind the bars of a ground floor with others again, which have the bars in them. **None is behind a fire
//! escape or in a tall window**, whose iron stands before the glass.
//!
//! **Data, with no choice in it**: which room of which house moves is `WindowDeal`'s.
//!
//! Replaces `src/city/room_moves.gd`.

use crate::{city_kit, window_rooms};
use base::floats::floori;
use base::whole::posmod;
use base::{Rect, Vec2};
use std::sync::LazyLock;

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    Television,
    Pot,
    Shower,
    Cat,
    Curtains,
    Light,
}

/// The atlas page of the parts that move.
pub const ATLAS_GROUP: &str = "moving_rooms";

/// In one of so many windows of a house there is a room in which something loops: two to four of them on most
/// streets.
pub const WINDOWS_TO_A_ROOM: i64 = 5;

/// The share of houses with a room whose light goes on and off by itself.
pub const HOUSES_WITH_A_LIGHT: f64 = 0.5;

/// The part of a window that its light changes, on the window's picture. The wall round it has no light on it.
pub const THE_GLASS: Rect = Rect::new(20.0, 13.0, 24.0, 35.0);

/// How long the shortest picture of a turn stands, in seconds: the turns count in these.
pub const STEP: f64 = 0.125;

const FOLDER: &str = "illustrated/moving-rooms/";

/// The kind that is seen in a window, by its lit picture.
const SEEN_IN: &[(city_kit::WindowLook, Kind)] = &[
    (
        city_kit::WindowLook::LitLivingShelvesMirrored,
        Kind::Television,
    ),
    (
        city_kit::WindowLook::LitLivingDoorwayMirrored,
        Kind::Television,
    ),
    (city_kit::WindowLook::LitLivingShelves, Kind::Television),
    (city_kit::WindowLook::LitLivingDoorway, Kind::Television),
    (
        city_kit::WindowLook::LitBedroomDrawersMirrored,
        Kind::Curtains,
    ),
    (city_kit::WindowLook::LitKitchenStove, Kind::Pot),
    (city_kit::WindowLook::LitKitchenStoveMirrored, Kind::Pot),
    (city_kit::WindowLook::LitBathroomShower, Kind::Shower),
    (
        city_kit::WindowLook::LitBathroomShowerMirrored,
        Kind::Shower,
    ),
    (city_kit::WindowLook::LitLivingBooks, Kind::Cat),
    (city_kit::WindowLook::LitBedroomDrawers, Kind::Curtains),
];

/// Where somebody showers the curtain is a plain one along the whole tub, where curtains blow the sash stands
/// open, and where the television runs no lamp burns, as in one home none ever does.
const STANDS_AS: &[(city_kit::WindowLook, &[city_kit::WindowLook])] = &[
    (
        city_kit::WindowLook::LitBathroomShower,
        &[
            city_kit::WindowLook::LitBathroomWashing,
            city_kit::WindowLook::DarkBathroomWashing,
        ],
    ),
    (
        city_kit::WindowLook::LitBathroomShowerMirrored,
        &[
            city_kit::WindowLook::LitBathroomWashingMirrored,
            city_kit::WindowLook::DarkBathroomWashingMirrored,
        ],
    ),
    (
        city_kit::WindowLook::LitBedroomDrawers,
        &[
            city_kit::WindowLook::LitBedroomAiring,
            city_kit::WindowLook::DarkBedroomAiring,
        ],
    ),
    (
        city_kit::WindowLook::LitBedroomDrawersMirrored,
        &[
            city_kit::WindowLook::LitBedroomAiringMirrored,
            city_kit::WindowLook::DarkBedroomAiringMirrored,
        ],
    ),
    (
        city_kit::WindowLook::LitLivingShelves,
        &[
            city_kit::WindowLook::LitLivingShelvesFilm,
            city_kit::WindowLook::DarkLivingShelvesFilm,
        ],
    ),
    (
        city_kit::WindowLook::LitLivingDoorway,
        &[
            city_kit::WindowLook::LitLivingDoorwayFilm,
            city_kit::WindowLook::DarkLivingDoorwayFilm,
        ],
    ),
];

/// The rooms whose light may go on and off as she looks: those whose light stays within `THE_GLASS`.
const LIGHTS: &[city_kit::WindowLook] = &[
    city_kit::WindowLook::LitKitchenTable,
    city_kit::WindowLook::LitKitchenTableMirrored,
    city_kit::WindowLook::LitKitchenRefrigerator,
    city_kit::WindowLook::LitKitchenRefrigeratorMirrored,
    city_kit::WindowLook::LitBathroomTowels,
    city_kit::WindowLook::LitBathroomTowelsMirrored,
    city_kit::WindowLook::LitBathroomMirror,
    city_kit::WindowLook::LitBathroomMirrorMirrored,
    city_kit::WindowLook::LitBedroomDrawersMirrored,
    city_kit::WindowLook::LitBedroomBedMirrored,
];

/// One turn of each loop: a picture's name, then how many `STEP`s it stands. `-` is the window as the front has
/// it.
const FILM: &str = "- 7 day 3 - 4 night 6 street 2 indoors 5 night 2 day 1 street 4 - 9 indoors 3 - 6 night 9 day 4 street 3";

const POT: &str = "00 1 01 1 02 1 03 1 04 1 05 1 06 1 07 1 08 1 09 1 10 1 11 1 12 1 13 1 14 1 15 1 16 1 17 1 18 1 19 1 20 1 \
		21 1 22 1 23 1";

const SHADOW: &str = "- 2 1 2 2 2 1 2 3 2 4 2 5 2 4 2 3 2 1 2 2 2 2 2 1 2 3 2 5 2 4 2 5 2 3 2";

const CAT: &str =
    "turning 1 aside 5 tail_1 1 tail_2 2 tail_3 1 tail_2 1 tail_1 1 aside 3 turning 1 - 80";

const DRAFT: &str = concat!(
    "- 1 01 1 02 1 03 1 04 1 05 1 06 1 07 1 08 1 09 1 10 1 ",
    "- 1 01 1 02 1 03 1 04 1 05 1 06 1 07 1 08 1 09 1 10 1 ",
    "- 74"
);

/// What moves in a window by its lit picture: its pictures' name, its turn, and where they lie on the window's
/// picture.
const LOOPS: &[(city_kit::WindowLook, (&str, &str, Vec2))] = &[
    (
        city_kit::WindowLook::LitLivingShelvesMirrored,
        ("film_shelves_", FILM, Vec2::new(21.0, 14.0)),
    ),
    (
        city_kit::WindowLook::LitLivingDoorwayMirrored,
        ("film_doorway_", FILM, Vec2::new(21.0, 14.0)),
    ),
    (
        city_kit::WindowLook::LitLivingShelvesFilm,
        ("straight_film_shelves_", FILM, Vec2::new(21.0, 14.0)),
    ),
    (
        city_kit::WindowLook::LitLivingDoorwayFilm,
        ("straight_film_doorway_", FILM, Vec2::new(21.0, 14.0)),
    ),
    (
        city_kit::WindowLook::LitKitchenStove,
        ("pot_", POT, Vec2::new(23.0, 18.0)),
    ),
    (
        city_kit::WindowLook::LitKitchenStoveMirrored,
        ("mirrored_pot_", POT, Vec2::new(27.0, 16.0)),
    ),
    (
        city_kit::WindowLook::LitBathroomWashingMirrored,
        ("mirrored_shadow_", SHADOW, Vec2::new(21.0, 17.0)),
    ),
    (
        city_kit::WindowLook::LitBathroomWashing,
        ("shadow_", SHADOW, Vec2::new(27.0, 17.0)),
    ),
    (
        city_kit::WindowLook::LitLivingBooks,
        ("cat_", CAT, Vec2::new(23.0, 33.0)),
    ),
    (
        city_kit::WindowLook::LitBedroomAiring,
        ("draft_", DRAFT, Vec2::new(20.0, 14.0)),
    ),
    (
        city_kit::WindowLook::LitBedroomAiringMirrored,
        ("mirrored_draft_", DRAFT, Vec2::new(20.0, 14.0)),
    ),
];

/// One loop made up: a piece for every step of its turn, `None` for the window as the front has it.
struct Turn {
    look: city_kit::WindowLook,
    steps: Vec<Option<Piece>>,
}

/// Every loop, made once: what moves is asked in every frame for each window that moves, and an ask is a
/// look-up.
static TURNS: LazyLock<Vec<Turn>> = LazyLock::new(|| made(""));
static TURNS_BEHIND_BARS: LazyLock<Vec<Turn>> = LazyLock::new(|| made("barred_"));

fn kind_seen_in(look: city_kit::WindowLook) -> Option<Kind> {
    SEEN_IN
        .iter()
        .find(|(of, _)| *of == look)
        .map(|&(_, kind)| kind)
}

/// The loops of `LOOPS`, with `prefix` before each picture's name.
fn made(prefix: &str) -> Vec<Turn> {
    LOOPS
        .iter()
        .map(|&(look, (name, turn, corner))| {
            let mut words = turn.split(' ').filter(|word| !word.is_empty());
            let mut steps = Vec::new();
            while let Some(word) = words.next() {
                let stands: usize = words
                    .next()
                    .and_then(|count| count.parse().ok())
                    .expect("a count after each picture");
                let piece = (word != "-").then(|| {
                    let picture = format!("{FOLDER}{prefix}{name}{word}");
                    Piece::new(picture, Rect::default(), corner)
                });
                steps.extend(std::iter::repeat_n(piece, stands));
            }
            Turn { look, steps }
        })
        .collect()
}

fn turn_in(turns: &'static [Turn], look: city_kit::WindowLook) -> Option<&'static Turn> {
    turns.iter().find(|turn| turn.look == look)
}

/// The kind that loops in a room whose windows show `looks`, or -1.
pub fn loop_in(looks: &[window_rooms::Look]) -> i64 {
    looks
        .iter()
        .find_map(|look| kind_seen_in(look.lit()))
        .map_or(-1, |kind| kind as i64)
}

/// Whether the light of a room whose windows show `looks` may go on and off by itself.
pub fn has_a_light(looks: &[window_rooms::Look]) -> bool {
    looks.iter().all(|look| LIGHTS.contains(&look.lit()))
}

/// The window that stands in the place of `look` where its kind moves: `look` itself for most.
pub fn stands_as(look: window_rooms::Look) -> window_rooms::Look {
    STANDS_AS
        .iter()
        .find(|(of, _)| *of == look.lit())
        .map_or(look, |(_, both)| window_rooms::Look::new(both[0], both[1]))
}

/// How long one turn of what moves in the window with the lit picture `look` is, in seconds; 0 where nothing
/// loops.
pub fn turn_of(look: city_kit::WindowLook) -> f64 {
    turn_in(&TURNS, look).map_or(0, |turn| turn.steps.len()) as f64 * STEP
}

/// What lies over the window with the lit picture `look` so many `seconds` into its loop, or `None` where it is
/// as the front has it; `barred` behind the bars of a ground floor.
pub fn piece_at(look: city_kit::WindowLook, barred: bool, seconds: f64) -> Option<&'static Piece> {
    let turns: &'static [Turn] = if barred { &TURNS_BEHIND_BARS } else { &TURNS };
    let steps = &turn_in(turns, look)?.steps;
    let at = posmod(floori(seconds / STEP), steps.len() as i64);
    steps[at as usize].as_ref()
}

/// The glass of the window picture `look`, which lies over the same window with its light the other way.
pub fn glass_of(look: city_kit::WindowLook, barred: bool) -> Piece {
    Piece::new(
        city_kit::window(look, barred, city_kit::Cage::Box)
            .picture()
            .to_owned(),
        THE_GLASS,
        THE_GLASS.position,
    )
}

/// What is seen now of something that moves: a picture, the part of it, and where that part lies on the
/// window's picture.
#[derive(Clone, Debug)]
pub struct Piece {
    picture: String,
    part: Rect,
    corner: Vec2,
}

impl Piece {
    pub fn new(picture_of_it: String, part_of_it: Rect, corner_on_the_window: Vec2) -> Self {
        Self {
            picture: picture_of_it,
            part: part_of_it,
            corner: corner_on_the_window,
        }
    }

    pub fn picture(&self) -> &str {
        &self.picture
    }

    /// The part of the picture that is laid, an empty one for all of it.
    pub fn part(&self) -> Rect {
        self.part
    }

    pub fn corner(&self) -> Vec2 {
        self.corner
    }
}

#[cfg(test)]
mod tests;
