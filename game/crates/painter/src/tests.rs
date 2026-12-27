use super::pen::{CUT, LIGHT, TRIANGLE, Way};
use super::{Glass, Painter, setup};
use base::{Color, Rect, Vec2};
use paint::card::{CardTexture, CardWork, QUAD_BYTES, READS};
use paint::{
    DrawList, Drawn, FakeLetters, FakePictures, Harbor, HarborPicture, Layer, Letter, Letters,
    PictureId, PictureNow, Pictures, Region, Shape, SheetId, Shine, Turn,
};

/// A picture of 40 by 60 px of which the sheet has the 20 by 30 from (10, 20) on; [`LOPSIDED`] has them from (5, 20) on.
struct Trimmed;
impl Pictures for Trimmed {
    fn find(&self, _name: &str) -> Option<PictureId> {
        Some(PictureId(0))
    }
    fn region(&self, picture: PictureId) -> Region {
        Region {
            sheet: SheetId(0),
            rect: Rect::new(100.0, 200.0, 20.0, 30.0),
            at: Vec2::new(if picture == LOPSIDED { 5.0 } else { 10.0 }, 20.0),
            size: Vec2::new(40.0, 60.0),
            is_by_number: picture == NUMBERS,
        }
    }
    fn name(&self, _picture: PictureId) -> &str {
        "a"
    }
    fn of_the_ground(&self, _source: i64, _which: u32) -> Option<PictureId> {
        None
    }
}
const PLAIN: PictureId = PictureId(0);
const LOPSIDED: PictureId = PictureId(1);
const NUMBERS: PictureId = PictureId(2);

const VIEW: Rect = Rect::new(1000.0, 1000.0, 640.0, 360.0);
/// As large as the view, so that a px of the world is one of the canvas.
const GLASS: Glass = Glass {
    width: 640,
    height: 400,
    area: Rect::new(0.0, 40.0, 640.0, 360.0),
    is_turned: false,
};

#[derive(Debug, PartialEq)]
struct Seen {
    at: [f32; 2],
    right: [f32; 2],
    down: [f32; 2],
    part: [f32; 4],
    tint: [f32; 4],
    way: u8,
    row: u16,
}
fn quads(work: &CardWork) -> Vec<Seen> {
    let number = |bytes: &[u8], at: usize| f32::from_le_bytes(bytes.as_chunks::<4>().0[at]);
    work.quads
        .chunks(QUAD_BYTES as usize)
        .map(|quad| Seen {
            at: [0, 1].map(|at| number(quad, at)),
            right: [2, 3].map(|at| number(quad, at)),
            down: [4, 5].map(|at| number(quad, at)),
            part: [6, 7, 8, 9].map(|at| number(quad, at)),
            tint: [10, 11, 12, 13].map(|at| number(quad, at)),
            way: quad[57],
            row: u16::from_le_bytes([quad[58], quad[59]]),
        })
        .collect()
}
fn work_of(now: PictureNow, drawn: &[Drawn]) -> CardWork {
    let mut list = DrawList::default();
    list.begin(now);
    for one in drawn {
        list.add(one.clone());
    }
    let mut work = CardWork::default();
    let letters = FakeLetters(SheetId(9));
    Painter::default().paint(&list, &GLASS, &Trimmed, &letters, &mut work);
    work
}
fn now() -> PictureNow {
    PictureNow {
        view: VIEW,
        ..PictureNow::default()
    }
}
/// Without the first quad, which is the floor under everything.
fn seen(drawn: Drawn) -> Vec<Seen> {
    quads(&work_of(now(), &[drawn])).split_off(1)
}
fn picture(picture: PictureId, on: Rect, turn: Turn) -> Drawn {
    let what = Shape::Picture { picture, on, turn };
    Drawn::new(Layer::Entities, 0.0, what)
}
const ON: Rect = Rect::new(1100.0, 1100.0, 40.0, 60.0);

#[test]
fn where_nothing_is_drawn_the_old_games_color_is_seen() {
    let work = work_of(now(), &[]);
    let floor = &quads(&work)[0];
    assert_eq!(
        (floor.at, floor.right, floor.down),
        ([0.0, 40.0], [640.0, 40.0], [0.0, 400.0])
    );
    assert_eq!(floor.tint, [0.09, 0.09, 0.11, 1.0]);
    assert_eq!(work.calls.len(), 1);
}

#[test]
fn a_picture_is_laid_without_what_was_cut_away_round_it() {
    let quad = &seen(picture(PLAIN, ON, Turn::default()))[0];
    assert_eq!(
        (quad.at, quad.right, quad.down),
        ([110.0, 160.0], [130.0, 160.0], [110.0, 190.0])
    );
    assert_eq!(quad.part, [100.0, 200.0, 20.0, 30.0]);
    assert_eq!((quad.way, quad.row), (0, 0));
}

#[test]
fn a_mirrored_picture_is_its_own_about_its_middle() {
    let turn = Turn {
        angle: 0.0,
        is_mirrored: true,
    };
    let on = Rect::new(1100.0, 1100.0, 60.0, 60.0);
    let quad = &seen(picture(PLAIN, on, turn))[0];
    // Of 60 px across the sheet has the second and third quarter, from 15 to 45; both ways round.
    assert_eq!((quad.at, quad.right), ([115.0, 160.0], [145.0, 160.0]));
    assert_eq!(quad.part, [120.0, 200.0, -20.0, 30.0]);
}

#[test]
fn a_turned_picture_goes_clockwise_about_its_middle() {
    let turn = Turn {
        angle: std::f64::consts::FRAC_PI_2,
        is_mirrored: false,
    };
    let quad = &seen(picture(PLAIN, ON, turn))[0];
    // The middle is (120, 170) on the canvas; the sheet's part begins 10 left of it and 10 over it.
    let near = |[x, y]: [f32; 2], there: [f32; 2]| {
        assert!(
            (x - there[0]).abs() < 1e-3 && (y - there[1]).abs() < 1e-3,
            "{x} {y}"
        );
    };
    near(quad.at, [130.0, 160.0]);
    near(quad.right, [130.0, 180.0]);
    near(quad.down, [100.0, 160.0]);
}

#[test]
fn the_days_light_lies_on_all_but_what_shines_and_the_screen() {
    let tint = Color::with_alpha(1.0, 0.5, 1.0, 0.5);
    let light = Color::new(0.5, 0.5, 0.25);
    let plain = picture(PLAIN, ON, Turn::default()).tinted(tint);
    let screen = Drawn {
        layer: Layer::Screen,
        ..plain.clone()
    };
    let door = Shine::Doorway(Rect::new(1100.0, 1100.0, 40.0, 30.0));
    let numbers = picture(NUMBERS, ON, Turn::default()).tinted(tint);
    let water = Shape::Harbor {
        picture: HarborPicture::Water,
        part: Rect::new(0.0, 0.0, 32.0, 32.0),
        on: ON,
        is_upside_down: false,
    };
    let drawn = [
        plain.clone(),
        plain.clone().shining(Shine::InItsOwnColor),
        plain.clone().shining(Shine::Light),
        screen,
        plain.clone().shining(Shine::Halo(1)),
        numbers.shining(Shine::ByNumber(3)),
        plain.clone().shining(door),
        Drawn::new(Layer::Entities, 0.0, Shape::Filled(ON)).tinted(tint),
        Drawn::new(Layer::Ground, 0.0, water).tinted(tint),
    ];
    let quads = quads(&work_of(PictureNow { light, ..now() }, &drawn)).split_off(1);
    let (own, lit) = ([1.0, 0.5, 1.0, 0.5], [0.5, 0.25, 0.25, 0.5]);
    assert_eq!(quads[0].tint, lit);
    assert_eq!((quads[1].tint, quads[1].way), (own, 0));
    assert_eq!((quads[2].tint, quads[2].way), (own, 16));
    assert_eq!(quads[3].tint, own);
    assert_eq!((quads[4].tint, quads[4].way), (lit, 3), "a halo");
    let rest: Vec<[f32; 4]> = quads[5..].iter().map(|quad| quad.tint).collect();
    assert_eq!(
        rest, [lit; 5],
        "a coat, both halves in a door, a shape, water"
    );
}

#[test]
fn the_screens_furniture_lies_in_px_of_the_screen() {
    let on = Rect::new(640.0, 360.0, 64.0, 36.0);
    let quad = &seen(Drawn::new(Layer::Screen, 0.0, Shape::Filled(on)))[0];
    assert_eq!(
        (quad.at, quad.right, quad.down),
        ([320.0, 220.0], [352.0, 220.0], [320.0, 238.0])
    );
    assert_eq!(quad.way, 4);
}

#[test]
fn each_way_of_working_out_a_px_has_its_number() {
    let way = |picture_id, shine, is_smooth| {
        let mut drawn = picture(picture_id, ON, Turn::default()).shining(shine);
        drawn.is_smooth = is_smooth;
        let quads = seen(drawn);
        quads.first().map(|quad| (quad.way, quad.row))
    };
    assert_eq!(way(PLAIN, Shine::Plain, false), Some((0, 0)));
    assert_eq!(way(PLAIN, Shine::Plain, true), Some((1, 0)));
    assert_eq!(way(PLAIN, Shine::Light, true), Some((1 | 16, 0)));
    assert_eq!(way(NUMBERS, Shine::ByNumber(700), false), Some((2, 700)));
    assert_eq!(way(PLAIN, Shine::Halo(3), false), Some((3, 0)));
    assert_eq!(way(PLAIN, Shine::Halo(3), true), Some((6, 0)));
    for is_smooth in [false, true] {
        assert_eq!(
            way(NUMBERS, Shine::Halo(3), is_smooth),
            None,
            "a coat of numbers has no rim"
        );
    }
}

#[test]
fn out_of_a_door_only_what_the_wall_does_not_hide_is_drawn() {
    // The sheet's part lies from 1110 to 1130 across and from 1120 to 1150 down.
    let door = Rect::new(1115.0, 1125.0, 10.0, 15.0);
    let man = picture(PLAIN, ON, Turn::default()).shining(Shine::Doorway(door));
    let quads = seen(man);
    assert_eq!(quads.len(), 2);
    assert_eq!(
        (quads[0].at, quads[0].part),
        ([115.0, 165.0], [105.0, 205.0, 10.0, 15.0])
    );
    assert_eq!(
        (quads[1].at, quads[1].part),
        ([110.0, 180.0], [100.0, 220.0, 20.0, 10.0])
    );
    assert!(quads.iter().all(|quad| quad.way == 64));
}

/// Of the 20 by 20 px from (0, 10) on, the sheet has the lower right quarter.
#[test]
fn a_part_of_a_picture_is_laid_and_not_the_whole() {
    let part = Rect::new(0.0, 10.0, 20.0, 20.0);
    let what = Shape::Part {
        picture: PLAIN,
        part,
        on: Rect::new(1100.0, 1100.0, 40.0, 40.0),
    };
    let quad = &seen(Drawn::new(Layer::Entities, 0.0, what))[0];
    assert_eq!(
        (quad.at, quad.right, quad.down),
        ([120.0, 160.0], [140.0, 160.0], [120.0, 180.0])
    );
    assert_eq!(quad.part, [100.0, 200.0, 10.0, 10.0]);
    let slanted = Shape::Slanted {
        picture: PLAIN,
        part,
        at: Vec2::new(1000.0, 1000.0),
        right: Vec2::new(40.0, 8.0),
        down: Vec2::new(0.0, 40.0),
    };
    let quad = &seen(Drawn::new(Layer::Entities, 0.0, slanted))[0];
    assert_eq!(
        (quad.at, quad.right, quad.down),
        ([20.0, 64.0], [40.0, 68.0], [20.0, 84.0])
    );
    assert_eq!(quad.part, [100.0, 200.0, 10.0, 10.0]);
}

const MIRRORED: Turn = Turn {
    angle: 0.0,
    is_mirrored: true,
};

/// The sheet has more of the right half of [`LOPSIDED`] than of the left, so mirrored it lies further right.
#[test]
fn a_mirrored_picture_in_a_doorway_shows_the_columns_that_lie_there_mirrored() {
    let door = Shine::Doorway(Rect::new(1117.0, 1125.0, 10.0, 15.0));
    let quads = seen(picture(LOPSIDED, ON, MIRRORED).shining(door));
    assert_eq!(
        (quads[0].at, quads[0].part),
        ([117.0, 165.0], [118.0, 205.0, -10.0, 15.0])
    );
    assert_eq!(
        (quads[1].at, quads[1].part),
        ([115.0, 180.0], [120.0, 220.0, -20.0, 10.0])
    );
}

#[test]
fn a_picture_both_turned_and_mirrored_is_both() {
    let plain = &seen(picture(LOPSIDED, ON, MIRRORED))[0];
    assert_eq!(
        (plain.at, plain.right),
        ([115.0, 160.0], [135.0, 160.0]),
        "about the middle"
    );
    let turn = Turn {
        angle: std::f64::consts::PI,
        ..MIRRORED
    };
    let quad = &seen(picture(LOPSIDED, ON, turn))[0];
    // Half round the middle (120, 170): what lay upper left lies lower right.
    for ([x, y], [to_x, to_y]) in [
        (quad.at, [125.0, 180.0]),
        (quad.right, [105.0, 180.0]),
        (quad.down, [125.0, 150.0]),
    ] {
        assert!(
            (x - to_x).abs() < 1e-3 && (y - to_y).abs() < 1e-3,
            "{x} {y}"
        );
    }
    assert_eq!(quad.part, [120.0, 200.0, -20.0, 30.0]);
}

#[test]
fn a_picture_wider_than_high_repeats_across_by_its_width_and_down_by_its_height() {
    let pictures = FakePictures(vec![("ground".to_owned(), Vec2::new(32.0, 16.0))]);
    let mut list = DrawList::default();
    list.begin(now());
    let what = Shape::Tiled {
        picture: PLAIN,
        on: Rect::new(1000.0, 1000.0, 40.0, 40.0),
        anchor: Vec2::new(1000.0, 1010.0),
    };
    list.add(Drawn::new(Layer::Ground, 0.0, what));
    let mut work = CardWork::default();
    let letters = FakeLetters(SheetId(9));
    Painter::default().paint(&list, &GLASS, &pictures, &letters, &mut work);
    let laid: Vec<([f32; 2], [f32; 4])> = quads(&work)[1..]
        .iter()
        .map(|quad| (quad.at, quad.part))
        .collect();
    assert_eq!(
        laid,
        [
            ([0.0, 40.0], [0.0, 6.0, 32.0, 10.0]),
            ([32.0, 40.0], [0.0, 6.0, 8.0, 10.0]),
            ([0.0, 50.0], [0.0, 0.0, 32.0, 16.0]),
            ([32.0, 50.0], [0.0, 0.0, 8.0, 16.0]),
            ([0.0, 66.0], [0.0, 0.0, 32.0, 14.0]),
            ([32.0, 66.0], [0.0, 0.0, 8.0, 14.0]),
        ]
    );
}

#[test]
fn a_picture_that_repeats_is_cut_at_its_anchor() {
    let pictures = FakePictures(vec![("ground".to_owned(), Vec2::new(32.0, 32.0))]);
    let mut list = DrawList::default();
    list.begin(now());
    let what = Shape::Tiled {
        picture: PLAIN,
        on: Rect::new(1000.0, 1000.0, 40.0, 32.0),
        anchor: Vec2::new(1010.0, 1000.0),
    };
    list.add(Drawn::new(Layer::Ground, 0.0, what));
    let mut work = CardWork::default();
    let letters = FakeLetters(SheetId(9));
    Painter::default().paint(&list, &GLASS, &pictures, &letters, &mut work);
    let laid: Vec<(f32, f32, f32)> = quads(&work)[1..]
        .iter()
        .map(|quad| (quad.at[0], quad.part[0], quad.part[2]))
        .collect();
    assert_eq!(laid, [(0.0, 22.0, 10.0), (10.0, 0.0, 30.0)]);
}

#[test]
fn a_slanted_picture_keeps_its_place_on_the_slant() {
    let what = Shape::Slanted {
        picture: PLAIN,
        part: Rect::new(0.0, 0.0, 40.0, 60.0),
        at: Vec2::new(1000.0, 1000.0),
        right: Vec2::new(40.0, 8.0),
        down: Vec2::new(0.0, 60.0),
    };
    let quad = &seen(Drawn::new(Layer::Entities, 0.0, what))[0];
    assert_eq!(
        (quad.at, quad.right, quad.down),
        ([10.0, 62.0], [30.0, 66.0], [10.0, 92.0])
    );
}

#[test]
fn every_outline_of_a_line_of_text_lies_under_its_letters() {
    let what = Shape::Text {
        words: "ab".to_owned(),
        at: Vec2::new(1000.0, 1100.0),
        size: 20.0,
        outline: Some((2.0, Color::BLACK)),
    };
    let tint = Color::with_alpha(1.0, 1.0, 0.0, 0.5);
    let quads = seen(Drawn::new(Layer::Entities, 0.0, what).tinted(tint));
    let laid: Vec<([f32; 2], [f32; 4])> = quads.iter().map(|quad| (quad.at, quad.tint)).collect();
    let (dark, yellow) = ([0.0, 0.0, 0.0, 0.5], [1.0, 1.0, 0.0, 0.5]);
    assert_eq!(
        laid,
        [
            ([-2.0, 118.0], dark),
            ([8.0, 118.0], dark),
            ([0.0, 120.0], yellow),
            ([10.0, 120.0], yellow)
        ]
    );
}

/// The fake's letters, but a space with nothing to show and no `?` at all.
struct SomeLetters;

impl Letters for SomeLetters {
    fn letter(&self, letter: char, size: f64, outline: Option<f64>) -> Option<Letter> {
        let mut found = FakeLetters(SheetId(9)).letter(letter, size, outline)?;
        if letter == ' ' {
            found.from = Rect::default();
        }
        (letter != '?').then_some(found)
    }
}

#[test]
fn a_space_lays_nothing_and_a_letter_the_sheet_has_not_is_left_out_of_its_line() {
    let what = Shape::Text {
        words: "a ?b".to_owned(),
        at: Vec2::new(1000.0, 1100.0),
        size: 20.0,
        outline: None,
    };
    let mut list = DrawList::default();
    list.begin(now());
    list.add(Drawn::new(Layer::Entities, 0.0, what));
    let mut work = CardWork::default();
    Painter::default().paint(&list, &GLASS, &Trimmed, &SomeLetters, &mut work);
    let across: Vec<f32> = quads(&work)[1..].iter().map(|quad| quad.at[0]).collect();
    assert_eq!(across, [0.0, 20.0]);
}

#[test]
fn letters_and_their_outline_take_the_days_light_and_are_read_by_their_edge() {
    let what = Shape::Text {
        words: "a".to_owned(),
        at: Vec2::new(1000.0, 1100.0),
        size: 20.0,
        outline: Some((2.0, Color::WHITE)),
    };
    let tint = Color::with_alpha(1.0, 1.0, 0.0, 0.5);
    let light = Color::new(0.5, 0.5, 0.25);
    let line = Drawn::new(Layer::Entities, 0.0, what).tinted(tint);
    let work = work_of(PictureNow { light, ..now() }, &[line]);
    let reads = work.calls.iter().flat_map(|call| call.reads);
    assert!(
        reads
            .flatten()
            .any(|read| read == CardTexture::Sheet(SheetId(9))),
        "off the letters' own sheet"
    );
    let quads = quads(&work).split_off(1);
    let laid: Vec<([f32; 4], u8)> = quads.iter().map(|quad| (quad.tint, quad.way)).collect();
    assert_eq!(
        laid,
        [([0.5, 0.5, 0.25, 0.5], 7), ([0.5, 0.5, 0.0, 0.5], 7)]
    );
}

#[test]
fn the_drain_takes_what_is_drawn_before_it_and_nothing_after() {
    let drain = Drawn::new(Layer::Overhead, 0.0, Shape::Filled(VIEW)).shining(Shine::LossDrain {
        drained: 0.5,
        rim: 0.25,
        clear: 0.75,
    });
    let man = picture(PLAIN, ON, Turn::default());
    let work = work_of(now(), &[man.clone(), drain, man]);
    let [before, gray, after] = &work.calls[..] else {
        panic!("{:?}", work.calls);
    };
    assert_eq!(
        (
            before.quads.clone(),
            gray.quads.clone(),
            after.quads.clone()
        ),
        (0..2, 2..3, 3..4)
    );
    assert_eq!(gray.reads[0], Some(CardTexture::Copied));
    assert!(before.is_laid_over && !gray.is_laid_over);
    // The place from the canvas's foot, which the game's part stands on here.
    assert_eq!(
        work.numbers[gray.numbers.clone()],
        [[0.5, 0.25, 0.75, 0.0], [0.0, 0.0, 640.0, 360.0]]
    );
}

#[test]
fn the_harbor_is_worked_out_while_it_is_on_the_list_and_anew_when_the_surface_was_lost() {
    let harbor = Harbor { foot: 1100.0 };
    let letters = FakeLetters(SheetId(9));
    let mut painter = Painter::default();
    painter.enter(Some(harbor));
    let mut work = CardWork::default();
    let mut calls = |painter: &mut Painter, has_water: bool| {
        let mut list = DrawList::default();
        list.begin(now());
        if has_water {
            harbor.lay_on_the_wall(Rect::new(1000.0, 1068.0, 32.0, 32.0), &mut list);
            harbor.lay_water(Rect::new(1000.0, 1100.0, 32.0, 32.0), &mut list);
            harbor.lay_water(Rect::new(1000.0, 1300.0, 32.0, 32.0), &mut list);
        }
        painter.paint(&list, &GLASS, &Trimmed, &letters, &mut work);
        work.calls.len()
    };
    assert_eq!(calls(&mut painter, false), 1);
    assert_eq!(calls(&mut painter, true), 7);
    assert_eq!(calls(&mut painter, true), 1, "the clock stands");
    assert_eq!(calls(&mut painter, false), 1);
    assert_eq!(
        calls(&mut painter, true),
        7,
        "it was left, and is drawn anew"
    );
    painter.lost_the_surface();
    assert_eq!(calls(&mut painter, true), 7);
    painter.enter(None);
    assert_eq!(calls(&mut painter, true), 1);
    let laid = quads(&work).split_off(1);
    let parts: Vec<([f32; 4], u8)> = laid.iter().map(|quad| (quad.part, quad.way)).collect();
    assert_eq!(
        parts,
        [
            ([1000.0, 230.0, 32.0, 28.0], 5),
            ([1000.0, 0.0, 32.0, 28.0], 5),
            ([1000.0, 28.0, 32.0, 32.0], 5 | 64),
            ([1000.0, 228.0, 32.0, -32.0], 5 | 64),
        ]
    );
}

#[test]
fn every_program_reads_what_it_is_handed() {
    let setup = setup();
    assert_eq!(setup.programs.len(), 12);
    assert_eq!(setup.programs[super::DRAIN].name, "drain");
    assert_eq!(setup.programs[super::FIELD].name, "field");
    assert_eq!(setup.programs[super::MARK].name, "mark");
    assert_eq!(setup.programs[super::FADED].name, "faded");
    for program in &setup.programs {
        assert!(program.vertex.starts_with("#version 300 es\n"));
        assert!(
            program.fragment.starts_with("#version 300 es\n"),
            "{}",
            program.name
        );
    }
    let last = format!("read{}", READS - 1);
    assert!(setup.programs[1].fragment.contains(&last));
}

/// A letter of the fake is 8 px of its sheet wide with a reach of 4, laid 10 px of the text wide. On a canvas of twice the
/// screen's size that is 2.5 px a px of the sheet, and an outline of 2 px is 4 of the canvas.
#[test]
fn a_letters_edge_is_as_sharp_as_the_canvas_can_show() {
    let what = |outline| Shape::Text {
        words: "a".to_owned(),
        at: Vec2::new(10.0, 40.0),
        size: 20.0,
        outline,
    };
    let edge = |glass: &Glass, outline: Option<(f64, Color)>| {
        let mut list = DrawList::default();
        list.begin(now());
        list.add(Drawn::new(Layer::Screen, 0.0, what(outline)));
        let mut work = CardWork::default();
        let pictures = FakePictures::default();
        let letters = FakeLetters(SheetId(9));
        Painter::default().paint(&list, glass, &pictures, &letters, &mut work);
        let row = &work.quads[work.quads.len() - 2..];
        let first = &work.quads[work.quads.len() - 2 * 60 + 58..][..2];
        ([row[0], row[1]], [first[0], first[1]])
    };
    let straight = Glass {
        width: 2560,
        height: 1440,
        area: Rect::new(0.0, 0.0, 2560.0, 1440.0),
        is_turned: false,
    };
    let turned = Glass {
        width: 1440,
        height: 2560,
        area: Rect::new(0.0, 0.0, 1440.0, 2560.0),
        is_turned: true,
    };
    let outline = Some((2.0, Color::BLACK));
    for glass in [straight, turned] {
        assert_eq!(edge(&glass, outline).0, [20, 0]);
        // The outline's quad is grown by what the outline takes: 14 px of the text for the same 8 of the fake's sheet.
        assert_eq!(edge(&glass, outline).1, [28, 64]);
    }
}

/// The shaders cannot ask `pen.rs`, so its numbers stand in each, and in nothing that draws without a card.
#[test]
fn the_shaders_know_the_pens_numbers_by_the_same_names() {
    let pictures = &setup().programs[super::PICTURES];
    let ways = [
        (Way::ByThePx, "BY_THE_PX"),
        (Way::Smooth, "SMOOTH"),
        (Way::ByNumber, "BY_NUMBER"),
        (Way::Outline, "OUTLINE"),
        (Way::Flat, "FLAT"),
        (Way::Water, "WATER"),
        (Way::SmoothOutline, "SMOOTH_OUTLINE"),
        (Way::Letter, "LETTER"),
    ];
    let ways = ways.map(|(way, name)| format!("{name} = {}u", way as u8));
    let says = |text: &str, line: String| assert!(text.contains(&line), "{line}");
    says(
        &pictures.fragment,
        format!("const uint {};", ways.join(", ")),
    );
    says(&pictures.fragment, format!("const uint LIGHT = {LIGHT}u;"));
    says(&pictures.fragment, format!("const uint CUT = {CUT}u;"));
    says(&pictures.vertex, format!("const uint CUT = {CUT}u;"));
    says(
        &pictures.vertex,
        format!("const uint TRIANGLE = {TRIANGLE}u;"),
    );
    // The two bytes of a row of colors, the low one first (`pen::write`).
    says(
        &pictures.fragment,
        "int row = int(way.z) + int(way.w) * 256;".to_owned(),
    );
}

/// A browser under Windows answered `sign()` of the canvas's negative height with 1, which put the whole picture below the
/// canvas. No test draws with that card, so the word is kept out.
#[test]
fn no_program_lays_its_quads_by_sign() {
    for program in setup().programs {
        let mut code = program
            .vertex
            .lines()
            .filter(|line| !line.trim_start().starts_with("//"));
        assert!(!code.any(|line| line.contains("sign(")), "{}", program.name);
    }
}

/// A window of another shape than the game's leaves black beside it, and what stands at the picture's edge reaches into that:
/// the card is told where to cut.
#[test]
fn what_reaches_past_the_games_part_of_the_canvas_is_cut_to_it() {
    let past = Rect::new(1620.0, 1330.0, 40.0, 60.0);
    let work = work_of(now(), &[picture(PLAIN, past, Turn::default())]);
    let over = &quads(&work)[1];
    assert!(over.at[1] < 400.0 && over.down[1] > 400.0, "{over:?}");
    assert_eq!(work.area, [0, 40, 640, 360]);
    let upright = Glass {
        width: 400,
        height: 900,
        area: Rect::new(5.0, 100.0, 390.0, 693.0),
        is_turned: true,
    };
    let mut list = DrawList::default();
    list.begin(now());
    let mut work = CardWork::default();
    let letters = FakeLetters(SheetId(9));
    Painter::default().paint(&list, &upright, &Trimmed, &letters, &mut work);
    assert_eq!(work.area, [5, 100, 390, 693]);
}

/// A faded picture of `LOPSIDED`, whose sheet holds its px from (5, 20) on, laid into 40 by 60 px of the world.
fn faded(corners: &[(f64, f64, f32)]) -> Drawn {
    let what = Shape::Faded {
        picture: LOPSIDED,
        whole: Rect::new(1000.0, 1000.0, 40.0, 60.0),
        corners: corners
            .iter()
            .map(|&(x, y, share)| (Vec2::new(x, y), share))
            .collect(),
    };
    Drawn::new(Layer::Entities, 0.0, what)
}

#[test]
fn a_faded_outline_is_cut_into_triangles_that_carry_each_corners_px_and_share() {
    let shape = faded(&[
        (1010.0, 1030.0, 0.0),
        (1020.0, 1030.0, 0.5),
        (1020.0, 1045.0, 1.0),
        (1010.0, 1045.0, 0.25),
    ]);
    let mut dimmed = now();
    dimmed.light = Color::new(0.5, 0.75, 1.0);
    let work = work_of(dimmed, &[shape.tinted(Color::WHITE.faded_to(0.5))]);
    let laid = quads(&work).split_off(1);
    assert_eq!(laid.len(), 2, "four corners are two triangles");
    let call = work.calls.last().expect("a call");
    assert_eq!(
        (call.program, call.quads.clone(), call.reads[0]),
        (super::FADED, 1..3, Some(CardTexture::Sheet(SheetId(0))))
    );
    assert_eq!(work.numbers[call.numbers.clone()], [[0.5, 0.75, 1.0, 1.0]]);
    // The sheet's px of (1010, 1030) is the picture's (10, 30), the sheet holding (5, 20) at (100, 200).
    let px = |x: f32, y: f32| [100.0 + x - 5.0, 200.0 + y - 20.0];
    let mut corners: Vec<([f32; 2], [f32; 2], u32)> = Vec::new();
    for (at, quad) in laid
        .iter()
        .zip(work.quads.chunks(QUAD_BYTES as usize).skip(1))
    {
        let third = u16::from_le_bytes([quad[58], quad[59]]);
        let shares = [at.tint[2], at.tint[3], f32::from(third) / 65535.0];
        let places = [at.at, at.right, at.down];
        let pxs = [
            [at.part[0], at.part[1]],
            [at.part[2], at.part[3]],
            [at.tint[0], at.tint[1]],
        ];
        for ((place, px), share) in places.into_iter().zip(pxs).zip(shares) {
            corners.push((place, px, (share * 1000.0).round() as u32));
        }
        assert_eq!(at.way, Way::ByThePx as u8);
    }
    corners.sort_by(|a, b| a.partial_cmp(b).expect("numbers"));
    corners.dedup();
    // A share is halved with the tint's own, and the places are the canvas's, 40 px down.
    assert_eq!(
        corners,
        [
            ([10.0, 70.0], px(10.0, 30.0), 0),
            ([10.0, 85.0], px(10.0, 45.0), 125),
            ([20.0, 70.0], px(20.0, 30.0), 250),
            ([20.0, 85.0], px(20.0, 45.0), 500),
        ]
    );
}

/// What lies past the picture, at its own edge or past what the sheet holds, is half a px inside it.
#[test]
fn a_faded_corner_reads_no_px_past_the_pictures_edge() {
    let shape = faded(&[
        (1000.0, 1000.0, 1.0),
        (1040.0, 1000.0, 1.0),
        (1040.0, 1060.0, 1.0),
    ]);
    let work = work_of(now(), &[shape]);
    let quad = &quads(&work)[1];
    let mut pxs = [
        [quad.part[0], quad.part[1]],
        [quad.part[2], quad.part[3]],
        [quad.tint[0], quad.tint[1]],
    ];
    pxs.sort_by(|a, b| a.partial_cmp(b).expect("numbers"));
    // The sheet holds the picture's (5, 20) to (25, 50) at (100, 200).
    assert_eq!(pxs, [[100.5, 200.5], [119.5, 200.5], [119.5, 229.5]]);
}

#[test]
fn faded_pieces_of_one_sheet_are_one_call_and_end_at_anything_else() {
    let triangle = faded(&[
        (1000.0, 1000.0, 1.0),
        (1040.0, 1000.0, 1.0),
        (1040.0, 1060.0, 0.0),
    ]);
    let between = picture(
        PLAIN,
        Rect::new(1000.0, 1000.0, 40.0, 60.0),
        Turn::default(),
    );
    let work = work_of(
        now(),
        &[triangle.clone(), triangle.clone(), between, triangle],
    );
    let programs: Vec<usize> = work.calls.iter().map(|call| call.program).collect();
    assert_eq!(programs, [0, super::FADED, 0, super::FADED]);
    assert_eq!(work.calls[1].quads.len(), 2);
    assert_eq!(work.numbers.len(), 2);
    // What is faded is seen through, as every picture is: laid solid, smoke would be a dark box over the roof.
    assert!(work.calls.iter().all(|call| call.is_laid_over));
}

#[test]
fn a_faded_picture_in_a_halo_is_drawn_as_its_rim() {
    let triangle = faded(&[
        (1000.0, 1000.0, 1.0),
        (1040.0, 1000.0, 1.0),
        (1040.0, 1060.0, 0.0),
    ]);
    let work = work_of(now(), &[triangle.shining(Shine::Halo(1))]);
    assert_eq!(quads(&work)[1].way, Way::Outline as u8);
}
