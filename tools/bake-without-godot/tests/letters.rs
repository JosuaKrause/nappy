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
