//! Carries over `tests/test_rect_buckets.gd`: the box lookup answers with every rectangle a box can meet, as asking
//! each would, on rectangles laid on and across the edges of the cells.

use super::*;

fn rects() -> [Rect; 5] {
    [
        Rect::new(CELL - 8.0, 0.0, 16.0, CELL * 3.0),
        Rect::new(0.0, CELL * 2.0 - 4.0, CELL * 4.0, 8.0),
        Rect::new(40.0, 40.0, 30.0, 30.0),
        Rect::new(CELL * 3.0 - 10.0, CELL * 3.0 - 10.0, 20.0, 20.0),
        Rect::new(CELL * 5.0, CELL * 5.0, 12.0, 12.0),
    ]
}

#[test]
fn no_rect_a_box_meets_is_left_out_and_none_is_listed_twice_or_out_of_order() {
    let rects = rects();
    let buckets = RectBuckets::new(&rects);
    let sizes = [
        Vec2::ZERO,
        Vec2::new(CELL * 0.5, 30.0),
        Vec2::new(CELL * 1.5, CELL * 1.5),
    ];
    let mut met = 0;
    for y in -1..14 {
        for x in -1..14 {
            for size in sizes {
                let corner = Vec2::new(f64::from(x), f64::from(y)) * (CELL * 0.5);
                let area = Rect::at(corner, size);
                let near = buckets.near(area);
                for (index, rect) in rects.iter().enumerate() {
                    if rect.touches(area) {
                        met += 1;
                        assert!(near.contains(&index), "rect {index} and {area:?}: {near:?}");
                    }
                }
                assert!(near.windows(2).all(|two| two[0] < two[1]), "{near:?}");
            }
        }
    }
    assert!(met > 100, "the sweep has boxes that meet rects: {met}");
}

#[test]
fn a_box_far_from_every_rect_has_none_near_it() {
    let buckets = RectBuckets::new(&rects());
    let far = Rect::new(CELL * 9.0, CELL * 9.0, 20.0, 20.0);
    assert!(buckets.near(far).is_empty());
    let near = buckets.near(Rect::new(50.0, 50.0, 0.0, 0.0));
    assert!(near.contains(&2) && !near.contains(&4), "{near:?}");
}
