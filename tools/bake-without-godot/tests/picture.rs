//! The two things the bake does to a picture that decide its pixels and its place.

use bake_without_godot::bake::cut_of;
use bake_without_godot::pack::Rect;
use bake_without_godot::picture::Picture;

#[test]
fn a_clear_pixel_takes_the_color_of_the_nearest_painted_one() {
    let mut picture = Picture::new(12, 1);
    picture.data[..4].copy_from_slice(&[9, 8, 7, 255]);
    picture.fix_alpha_edges();
    // Four pixels away at most, and alpha stays.
    assert_eq!(picture.data[4 * 4..4 * 4 + 4], [9, 8, 7, 0]);
    assert_eq!(picture.data[5 * 4..5 * 4 + 4], [0, 0, 0, 0]);
}

#[test]
fn a_picture_is_cut_to_what_is_painted_and_one_pixel_round_it() {
    let mut picture = Picture::new(8, 8);
    let here = picture.at(0, 5);
    picture.data[here + 3] = 1;
    assert_eq!(
        cut_of(&picture),
        Rect {
            x: 0,
            y: 4,
            w: 2,
            h: 3
        }
    );
    let empty = Picture::new(3, 2);
    assert_eq!(
        cut_of(&empty),
        Rect {
            x: 0,
            y: 0,
            w: 3,
            h: 2
        }
    );
}
