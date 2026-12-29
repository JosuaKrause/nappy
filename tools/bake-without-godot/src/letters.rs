//! The sheet of letters: how far each px lies from the letter's edge, so that one sheet serves every size and every outline.
//!
//! The font is the old game's, the one Godot brings (`game/fonts/open-sans`). Beside the sheet stands its table, which the
//! crate `text-and-menus` carries as its own `letters.txt`; `tests/letters.rs` holds the two together:
//!
//! ```text
//! letters 1
//! <px of an em> <px from no cover to whole>
//! <code> <advance, in 2048 of an em> <x> <y> <wide> <high> <left> <top>       (one line a letter, in the order of the codes)
//! ```
//!
//! `left` and `top` are from the pen's place on the base line. A space has no px: its last six are 0.

use std::fmt::Write;
use ttf_parser::{Face, OutlineBuilder};

/// Every letter a text of the game may have: what a keyboard has, the dot between two facts and the dash.
pub fn characters() -> impl Iterator<Item = char> {
    (' '..='~').chain(['\u{b7}', '\u{2014}'])
}

/// The font the old game writes with.
pub const FONT: &[u8] = include_bytes!("../../../game/fonts/open-sans/OpenSans-SemiBold.ttf");

/// How many px of the sheet an em is. The largest letters, of 88 px, are drawn at twice that on a phone: an edge stays
/// sharp there and a corner is rounded by less than a px.
const EM: f64 = 64.0;
/// The table's units in an em, the font's own.
const UNITS: f64 = 2048.0;
/// The px round a letter that know its distance: the widest outline, a tenth of an em, and room for a soft edge.
const ROOM: f64 = 12.0;
const WIDE: usize = 1024;
/// Px between two letters.
const GAP: usize = 1;
/// How many straight pieces a curve is walked in.
const PIECES: u32 = 12;

pub struct Letters {
    pub wide: usize,
    pub high: usize,
    /// White, and its cover the distance.
    pub rgba: Vec<u8>,
    pub table: String,
}

struct Glyph {
    letter: char,
    advance: u16,
    left: i64,
    top: i64,
    wide: usize,
    high: usize,
    cover: Vec<u8>,
}

/// Draws every letter of this font.
pub fn make(font: &[u8]) -> Result<Letters, String> {
    let face = Face::parse(font, 0).map_err(|e| format!("the font of the letters: {e}"))?;
    if f64::from(face.units_per_em()) != UNITS {
        return Err("the font's em is not of 2048 units".to_owned());
    }
    let glyphs: Vec<Glyph> = characters()
        .map(|letter| glyph(&face, letter))
        .collect::<Result<_, _>>()?;
    let mut order: Vec<usize> = (0..glyphs.len()).collect();
    order.sort_by_key(|line| std::cmp::Reverse(glyphs[*line].high));
    let mut places = vec![(0, 0); glyphs.len()];
    let (mut x, mut y, mut row) = (0, 0, 0);
    for line in order {
        let glyph = &glyphs[line];
        if x + glyph.wide > WIDE {
            (x, y, row) = (0, y + row + GAP, 0);
        }
        places[line] = (x, y);
        x += glyph.wide + GAP;
        row = row.max(glyph.high);
    }
    let high = y + row;
    let mut rgba = [255, 255, 255, 0].repeat(WIDE * high);
    let mut table = format!("letters 1\n{EM} {}\n", ROOM * 2.0);
    for (glyph, (x, y)) in glyphs.iter().zip(places) {
        for (line, row) in glyph.cover.chunks_exact(glyph.wide.max(1)).enumerate() {
            for (at, cover) in row.iter().enumerate() {
                rgba[((y + line) * WIDE + x + at) * 4 + 3] = *cover;
            }
        }
        let (x, y) = if glyph.wide == 0 { (0, 0) } else { (x, y) };
        writeln!(
            table,
            "{} {} {x} {y} {} {} {} {}",
            u32::from(glyph.letter),
            glyph.advance,
            glyph.wide,
            glyph.high,
            glyph.left,
            glyph.top
        )
        .expect("a text takes what is written");
    }
    Ok(Letters {
        wide: WIDE,
        high,
        rgba,
        table,
    })
}

fn glyph(face: &Face, letter: char) -> Result<Glyph, String> {
    let lacks = || format!("the font has no {letter:?}");
    let id = face.glyph_index(letter).ok_or_else(lacks)?;
    let advance = face.glyph_hor_advance(id).ok_or_else(lacks)?;
    let mut edge = Edge::default();
    let Some(bounds) = face.outline_glyph(id, &mut edge) else {
        return Ok(Glyph {
            letter,
            advance,
            left: 0,
            top: 0,
            wide: 0,
            high: 0,
            cover: Vec::new(),
        });
    };
    let px = |units: i16| f64::from(units) * EM / UNITS;
    let left = (px(bounds.x_min) - ROOM).floor();
    let top = (-px(bounds.y_max) - ROOM).floor();
    let wide = ((px(bounds.x_max) + ROOM).ceil() - left) as usize;
    let high = ((-px(bounds.y_min) + ROOM).ceil() - top) as usize;
    let cover = (0..wide * high)
        .map(|at| {
            let middle = (
                left + (at % wide) as f64 + 0.5,
                top + (at / wide) as f64 + 0.5,
            );
            let share = 0.5 + edge.how_far_inside(middle) / (ROOM * 2.0);
            (share.clamp(0.0, 1.0) * 255.0).round() as u8
        })
        .collect();
    Ok(Glyph {
        letter,
        advance,
        left: left as i64,
        top: top as i64,
        wide,
        high,
        cover,
    })
}

type Place = (f64, f64);

/// A letter's outline in straight pieces, in px of the sheet, down being more.
#[derive(Default)]
struct Edge {
    pieces: Vec<(Place, Place)>,
    first: Place,
    last: Place,
}

impl Edge {
    fn to(&mut self, next: Place) {
        self.pieces.push((self.last, next));
        self.last = next;
    }

    /// How deep inside a place lies, less than 0 outside.
    fn how_far_inside(&self, (x, y): Place) -> f64 {
        let (mut nearest, mut turns) = (f64::INFINITY, 0);
        for &((ax, ay), (bx, by)) in &self.pieces {
            let (dx, dy) = (bx - ax, by - ay);
            let long = dx * dx + dy * dy;
            let along = if long == 0.0 {
                0.0
            } else {
                (((x - ax) * dx + (y - ay) * dy) / long).clamp(0.0, 1.0)
            };
            nearest = nearest.min((ax + along * dx - x).hypot(ay + along * dy - y));
            // Which way the outline goes past the ray to the right.
            let is_right_of_it = dx * (y - ay) - (x - ax) * dy;
            if ay <= y && by > y && is_right_of_it > 0.0 {
                turns += 1;
            } else if by <= y && ay > y && is_right_of_it < 0.0 {
                turns -= 1;
            }
        }
        if turns == 0 { -nearest } else { nearest }
    }
}

fn place(x: f32, y: f32) -> Place {
    (f64::from(x) * EM / UNITS, -f64::from(y) * EM / UNITS)
}

impl OutlineBuilder for Edge {
    fn move_to(&mut self, x: f32, y: f32) {
        self.first = place(x, y);
        self.last = self.first;
    }
    fn line_to(&mut self, x: f32, y: f32) {
        self.to(place(x, y));
    }
    fn quad_to(&mut self, x1: f32, y1: f32, x: f32, y: f32) {
        let (from, by, to) = (self.last, place(x1, y1), place(x, y));
        for piece in 1..=PIECES {
            let t = f64::from(piece) / f64::from(PIECES);
            let mix = |a: f64, b: f64, c: f64| {
                (1.0 - t) * (1.0 - t) * a + 2.0 * t * (1.0 - t) * b + t * t * c
            };
            self.to((mix(from.0, by.0, to.0), mix(from.1, by.1, to.1)));
        }
    }
    fn curve_to(&mut self, _: f32, _: f32, _: f32, _: f32, _: f32, _: f32) {
        unreachable!("the outlines of a TrueType font are quadratic");
    }
    fn close(&mut self) {
        let first = self.first;
        self.to(first);
    }
}
