use super::LampLight;
use crate::{DrawList, Layer, PictureId, Shine};
use base::Rect;

fn drawn_at(strength: f64) -> DrawList {
    let on = Rect::new(0.0, 0.0, 8.0, 8.0);
    let mut list = DrawList::default();
    LampLight {
        glass: (PictureId(0), on),
        pool: Some((PictureId(1), on)),
    }
    .shine(strength, Layer::Entities, 40.0, &mut list);
    list
}

#[test]
fn a_lamp_that_is_out_draws_nothing() {
    assert!(drawn_at(0.0).drawn().is_empty());
}

#[test]
fn the_glass_stands_with_its_lamp_and_the_light_lies_under_every_mark() {
    let list = drawn_at(0.5);
    let [glass, pool] = list.drawn() else {
        panic!("a glass and a pool");
    };
    assert_eq!(
        (glass.layer, glass.feet, glass.tint.a),
        (Layer::Entities, 40.0, 1.0)
    );
    assert_eq!(glass.shine, Shine::InItsOwnColor);
    assert_eq!((pool.layer, pool.tint.a), (Layer::GroundLight, 0.5));
    assert_eq!(pool.shine, Shine::Light);
}
