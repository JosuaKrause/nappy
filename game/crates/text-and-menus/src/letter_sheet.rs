//! The letters of the font the old game writes with, Open Sans SemiBold, on one sheet for every size.
//!
//! Stands for `ThemeDB.fallback_font` in the old game's scripts. The sheet and `letters.txt` are made by
//! `tools/bake-without-godot/src/letters.rs`, which says what a line of the table is.

use base::{Rect, Vec2};
use paint::{Letter, Letters, SheetId};

const TABLE: &str = include_str!("letter_sheet/letters.txt");
/// The font's own measure: so many of it to an em.
const UNITS: f64 = 2048.0;
/// Px of the sheet kept round a letter for its edge to grow soft in. The smallest letters on a phone have an em of 8 px,
/// and half a px of theirs is 4 of the sheet's.
const SOFT: f64 = 5.0;
/// The letters below this are found by their code.
const FEW: usize = 128;

#[derive(Clone, Copy, Debug)]
struct Line {
    code: u32,
    /// How far the pen goes on, in the font's own measure.
    advance: f64,
    /// Where on the sheet, with all the px that know their distance.
    on_the_sheet: Rect,
    /// From the pen's place, in px of the sheet.
    corner: Vec2,
}

/// The sheet of letters. **Its widths are the font's own, not rounded**, so that a line is as wide at every scale of the
/// screen, and its end lies within 3 px of where the old engine, which rounds each letter to whole px, puts it.
#[derive(Clone, Debug)]
pub struct LetterSheet {
    sheet: SheetId,
    em: f64,
    reach: f64,
    /// By code where that is below [`FEW`].
    by_code: [Option<Line>; FEW],
    others: Vec<Line>,
}

impl LetterSheet {
    /// The letters, on the sheet that has this number.
    pub fn new(sheet: SheetId) -> Self {
        let mut lines = TABLE.lines().skip(1).map(numbers);
        let head = lines.next().expect("the table of letters has its head");
        let mut letters = Self {
            sheet,
            em: head[0],
            reach: head[1],
            by_code: [None; FEW],
            others: Vec::new(),
        };
        for of in lines {
            let line = Line {
                code: of[0] as u32,
                advance: of[1],
                on_the_sheet: Rect::new(of[2], of[3], of[4], of[5]),
                corner: Vec2::new(of[6], of[7]),
            };
            match letters.by_code.get_mut(line.code as usize) {
                Some(place) => *place = Some(line),
                None => letters.others.push(line),
            }
        }
        letters
    }

    fn find(&self, letter: char) -> Option<&Line> {
        let code = u32::from(letter);
        match self.by_code.get(code as usize) {
            Some(line) => line.as_ref(),
            None => self.others.iter().find(|line| line.code == code),
        }
    }
}

fn numbers(line: &str) -> Vec<f64> {
    let number = |word: &str| word.parse().expect("the table of letters is numbers");
    line.split(' ').map(number).collect()
}

impl Letters for LetterSheet {
    fn letter(&self, letter: char, size: f64, outline: Option<f64>) -> Option<Letter> {
        let line = self.find(letter)?;
        let scale = size / self.em;
        // What no edge reaches is left out, since most of a letter's px are round it.
        let kept = SOFT + outline.unwrap_or(0.0) / scale;
        let away = base::floats::maxf((self.reach / 2.0 - kept).floor(), 0.0);
        let from = if line.on_the_sheet.has_area() {
            line.on_the_sheet.grow(-away)
        } else {
            line.on_the_sheet
        };
        let corner = line.corner + (from.position - line.on_the_sheet.position);
        Some(Letter {
            sheet: self.sheet,
            from,
            reach: self.reach,
            on: Rect::new(
                corner.x() * scale,
                corner.y() * scale,
                from.size.x() * scale,
                from.size.y() * scale,
            ),
            width: line.advance * size / UNITS,
        })
    }
}

#[cfg(test)]
mod tests;
