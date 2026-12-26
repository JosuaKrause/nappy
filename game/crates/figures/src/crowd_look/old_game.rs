//! The crowd held to the old game, body by body and to the bit: what `game/recordings/figures/crowd.gd` wrote down of
//! twenty walkers and ten cars of real crowds, and of every pose. `OLD_GAME_ANSWERS` names another folder of answers, the
//! large set.

use super::*;
use crate::old_game::{OldSheets, Reader, sheets};
use base::{Color, palette};
use paint::{Drawn, Layer, PictureId, Shape};
use ports::{BurstLeft, CarId, Caret, LooksTo, StandsNow, StandsOn, WalkerId};

fn picture(sheets: &OldSheets, name: &str) -> PictureId {
    sheets.find(name).expect("a recorded name")
}

fn shadow(sheets: &OldSheets, (name, corner): (&str, Vec2), at: Vec2) -> Drawn {
    let id = picture(sheets, name);
    let on = Rect::at(corner, sheets.region(id).size);
    Drawn::new(Layer::Shadows, at.y(), Shape::picture(id, on)).tinted(palette::SHADOW)
}

fn stand(
    sheets: &OldSheets,
    (name, foot): (&str, Vec2),
    at: Vec2,
    mirrored: bool,
    tint: Color,
) -> Drawn {
    let drawn = Drawn::standing(picture(sheets, name), foot, None, mirrored, sheets).tinted(tint);
    Drawn {
        feet: at.y(),
        ..drawn
    }
}

#[test]
fn the_old_game_draws_the_crowd_the_same() {
    let sheets = sheets("crowd_names.txt");
    let look = CrowdLook::new(&sheets);
    assert_eq!(look.missing(), [] as [String; 0]);
    let mut read = Reader::of("crowd.bin");
    let (mut bodies, mut cars, mut differing) = (0_u32, 0_u32, Vec::new());
    while read.has_more() {
        let is_a_car = read.byte() == 1;
        let way = read.byte();
        let flags = read.byte();
        let dress = read.whole();
        let coat = read.color();
        let (place_before, place) = (read.place(), read.place());
        let between = read.number();
        let at = place_before.lerp(place, between);
        let is_shown = flags & 1 != 0;
        let mut seen = CrowdSeen {
            id: CrowdId::Walker(WalkerId(0)),
            place,
            place_before,
            heading: Vec2::ZERO,
            velocity: Vec2::ZERO,
            way,
            is_shown,
            dress,
            coat,
            travelled: 0.0,
            covered_last_step: 0.0,
            is_standing: flags & 2 != 0,
            stands: StandsNow::default(),
            burst: BurstLeft::default(),
            caret: None,
        };
        let mirrored = base::eight_direction::is_mirrored(i64::from(way));
        let mut expected = Vec::new();
        if is_a_car {
            seen.id = CrowdId::Car(CarId(0));
            (seen.heading, seen.velocity) = (read.place(), read.place());
            seen.travelled = read.number();
            seen.burst = BurstLeft {
                left: read.number(),
                lasts: read.number(),
            };
            let strength = read.byte();
            seen.caret = (strength > 0).then_some(Caret {
                is_lethal: strength == 2,
                is_hollow: false,
                strength: 1.0,
            });
            expected.push(shadow(&sheets, read.picture(&sheets), at));
            // The old look paints a taxi its yellow whatever it rolled (`car_look.gd`'s `paint()`), and the poses
            // asked one by one roll white.
            let body = read.picture(&sheets);
            let paint = if body.0.contains("/crowd-taxi/") {
                palette::TAXI_PAINT
            } else {
                coat
            };
            expected.push(stand(&sheets, body, at, mirrored, paint));
            for _ in ["trim", "wheels"] {
                expected.push(stand(
                    &sheets,
                    read.picture(&sheets),
                    at,
                    mirrored,
                    Color::WHITE,
                ));
            }
            if read.byte() == 1 {
                let (tip, width) = (read.place(), read.number());
                let color = if strength == 2 {
                    palette::MARK_LETHAL
                } else {
                    palette::MARK_COSTLY
                };
                let mut mark = DrawList::default();
                paint::carets(tip, width, color, false, strength == 2, at.y(), &mut mark);
                expected.extend(mark.drawn().iter().cloned());
            }
            cars += 1;
        } else {
            let weight =
                [StandsOn::Both, StandsOn::Left, StandsOn::Right][usize::from(read.byte())];
            let breathes_out = read.byte() == 1;
            let looks = [LooksTo::Ahead, LooksTo::Left, LooksTo::Right][usize::from(read.byte())];
            seen.stands = StandsNow {
                breathes_out,
                weight,
                looks,
                has_its_eyes_shut: false,
            };
            (seen.travelled, seen.covered_last_step) = (read.number(), read.number());
            expected.push(shadow(&sheets, read.picture(&sheets), at));
            for tint in [coat, Color::WHITE] {
                expected.push(stand(&sheets, read.picture(&sheets), at, mirrored, tint));
            }
        }
        if !is_shown {
            expected.clear();
        }
        bodies += 1;
        let mut list = DrawList::default();
        look.draw(&seen, between, &sheets, &mut list);
        if list.drawn() != expected.as_slice() {
            differing.push(format!(
                "body {bodies}: {:?} for {expected:?}",
                list.drawn()
            ));
        }
    }
    let first: Vec<_> = differing.iter().take(3).collect();
    assert!(
        differing.is_empty(),
        "{} of {bodies} bodies differ: {first:#?}",
        differing.len()
    );
    assert!(bodies > 1000 && cars > 250, "{bodies} bodies, {cars} cars");
}
