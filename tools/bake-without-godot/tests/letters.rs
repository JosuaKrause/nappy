//! The sheet of letters: what its px say, and that the game carries its table.

use bake_without_godot::letters::{FONT, characters, make};

const CARRIED: &str =
    include_str!("../../../game/crates/text-and-menus/src/letter_sheet/letters.txt");

#[test]
fn the_table_the_game_carries_is_this_sheets() {
    let made = make(FONT).unwrap();
    assert_eq!(made.table, CARRIED);
    assert_eq!(CARRIED.lines().count(), 2 + characters().count());
    assert_eq!(made.rgba.len(), made.wide * made.high * 4);
}

/// The stem of an `I` stands straight, so its px can be reckoned: the cover grows by a 24th of the whole with each px
/// inward, and is half of it at the edge.
#[test]
fn a_px_says_how_far_the_edge_is() {
    let made = make(FONT).unwrap();
    let line = made.table.lines().find(|l| l.starts_with("73 ")).unwrap();
    let of: Vec<usize> = line
        .split(' ')
        .take(6)
        .map(|n| n.parse().unwrap())
        .collect();
    let [_, _, x, y, wide, high] = of[..] else {
        panic!()
    };
    let row = (y + high / 2) * made.wide;
    let cover = |at: usize| f64::from(made.rgba[(row + x + at) * 4 + 3]) / 255.0;
    for at in 1..8 {
        let step = cover(at + 1) - cover(at);
        assert!((step - 1.0 / 24.0).abs() < 0.005, "px {at}: {step}");
    }
    assert!(cover(0) < 0.05);
    assert!(cover(wide / 2) > 0.55);
    // And above it, past its room, is nothing of another letter.
    assert!(made.rgba[(y * made.wide + x + wide / 2) * 4 + 3] < 13);
}

/// A point on each curve of one letter of the font, in the font's own measure.
#[derive(Default)]
struct OnTheCurves {
    last: (f64, f64),
    found: Vec<(f64, f64)>,
}

impl ttf_parser::OutlineBuilder for OnTheCurves {
    fn move_to(&mut self, x: f32, y: f32) {
        self.last = (f64::from(x), f64::from(y));
    }
    fn line_to(&mut self, x: f32, y: f32) {
        self.move_to(x, y);
    }
    fn quad_to(&mut self, x1: f32, y1: f32, x: f32, y: f32) {
        let (by, to) = ((f64::from(x1), f64::from(y1)), (f64::from(x), f64::from(y)));
        // Where a quadratic curve is a quarter of the way: nine sixteenths of where it begins, six of the point that
        // pulls it and one of where it ends. Not half way, where a curve walked in two pieces lies right too.
        let on = |from: f64, by: f64, to: f64| (9.0 * from + 6.0 * by + to) / 16.0;
        self.found
            .push((on(self.last.0, by.0, to.0), on(self.last.1, by.1, to.1)));
        self.last = to;
    }
    fn curve_to(&mut self, _: f32, _: f32, _: f32, _: f32, _: f32, _: f32) {}
    fn close(&mut self) {}
}

/// Round letters are all curves: on each, the sheet's cover is half, reckoned between the px round the place.
#[test]
fn the_edge_lies_on_the_curves_of_the_font() {
    let made = make(FONT).unwrap();
    let face = ttf_parser::Face::parse(FONT, 0).unwrap();
    for letter in ['o', 'O', 'S', '8', '0', 'C', 'e'] {
        let code = format!("{} ", u32::from(letter));
        let line = made.table.lines().skip(2).find(|l| l.starts_with(&code));
        let of: Vec<f64> = line
            .unwrap()
            .split(' ')
            .map(|n| n.parse().unwrap())
            .collect();
        let [_, _, x, y, _, _, left, top] = of[..] else {
            panic!("a line of eight numbers")
        };
        let mut curves = OnTheCurves::default();
        face.outline_glyph(face.glyph_index(letter).unwrap(), &mut curves)
            .unwrap();
        assert!(curves.found.len() > 4, "{letter} is round");
        let count = curves.found.len() as f64;
        let mut all = 0.0;
        for (across, up) in curves.found {
            // In px of the sheet from the middle of the letter's first px; an em is 64 of them.
            let u = x + across / 32.0 - left - 0.5;
            let v = y - up / 32.0 - top - 0.5;
            let cover = |x: f64, y: f64| {
                f64::from(made.rgba[(y as usize * made.wide + x as usize) * 4 + 3]) / 255.0
            };
            let (x, y, right, down) = (u.floor(), v.floor(), u - u.floor(), v - v.floor());
            let upper = cover(x, y) * (1.0 - right) + cover(x + 1.0, y) * right;
            let lower = cover(x, y + 1.0) * (1.0 - right) + cover(x + 1.0, y + 1.0) * right;
            let between = upper * (1.0 - down) + lower * down;
            assert!(
                (between - 0.5).abs() < 0.012,
                "{letter} at {across} {up}: {between}"
            );
            all += between;
        }
        // Over a whole letter what the px between are off by evens out, and the edge is at half to a hair.
        assert!(
            (all / count - 0.5).abs() < 0.005,
            "{letter}: {}",
            all / count
        );
    }
}
