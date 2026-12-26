//! The bubble held to the old game, case by case and to the bit: what `game/recordings/figures/thought.gd` wrote down of
//! the pictures of the game's hints and of pictures of many shapes, each with every sign, fading and not.
//! `OLD_GAME_ANSWERS` names another folder of answers, the large set.

use super::*;
use crate::old_game::{OldSheets, Reader, sheets};
use paint::{Drawn, PictureId};

fn picture(sheets: &OldSheets, name: &str) -> PictureId {
    sheets.find(name).expect("a recorded name")
}

/// A name as `ThoughtSeen` holds one.
fn kept(name: String) -> &'static str {
    Box::leak(name.into_boxed_str())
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
    let look = ThoughtLook::new(&sheets);
    let her = her();
    let mut read = Reader::of("thought.bin");
    let (mut cases, mut differing) = (0_u32, Vec::new());
    while read.has_more() {
        let size = read.place();
        let layers = (0..read.byte())
            .map(|_| (kept(read.text()), read.rect(), read.color()))
            .collect();
        let sign = (read.byte() == 1).then(|| SignSeen {
            picture: kept(read.text()),
            quarter_turns: read.byte(),
            sits_left: read.byte() == 1,
            is_on_the_picture: read.byte() == 1,
        });
        let strength = read.number();
        let thought = ThoughtSeen {
            layers,
            size,
            sign,
            strength,
        };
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
        let over = ThoughtOverHer {
            her: &her,
            thought: &thought,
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
    assert!(cases > 40, "{cases} cases");
}
