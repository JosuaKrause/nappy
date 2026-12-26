//! What the clearance of the crowd's pictures is measured on.

use super::*;
use crate::picture_sizes::PictureSize;
use base::{Cell, CellRect};

/// A table with a car as high from the front and as wide from the side as is said.
fn cars(high: i32, wide: i32) -> PictureSizes {
    let of = |x, y| {
        let native = Cell::new(x, y);
        let drawn = CellRect::new(0, 0, x, y);
        PictureSize { native, drawn }
    };
    let pictures = [
        (CAR_FROM_THE_FRONT.to_owned(), of(30, high)),
        (CAR_FROM_THE_SIDE.to_owned(), of(wide, 20)),
    ];
    PictureSizes::new(pictures.into_iter().collect(), Default::default())
}

#[test]
fn a_walker_reaches_half_his_width_aside_and_his_height_up() {
    let sizes = PictureSizes::default();
    assert_eq!(crowd_picture_clearance(&sizes, false, false), 9.0);
    assert_eq!(crowd_picture_clearance(&sizes, false, true), 38.0);
}

/// A car hangs over both edges of a street that runs up, and the larger of the two counts for either.
#[test]
fn a_car_reaches_as_far_as_its_picture_does_on_the_side_it_reaches_farther() {
    let sizes = cars(70, 81);
    assert_eq!(crowd_picture_clearance(&sizes, true, false), 40.5);
    assert_eq!(crowd_picture_clearance(&sizes, true, true), 70.0 - 24.54);
    assert_eq!(crowd_picture_clearance(&cars(40, 81), true, true), 24.54);
}
