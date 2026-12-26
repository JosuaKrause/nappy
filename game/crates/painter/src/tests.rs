use super::{Glass, Painter, setup};
use base::{Color, Rect, Vec2};
use paint::card::{CardTexture, CardWork, QUAD_BYTES, READS};
use paint::{
    DrawList, Drawn, FakeLetters, FakePictures, Harbor, Layer, PictureId, PictureNow, Pictures,
    Region, Shape, SheetId, Shine, Turn,
};

/// A picture of 40 by 60 px of which the sheet has the 20 by 30 from (10, 20) on.
struct Trimmed;
impl Pictures for Trimmed {
    fn find(&self, _name: &str) -> Option<PictureId> {
        Some(PictureId(0))
    }
    fn region(&self, picture: PictureId) -> Region {
        Region {
            sheet: SheetId(0),
            rect: Rect::new(100.0, 200.0, 20.0, 30.0),
            at: Vec2::new(10.0, 20.0),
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
    let drawn = [
        plain.clone(),
        plain.clone().shining(Shine::InItsOwnColor),
        plain.clone().shining(Shine::Light),
        screen,
    ];
    let quads = quads(&work_of(PictureNow { light, ..now() }, &drawn)).split_off(1);
    let own = [1.0, 0.5, 1.0, 0.5];
    assert_eq!(quads[0].tint, [0.5, 0.25, 0.25, 0.5]);
    assert_eq!((quads[1].tint, quads[1].way), (own, 0));
    assert_eq!((quads[2].tint, quads[2].way), (own, 16));
    assert_eq!(quads[3].tint, own);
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
    assert_eq!(setup.programs.len(), 11);
    assert_eq!(setup.programs[super::DRAIN].name, "drain");
    assert_eq!(setup.programs[super::FIELD].name, "field");
    assert_eq!(setup.programs[super::MARK].name, "mark");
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
