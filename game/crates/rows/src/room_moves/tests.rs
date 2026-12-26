//! What moves behind the windows against its own pictures, carried over from `tests/test_room_moves.gd`. When a
//! room's light goes on and off is `LightTurns`', which is not of this crate, and so are that suite's two cases
//! of it.

use std::collections::BTreeSet;

use base::{Rect, Vec2};

use super::*;
use crate::city_kit::drawn_art::{self, Picture};
use crate::window_rooms::Kind as RoomKind;

/// Two renders of one thing differ by up to this in a channel, of 255, which no eye sees.
const NOISE: f64 = 2.5;
/// Behind a ground floor's bars the room's light touches a few pixels of the iron too, by less than one sees
/// change with it.
const ON_THE_BARS: f64 = 9.5;

fn window_picture(look: city_kit::WindowLook, barred: bool) -> std::rc::Rc<Picture> {
    let part = city_kit::window(look, barred, city_kit::Cage::Box);
    drawn_art::picture(part.picture())
}

#[test]
fn every_picture_is_there_and_lies_in_the_window() {
    let mut used = BTreeSet::new();
    let mut astray = Vec::new();
    for look in drawn_art::every_window_look() {
        let length = turn_of(look);
        if length == 0.0 {
            continue;
        }
        for barred in [false, true] {
            let window = Rect::at(Vec2::ZERO, window_picture(look, barred).size());
            for step in 0..(length / STEP).round() as i64 {
                let seconds = (step as f64 + 0.5) * STEP;
                let seen = |at: f64| {
                    piece_at(look, barred, at)
                        .map(|piece| (piece.picture().to_owned(), piece.part(), piece.corner()))
                };
                let piece = seen(seconds);
                assert_eq!(piece, seen(seconds + length), "the turn begins again");
                let Some((named, part, corner)) = piece else {
                    continue;
                };
                assert_eq!(part, Rect::default(), "{named} is laid whole");
                used.insert(named.rsplit('/').next().expect("a name").to_owned());
                if !window.encloses(Rect::at(corner, drawn_art::picture(&named).size())) {
                    astray.push(named);
                }
            }
        }
    }
    assert!(
        astray.is_empty(),
        "every part lies in its window (not {astray:?})"
    );
    let idle: Vec<String> = drawn_art::pictures_in("illustrated/moving-rooms")
        .into_iter()
        .filter(|file| !used.contains(file))
        .collect();
    assert!(
        !used.is_empty() && idle.is_empty(),
        "every picture is seen in some turn (not {idle:?})"
    );
}

/// The pot's pictures each stand one step, so the turn begins with the first at its start and each step brings
/// the next.
#[test]
fn a_turn_begins_at_its_start_and_each_picture_stands_its_steps() {
    let pot = city_kit::WindowLook::LitKitchenStove;
    let pictures = 24;
    assert_eq!(turn_of(pot), f64::from(pictures) * STEP);
    for step in 0..pictures {
        for within in [0.0, 0.5] {
            let piece = piece_at(pot, false, (f64::from(step) + within) * STEP);
            let named = piece.expect("the pot always boils").picture();
            assert!(
                named.ends_with(&format!("/pot_{step:02}")),
                "{named} at step {step}"
            );
        }
    }
}

/// How many pixels of a window's two pictures differ by more than `least` outside the glass, or are not opaque
/// inside it.
fn wrong_round(on: &Picture, off: &Picture, least: f64) -> usize {
    let glass = THE_GLASS.to_cells();
    let mut wrong = 0;
    for y in 0..on.height() {
        for x in 0..on.width() {
            let inside = x >= i64::from(glass.position.x)
                && y >= i64::from(glass.position.y)
                && x < i64::from(glass.end().x)
                && y < i64::from(glass.end().y);
            let (one, other) = (on.pixel(x, y), off.pixel(x, y));
            let apart = (0..4)
                .map(|channel| (f64::from(one[channel]) - f64::from(other[channel])).abs())
                .fold(0.0, f64::max);
            wrong += usize::from(
                !inside && apart > least || inside && on.alpha(x, y).min(off.alpha(x, y)) < 1.0,
            );
        }
    }
    wrong
}

/// A light that changes lays the glass of the other picture over the window: outside it the two are the same, and
/// inside nothing shows through.
#[test]
fn a_light_changes_nothing_outside_the_glass() {
    let kinds = [
        RoomKind::Kitchen,
        RoomKind::Bathroom,
        RoomKind::LivingRoom,
        RoomKind::Bedroom,
        RoomKind::Covered,
        RoomKind::Cooled,
    ];
    let mut rooms = 0;
    for kind in kinds {
        for mirrored in [false, true] {
            for room in window_rooms::rooms(kind, mirrored) {
                if !has_a_light(room.looks()) {
                    continue;
                }
                for look in room.looks() {
                    for barred in [false, true] {
                        rooms += 1;
                        let on = window_picture(look.lit(), barred);
                        let off = window_picture(look.dark(), barred);
                        let least = if barred { ON_THE_BARS } else { NOISE };
                        assert_eq!(
                            wrong_round(&on, &off, least),
                            0,
                            "{:?} (barred: {barred}) changes in its glass alone",
                            look.lit()
                        );
                    }
                }
            }
        }
    }
    assert!(rooms > 0, "there were rooms with a light to ask");
}
