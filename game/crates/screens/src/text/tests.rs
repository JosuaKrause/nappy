use super::*;
use paint::{FakeLetters, FakePictures};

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
