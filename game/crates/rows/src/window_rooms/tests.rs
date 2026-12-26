//! The table a house deals its windows from, carried over from `tests/test_window_rooms.gd`: what a light going
//! on or off, a fire escape and the bars of a ground floor may rest on. The pictures and the models' own table
//! beside them (`places.json`, which the render writes) are read as they are.

use std::collections::BTreeMap;

use base::{Json, Rect};

use super::*;
use crate::city_kit::drawn_art;
use crate::city_kit::{Cage, Part, WindowLook};
use crate::room_moves;

/// The windows nobody lives behind, which belong to no room.
const NO_ROOM: &[WindowLook] = &[
    WindowLook::Boarded,
    WindowLook::Broken,
    WindowLook::Burnt,
    WindowLook::BurntUnderTheLedge,
    WindowLook::Sealed,
    WindowLook::TallBurnt,
    WindowLook::TallBurntUnderTheLedge,
];
/// The windows whose room does not tell, which look the same in either home beside the stairs.
const NO_SIDE: &[Kind] = &[Kind::Covered, Kind::Cooled];
const KINDS: &[Kind] = &[
    Kind::Kitchen,
    Kind::Bathroom,
    Kind::LivingRoom,
    Kind::Bedroom,
    Kind::Covered,
    Kind::Cooled,
];

/// Every room once: a covered window has no side, so its mirrored one is the same again.
fn every_room() -> Vec<Room> {
    let mut all = tall_rooms().to_vec();
    for &kind in KINDS {
        all.extend_from_slice(rooms(kind, false));
        if !NO_SIDE.contains(&kind) {
            all.extend_from_slice(rooms(kind, true));
        }
    }
    all
}

/// Every look of a room, and the one that stands in its place where something moves in it.
fn every_look() -> Vec<Look> {
    let mut looks = Vec::new();
    for room in every_room() {
        for look in room.looks() {
            looks.push(look.clone());
            let stands = room_moves::stands_as(look.clone());
            if stands.lit() != look.lit() {
                looks.push(stands);
            }
        }
    }
    looks
}

fn window(look: WindowLook, barred: bool) -> Part {
    city_kit::window(look, barred, Cage::Box)
}

/// Each picture of a window somebody lives behind is one look's and on one side of it, so no picture is left that
/// no house would show, and none stands for two rooms.
#[test]
fn every_window_is_one_looks() {
    let mut times: BTreeMap<WindowLook, u32> = BTreeMap::new();
    for look in every_look() {
        for shown in [look.lit(), look.dark()] {
            *times.entry(shown).or_default() += 1;
        }
    }
    for shown in drawn_art::every_window_look() {
        let due = u32::from(!NO_ROOM.contains(&shown));
        assert_eq!(
            times.get(&shown).copied().unwrap_or(0),
            due,
            "{shown:?} is so many looks'"
        );
    }
}

fn models_places() -> Json {
    drawn_art::json("illustrated/house-fronts/places.json")
}

/// The model of the room a window's picture was rendered from, empty where the render names none.
fn room_of(places: &Json, part: &Part) -> String {
    let name = part.picture().rsplit('/').next().expect("a name");
    places
        .get(name)
        .and_then(|place| place.get("room"))
        .and_then(Json::as_str)
        .unwrap_or("")
        .to_owned()
}

/// Which of its room's windows it is, from the west. A covered window is the only one of its own.
fn bay_of(places: &Json, part: &Part) -> i64 {
    let name = part.picture().rsplit('/').next().expect("a name");
    places
        .get(name)
        .and_then(|place| place.get("bay"))
        .and_then(Json::as_i64)
        .unwrap_or(0)
}

/// A look's two pictures are rendered from one model, its lamps on and off, so a window shows the same room when
/// its light goes, its shutters and curtains as they were.
#[test]
fn a_window_keeps_its_room_as_its_light_goes() {
    let places = models_places();
    for look in every_look() {
        for barred in [false, true] {
            if barred && !city_kit::has_bars(look.lit()) {
                continue;
            }
            let lit = window(look.lit(), barred);
            let dark = window(look.dark(), barred);
            let room = room_of(&places, &lit);
            assert!(
                !room.is_empty()
                    && room == room_of(&places, &dark)
                    && bay_of(&places, &lit) == bay_of(&places, &dark),
                "{:?} keeps its room in the dark (barred: {barred})",
                look.lit()
            );
        }
    }
}

/// The windows beside each other show one room, in the order the room has them, so what stands in it runs on from
/// one to the next.
#[test]
fn two_windows_of_a_room_stand_as_it_has_them() {
    let places = models_places();
    let mut wide = 0;
    for room in every_room() {
        let looks = room.looks();
        wide += usize::from(looks.len() > 1);
        for (bay, look) in looks.iter().enumerate() {
            let part = window(look.lit(), false);
            assert_eq!(
                bay_of(&places, &part),
                bay as i64,
                "{:?} is window {bay} of its room",
                look.lit()
            );
            assert_eq!(
                room_of(&places, &part),
                room_of(&places, &window(looks[0].lit(), false)),
                "{:?} is in the room of the window beside it",
                look.lit()
            );
        }
    }
    assert!(wide > 0, "some rooms have two windows");
}

/// A house stacks a column's kind of room, so each room stands under its own kind: its model's name begins with
/// the kind's. A covered window and one with a machine are no modelled room, and their models are named for what
/// hangs.
#[test]
fn a_kinds_rooms_are_of_its_kind() {
    let places = models_places();
    for &kind in KINDS {
        if NO_SIDE.contains(&kind) {
            continue;
        }
        let word = match kind {
            Kind::Kitchen => "kitchen",
            Kind::Bathroom => "bathroom",
            Kind::LivingRoom => "living",
            Kind::Bedroom => "bedroom",
            Kind::Covered => "covered",
            Kind::Cooled => "cooled",
        };
        for mirrored in [false, true] {
            for room in rooms(kind, mirrored) {
                for look in room.looks() {
                    let model = room_of(&places, &window(look.lit(), false));
                    assert!(
                        model.starts_with(&format!("{word}_")),
                        "{:?}, a room of kind {word}, is of the model '{model}'",
                        look.lit()
                    );
                }
            }
        }
    }
}

/// A room's kind is answered with the rooms of that kind and of the same side of the stairs, so a house deals
/// its neighbor's window from the same home. A tall room is in no table.
#[test]
fn a_room_is_answered_with_its_own_kind_and_side() {
    let lit = |rooms: &[Room]| -> Vec<Vec<WindowLook>> {
        rooms
            .iter()
            .map(|room| room.looks().iter().map(Look::lit).collect())
            .collect()
    };
    for &kind in KINDS {
        for mirrored in [false, true] {
            let table = rooms(kind, mirrored);
            for room in table {
                assert_eq!(
                    lit(of_the_kind_of(room.looks())),
                    lit(table),
                    "{kind:?}, mirrored: {mirrored}"
                );
            }
        }
    }
    for room in tall_rooms() {
        assert!(of_the_kind_of(room.looks()).is_empty());
    }
}

/// A home on the other side of the stairs has the same rooms, so a kind's rooms come in the same order both ways.
#[test]
fn a_mirrored_room_is_the_same_the_other_way_round() {
    let places = models_places();
    for &kind in KINDS {
        let (plain, mirrored) = (rooms(kind, false), rooms(kind, true));
        assert_eq!(
            plain.len(),
            mirrored.len(),
            "{kind:?} has as many rooms mirrored"
        );
        for (one, other) in plain.iter().zip(mirrored) {
            let due = room_of(&places, &window(one.looks()[0].lit(), false));
            let shown = room_of(&places, &window(other.looks()[0].lit(), false));
            let wanted = if NO_SIDE.contains(&kind) {
                due
            } else {
                format!("{due}, mirrored")
            };
            assert_eq!(shown, wanted, "{kind:?} mirrored");
        }
    }
}

/// A look's two pictures are allowed the same places: a dealt window is never one its fire escape or its ground
/// floor takes only while its light is on.
#[test]
fn a_window_keeps_its_place_as_its_light_goes() {
    for look in every_look() {
        let name = look.lit();
        assert_eq!(
            city_kit::has_bars(look.lit()),
            city_kit::has_bars(look.dark()),
            "{name:?} has its bars in the dark too"
        );
        assert_eq!(
            city_kit::stands_behind_an_escape(look.lit()),
            city_kit::stands_behind_an_escape(look.dark()),
            "{name:?} stands behind a landing in both or in neither"
        );
        assert_eq!(
            window(look.lit(), false).openings(),
            window(look.dark(), false).openings(),
            "{name:?} keeps its opening"
        );
    }
}

/// How bright the brightest tenth of what one sees through a window is: the light itself. The mean would not do,
/// since lit shutters hold their slats open and are darker between the glints.
fn brightness(part: &Part) -> f64 {
    let image = drawn_art::picture(part.picture());
    let hole = part.openings()[0];
    let here = Rect::at(hole.position + part.ground_point(), hole.size).to_cells();
    let mut seen = Vec::new();
    for y in here.position.y..here.end().y {
        for x in here.position.x..here.end().x {
            seen.push(image.luminance(x.into(), y.into()));
        }
    }
    seen.sort_by(f64::total_cmp);
    let brightest = &seen[seen.len() * 9 / 10..];
    brightest.iter().sum::<f64>() / brightest.len() as f64
}

#[test]
fn the_light_is_brighter_than_the_dark() {
    for look in every_look() {
        for barred in [false, true] {
            if barred && !city_kit::has_bars(look.lit()) {
                continue;
            }
            let lit = brightness(&window(look.lit(), barred));
            let dark = brightness(&window(look.dark(), barred));
            assert!(
                lit > dark,
                "{:?} is brighter than its dark picture ({lit}, {dark})",
                look.lit()
            );
        }
    }
}

/// The pipes decide where a kitchen and a bathroom are, so each lies over its like more often than any other kind
/// of window, one with a cooling machine too, and none always.
#[test]
fn water_holds_a_column_strongest() {
    for wet in [Kind::Kitchen, Kind::Bathroom] {
        assert!(
            stays_in_its_column(wet) < 1.0,
            "a home may have its water elsewhere"
        );
        for &dry in KINDS {
            if dry == Kind::Kitchen || dry == Kind::Bathroom {
                continue;
            }
            assert!(
                stays_in_its_column(wet) > stays_in_its_column(dry),
                "water holds a column stronger than {dry:?}"
            );
        }
    }
}
