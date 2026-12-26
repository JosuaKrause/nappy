//! Her figure held to the old game, tick by tick and to the bit: what `game/recordings/figures/her.gd` wrote down of
//! walks in every way, turns on the spot, runs, the father's and the carried figures, both marks, a way out of a door
//! and a way into a hut. `OLD_GAME_ANSWERS` names another folder of answers, the large set.
//!
//! Her shadows are compared as ovals before `paint::cast` lays them.

use super::*;
use crate::old_game::{OldSheets, Reader, sheets};
use paint::Shape;

/// A picture as it is drawn: its name, the ground it lies on by bits, its tint by bits, its layer and its feet.
type Line = (String, [u64; 4], [u32; 4], Layer, u64);

fn bits(rect: Rect) -> [u64; 4] {
    [
        rect.position.x(),
        rect.position.y(),
        rect.size.x(),
        rect.size.y(),
    ]
    .map(f64::to_bits)
}

fn tint_bits(color: Color) -> [u32; 4] {
    [color.r, color.g, color.b, color.a].map(f32::to_bits)
}

fn line(sheets: &OldSheets, name: &str, foot: Vec2, tint: Color, layer: Layer, feet: f64) -> Line {
    let size = sheets
        .region(sheets.find(name).expect("a recorded name"))
        .size;
    let on = Rect::at(foot - Vec2::new(size.x() / 2.0, size.y()), size);
    (
        name.to_owned(),
        bits(on),
        tint_bits(tint),
        layer,
        feet.to_bits(),
    )
}

fn lines(sheets: &OldSheets, list: &DrawList) -> Vec<Line> {
    list.drawn()
        .iter()
        .map(|drawn| {
            let Shape::Picture { picture, on, .. } = drawn.what else {
                panic!("a picture");
            };
            let name = sheets.name(picture).to_owned();
            (
                name,
                bits(on),
                tint_bits(drawn.tint),
                drawn.layer,
                drawn.feet.to_bits(),
            )
        })
        .collect()
}

#[test]
fn the_old_game_draws_her_the_same() {
    let sheets = sheets("names.txt");
    let look = HerLook::new(&sheets);
    assert_eq!(look.missing(), [] as [String; 0]);
    let mut read = Reader::of("her.bin");
    let asked = [
        Rect::new(-4.0, -48.0, 8.0, 8.0),
        Rect::new(24.0, -20.0, 10.0, 10.0),
        Rect::new(-4.0, 6.0, 8.0, 8.0),
        Rect::new(60.0, -20.0, 10.0, 10.0),
    ];
    let (mut ticks, mut differing) = (0_u32, Vec::new());
    while read.has_more() {
        let flags = read.byte();
        let way = read.byte();
        let cue = [
            BabyCue::None,
            BabyCue::Unsettled,
            BabyCue::NearlyCrying,
            BabyCue::Asleep,
            BabyCue::Stirring,
        ][usize::from(read.byte())];
        let alert = [Alert::None, Alert::Soon, Alert::Now][usize::from(read.byte())];
        let (place_before, place, facing) = (read.place(), read.place(), read.place());
        let (gait, stride, covered_last_step) = (read.number(), read.number(), read.number());
        let goes_in_a_cycle = read.place();
        let (rolled, alert_phase) = (read.number(), read.number());
        let (in_the_dark, between) = (read.number(), read.number());
        let her = HerSeen {
            place_before,
            place,
            way,
            facing,
            gait,
            is_running: flags & 8 != 0,
            stride,
            covered_last_step,
            goes_in_a_cycle,
            rolled,
            is_the_father: flags & 1 != 0,
            is_carrying: flags & 2 != 0,
            is_shown: flags & 4 != 0,
            cue,
            alert,
            alert_phase,
            in_the_dark,
            doorway: (flags & 16 != 0).then(|| read.rect()),
        };
        let parent = read.picture(&sheets);
        let stroller = (read.byte() == 1).then(|| (read.picture(&sheets), read.byte() == 1));
        let tint = read.color();
        let ovals: Vec<[u64; 4]> = (0..read.byte()).map(|_| bits(read.rect())).collect();
        let marks: Vec<((&str, Vec2), Color)> = (0..read.byte())
            .map(|_| (read.picture(&sheets), read.color()))
            .collect();
        let covers = read.byte();
        ticks += 1;

        let at = her.place_before.lerp(her.place, between);
        let posed = look.posed(&her, between);
        if her.is_shown {
            let layer = if her.doorway.is_some() {
                Layer::Warning
            } else {
                Layer::Entities
            };
            let stand = |(name, foot)| line(&sheets, name, foot, tint, layer, at.y());
            let expected: Vec<Line> = match stroller {
                None => vec![stand(parent)],
                Some((stroller, true)) => vec![stand(stroller), stand(parent)],
                Some((stroller, false)) => vec![stand(parent), stand(stroller)],
            };
            let mut list = DrawList::default();
            look.draw_figures(&her, &posed, &sheets, &mut list);
            if lines(&sheets, &list) != expected {
                differing.push(format!(
                    "tick {ticks}: {:?} for {expected:?}",
                    lines(&sheets, &list)
                ));
            }
            let (shadows, count) = look.shadows(&her, &posed);
            let drawn: Vec<[u64; 4]> = shadows[..count]
                .iter()
                .map(|shadow| match shadow {
                    Shadow::Oval(on) => bits(*on),
                    Shadow::Rendered(..) => panic!("an oval"),
                })
                .collect();
            if drawn != ovals {
                differing.push(format!("tick {ticks}: shadows {drawn:?} for {ovals:?}"));
            }
            let expected: Vec<Line> = marks
                .iter()
                .map(|((name, foot), tint)| {
                    line(&sheets, name, *foot, *tint, Layer::Warning, at.y())
                })
                .collect();
            let mut list = DrawList::default();
            look.draw_marks(&her, at, &sheets, &mut list);
            if lines(&sheets, &list) != expected {
                differing.push(format!(
                    "tick {ticks}: marks {:?} for {expected:?}",
                    lines(&sheets, &list)
                ));
            }
        }
        if covers & 16 != 0 {
            for (number, area) in asked.iter().enumerate() {
                let area = Rect::at(her.place + area.position, area.size);
                if look.covers(&her, between, area) != (covers & (1 << number) != 0) {
                    differing.push(format!("tick {ticks}: covers {number}"));
                }
            }
        }
    }
    let first: Vec<_> = differing.iter().take(8).collect();
    assert!(
        differing.is_empty(),
        "{} of {ticks} ticks differ: {first:#?}",
        differing.len()
    );
    assert!(ticks > 3000, "{ticks} ticks");
}
