//! Lines of text on a screen: their widths, where they stand, and where they break.
//!
//! Replaces `src/ui/sentence_lines.gd` and `src/ui/help_text.gd`, and stands for what the engine's labels did.

use base::{Color, Rect, Vec2};
use paint::{DrawList, Drawn, Layer, Letters, Pictures, Shape};
use rows::texts;

/// The sheets a screen draws with: its pictures and its letters.
#[derive(Clone, Copy)]
pub struct Paper<'a> {
    pub pictures: &'a dyn Pictures,
    pub letters: &'a dyn Letters,
}

/// How wide a line is: the pen's way over its letters. A letter the sheet has not takes no room, as it is left out.
impl Paper<'_> {
    pub fn width(&self, words: &str, size: f64) -> f64 {
        words
            .chars()
            .filter_map(|letter| self.letters.letter(letter, size, None))
            .map(|letter| letter.width)
            .sum()
    }
}

/// How far the engine's font reaches over its base line at this size: Open Sans's ascender of 2189 in an em of
/// 2048, rounded up as the engine rounds it.
pub(crate) fn ascent(size: f64) -> f64 {
    (size * 2189.0 / 2048.0).ceil()
}

/// The height of one line of a label: the ascender and the descender of 600, each rounded up.
pub(crate) fn line_height(size: f64) -> f64 {
    ascent(size) + (size * 600.0 / 2048.0).ceil()
}

/// What the engine's theme puts between two lines of a label.
pub(crate) const LINE_SPACING: f64 = 3.0;

/// The engine strokes an outline of size 40 as 10 px on every side: seen in what it draws.
pub(crate) const OUTLINE_SIZE: f64 = 4.0;

/// How a line looks.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Style {
    pub size: f64,
    pub color: Color,
    /// How wide its outline is and in which color, `None` for none.
    pub outline: Option<(f64, Color)>,
}

impl Style {
    pub(crate) const fn plain(size: f64, color: Color) -> Self {
        Self {
            size,
            color,
            outline: None,
        }
    }

    /// The same under an outline of black, as wide as the engine draws one of this size and `solid` as it is seen. The
    /// engine's outline is not thinned by the letters' own alpha, and the painter lays an outline at its alpha times
    /// the line's ([`Shape::Text`]), so what is kept here is `solid` over the letters' own: above 1 where the letters
    /// are thinner than their outline.
    pub(crate) fn outlined(self, size: f64, solid: f64) -> Self {
        let alpha = solid / f64::from(self.color.a);
        Self {
            outline: Some((size / OUTLINE_SIZE, Color::BLACK.faded_to(alpha))),
            ..self
        }
    }

    /// The whole line this far into view, letters and outline alike. After [`Style::outlined`], which reads the
    /// letters' own alpha.
    pub(crate) fn faded(self, share: f64) -> Self {
        let alpha = f64::from(self.color.a) * share;
        Self {
            color: self.color.faded_to(alpha),
            ..self
        }
    }
}

/// Adds one thing of the screen's furniture under this tint.
pub(crate) fn lay(list: &mut DrawList, tint: Color, what: Shape) {
    list.add(Drawn::new(Layer::Screen, 0.0, what).tinted(tint));
}

/// A filled round of so many corners, as the engine draws a circle.
pub(crate) fn disc(middle: Vec2, radius: f64) -> Shape {
    Shape::Outline(round(middle, radius, 64))
}

pub(crate) fn round(middle: Vec2, radius: f64, corners: u32) -> Vec<Vec2> {
    (0..corners)
        .map(|corner| {
            let angle = std::f64::consts::TAU * f64::from(corner) / f64::from(corners);
            middle + Vec2::new(base::angles::cos(angle), base::angles::sin(angle)) * radius
        })
        .collect()
}

/// A line whose left end stands at `left` and whose top at `top`.
pub(crate) fn line(list: &mut DrawList, words: &str, left: f64, top: f64, style: Style) {
    let what = Shape::Text {
        words: words.to_owned(),
        at: Vec2::new(left, top + ascent(style.size)),
        size: style.size,
        outline: style.outline,
    };
    lay(list, style.color, what);
}

/// How high lines of one size stand together.
pub(crate) fn block_height(lines: usize, size: f64) -> f64 {
    let lines = lines.max(1) as f64;
    line_height(size) * lines + LINE_SPACING * (lines - 1.0)
}

/// Lines (parted by `\n`), each in the middle of `middle`, the first at `top`; an empty text draws nothing.
pub(crate) fn centered(
    list: &mut DrawList,
    paper: &Paper,
    words: &str,
    middle: f64,
    top: f64,
    style: Style,
) {
    for (number, one) in words.split('\n').enumerate() {
        if one.is_empty() {
            continue;
        }
        let left = (middle - paper.width(one, style.size) / 2.0).floor();
        let down = number as f64 * (line_height(style.size) + LINE_SPACING);
        line(list, one, left, top + down, style);
    }
}

/// Breaks at spaces what is wider than `widest`, as a label wraps word by word; a word too wide stays whole.
pub(crate) fn wrap_words(paper: &Paper, words: &str, size: f64, widest: f64) -> String {
    let mut lines: Vec<String> = Vec::new();
    for given in words.split('\n') {
        let mut standing = String::new();
        for word in given.split(' ') {
            let longer = if standing.is_empty() {
                word.to_owned()
            } else {
                format!("{standing} {word}")
            };
            if !standing.is_empty() && paper.width(&longer, size) > widest {
                lines.push(std::mem::replace(&mut standing, word.to_owned()));
            } else {
                standing = longer;
            }
        }
        lines.push(standing);
    }
    lines.join("\n")
}

/// Breaks a text only where it has to wrap, and only between sentences, at whichever sentence's end parts it most
/// evenly, and each half again. A single sentence too wide stays whole, for the label to wrap. A sentence ends at
/// `.`, `?` or `!` before a space or the end, so no decimal and no clock's fraction is parted.
pub fn break_at_sentences(paper: &Paper, words: &str, size: f64, widest: f64) -> String {
    let sentences = sentences(words);
    broken(paper, &sentences, size, widest).join("\n")
}

fn sentences(words: &str) -> Vec<&str> {
    let bytes = words.as_bytes();
    let mut found = Vec::new();
    let (mut from, mut at) = (0, 0);
    while at < bytes.len() {
        if matches!(bytes[at], b'.' | b'?' | b'!')
            && bytes.get(at + 1).is_none_or(|next| *next == b' ')
        {
            found.push(&words[from..=at]);
            at += if at + 1 < bytes.len() { 2 } else { 1 };
            from = at;
            continue;
        }
        at += 1;
    }
    if from < words.len() {
        found.push(&words[from..]);
    }
    found
}

/// A button's symbol is one line high and about as wide: two letters' width in a measure.
pub(crate) fn measurable(words: &str) -> String {
    words
        .replace(texts::PAUSE_TOKEN, "MM")
        .replace(texts::RUN_TOKEN, "MM")
}

fn broken(paper: &Paper, sentences: &[&str], size: f64, widest: f64) -> Vec<String> {
    let width = |part: &[&str]| paper.width(&measurable(&part.join(" ")), size);
    if sentences.len() <= 1 || width(sentences) <= widest {
        return vec![sentences.join(" ")];
    }
    let (mut best, mut least) = (1, f64::INFINITY);
    for after in 1..sentences.len() {
        let wider = base::floats::maxf(width(&sentences[..after]), width(&sentences[after..]));
        if wider < least {
            (best, least) = (after, wider);
        }
    }
    let mut lines = broken(paper, &sentences[..best], size, widest);
    lines.extend(broken(paper, &sentences[best..], size, widest));
    lines
}

/// The symbols a line of help can carry, each with the picture of its button.
const SYMBOLS: [(&str, &str); 2] = [
    (texts::PAUSE_TOKEN, "ui/pause"),
    (texts::RUN_TOKEN, "ui/run"),
];

/// A piece of a line of help: words, or a button's picture.
#[derive(Debug, PartialEq)]
pub(crate) enum Piece<'a> {
    Words(&'a str),
    Symbol(&'static str),
}

pub(crate) fn pieces(mut words: &str) -> Vec<Piece<'_>> {
    let mut found = Vec::new();
    while !words.is_empty() {
        let next = SYMBOLS
            .iter()
            .filter_map(|(token, picture)| words.find(token).map(|at| (at, *token, *picture)))
            .min_by_key(|(at, ..)| *at);
        let Some((at, token, picture)) = next else {
            found.push(Piece::Words(words));
            break;
        };
        if at > 0 {
            found.push(Piece::Words(&words[..at]));
        }
        found.push(Piece::Symbol(picture));
        words = &words[at + token.len()..];
    }
    found
}

/// Lines of help, each in the middle of `middle`, the first at `top`, with each button's symbol in its place, one
/// line high and in the middle of the text.
pub(crate) fn help(
    list: &mut DrawList,
    paper: &Paper,
    words: &str,
    middle: f64,
    top: f64,
    style: Style,
) {
    let height = line_height(style.size);
    for (number, one) in words.split('\n').enumerate() {
        let parts = pieces(one);
        let wide = |part: &Piece| match part {
            Piece::Words(words) => paper.width(words, style.size),
            Piece::Symbol(_) => style.size,
        };
        let mut left = (middle - parts.iter().map(&wide).sum::<f64>() / 2.0).floor();
        let down = top + number as f64 * height;
        for part in &parts {
            match part {
                Piece::Words(words) => line(list, words, left, down, style),
                Piece::Symbol(name) => {
                    if let Some(picture) = paper.pictures.find(name) {
                        let corner = Vec2::new(left, down + ((height - style.size) / 2.0).floor());
                        let on = Rect::at(corner, Vec2::new(style.size, style.size));
                        lay(
                            list,
                            Color::WHITE.faded_to(f64::from(style.color.a)),
                            Shape::picture(picture, on),
                        );
                    }
                }
            }
            left += wide(part);
        }
    }
}

#[cfg(test)]
pub(crate) mod tests;
