//! The bubble of a thing shown as the street draws it, held to the old game case by case and to the bit: what
//! `game/recordings/figures/thought.gd` wrote down of pictures of many shapes with a sign beside them, fading and not.
//! `OLD_GAME_ANSWERS` names another folder of answers, the large set.
//!
//! **What is no longer compared**: the cases no bubble is drawn from any more, since a street sign has their place, by the
//! player's word (inbox #3062 in amber-hedgehog): a picture with no sign beside it or the question mark, one with the arrow laid on it, one
//! put together of parts beside each other or in a color, and one so wide that the old bubble cut it to its middle.

use super::*;
use crate::old_game::{OldSheets, Reader, sheets};
use paint::{Drawn, PictureId};

fn picture(sheets: &OldSheets, name: &str) -> PictureId {
    sheets.find(name).expect("a recorded name")
}

/// The old bubble drew nothing smaller than this for its width, and cut what was wider.
const LEAST_SCALE: f64 = 0.4;

/// What a sign of the old bubble's says to do, for one that still stands beside such a picture; `None` for one that does
/// not.
fn still_beside(sign: Option<(String, u8, u8, bool)>) -> Option<Option<ActionSign>> {
    let (picture, turns, sits_left, is_on_it) = sign?;
    let from = |at_rest: u8| CLOCKWISE[usize::from((at_rest + turns) % 4)];
    let action = match picture.as_str() {
        MARK_NOISE => None,
        MARK_GO_ON => Some(ActionSign::GoOn(from(0))),
        MARK_TURN_BACK => Some(ActionSign::TurnBack(from(2))),
        _ => return None,
    };
    // The recorder lays each sign on both sides, and an arrow stands where it points.
    let is_there = (sits_left == 1) == action.is_some_and(stands_left);
    (is_there && !is_on_it).then_some(action)
}

/// Her standing at the corner of the world, so that a place in the bubble is a place in the world.
fn her() -> HerSeen {
    HerSeen {
        place_before: Vec2::ZERO,
        place: Vec2::ZERO,
        way: 0,
        facing: Vec2::RIGHT,
        gait: 0.0,
        is_running: false,
        stride: 0.0,
        covered_last_step: 0.0,
        goes_in_a_cycle: Vec2::ZERO,
        rolled: 0.0,
        is_the_father: false,
        is_carrying: false,
        is_shown: true,
        cue: ports::BabyCue::None,
        alert: ports::Alert::None,
        alert_phase: 0.0,
        in_the_dark: 0.0,
        doorway: None,
    }
}

#[test]
fn the_old_game_draws_the_bubble_the_same() {
    let sheets = sheets("thought_names.txt");
    let look = ThoughtLook;
    let her = her();
    let mut read = Reader::of("thought.bin");
    let (mut cases, mut compared, mut differing) = (0_u32, 0_u32, Vec::new());
    while read.has_more() {
        let size = read.place();
        let layers: Vec<(String, Rect, Color)> = (0..read.byte())
            .map(|_| (read.text(), read.rect(), read.color()))
            .collect();
        let sign =
            (read.byte() == 1).then(|| (read.text(), read.byte(), read.byte(), read.byte() == 1));
        let strength = read.number();
        let expected: Vec<Drawn> = (0..read.byte())
            .map(|_| {
                let id = picture(&sheets, &read.text());
                let (on, part) = (read.rect(), read.rect());
                let mut tint = read.color();
                tint.a *= strength as f32;
                let turns = read.byte();
                let what = if turns > 0 {
                    let size = sheets.region(id).size;
                    let turn = Turn {
                        angle: f64::from(turns) * std::f64::consts::FRAC_PI_2,
                        is_mirrored: false,
                    };
                    let on = Rect::at(on.position + on.size * 0.5 - size * 0.5, size);
                    Shape::Picture {
                        picture: id,
                        on,
                        turn,
                    }
                } else if part.has_area() {
                    Shape::Part {
                        picture: id,
                        part,
                        on,
                    }
                } else {
                    Shape::picture(id, on)
                };
                Drawn::new(Layer::Warning, 0.0, what).tinted(tint)
            })
            .collect();
        cases += 1;
        let whole = Rect::at(Vec2::ZERO, size);
        let is_whole =
            |(_, at, tint): &(String, Rect, Color)| *at == whole && *tint == Color::WHITE;
        let Some(action) = still_beside(sign) else {
            continue;
        };
        let is_cut = size.x() * LEAST_SCALE > PAPER.x() && size.y() * LEAST_SCALE <= PAPER.y();
        if !layers.iter().all(is_whole) || is_cut {
            continue;
        }
        compared += 1;
        let names: Vec<String> = layers.into_iter().map(|(name, ..)| name).collect();
        let thought = ThoughtSeen {
            thing: ThingSeen::FromTheStreet {
                layers: names.leak(),
                size,
            },
            action,
            strength,
        };
        let over = ThoughtOverHer {
            her: &her,
            thought: &thought,
            // Such a picture's cloud stands over her wherever she is.
            view: Rect::default(),
            stands: CloudStand::goes_up(&her, Rect::default()),
        };
        let mut list = DrawList::default();
        look.draw(&over, 1.0, &sheets, &mut list);
        if list.drawn() != expected.as_slice() {
            differing.push(format!(
                "case {cases} {thought:?}: {:?} for {expected:?}",
                list.drawn()
            ));
        }
    }
    let first: Vec<_> = differing.iter().take(3).collect();
    assert!(
        differing.is_empty(),
        "{} of {cases} cases differ: {first:#?}",
        differing.len()
    );
    assert!(cases > 40 && compared > 3, "{compared} of {cases} cases");
}
