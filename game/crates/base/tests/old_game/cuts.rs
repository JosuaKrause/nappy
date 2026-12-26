//! The questions of `game/recordings/base/cuts.gd`, put to `base` in the same order, and the cuts the old game made in its
//! own cities.

use crate::asking::{Answers, Asking, Inputs};
use base::Vec2;
use base::polygons::{clip, convex_hull, intersect, is_clockwise, merge};
use std::collections::BTreeMap;

type Question = fn(&mut Inputs, &mut Answers);

/// Each question that is asked as often as the others.
const QUESTIONS: [(&str, Question); 5] = [
    ("one cut", one_cut),
    ("cuts in a row", cuts_in_a_row),
    ("a swept outline", swept),
    ("strips of smoke", strips),
    ("nearly level outlines", nearly_level),
];

/// Lots of eight cases in which a rule counts that few cases meet. The script has the same list.
const RARE: [(usize, &[u32]); 3] = [
    (0, &[2029, 11610, 12498, 14845]),
    (2, &[1182, 11662, 12088, 16371]),
    (4, &[12491]),
];

pub fn ask_all(a: &mut Asking) {
    for (name, question) in QUESTIONS {
        a.ask(name, question);
    }
    for (question, lots) in RARE {
        let (name, question) = QUESTIONS[question];
        for lot in lots {
            a.ask(&format!("{name}, lot {lot}"), question);
        }
    }
}

fn one_cut(i: &mut Inputs, o: &mut Answers) {
    let (one, other) = (an_outline(i), an_outline(i));
    tell_all_three(o, &one, &other);
}

fn nearly_level(i: &mut Inputs, o: &mut Answers) {
    let deep = 0.001 * i.whole(1, 400) as f64;
    let mut outline = || -> Vec<Vec2> {
        let corners = i.whole(3, 7);
        let mut corner = || Vec2::new(i.between(-900.0, 900.0), i.between(-deep, deep));
        (0..corners).map(|_| corner()).collect()
    };
    let (one, other) = (outline(), outline());
    tell_all_three(o, &one, &other);
    for part in clip(&one, &other) {
        tell_all_three(o, &part, &other);
        tell_all_three(o, &part, &one);
    }
}

fn tell_all_three(o: &mut Answers, one: &[Vec2], other: &[Vec2]) {
    tell(o, &clip(one, other));
    tell(o, &intersect(one, other));
    tell(o, &merge(one, other));
}

fn tell(o: &mut Answers, outlines: &[Vec<Vec2>]) {
    o.whole(outlines.len() as i64);
    for outline in outlines {
        o.places(outline);
    }
}

fn an_outline(i: &mut Inputs) -> Vec<Vec2> {
    let light = Vec2::new(-0.65, 0.65);
    match i.whole(0, 6) {
        0 => {
            let at = 32.0 * i.cell(-4, 4).to_vec2();
            a_box(at, at + 32.0 * i.cell(1, 4).to_vec2())
        }
        1 => {
            let at = 32.0 * i.cell(-3, 3).to_vec2();
            vec![at, at + Vec2::new(32.0, 0.0), at + Vec2::new(0.0, 32.0)]
        }
        2 => {
            let at = free(i);
            let size = free(i).abs();
            a_box(at, at + size)
        }
        3 => {
            let at = 0.25 * i.cell(-400, 400).to_vec2();
            let mut corners = a_box(at, at + 0.25 * i.cell(4, 400).to_vec2());
            let fall = light * i.between(1.0, 90.0);
            corners.extend(corners.clone().iter().map(|corner| *corner + fall));
            let mut hull = convex_hull(&corners);
            hull.pop();
            hull
        }
        4 => a_skyline(i),
        5 => {
            let flat = a_skyline(i).into_iter();
            flat.map(|corner| Vec2::new(corner.x(), 0.0) + light * -corner.y())
                .collect()
        }
        _ => {
            let on_a_grid = i.yes();
            let corners = i.whole(2, 9);
            (0..corners)
                .map(|_| {
                    if on_a_grid {
                        16.0 * i.cell(-5, 5).to_vec2()
                    } else {
                        free(i)
                    }
                })
                .collect()
        }
    }
}

fn a_skyline(i: &mut Inputs) -> Vec<Vec2> {
    let (square, on_quarters) = (i.yes(), i.yes());
    let mut x = 0.25 * i.whole(-300, 0) as f64;
    let foot = 0.25 * i.whole(-100, 200) as f64;
    let mut corners = vec![Vec2::new(x, foot)];
    let far = |i: &mut Inputs, most: i64| {
        if on_quarters {
            0.25 * i.whole(1, most) as f64
        } else {
            i.between(0.1, 0.25 * most as f64)
        }
    };
    for _ in 0..i.whole(1, 12) {
        let up = far(i, 300);
        corners.push(Vec2::new(x, foot - up));
        x += far(i, 80);
        if square {
            corners.push(Vec2::new(x, foot - up));
        }
    }
    corners.push(Vec2::new(x, foot));
    if i.yes() {
        corners.reverse();
    }
    corners
}

fn a_box(from: Vec2, to: Vec2) -> Vec<Vec2> {
    let (east, west) = (Vec2 { x: to.x, y: from.y }, Vec2 { x: from.x, y: to.y });
    vec![from, east, to, west]
}

fn free(i: &mut Inputs) -> Vec2 {
    let x = i.between(-120.0, 120.0);
    Vec2::new(x, i.between(-120.0, 120.0))
}

fn cuts_in_a_row(i: &mut Inputs, o: &mut Answers) {
    let mut pieces = vec![an_outline(i), an_outline(i)];
    for _ in 0..i.whole(2, 6) {
        let by = an_outline(i);
        let parts = pieces.iter().flat_map(|piece| clip(piece, &by));
        pieces = parts.filter(|part| !is_clockwise(part)).take(12).collect();
        tell(o, &pieces);
        for piece in &pieces {
            tell(o, &intersect(piece, &by));
        }
    }
}

fn swept(i: &mut Inputs, o: &mut Answers) {
    let front = an_outline(i);
    let back = Vec2::new(0.0, -8.0 * i.between(0.4, 1.4));
    let mut swept = front.clone();
    for nth in 0..front.len() {
        let (from, to) = (front[(nth + front.len() - 1) % front.len()], front[nth]);
        let joined = merge(&swept, &[from, to, to + back, from + back]);
        tell(o, &joined);
        if let Some(first) = joined.into_iter().next() {
            swept = first;
        }
    }
}

fn strips(i: &mut Inputs, o: &mut Answers) {
    let (top, foot) = (i.between(-300.0, -60.0), i.between(-50.0, 40.0));
    let corners = [top, top, foot, foot].map(|y| Vec2::new(i.between(-90.0, 90.0), y));
    let x = i.between(-90.0, 40.0);
    let strip = a_box(Vec2::new(x, top), Vec2::new(x + 51.0, foot));
    tell(o, &intersect(&corners, &strip));
}

/// Holds `base` to every cut in `cities.cuts`, which `game/recordings/base/cut_log.gd` wrote.
pub fn the_cuts_of_cities(bytes: &[u8]) {
    let mut rest = bytes;
    let mut held: BTreeMap<&str, usize> = BTreeMap::new();
    while let Some(([cut, answers], mut left)) = rest.split_first_chunk() {
        let mut outline = || {
            let (count, after) = left.split_first_chunk().expect("an outline has a count");
            let (corners, after) = after.split_at(8 * usize::from(u16::from_le_bytes(*count)));
            left = after;
            let part = |bytes: &[u8; 4]| f32::from_le_bytes(*bytes);
            let (corners, _) = corners.as_chunks::<4>();
            let (corners, _) = corners.as_chunks::<2>();
            corners
                .iter()
                .map(|[x, y]| Vec2 {
                    x: part(x),
                    y: part(y),
                })
                .collect::<Vec<Vec2>>()
        };
        let (one, other) = (outline(), outline());
        let told: Vec<Vec<Vec2>> = (0..*answers).map(|_| outline()).collect();
        rest = left;
        let (name, ours) = match cut {
            0 => ("clip", clip(&one, &other)),
            1 => ("intersect", intersect(&one, &other)),
            2 => ("merge", merge(&one, &other)),
            _ => panic!("no such cut: {cut}"),
        };
        let bits = |outlines: &[Vec<Vec2>]| -> Vec<Vec<[u32; 2]>> {
            let bits = |outline: &Vec<Vec2>| {
                let bits = outline.iter().map(|at| [at.x.to_bits(), at.y.to_bits()]);
                bits.collect()
            };
            outlines.iter().map(bits).collect()
        };
        assert!(
            bits(&ours) == bits(&told),
            "{name}, cut {:?}\n  {one:?}\n  {other:?}\n  the old game {told:?}\n  base         {ours:?}",
            held.values().sum::<usize>()
        );
        *held.entry(name).or_default() += 1;
    }
    assert_eq!(
        held.len(),
        3,
        "not every kind of cut was asked for: {held:?}"
    );
    println!("cities: the same {held:?}");
}
