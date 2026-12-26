use super::{KEPT, MARK, PICTURE, STONE_ROW, Water};
use base::{Rect, Vec2};
use paint::Harbor;
use paint::card::{CardCall, CardTarget, CardTexture, CardWork, QUAD_BYTES};

const HARBOR: Harbor = Harbor { foot: 1000.0 };
const FRAME: f64 = 1.0 / 60.0;

fn view(x: f64) -> Rect {
    Rect::new(x, 900.0, 640.0, 200.0)
}
/// What the card is told for one picture.
fn show(water: &mut Water, view: Rect, seconds: f64) -> CardWork {
    let mut work = CardWork::default();
    water.show(HARBOR, view, seconds, &mut work);
    work
}
fn draws(work: &CardWork) -> &[CardCall] {
    &work.calls
}
fn programs(work: &CardWork) -> Vec<usize> {
    draws(work).iter().map(|draw| draw.program).collect()
}
const FIRST: [usize; 3] = [crate::FIELD, crate::WALL, crate::FOAM];
const SECOND: [usize; 3] = [crate::PICTURE, crate::STONE, crate::MARK];
/// The upper left corner, the width and the height of a quad.
fn laid(work: &CardWork, quad: usize) -> [f32; 4] {
    let from = quad * QUAD_BYTES as usize;
    let place = work.quads[from..from + 24].as_chunks::<4>().0;
    let [left, top, right, _, _, foot] = [0, 1, 2, 3, 4, 5].map(|at| f32::from_le_bytes(place[at]));
    [left, top, right - left, foot - top]
}

/// Water that has stood in `view` for a while, a whole moment of it just drawn at 5.2 s, and what the card was told for the
/// two halves. The first moment of all is drawn as if the view had come from the map's corner, as in the old game.
fn standing(view: Rect) -> (Water, [CardWork; 2]) {
    let mut water = Water::default();
    show(&mut water, view, 5.0);
    let first = show(&mut water, view, 5.2 - FRAME);
    let second = show(&mut water, view, 5.2);
    (water, [first, second])
}

#[test]
fn a_whole_moment_is_drawn_where_the_view_would_see_none() {
    let mut water = Water::default();
    let work = show(&mut water, view(100.0), 5.0);
    assert_eq!(programs(&work), [FIRST, SECOND].concat());
    let far = show(&mut water, view(700.0), 5.0 + FRAME);
    assert_eq!(programs(&far), [FIRST, SECOND].concat());
}

#[test]
fn a_moment_is_drawn_in_two_halves_twenty_times_a_second_and_a_clock_that_stands_draws_none() {
    let mut water = Water::default();
    show(&mut water, view(100.0), 5.0);
    let told: Vec<Vec<usize>> = (1..=7)
        .map(|frame| {
            programs(&show(
                &mut water,
                view(100.0),
                5.0 + FRAME * f64::from(frame),
            ))
        })
        .collect();
    let (none, first, second) = (Vec::new(), FIRST.to_vec(), SECOND.to_vec());
    assert_eq!(
        told,
        [&none, &none, &first, &second, &none, &first, &second].map(Clone::clone)
    );
    let stands = 5.0 + FRAME * 7.0;
    assert!(programs(&show(&mut water, view(100.0), stands)).is_empty());
}

#[test]
fn water_out_of_view_is_not_drawn_and_not_gone_on_with() {
    let mut water = Water::default();
    show(&mut water, view(100.0), 5.0);
    let inland = Rect::new(100.0, 0.0, 640.0, 300.0);
    assert!(programs(&show(&mut water, inland, 5.1)).is_empty());
    assert_eq!(water.shown, Rect::default());
    assert_eq!(programs(&show(&mut water, view(100.0), 5.2)).len(), 6);
}

#[test]
fn the_water_is_drawn_a_little_past_the_view_and_ahead_of_one_that_moves() {
    let (mut water, _) = standing(view(100.0));
    assert_eq!(water.stretch, Rect::new(88.0, 1000.0, 664.0, 112.0));
    show(&mut water, view(105.0), 5.2 + FRAME);
    show(&mut water, view(110.0), 5.2 + 2.0 * FRAME);
    // 10 px in three pictures, and so 13.3 more in the four until the next moment is laid.
    assert_eq!(water.stretch.position.x(), 98.0);
    assert!((water.stretch.end().x() - 775.333).abs() < 0.01);
}

#[test]
fn a_stretch_over_the_pictures_end_is_drawn_in_two() {
    let (_, [first, second]) = standing(view(1000.0));
    let picture = draws(&second)[0].quads.clone();
    assert_eq!(picture.len(), 2);
    assert_eq!(laid(&second, picture.start), [988.0, 0.0, 665.0, 140.0]);
    assert_eq!(
        laid(&second, picture.start + 1),
        [-292.0, 0.0, 665.0, 140.0]
    );
    let field = draws(&first)[0].quads.start;
    assert_eq!(laid(&first, field), [494.0, 0.0, 333.0, 72.0]);
}

#[test]
fn no_picture_is_read_while_it_is_drawn_on_and_the_stone_lies_under_the_water() {
    let mut water = Water::default();
    let work = show(&mut water, view(100.0), 5.0);
    for draw in draws(&work) {
        assert!(!draw.is_laid_over);
        let CardTarget::Kept(on) = draw.on else {
            panic!("the canvas is not the water's");
        };
        assert_eq!(draw.reads[on], None);
        for other in (0..KEPT.len()).filter(|other| *other != on) {
            assert_eq!(draw.reads[other], Some(CardTexture::Kept(other)));
        }
        assert_eq!(draw.reads[KEPT.len()], Some(CardTexture::Noise));
    }
    let stone = &draws(&work)[4];
    assert_eq!(stone.on, CardTarget::Kept(PICTURE));
    assert_eq!(laid(&work, stone.quads.start)[1], STONE_ROW as f32);
    assert_eq!(draws(&work)[5].on, CardTarget::Kept(MARK));
}

#[test]
fn the_shaders_are_told_the_moment_and_what_the_mark_knows() {
    let mut water = Water::default();
    let seconds = 1280.0 * 2.0 + 0.5;
    let first = show(&mut water, view(100.0), seconds);
    let numbers = &first.numbers[draws(&first)[0].numbers.clone()];
    assert_eq!(numbers.len(), 43);
    assert_eq!(numbers[0], [1280.0, 0.1, 118.0, 230.0]);
    assert_eq!(numbers[1], [0.5, 2560.5, 0.0, 0.0], "nothing is known yet");
    for phases in numbers[29..36].as_flattened() {
        assert!((0.0..std::f32::consts::TAU).contains(phases));
    }
    assert_eq!(numbers[36][0], 2.747_647_8);
    let (mut water, _) = standing(view(100.0));
    let next = show(&mut water, view(1300.0), 5.3);
    let known = next.numbers[1];
    assert_eq!((known[2], known[3]), (88.0, 664.0));
    assert_eq!(water.viewed_from, Vec2::new(1300.0, 900.0));
}

/// The second is drawn a picture later, when the clock has gone on.
#[test]
fn both_halves_show_the_same_moment() {
    let (_, [first, second]) = standing(view(100.0));
    assert_eq!(first.numbers, second.numbers);
    let seconds = 5.2 - FRAME;
    let phase = (6.268_349_15 + 2.747_647_72 * seconds) % std::f64::consts::TAU;
    assert!((f64::from(first.numbers[29][0]) - phase).abs() < 1e-6);
}
