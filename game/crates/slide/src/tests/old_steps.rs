//! Single steps among made-up things, each with the old game's answer by its digits, asked of its engine: every one is a
//! place where one rule of the solver or of the walk along what she meets decides where she ends.
//!
//! Two hang on the order in which several things are gone through, [`into_two_things_at_once`] and
//! [`among_a_pole_a_box_and_a_row_she_ends_on_the_old_games_digit`]: their digits are the old game's in one order of the
//! things, and they hold the order the port goes through its list in as well.

use super::*;
use base::GroundShape;
use facts::EventId;

/// The stroller, before her `way`.
fn pram(way: Vec2) -> Option<Vec2> {
    Some(way.normalized() * PLAYER_BODY_RADIUS)
}

fn bits(x: u32, y: u32) -> Vec2 {
    Vec2 {
        x: f32::from_bits(x),
        y: f32::from_bits(y),
    }
}

/// The things, each told apart by its place in the list.
fn among(things: &[(Vec2, Vec2, SolidShape)]) -> SolidNearHer {
    let thing = |(seat, (at, axis, shape)): (usize, &(Vec2, Vec2, SolidShape))| {
        let of = SolidOf::Event(EventId {
            seat: seat as u32,
            filling: 1,
        });
        Solid {
            at: *at,
            axis: *axis,
            shape: shape.clone(),
            of,
        }
    };
    things.iter().enumerate().map(thing).collect()
}

fn alone(at: Vec2, shape: SolidShape) -> SolidNearHer {
    among(&[(at, EAST, shape)])
}

/// Which of the things she touched, by their places in the list, each once.
fn touched(slid: &Slid) -> Vec<u32> {
    let mut seats = Vec::new();
    for of in whose(slid) {
        let SolidOf::Event(id) = of else {
            panic!("{of:?} is not of this list");
        };
        if !seats.contains(&id.seat) {
            seats.push(id.seat);
        }
    }
    seats
}

/// A step of her own where she goes along a wall from `degrees` on.
fn step(
    from: Vec2,
    stroller: Option<Vec2>,
    by: Vec2,
    degrees: f64,
    solid: &SolidNearHer,
    to: (u32, u32),
    met: &[u32],
) {
    let along_from = degrees * std::f64::consts::PI / 180.0;
    let slid = BodySlide.slide(from, stroller, by, solid, along_from);
    assert_eq!(slid.to, bits(to.0, to.1), "{:?}", slid.to);
    assert_eq!(touched(&slid), met);
}

fn shove(
    from: Vec2,
    stroller: Option<Vec2>,
    by: Vec2,
    solid: &SolidNearHer,
    to: (u32, u32),
    met: &[u32],
) {
    let slid = BodySlide.push(from, stroller, by, solid);
    assert_eq!(slid.to, bits(to.0, to.1), "{:?}", slid.to);
    assert_eq!(touched(&slid), met);
}

fn rectangle(x: f64, y: f64) -> SolidShape {
    SolidShape::Rectangle(Vec2::new(x, y))
}

fn outline(corners: &[(f64, f64)]) -> SolidShape {
    SolidShape::Outline(corners.iter().map(|&(x, y)| Vec2::new(x, y)).collect())
}

/// Three slides and more in one step, the stroller beside her: the thing is told once.
#[test]
fn round_the_point_of_a_roof_shaped_thing() {
    let roof = outline(&[(-10.0, 30.0), (0.0, -30.0), (10.0, 30.0)]);
    step(
        bits(0x447c_a99a, 0x43eb_0ccd),
        pram(Vec2::new(-1.0, 0.0)),
        Vec2::new(16.0, -4.0),
        5.0,
        &alone(Vec2::new(1000.0, 500.0), roof),
        (0x447c_f1d5, 0x43e7_280a),
        &[0],
    );
}

#[test]
fn along_the_long_side_of_a_slanted_pole() {
    let pole = SolidShape::Ground(GroundShape::segment(30.0, 8.0));
    let at = Vec2::new(-6000.0, -5000.0);
    step(
        Vec2::new(-5986.0, -4963.5),
        None,
        Vec2::new(-4.0, -16.0),
        5.0,
        &among(&[(at, Vec2::new(0.6, -0.8), pole)]),
        (0xc5bb_2099, 0xc59b_98e6),
        &[0],
    );
}

#[test]
fn onto_the_corner_of_a_turned_diamond() {
    let diamond = outline(&[(-10.0, 0.0), (0.0, -6.0), (10.0, 0.0), (0.0, 6.0)]);
    let at = Vec2::new(-6000.0, -5000.0);
    step(
        Vec2::new(-5995.75, -5010.75),
        pram(Vec2::new(-0.25, -1.0)),
        Vec2::new(16.0, -16.0),
        15.0,
        &among(&[(at, Vec2::new(0.8, 0.6), diamond)]),
        (0xc5ba_db52, 0xc59c_c99f),
        &[0],
    );
}

#[test]
fn onto_the_corner_of_a_box_and_off_it() {
    let lot = SolidShape::Ground(GroundShape::rect(Vec2::new(10.0, 6.0)));
    step(
        Vec2::new(976.75, 477.75),
        pram(Vec2::new(1.0, -0.25)),
        Vec2::new(0.0, 60.0),
        0.0,
        &alone(Vec2::new(1000.0, 500.0), lot),
        (0x4474_2ce3, 0x43f4_b0b3),
        &[0],
    );
}

#[test]
fn into_two_things_at_once() {
    let slab = outline(&[(-25.0, -6.0), (25.0, -6.0), (25.0, 6.0), (-25.0, 6.0)]);
    let things = among(&[
        (Vec2::ZERO, EAST, SolidShape::Capsule(4.0, 14.0)),
        (Vec2::new(13.0, 43.0), Vec2::new(0.6, -0.8), slab),
    ]);
    step(
        bits(0xc262_cccd, 0x42a7_3333),
        None,
        Vec2::new(60.0, -60.0),
        0.0,
        &things,
        (0xbf4a_6258, 0x41e0_6bd2),
        &[0, 1],
    );
}

#[test]
fn into_two_walls_that_cross() {
    let at = Vec2::new(-6000.0, -5000.0);
    let things = among(&[
        (at, EAST, rectangle(60.0, 20.0)),
        (Vec2::new(-6009.0, -4977.0), EAST, rectangle(4.0, 60.0)),
    ]);
    step(
        Vec2::new(-6003.0, -5022.0),
        None,
        Vec2::new(8.0, 8.0),
        0.0,
        &things,
        (0xc5bb_43e9, 0xc59d_4417),
        &[0],
    );
}

/// How deep she is in a thing is held against how deep she may rest in it, to the engine's own smallest difference.
#[test]
fn among_a_pole_a_box_and_a_row_she_ends_on_the_old_games_digit() {
    let row = SolidShape::Ground(GroundShape::segment(12.0, 14.0));
    let things = among(&[
        (
            Vec2::ZERO,
            Vec2::new(0.6, -0.8),
            SolidShape::Capsule(4.0, 6.0),
        ),
        (Vec2::new(-40.0, -44.0), EAST, rectangle(10.0, 4.0)),
        (Vec2::new(-13.0, -22.0), EAST, row),
    ]);
    step(
        Vec2::new(-19.75, -7.25),
        pram(Vec2::new(1.0, -0.25)),
        Vec2::new(8.0, -8.0),
        15.0,
        &things,
        (0xc1da_c8cf, 0x405e_2ce8),
        &[2],
    );
}

#[test]
fn a_near_touch_at_a_slant_on_the_side_of_a_box() {
    step(
        Vec2::new(1033.0, 535.0),
        None,
        Vec2::new(1.0, -1.0),
        0.0,
        &alone(Vec2::new(1000.0, 500.0), rectangle(60.0, 20.0)),
        (0x4481_4001, 0x4405_843d),
        &[0],
    );
}

/// In the very middle of a round thing no way leads from it to her: the engine asks along the way down the screen instead,
/// and she comes out up it.
#[test]
fn from_the_very_middle_of_a_post_she_comes_out_up_the_screen() {
    let at = Vec2::new(-6000.0, -5000.0);
    step(
        at,
        None,
        EAST,
        5.0,
        &alone(at, SolidShape::Disc(1.0)),
        (0xc5bb_8000, 0xc59c_a8fa),
        &[0],
    );
}

#[test]
fn standing_still_in_a_thing_she_is_moved_out_and_has_touched_it() {
    step(
        Vec2::new(-19.0, 14.0),
        pram(Vec2::new(1.0, -0.25)),
        Vec2::ZERO,
        15.0,
        &alone(Vec2::ZERO, SolidShape::Disc(4.0)),
        (0xc198_87ec, 0x4162_1411),
        &[0],
    );
}

#[test]
fn deep_in_a_pole_she_comes_out_the_shortest_way() {
    step(
        Vec2::new(-12.0, 0.0),
        None,
        Vec2::ZERO,
        5.0,
        &alone(Vec2::ZERO, SolidShape::Capsule(60.0, 9.3)),
        (0xc13f_fffd, 0x41a2_c592),
        &[0],
    );
}

/// A hair inside her margin, less than she would be moved out of: still a touch.
#[test]
fn standing_a_hair_off_a_wall_she_has_touched_it() {
    step(
        Vec2::new(0.0, 14.078),
        None,
        Vec2::ZERO,
        15.0,
        &alone(Vec2::new(0.0, -50.0), rectangle(400.0, 50.0)),
        (0x0000_0000, 0x4161_3f7d),
        &[0],
    );
}

#[test]
fn a_box_is_met_at_its_corner() {
    step(
        Vec2::new(-6070.0, -5064.25),
        None,
        Vec2::ZERO,
        15.0,
        &alone(Vec2::new(-6000.0, -5000.0), rectangle(60.0, 60.0)),
        (0xc5bd_c493, 0xc59e_4abe),
        &[0],
    );
}

#[test]
fn an_outline_is_met_at_its_corner() {
    let slab = outline(&[(-40.0, -30.0), (40.0, -30.0), (40.0, 30.0), (-40.0, 30.0)]);
    step(
        Vec2::new(965.25, 459.75),
        None,
        Vec2::new(0.0625, -0.0625),
        15.0,
        &alone(Vec2::new(1000.0, 500.0), slab),
        (0x4471_5000, 0x43e4_35be),
        &[0],
    );
}

#[test]
fn a_long_lot_is_met_at_its_far_end() {
    let lot = SolidShape::Ground(GroundShape::rect(Vec2::new(200.0, 6.0)));
    step(
        Vec2::new(216.0, 0.0),
        None,
        Vec2::new(-4.0, 0.0),
        15.0,
        &alone(Vec2::ZERO, lot),
        (0x4356_0400, 0x0000_0000),
        &[0],
    );
}

/// The engine keeps a disc's radius in 32 bits, so what is handed in more finely counts for nothing.
#[test]
fn a_discs_radius_is_as_fine_as_the_engine_keeps_it() {
    let disc = SolidShape::Disc(f64::from(10.0f32) + 2.3e-7);
    step(
        Vec2::new(-16.611, 10.311),
        None,
        Vec2::new(-6.534, 4.923),
        15.0,
        &alone(Vec2::ZERO, disc),
        (0xc190_56df, 0x4181_77c3),
        &[0],
    );
}

/// Thirty-two is as many as the engine looks at in one go.
#[test]
fn of_thirty_two_things_on_her_the_last_still_presses_her_out() {
    let disc = |x: f64, y: f64| (Vec2::new(x, y), EAST, SolidShape::Disc(7.0));
    let mut things = vec![disc(0.0, 20.0); 31];
    things.push(disc(-15.0, 0.0));
    step(
        Vec2::ZERO,
        None,
        Vec2::ZERO,
        15.0,
        &among(&things),
        (0x40a8_3aa1, 0xbfa0_1007),
        &[31],
    );
}

#[test]
fn a_shove_of_nothing_presses_her_out_and_has_touched_nothing() {
    shove(
        Vec2::new(13.0, 20.5),
        None,
        Vec2::ZERO,
        &alone(Vec2::ZERO, SolidShape::Disc(10.3)),
        (0x4150_c1d9, 0x41a4_98d8),
        &[],
    );
}

#[test]
fn a_shove_along_the_side_of_a_pole_with_the_stroller() {
    shove(
        Vec2::new(-27.0, 23.25),
        pram(Vec2::new(-1.0, -1.0)),
        Vec2::new(-1.0, -4.0),
        &alone(Vec2::ZERO, SolidShape::Capsule(26.0, 9.3)),
        (0xc1d7_f8ef, 0x41ba_1c44),
        &[0],
    );
}

#[test]
fn a_shove_that_grazes_a_post() {
    shove(
        Vec2::new(987.0, 485.0),
        None,
        Vec2::new(-1.0, -1.0),
        &alone(Vec2::new(1000.0, 500.0), SolidShape::Disc(7.0)),
        (0x4476_9341, 0x43f2_18bc),
        &[0],
    );
}

#[test]
fn a_shove_that_barely_presses_her_off_its_line() {
    shove(
        Vec2::new(-5976.0, -4983.0),
        None,
        Vec2::new(-0.25, -1.0),
        &alone(Vec2::new(-6000.0, -5000.0), rectangle(20.0, 4.0)),
        (0xc5ba_bf3a, 0xc59b_b4e9),
        &[0],
    );
}
