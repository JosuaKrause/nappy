//! The rules of where the slices of a barrier that runs down the screen end.

use super::*;
use crate::tests::seen;

#[test]
fn a_slice_is_a_tile_at_most_and_one_ends_behind_a_posted_man() {
    let piece = PieceLaid {
        piece: Piece::Road,
        along: 0.0,
        length: 96.0,
    };
    let mut one = seen("cat_dash");
    assert_eq!(ends_of(&one, &piece), [-16.0, 16.0, 48.0]);
    one.posts = Some(PostsSeen::default());
    let has_sides = !one.row.look().guard_sides().is_empty();
    let behind: &[f64] = if has_sides {
        &[-16.0, -BEHIND_A_MAN, 16.0, 48.0]
    } else {
        &[-16.0, 16.0, 48.0]
    };
    assert_eq!(ends_of(&one, &piece), behind);
}
