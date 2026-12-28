//! Where and off which side the old game's engine says a step met a thing, each by its digits
//! (`game/recordings/slide/touches.gd`).

use super::*;

fn bits(x: u32, y: u32) -> Vec2 {
    Vec2 {
        x: f32::from_bits(x),
        y: f32::from_bits(y),
    }
}

fn a_box(at: Vec2, x: f64, y: f64) -> Solid {
    thing(at, EAST, SolidShape::Rectangle(Vec2::new(x, y)))
}

fn roof() -> Solid {
    let corners = [(-10.0, 30.0), (0.0, -30.0), (10.0, 30.0)];
    let outline = corners.map(|(x, y)| Vec2::new(x, y)).to_vec();
    thing(Vec2::new(1000.0, 500.0), EAST, SolidShape::Outline(outline))
}

/// `met` has the place and the side of each touch in turn. `stroller` is the way it stands before her.
fn step(
    from: Vec2,
    stroller: Option<Vec2>,
    by: Vec2,
    degrees: f64,
    solid: Solid,
    met: &[[u32; 4]],
) {
    let along_from = degrees * std::f64::consts::PI / 180.0;
    let stroller = stroller.map(|way| way.normalized() * PLAYER_BODY_RADIUS);
    let slid = BodySlide.slide(from, stroller, by, &vec![solid], along_from);
    let new: Vec<(Vec2, Vec2)> = slid.met.iter().map(|it| (it.at, it.normal)).collect();
    let old: Vec<(Vec2, Vec2)> = met
        .iter()
        .map(|&[x, y, right, down]| (bits(x, y), bits(right, down)))
        .collect();
    assert_eq!(new, old);
}

#[test]
fn round_the_point_of_a_roof_she_meets_it_four_times() {
    let met = [
        [0x447a_0000, 0x43eb_0000, 0x3f73_7f7b, 0xbe9e_0c1a],
        [0x447a_0000, 0x43eb_0000, 0x3f58_0fe6, 0xbf09_4e8e],
        [0x447a_0000, 0x43eb_0000, 0x3f55_853d, 0xbf0d_3a10],
        [0x447a_0000, 0x43eb_0000, 0xbe8d_e743, 0xbf75_f8a4],
    ];
    step(
        bits(0x447c_a99a, 0x43eb_0ccd),
        Some(Vec2::new(-1.0, 0.0)),
        Vec2::new(16.0, -4.0),
        5.0,
        roof(),
        &met,
    );
}

#[test]
fn off_the_corner_of_a_box_and_then_along_its_side() {
    let met = [
        [0x4477_8000, 0x43f7_0000, 0xbf72_e069, 0xbea1_d393],
        [0x4477_916a, 0x43f7_0000, 0x0000_0000, 0xbf80_0000],
    ];
    step(
        Vec2::new(976.75, 477.75),
        Some(Vec2::new(1.0, -0.25)),
        Vec2::new(0.0, 60.0),
        0.0,
        a_box(Vec2::new(1000.0, 500.0), 10.0, 6.0),
        &met,
    );
}

#[test]
fn along_the_side_of_a_box() {
    let met = [
        [0x4481_4000, 0x4402_0000, 0x0000_0000, 0x3f80_0000],
        [0x4481_4001, 0x4402_0000, 0x0000_0000, 0x3f80_0000],
    ];
    step(
        Vec2::new(1033.0, 535.0),
        None,
        Vec2::new(1.0, -1.0),
        0.0,
        a_box(Vec2::new(1000.0, 500.0), 60.0, 20.0),
        &met,
    );
}

#[test]
fn standing_in_a_post() {
    let met = [[0xbfe8_f239, 0x4063_f827, 0xbee8_f21f, 0x3f63_f82d]];
    step(
        Vec2::new(-19.0, 14.0),
        Some(Vec2::new(1.0, -0.25)),
        Vec2::ZERO,
        15.0,
        thing(Vec2::ZERO, EAST, SolidShape::Disc(4.0)),
        &met,
    );
}

#[test]
fn standing_a_hair_off_a_wall() {
    let met = [[0x0000_0000, 0x0000_0000, 0x0000_0000, 0x3f80_0000]];
    step(Vec2::new(0.0, 14.078), None, Vec2::ZERO, 15.0, wall(), &met);
}

#[test]
fn standing_at_the_corner_of_a_box() {
    let met = [[0xc5bd_6000, 0xc59e_2000, 0xbf6b_ab40, 0xbec7_f627]];
    step(
        Vec2::new(-6070.0, -5064.25),
        None,
        Vec2::ZERO,
        15.0,
        a_box(Vec2::new(-6000.0, -5000.0), 60.0, 60.0),
        &met,
    );
}
