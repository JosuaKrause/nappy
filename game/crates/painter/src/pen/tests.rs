use super::sharp;
use super::{LIGHT, Pen, Quad, Way, write};
use base::Color;
use paint::SheetId;
use paint::card::{CardTexture, CardWork, QUAD_BYTES, QUAD_PARTS, READS};

fn quad(way: Way) -> Quad {
    Quad {
        corners: [[1.0, 2.0], [3.0, 4.0], [5.0, 6.0]],
        part: [7.0, 8.0, 9.0, 10.0],
        tint: Color::with_alpha(0.25, 0.5, 0.75, 1.5),
        way,
        also: LIGHT,
        row: 0x0201,
    }
}
fn sheet(number: usize) -> Option<CardTexture> {
    Some(CardTexture::Sheet(SheetId(number as u16)))
}

/// Which program, which quads and how many sheets each call has.
fn calls(work: &CardWork) -> Vec<(usize, std::ops::Range<usize>, usize)> {
    work.calls
        .iter()
        .map(|draw| {
            let reads = draw.reads.iter().flatten().count();
            (draw.program, draw.quads.clone(), reads)
        })
        .collect()
}

#[test]
fn a_quad_lies_in_the_bytes_as_the_card_is_told() {
    let mut work = CardWork::default();
    write(&quad(Way::ByNumber), 3, &mut work);
    assert_eq!(work.quads.len(), QUAD_BYTES as usize);
    let told: Vec<f32> = QUAD_PARTS
        .iter()
        .filter(|part| !part.is_bytes)
        .flat_map(|part| {
            let from = part.from as usize;
            work.quads[from..from + part.count as usize * 4]
                .as_chunks::<4>()
                .0
        })
        .map(|four| f32::from_le_bytes(*four))
        .collect();
    let mut expected: Vec<f32> = (1..=10u8).map(f32::from).collect();
    expected.extend([0.25, 0.5, 0.75, 1.5]);
    assert_eq!(told, expected);
    let last = QUAD_PARTS[4];
    assert!(last.is_bytes);
    assert_eq!(work.quads[last.from as usize..], [3, 2 | LIGHT, 1, 2]);
}

#[test]
fn a_call_ends_only_where_no_sheet_more_can_be_read() {
    let mut work = CardWork::default();
    let mut pen = Pen::after(&work);
    for turn in 0..3 {
        for number in 0..READS {
            pen.lay(&quad(Way::ByThePx), sheet(number), &mut work);
            pen.lay(&quad(Way::Flat), None, &mut work);
        }
        assert!(work.calls.is_empty(), "turn {turn}");
    }
    pen.lay(&quad(Way::ByThePx), sheet(READS), &mut work);
    pen.end(&mut work);
    let whole = 3 * 2 * READS;
    assert_eq!(
        calls(&work),
        [(1, 0..whole, READS), (0, whole..whole + 1, 1)]
    );
}

#[test]
fn the_least_program_that_can_do_it_does_it() {
    for (sheets, way, program) in [
        (4, Way::Outline, 0),
        (5, Way::ByNumber, 1),
        (4, Way::Smooth, 2),
        (5, Way::Water, 3),
        (4, Way::SmoothOutline, 2),
        (4, Way::Letter, 2),
    ] {
        let mut work = CardWork::default();
        let mut pen = Pen::after(&work);
        for number in 0..sheets {
            pen.lay(&quad(Way::ByThePx), sheet(number), &mut work);
        }
        pen.lay(&quad(way), sheet(0), &mut work);
        pen.end(&mut work);
        assert_eq!(calls(&work), [(program, 0..sheets + 1, sheets)]);
    }
}

/// The shader reads the first byte as halves of a px and the second as sixteenths.
#[test]
fn a_letters_edge_is_told_in_two_bytes_and_stays_within_them() {
    assert_eq!(sharp(2.5, 0.0).to_le_bytes(), [5, 0]);
    assert_eq!(sharp(2.3, 0.0).to_le_bytes(), [5, 0], "to the nearest");
    assert_eq!(sharp(24.0, 2.0).to_le_bytes(), [48, 32]);
    assert_eq!(sharp(900.0, 90.0).to_le_bytes(), [255, 255]);
}

#[test]
fn nothing_laid_is_no_call_and_what_was_there_is_not_drawn_again() {
    let mut work = CardWork::default();
    write(&quad(Way::Flat), 0, &mut work);
    let mut pen = Pen::after(&work);
    pen.end(&mut work);
    assert!(work.calls.is_empty());
    pen.lay(&quad(Way::Flat), None, &mut work);
    pen.end(&mut work);
    assert_eq!(calls(&work), [(0, 1..2, 0)]);
}
