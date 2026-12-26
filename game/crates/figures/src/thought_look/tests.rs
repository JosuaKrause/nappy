//! The bubble over her head: the frame, one scale for every layer of a picture, a cut only for what is too wide, a sign
//! at its own size beside the picture or on it, and how it leaves. Carried from `tests/test_thought_bubble.gd`.

use super::*;
use paint::FakePictures;

const WHOLE: Rect = Rect::new(0.0, 0.0, 0.0, 0.0);

fn table() -> FakePictures {
    FakePictures(
        [
            (FRAME, Vec2::new(66.0, 46.0)),
            ("coat", Vec2::new(100.0, 100.0)),
            ("trim", Vec2::new(100.0, 100.0)),
            ("question", Vec2::new(10.0, 16.0)),
            ("slim", Vec2::new(18.0, 8.0)),
        ]
        .into_iter()
        .map(|(name, size)| (name.to_owned(), size))
        .collect(),
    )
}

/// A picture of `size` of a coat over all of it and a trim over its left half, in the colors given.
fn thought(wide: f64, high: f64, sign: Option<SignSeen>) -> ThoughtSeen {
    let red = Color::new(1.0, 0.0, 0.0);
    ThoughtSeen {
        layers: vec![
            ("coat", Rect::new(0.0, 0.0, wide, high), red),
            ("trim", Rect::new(0.0, 0.0, wide / 8.0, high), Color::WHITE),
        ],
        size: Vec2::new(wide, high),
        sign,
        strength: 1.0,
    }
}

fn sign(picture: &'static str, quarter_turns: u8, sits_left: bool, on: bool) -> Option<SignSeen> {
    Some(SignSeen {
        picture,
        quarter_turns,
        sits_left,
        is_on_the_picture: on,
    })
}

fn her() -> HerSeen {
    HerSeen {
        place_before: Vec2::ZERO,
        place: Vec2::ZERO,
        way: 0,
        facing: Vec2::RIGHT,
        gait: 0.0,
        is_running: false,
        stride: 0.0,
        covered_last_step: 0.0,
        goes_in_a_cycle: Vec2::ZERO,
        rolled: 0.0,
        is_the_father: false,
        is_carrying: false,
        is_shown: true,
        cue: ports::BabyCue::None,
        alert: ports::Alert::None,
        alert_phase: 0.0,
        in_the_dark: 0.0,
        doorway: None,
    }
}

/// What is laid: each picture's name, the box it fills as seen (turned), the part of it taken and its tint.
fn laid(her: &HerSeen, thought: &ThoughtSeen) -> Vec<(String, Rect, Rect, Color)> {
    let pictures = table();
    let mut list = DrawList::default();
    let over = ThoughtOverHer { her, thought };
    ThoughtLook::new(&pictures).draw(&over, 1.0, &pictures, &mut list);
    list.drawn()
        .iter()
        .map(|drawn| {
            assert_eq!(drawn.layer, Layer::Warning);
            let (picture, on, part) = match drawn.what {
                Shape::Picture { picture, on, turn } => {
                    let quarters = (turn.angle / std::f64::consts::FRAC_PI_2).round() as u8;
                    let seen = turned(on.size, quarters);
                    let on = Rect::at(on.position + on.size * 0.5 - seen * 0.5, seen);
                    (picture, on, WHOLE)
                }
                Shape::Part { picture, part, on } => (picture, on, part),
                _ => panic!("a picture"),
            };
            (pictures.name(picture).to_owned(), on, part, drawn.tint)
        })
        .collect()
}

/// The paper's middle, in the world, with her at its corner.
fn paper() -> Rect {
    Rect::at(Vec2::new(-22.0, -88.0), PAPER)
}

fn holds(outer: Rect, inner: Rect) -> bool {
    outer.grow(0.01).has_point(inner.position) && outer.grow(0.01).has_point(inner.end())
}

fn near(one: f64, other: f64) -> bool {
    (one - other).abs() < 0.001
}

#[test]
fn the_frame_comes_first_in_white_then_every_layer_in_its_tint() {
    let drawn = laid(&her(), &thought(20.0, 10.0, None));
    let names: Vec<&str> = drawn.iter().map(|one| one.0.as_str()).collect();
    assert_eq!(names, [FRAME, "coat", "trim"]);
    assert_eq!(drawn[0].3, Color::WHITE);
    assert_eq!(drawn[1].3, Color::new(1.0, 0.0, 0.0));
    assert!(holds(drawn[0].1, drawn[1].1));
    // Not enlarged, and in the middle of the paper.
    assert_eq!(drawn[1].1.size, Vec2::new(20.0, 10.0));
    assert_eq!(
        drawn[1].1.position + drawn[1].1.size * 0.5,
        Vec2::new(0.0, -78.0)
    );
}

#[test]
fn one_scale_fits_the_whole_picture_and_a_tall_one_is_never_cut() {
    let drawn = laid(&her(), &thought(32.0, 40.0, None));
    assert_eq!(drawn[1].1.size, Vec2::new(16.0, 20.0));
    assert_eq!(drawn[2].1.size, Vec2::new(2.0, 20.0));
    assert_eq!(drawn[1].2, WHOLE);
    // Too tall for the least scale: laid whole, under it.
    let tall = laid(&her(), &thought(150.0, 98.0, None));
    assert!(near(tall[1].1.size.y(), 20.0) && tall[1].2 == WHOLE);
    assert!(holds(paper(), tall[1].1));
}

#[test]
fn a_picture_too_wide_is_cut_to_its_middle_and_a_layer_outside_it_is_not_laid() {
    let drawn = laid(&her(), &thought(200.0, 40.0, None));
    // The trim lies wholly left of the middle that is kept: 85 px of the 200.
    assert_eq!(drawn.len(), 2);
    assert_eq!(drawn[1].1.size, Vec2::new(34.0, 16.0));
    // The part taken is of the baked picture, 100 px wide over a layer 200 wide.
    assert!(near(drawn[1].2.position.x(), 28.75) && near(drawn[1].2.size.x(), 42.5));
}

#[test]
fn a_sign_stands_beside_the_picture_at_its_own_size_the_pair_centered() {
    for sits_left in [false, true] {
        let drawn = laid(
            &her(),
            &thought(56.0, 36.0, sign("question", 0, sits_left, false)),
        );
        let (picture, mark) = (drawn[1].1, drawn[3].1);
        assert_eq!(mark.size, Vec2::new(10.0, 16.0));
        assert!(near(picture.size.x(), 28.0), "{picture:?}");
        assert_eq!(mark.position.x() < picture.position.x(), sits_left);
        assert!(holds(paper(), picture) && holds(paper(), mark));
        // The seat is 14 wide, 2 px from the picture.
        let left = if sits_left {
            picture.position.x() - 16.0
        } else {
            picture.position.x()
        };
        assert!(near(left + (28.0 + 2.0 + 14.0) * 0.5, 0.0), "{left}");
    }
}

#[test]
fn a_wide_picture_beside_a_sign_is_cut_and_the_pair_still_fits() {
    let drawn = laid(
        &her(),
        &thought(200.0, 50.0, sign("question", 0, false, false)),
    );
    assert!(drawn[1].2.has_area());
    assert!(holds(paper(), drawn[1].1) && holds(paper(), drawn.last().expect("a sign").1));
}

#[test]
fn an_arrow_is_one_picture_turned_and_its_seat_as_wide_as_it_lies() {
    for (turns, size) in [(0, Vec2::new(18.0, 8.0)), (1, Vec2::new(8.0, 18.0))] {
        for sits_left in [false, true] {
            let thought = thought(52.0, 40.0, sign("slim", turns, sits_left, false));
            let drawn = laid(&her(), &thought);
            let (picture, mark) = (drawn[1].1, drawn[3].1);
            assert_eq!(mark.size, size);
            assert!(holds(paper(), picture) && holds(paper(), mark));
            // Lying, the seat is 18 and the picture's box 24; standing, the seat stays 14 and the box 28.
            assert!(
                near(picture.size.x(), if turns == 0 { 24.0 } else { 26.0 }),
                "{picture:?}"
            );
        }
    }
}

#[test]
fn a_move_is_laid_on_the_pictures_middle_and_takes_no_seat() {
    let alone = laid(&her(), &thought(20.0, 16.0, None));
    let drawn = laid(&her(), &thought(20.0, 16.0, sign("slim", 0, false, true)));
    assert_eq!(drawn[1].1, alone[1].1);
    let middle = |rect: Rect| rect.position + rect.size * 0.5;
    assert!(middle(drawn[3].1).distance_to(middle(drawn[1].1)) <= 0.5);
}

#[test]
fn it_leaves_by_fading_goes_dark_with_her_and_is_not_over_who_is_not_shown() {
    let mut faded = thought(20.0, 10.0, None);
    faded.strength = 0.25;
    let mut seen = her();
    assert!(laid(&seen, &faded).iter().all(|one| one.3.a == 0.25));
    faded.strength = -1.0;
    assert!(laid(&seen, &faded).iter().all(|one| one.3.a == 0.0));
    faded.strength = 1.0;
    seen.in_the_dark = 0.5;
    assert_eq!(
        laid(&seen, &faded)[0].3,
        Color {
            r: 0.5,
            g: 0.5,
            b: 0.5,
            a: 0.5
        }
    );
    seen.is_shown = false;
    assert!(laid(&seen, &faded).is_empty());
}

#[test]
fn between_two_steps_the_bubble_is_over_where_she_is_drawn() {
    let pictures = table();
    let mut her = her();
    (her.place_before, her.place) = (Vec2::new(0.0, 100.0), Vec2::new(10.0, 120.0));
    let thought = thought(20.0, 10.0, None);
    let mut list = DrawList::default();
    let over = ThoughtOverHer {
        her: &her,
        thought: &thought,
    };
    ThoughtLook::new(&pictures).draw(&over, 0.5, &pictures, &mut list);
    let Shape::Picture { on, .. } = list.drawn()[0].what else {
        panic!("the frame");
    };
    // The frame's lower edge has its middle 50 px over her, who is halfway, at (5, 110).
    let foot = on.position + Vec2::new(on.size.x() / 2.0, on.size.y());
    assert_eq!(foot, Vec2::new(5.0, 60.0));
    assert!(list.drawn().iter().all(|drawn| drawn.feet == 110.0));
}

#[test]
fn a_part_of_a_layer_that_does_not_begin_at_the_corner_is_taken_from_the_layers_own_px() {
    // A coat from 60 px in: what is kept of 200 px begins at 57.5, so the coat is taken from its own start.
    let mut thought = thought(200.0, 40.0, None);
    thought.layers = vec![("coat", Rect::new(60.0, 0.0, 100.0, 40.0), Color::WHITE)];
    let drawn = laid(&her(), &thought);
    assert_eq!(drawn.len(), 2);
    assert!(near(drawn[1].1.size.x(), 33.0), "{:?}", drawn[1].1);
    // 82.5 of the coat's 100 px are kept, from its first.
    let part = drawn[1].2;
    assert!(
        part.size.x() > 0.0 && near(part.position.x(), 0.0),
        "{part:?}"
    );
    assert!(near(part.size.x(), 82.5), "{part:?}");
}

#[test]
fn what_is_both_too_wide_and_too_tall_for_the_least_scale_is_laid_whole() {
    let drawn = laid(&her(), &thought(200.0, 60.0, None));
    let size = drawn[1].1.size;
    assert!(near(size.x(), 34.0) && near(size.y(), 10.2), "{size:?}");
}

#[test]
fn a_sign_lies_on_whole_px() {
    // A seat of 14 beside a box of 28 puts the sign's corner on a half px.
    let thought = thought(21.0, 20.0, sign("question", 0, false, false));
    let drawn = laid(&her(), &thought);
    let corner = drawn[3].1.position;
    assert_eq!(corner, corner.round());
}

#[test]
fn a_sign_turned_half_round_takes_the_seat_it_takes_unturned() {
    let seat = |turns| {
        let thought = thought(52.0, 40.0, sign("slim", turns, false, false));
        let drawn = laid(&her(), &thought);
        (drawn[1].1, drawn[3].1.size)
    };
    assert_eq!(seat(2), seat(0));
    assert_eq!(seat(3), seat(1));
}

#[test]
fn a_sign_the_table_has_not_leaves_the_picture_alone_on_the_paper() {
    let alone = laid(&her(), &thought(20.0, 10.0, None));
    let drawn = laid(&her(), &thought(20.0, 10.0, sign("gone", 0, false, false)));
    assert_eq!(drawn, alone);
}

#[test]
fn past_full_dark_it_is_gone_and_no_darker() {
    let mut seen = her();
    seen.in_the_dark = 1.5;
    let drawn = laid(&seen, &thought(20.0, 10.0, None));
    assert!(drawn.iter().all(|one| {
        one.3
            == Color::WHITE
                .faded_to(0.0)
                .lerp(Color::new(0.0, 0.0, 0.0).faded_to(0.0), 1.0)
    }));
}
