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
    assert_eq!(numbers.len(), 56);
    assert_eq!(numbers[0], [1280.0, 0.1, 118.0, 230.0]);
    assert_eq!(numbers[1], [0.5, 2560.5, 0.0, 0.0], "nothing is known yet");
    for wave in &numbers[29..] {
        assert!((0.0..std::f32::consts::TAU).contains(&wave[0]));
    }
    assert_eq!(numbers[29][1], 2.747_647_8);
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

// The rules of the old suite `test_harbor_water.gd`, with its views and ways.

/// A view of the player's size whose lower edge is well past the wall's foot, and one a street further north.
const AT_THE_WALL: Rect = Rect::new(200.0, 766.0, 640.0, 360.0);
const NORTH_OF_IT: Rect = Rect::new(200.0, 300.0, 640.0, 360.0);

/// The parts of its picture that `program` is laid on in `work`, in that picture's px; none where it is not drawn.
fn parts(work: &CardWork, program: usize) -> Vec<Rect> {
    draws(work)
        .iter()
        .filter(|call| call.program == program)
        .flat_map(|call| {
            let CardTarget::Kept(on) = call.on else {
                panic!("the canvas is not the water's");
            };
            let kept = &KEPT[on];
            let picture = Rect::new(0.0, 0.0, f64::from(kept.width), f64::from(kept.height));
            call.quads.clone().map(move |quad| {
                let [left, top, wide, high] = laid(work, quad).map(f64::from);
                Rect::new(left, top, wide, high).intersection(picture)
            })
        })
        .collect()
}

/// Whether every column and row of the water that `view` shows lies in `on`, parts of the water's picture.
fn is_whole(on: &[Rect], view: Rect) -> bool {
    let deep = (view.end().y() - HARBOR.foot).min(Harbor::DEEP);
    if deep <= 0.0 {
        return true;
    }
    let (from, to) = (view.position.x().floor(), view.end().x().ceil());
    (from as i64..to as i64).all(|x| {
        let column = (x as f64).rem_euclid(Harbor::AROUND);
        on.iter().any(|part| {
            part.position.x() <= column
                && part.end().x() >= column + 1.0
                && part.end().y() >= Harbor::UP + deep
        })
    })
}

#[test]
fn no_water_is_missing_as_she_runs_however_slow_the_page() {
    let ways = [
        (AT_THE_WALL, Vec2::new(1.0, 0.0)),
        (AT_THE_WALL, Vec2::new(-1.0, 0.0)),
        (Rect::new(200.0, 560.0, 640.0, 360.0), Vec2::new(0.0, 1.0)),
    ];
    for pictures in [10, 12, 15, 22, 30, 60] {
        for (from, along) in ways {
            let mut water = Water::default();
            let (mut view, mut on) = (from, Vec::new());
            let (mut missing, mut all_at_once) = (0, 0);
            let frames = pictures * 2;
            for frame in 0..frames {
                // She stands, runs, and half way along a wall turns about.
                let turned = if along.y() == 0.0 && frame > frames / 2 {
                    -1.0
                } else {
                    1.0
                };
                if frame > 2 && view.end().y() < HARBOR.foot + 126.0 + along.x() * along.x() * 100.0
                {
                    // The game takes two ticks of a sixtieth a picture at the most.
                    let step = (1.0 / f64::from(pictures)).min(2.0 / 60.0);
                    view.position += along * (turned * base::tuning::RUN_SPEED * step);
                }
                let work = show(
                    &mut water,
                    view,
                    1.0 + f64::from(frame) / f64::from(pictures),
                );
                let picture = parts(&work, crate::PICTURE);
                if !picture.is_empty() {
                    on = picture;
                }
                all_at_once += i32::from(draws(&work).len() == FIRST.len() + SECOND.len());
                missing += i32::from(!is_whole(&on, view));
            }
            let what = format!("at {pictures} pictures a second, {from:?} going {along:?}");
            assert_eq!(missing, 0, "{what}");
            assert!(
                all_at_once <= 3,
                "{what}: {all_at_once} moments drawn whole"
            );
        }
    }
}

#[test]
fn a_view_that_jumps_while_the_clock_stands_has_its_water_at_once() {
    let mut water = Water::default();
    show(&mut water, AT_THE_WALL, 4.0);
    let away = Rect::at(
        AT_THE_WALL.position + Vec2::new(700.0, 40.0),
        AT_THE_WALL.size,
    );
    let work = show(&mut water, away, 4.0);
    assert_eq!(programs(&work), [FIRST, SECOND].concat());
    assert!(is_whole(&parts(&work, crate::PICTURE), away));
    assert!(programs(&show(&mut water, away, 4.0)).is_empty());
}

#[test]
fn north_of_the_wall_nothing_is_drawn_until_the_view_comes_to_the_water() {
    let mut water = Water::default();
    for tick in 0..12 {
        let work = show(&mut water, NORTH_OF_IT, 1.0 + f64::from(tick) * FRAME);
        assert!(programs(&work).is_empty());
    }
    let work = show(&mut water, AT_THE_WALL, 2.0);
    assert_eq!(programs(&work), [FIRST, SECOND].concat());
    assert!(programs(&show(&mut water, NORTH_OF_IT, 3.0)).is_empty());
}

#[test]
fn each_picture_is_drawn_twenty_times_a_second_and_no_frame_draws_more_than_half() {
    let mut water = Water::default();
    show(&mut water, AT_THE_WALL, 5.0);
    let mut drawn = Vec::new();
    for tick in 1..=60 {
        let work = show(&mut water, AT_THE_WALL, 5.0 + f64::from(tick) * FRAME);
        assert!(draws(&work).len() <= FIRST.len());
        drawn.extend(programs(&work));
    }
    for program in FIRST.into_iter().chain(SECOND) {
        let times = drawn.iter().filter(|one| **one == program).count();
        assert!((19..=20).contains(&times), "{program}: {times}");
    }
}

/// A phone draws 22 to 33 pictures a second with cars about, and there the water has to move and not jerk.
#[test]
fn the_water_moves_on_a_slow_page() {
    for pictures in [22, 33] {
        let mut water = Water::default();
        let moments = (0..pictures)
            .filter(|frame| {
                let seconds = 5.0 + f64::from(*frame) / f64::from(pictures);
                let work = show(&mut water, AT_THE_WALL, seconds);
                !parts(&work, crate::PICTURE).is_empty()
            })
            .count();
        assert!(moments >= 10, "{moments} moments at {pictures}");
    }
}

#[test]
fn the_water_is_drawn_little_wider_than_the_view_and_whole_for_one_wider_than_it() {
    let mut water = Water::default();
    let on = parts(&show(&mut water, AT_THE_WALL, 0.0), crate::PICTURE);
    assert_eq!(on.len(), 1);
    assert!(is_whole(&on, AT_THE_WALL));
    assert!(on[0].size.x() < Harbor::AROUND * 0.6);
    assert!(on[0].size.y() < Harbor::UP + Harbor::DEEP);
    let all = Rect::new(-5000.0, -5000.0, 10000.0, 10000.0);
    let on = parts(&show(&mut water, all, 1.0), crate::PICTURE);
    let whole = Rect::new(0.0, 0.0, Harbor::AROUND, HARBOR.foot + Harbor::DEEP);
    assert!(is_whole(&on, whole), "{on:?}");
}

#[test]
fn every_picture_is_drawn_up_to_its_end_and_on_from_its_start() {
    let mut water = Water::default();
    let over = Rect::new(Harbor::AROUND - 100.0, 766.0, 640.0, 360.0);
    let work = show(&mut water, over, 0.0);
    for call in draws(&work) {
        let CardTarget::Kept(on) = call.on else {
            panic!("the canvas is not the water's");
        };
        let width = f64::from(KEPT[on].width);
        let share = width / Harbor::AROUND;
        let both = parts(&work, call.program);
        assert_eq!(both.len(), 2, "{}", call.program);
        assert!(both.iter().any(|part| part.end().x() == width));
        assert!(
            both.iter()
                .any(|part| part.position.x() == 0.0 && part.end().x() >= 540.0 * share)
        );
    }
}

#[test]
fn a_whole_number_of_every_wave_lies_along_the_picture() {
    for [along, ..] in super::SHAPES {
        let times = along * Harbor::AROUND / std::f64::consts::TAU;
        assert!((times - times.round()).abs() < 1e-4, "{times}");
    }
}

#[test]
fn each_wave_swings_as_one_of_its_length_does_on_deep_water() {
    let gravity = |wave: usize| super::TURNS[wave] * super::TURNS[wave] / super::SHAPES[wave][2];
    for (wave, [along, out, both, _]) in super::SHAPES.into_iter().enumerate() {
        assert!(((along * along + out * out).sqrt() - both).abs() < 1e-8);
        assert!((gravity(wave) - gravity(0)).abs() < 1e-4, "wave {wave}");
    }
}

/// The heights and starts of `harbor_waves.gd` added up: all the waves stand on each other into one water.
#[test]
fn the_water_stands_as_high_as_the_old_games_and_starts_where_it_does() {
    let high: f64 = super::SHAPES.iter().map(|wave| wave[3]).sum();
    assert!((high - 7.878_292_663_6).abs() < 1e-9, "{high}");
    let starts: f64 = super::PHASES.iter().sum();
    assert!((starts - 88.954_547_032).abs() < 1e-9, "{starts}");
}

/// The shaders cannot ask Rust, so what both sides count by stands in each.
#[test]
fn the_waters_programs_count_as_the_painter_does() {
    let common = include_str!("../shaders/water_common.glsl");
    let says = |line: String| assert!(common.contains(&line), "{line}");
    let waves = super::SHAPES.len();
    says(format!("const float UP = {:?};", Harbor::UP));
    says(format!("const int WAVES = {waves};"));
    says("#define wave(i) numbers[2 + (i)]".to_owned());
    says(format!("#define phase(i) numbers[{} + (i)].x", 2 + waves));
    says(format!("#define turn(i) numbers[{} + (i)].y", 2 + waves));
    let reads = [
        ("waves", super::WAVES),
        ("foam", super::FOAM),
        ("picture", PICTURE),
        ("mark", MARK),
        ("noise", KEPT.len()),
    ];
    for (name, unit) in reads {
        says(format!("#define {name} read{unit}"));
    }
}

/// What a program reads and is not handed is nothing, so that only a picture would show it.
#[test]
fn every_program_of_the_water_is_handed_what_it_declares() {
    let setup = crate::setup();
    let work = show(&mut Water::default(), AT_THE_WALL, 1.0);
    for call in draws(&work) {
        let program = &setup.programs[call.program];
        let declared: Vec<&str> = program
            .fragment
            .lines()
            .filter_map(|line| line.strip_prefix("uniform "))
            .collect();
        let numbers = format!("vec4 numbers[{}];", call.numbers.len());
        assert!(declared.contains(&numbers.as_str()), "{}", program.name);
        let others = declared
            .iter()
            .filter(|line| **line != numbers && !line.starts_with("highp sampler2D "));
        assert_eq!(others.count(), 0, "{}: {declared:?}", program.name);
        for (unit, read) in call.reads.iter().enumerate() {
            // Every kept picture but the one drawn on, and the noise, are there to be read.
            if unit <= KEPT.len() && call.on != CardTarget::Kept(unit) {
                assert!(read.is_some(), "{}: read{unit}", program.name);
            }
        }
    }
}
