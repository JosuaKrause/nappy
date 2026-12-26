//! What the bake does to a picture that decides its pixels and its place.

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

/// `blend_rect()` passes over a pixel that is quite clear: what is under it keeps its bytes, the color of a
/// clear one too, which blending it would turn to black. A half solid one over a solid one mixes the two,
/// each byte cut off and not rounded.
#[test]
fn a_clear_pixel_laid_over_changes_nothing_and_a_half_solid_one_mixes() {
    let mut under = Picture::new(2, 1);
    under.data.copy_from_slice(&[9, 8, 7, 0, 100, 0, 0, 255]);
    let mut over = Picture::new(2, 1);
    over.data.copy_from_slice(&[50, 50, 50, 0, 0, 255, 0, 128]);
    let all = Rect {
        x: 0,
        y: 0,
        w: 2,
        h: 1,
    };
    under.blend(&over, all, 0, 0);
    assert_eq!(under.data, [9, 8, 7, 0, 49, 128, 0, 255]);
}
