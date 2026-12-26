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

#[test]
fn west_of_the_maps_edge_the_picture_comes_round() {
    let tile = Rect::new(-40.0, 1036.0, 40.0, 36.0);
    let part = Rect::new(Harbor::AROUND - 40.0, Harbor::UP + 36.0, 40.0, 36.0);
    assert_eq!(laid(tile), [(part, tile, false)]);
}

/// The wetted stone and over it the water, each a strip as wide as the tile that ends at the wall's foot.
#[test]
fn a_tile_of_the_wall_has_its_stone_and_over_it_its_water() {
    let mut list = DrawList::default();
    HARBOR.lay_on_the_wall(Rect::new(40.0, 952.0, 44.0, 48.0), &mut list);
    let strip = Rect::new(40.0, 1000.0 - Harbor::UP, 44.0, Harbor::UP);
    let laid: Vec<Shape> = list
        .drawn()
        .iter()
        .map(|drawn| drawn.what.clone())
        .collect();
    let of = |picture| Shape::Harbor {
        picture,
        part: Rect::new(40.0, 0.0, 44.0, Harbor::UP),
        on: strip,
        is_upside_down: false,
    };
    assert_eq!(
        laid,
        [of(HarborPicture::WetStone), of(HarborPicture::Water)]
    );
}
