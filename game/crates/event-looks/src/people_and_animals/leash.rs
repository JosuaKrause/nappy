//! A dog's lead: held between the hand and the collar, or dragged behind a loose dog, a line. Replaces
//! `src/events/simulation/views/leash.gd`.

use base::{Color, Vec2, angles};

const HELD: Color = Color::hex(0x6e2f2c);
const DRAGGED: Color = Color::hex(0x2d5c88);
pub(super) const WIDTH: f64 = 1.0;
/// Where on the walker's picture his hand is, and on each dog's its collar, by the way of eight.
pub(super) const HAND: [(f64, f64); 8] = [
    (8.4, -12.6),
    (0.3, -9.6),
    (-5.1, -10.5),
    (-8.8, -13.1),
    (-8.4, -19.2),
    (-0.3, -22.2),
    (5.1, -21.3),
    (8.8, -18.7),
];
pub(super) const WALKED_COLLAR: [(f64, f64); 8] = [
    (6.9, -11.0),
    (3.7, -7.3),
    (0.0, -6.6),
    (-3.7, -7.3),
    (-6.9, -11.0),
    (-3.7, -14.8),
    (0.0, -15.5),
    (3.7, -14.8),
];
pub(super) const LOOSE_COLLAR: [(f64, f64); 8] = [
    (9.2, -7.0),
    (3.8, -2.4),
    (-1.4, -2.0),
    (-3.8, -2.4),
    (-9.2, -7.0),
    (-6.1, -12.4),
    (1.4, -13.8),
    (6.1, -12.4),
];
pub(super) const RUNNING_BOB: f64 = 0.9;
const PAST_THE_CHEST: [(f64, f64); 8] = [
    (2.2, -0.3),
    (-1.8, -0.2),
    (-3.6, -1.2),
    (1.8, -0.2),
    (-2.2, -0.3),
    (-4.2, -2.5),
    (3.6, -4.0),
    (4.2, -2.5),
];
pub(super) const ON_THE_GROUND: [(f64, f64); 8] = [
    (-3.4, 2.2),
    (-4.7, -0.7),
    (-3.4, -2.2),
    (4.7, -0.7),
    (3.4, 2.2),
    (-1.0, 3.0),
    (3.4, 2.2),
    (1.0, 3.0),
];
const HANGS_THROUGH: f64 = 1.5;
const COMES_DOWN_OVER: f64 = 5.0;
/// The handle's loop at the end of a dragged lead.
const LOOP: (f64, f64) = (4.8, 3.0);

pub(super) fn point(table: &[(f64, f64); 8], way: u8) -> Vec2 {
    let (x, y) = table[usize::from(way)];
    Vec2::new(x, y)
}

/// The held lead's points, sagging between the hand and the collar.
pub(super) fn held(hand: Vec2, collar: Vec2) -> (Vec<Vec2>, Color) {
    let line = (0..9)
        .map(|k| {
            let t = f64::from(k) / 8.0;
            hand.lerp(collar, t) + Vec2::new(0.0, HANGS_THROUGH * 4.0 * t * (1.0 - t))
        })
        .collect();
    (line, HELD)
}

/// From the loose dog's collar down to where its lead reaches the ground, lying on in the way `lies_on`.
pub(super) fn hanging(way: u8, collar: Vec2, ground: Vec2, lies_on: Vec2) -> (Vec<Vec2>, Color) {
    let past = point(&PAST_THE_CHEST, way) * 2.0 - (collar + ground) * 0.5;
    let down = base::floats::minf(COMES_DOWN_OVER, collar.distance_to(ground) * 0.5);
    let before = ground - lies_on * down;
    let toward = collar.lerp(past, 2.0 / 3.0);
    let line = (0..9)
        .map(|k| bezier([collar, toward, before, ground], k as f32 / 8.0))
        .collect();
    (line, DRAGGED)
}

/// Godot's cubic curve through four points, in its own order of sums and its 32 bits.
fn bezier(points: [Vec2; 4], t: f32) -> Vec2 {
    let omt = 1.0 - t;
    let (omt2, t2) = (omt * omt, t * t);
    let (omt3, t3) = (omt2 * omt, t2 * t);
    let one = |[a, b, c, d]: [f32; 4]| a * omt3 + b * omt2 * t * 3.0 + c * omt * t2 * 3.0 + d * t3;
    let [a, b, c, d] = points;
    Vec2::new(
        f64::from(one([a.x, b.x, c.x, d.x])),
        f64::from(one([a.y, b.y, c.y, d.y])),
    )
}

/// The lead on the ground through `lies`, its corners rounded twice, and the loop at its end.
pub(super) fn lying(lies: &[Vec2]) -> (Vec<Vec2>, Color) {
    let mut line = rounded(&rounded(lies));
    if let [.., before, end] = *lies {
        let along = before.direction_to(end);
        let beside = along.orthogonal();
        for k in 0..11 {
            let a = f64::from(k) * std::f64::consts::TAU / 10.0;
            let out = along * (LOOP.0 * 0.5 * (1.0 - angles::cos(a)));
            line.push(end + out + beside * (LOOP.1 * 0.5 * angles::sin(a)));
        }
    }
    (line, DRAGGED)
}

fn rounded(line: &[Vec2]) -> Vec<Vec2> {
    let Some((&first, _)) = line.split_first() else {
        return Vec::new();
    };
    let mut cut = vec![first];
    for pair in line.windows(2) {
        cut.push(pair[0].lerp(pair[1], 0.25));
        cut.push(pair[0].lerp(pair[1], 0.75));
    }
    cut.push(line[line.len() - 1]);
    cut
}
