use super::*;
use base::Vec2;
use paint::{DrawList, Drawn, FakeLetters, FakePictures, Pictures, Shape};

#[test]
fn a_text_breaks_only_where_it_must_and_only_between_sentences() {
    let pictures = FakePictures::default();
    let letters = FakeLetters(paint::SheetId(0));
    let paper = Paper {
        pictures: &pictures,
        letters: &letters,
    };
    // Every letter is 5 px wide at size 10.
    let text = "One two. It is 1.5 m! Home.";
    assert_eq!(break_at_sentences(&paper, text, 10.0, 135.0), text);
    assert_eq!(
        break_at_sentences(&paper, text, 10.0, 105.0),
        "One two.\nIt is 1.5 m! Home."
    );
    assert_eq!(
        break_at_sentences(&paper, "no end of a sentence here", 10.0, 5.0),
        "no end of a sentence here"
    );
}

/// The old engine strokes an outline of size 40 as 10 px on every side.
#[test]
fn an_outline_is_a_quarter_of_the_engines_size_for_it() {
    let style = Style::plain(20.0, Color::WHITE).outlined(40.0, 0.5);
    assert_eq!(style.outline, Some((10.0, Color::BLACK.faded_to(0.5))));
}

/// A line's base line stands the font's ascender under its top, and the lines of a block stand under each other in
/// the middle of one place.
#[test]
fn a_line_stands_under_its_top_and_a_block_in_the_middle_of_its_place() {
    let shown = drawn(|paper, list| {
        let style = Style::plain(20.0, Color::WHITE);
        centered(list, paper, "ab\n\nabcd", 100.0, 50.0, style);
    });
    let lines = lines_of(&shown);
    // Every letter is 10 px wide, the ascender 22 px, a line 28 px and 3 px between two.
    assert_eq!(lines[0].at, Vec2::new(90.0, 72.0));
    assert_eq!(lines[1].at, Vec2::new(80.0, 72.0 + 2.0 * 31.0));
    assert_eq!(lines.len(), 2);
}

#[test]
fn a_line_of_help_is_parted_at_its_symbols() {
    assert_eq!(
        pieces("hold {run} or {pause}"),
        [
            Piece::Words("hold "),
            Piece::Symbol("ui/run"),
            Piece::Words(" or "),
            Piece::Symbol("ui/pause"),
        ]
    );
}

/// Every picture the screens name, each of 40 by 40 px.
pub(crate) fn pictures() -> FakePictures {
    let names = [
        "ui/joystick",
        "ui/tap",
        "ui/restart",
        "ui/continue",
        "ui/check",
        "ui/pause",
        "ui/run",
        "ui/save",
        "ui/save_unavailable",
    ];
    FakePictures(
        names
            .map(|name| (name.to_owned(), Vec2::new(40.0, 40.0)))
            .to_vec(),
    )
}

/// Draws with every letter half as wide as it is high.
pub(crate) fn drawn(draw: impl FnOnce(&Paper, &mut DrawList)) -> Vec<Drawn> {
    let (pictures, letters) = (pictures(), FakeLetters(paint::SheetId(0)));
    let paper = Paper {
        pictures: &pictures,
        letters: &letters,
    };
    let mut list = DrawList::default();
    draw(&paper, &mut list);
    list.drawn().to_vec()
}

/// The lines of text, each with its left end, base line and size.
pub(crate) fn texts_of(drawn: &[Drawn]) -> Vec<(String, f64, f64, f64)> {
    drawn
        .iter()
        .filter_map(|one| match &one.what {
            Shape::Text {
                words, at, size, ..
            } => Some((words.clone(), at.x(), at.y(), *size)),
            _ => None,
        })
        .collect()
}

/// The pictures laid, by name, with their middles.
pub(crate) fn pictures_of(drawn: &[Drawn]) -> Vec<(String, Vec2)> {
    let pictures = pictures();
    drawn
        .iter()
        .filter_map(|one| match &one.what {
            Shape::Picture { picture, on, .. } => {
                Some((pictures.name(*picture).to_owned(), on.center()))
            }
            _ => None,
        })
        .collect()
}

/// A line of text as it is seen.
#[derive(Clone)]
pub(crate) struct Line {
    pub words: String,
    /// The left end of its base line.
    pub at: Vec2,
    pub size: f64,
    pub color: Color,
    /// Of its dark edge: the width, and how solid the painter lays it.
    pub edge: Option<(f64, f64)>,
}

/// The lines of text as the painter lays them, in the order they are laid.
pub(crate) fn lines_of(drawn: &[Drawn]) -> Vec<Line> {
    drawn
        .iter()
        .filter_map(|one| match &one.what {
            Shape::Text {
                words,
                at,
                size,
                outline,
            } => Some(Line {
                words: words.clone(),
                at: *at,
                size: *size,
                color: one.tint,
                edge: outline
                    .map(|(width, dark)| (width, f64::from(dark.a) * f64::from(one.tint.a))),
            }),
            _ => None,
        })
        .collect()
}

/// The one line that says `words`.
pub(crate) fn line_of<'a>(lines: &'a [Line], words: &str) -> &'a Line {
    let mut found = lines.iter().filter(|line| line.words == words);
    let one = found
        .next()
        .unwrap_or_else(|| panic!("nothing says {words}"));
    assert!(found.next().is_none(), "{words} is said twice");
    one
}

/// Where a line's middle is, its letters as [`drawn`] makes them.
pub(crate) fn middle_of(line: &Line) -> f64 {
    line.at.x() + line.words.chars().count() as f64 * line.size * 0.25
}

/// Whether two values are the same but for the last places of a 32 bit number.
pub(crate) fn is_near(a: f64, b: f64) -> bool {
    (a - b).abs() < 1e-5
}

/// A button's symbol is a letter's height each way and stands in the middle of its line.
#[test]
fn a_symbol_in_a_line_of_help_stands_in_the_middle_of_its_height() {
    let shown = drawn(|paper, list| {
        let style = Style::plain(20.0, Color::WHITE);
        help(list, paper, "go {pause}", 100.0, 50.0, style);
    });
    let symbol = shown.iter().find_map(|one| match &one.what {
        Shape::Picture { on, .. } => Some(*on),
        _ => None,
    });
    // A line of 20 px letters is 28 px high.
    assert_eq!(symbol.expect("the symbol").position.y(), 54.0);
}
