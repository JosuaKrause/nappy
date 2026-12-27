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
