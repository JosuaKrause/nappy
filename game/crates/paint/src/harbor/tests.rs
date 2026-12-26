use super::{Harbor, HarborPicture};
use crate::{DrawList, Layer, Shape};
use base::Rect;

const HARBOR: Harbor = Harbor { foot: 1000.0 };

/// What is laid of the water on `tile`: which part of the picture, where, and whether on its head.
fn laid(tile: Rect) -> Vec<(Rect, Rect, bool)> {
    let mut list = DrawList::default();
    HARBOR.lay_water(tile, &mut list);
    list.drawn()
        .iter()
        .map(|drawn| {
            assert_eq!(drawn.layer, Layer::Ground);
            let Shape::Harbor {
                picture: HarborPicture::Water,
                part,
                on,
                is_upside_down,
            } = drawn.what
            else {
                panic!("water and nothing else: {:?}", drawn.what);
            };
            (part, on, is_upside_down)
        })
        .collect()
}

#[test]
fn a_tile_at_the_wall_shows_the_picture_from_the_walls_foot_down() {
    let tile = Rect::new(1290.0, 1000.0, 32.0, 32.0);
    assert_eq!(
        laid(tile),
        [(Rect::new(10.0, Harbor::UP, 32.0, 32.0), tile, false)]
    );
}

#[test]
fn past_the_pictures_end_the_water_goes_back_from_the_row_it_came_to() {
    let tile = Rect::new(0.0, 1190.0, 32.0, 32.0);
    let near = Rect::new(0.0, 1190.0, 32.0, 10.0);
    let far = Rect::new(0.0, 1200.0, 32.0, 22.0);
    assert_eq!(
        laid(tile),
        [
            (Rect::new(0.0, Harbor::UP + 190.0, 32.0, 10.0), near, false),
            (Rect::new(0.0, Harbor::UP + 178.0, 32.0, 22.0), far, true),
        ]
    );
}

#[test]
fn two_pictures_out_it_lies_as_at_the_wall() {
    let tile = Rect::new(0.0, 1400.0, 32.0, 32.0);
    assert_eq!(
        laid(tile),
        [(Rect::new(0.0, Harbor::UP, 32.0, 32.0), tile, false)]
    );
}
