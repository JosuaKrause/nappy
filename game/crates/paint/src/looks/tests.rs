use super::{Overhangs, slice_feet};
use base::{Rect, Vec2};

#[test]
fn a_thing_in_a_tunnel_has_its_mark_as_soon_as_its_foremost_edge_is_out_of_the_dark() {
    let rect = |y, height| Rect::at(Vec2::new(0.0, y), Vec2::new(100.0, height));
    let mut list = crate::DrawList::default();
    list.lie_under(&Overhangs {
        areas: vec![(rect(0.0, 60.0), rect(0.0, 40.0))],
    });
    assert!(list.overhangs().hides(Vec2::new(50.0, 39.0)));
    assert!(!list.overhangs().hides(Vec2::new(50.0, 41.0)));
    list.clear();
    assert!(list.overhangs().covers(rect(50.0, 9.0)), "it stays there");
}

#[test]
fn slices_come_from_far_to_near_whichever_end_is_named_first() {
    let [top, foot] = [Vec2::new(10.0, 0.0), Vec2::new(10.0, 90.0)];
    let feet = slice_feet(foot, top, 3);
    assert_eq!(feet, slice_feet(top, foot, 3));
    assert!(feet.windows(2).all(|pair| pair[0].y() < pair[1].y()));
    assert_eq!(feet[2], foot);
}
