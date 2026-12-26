//! The placing is Godot's: the sizes it was given and the places it chose, taken from its own bake
//! of five pages (`fixtures/godot_layouts.json`). What it did for those sizes stays true when the
//! drawings change.

use bake_without_godot::pack::{self, Size};
use serde_json::Value;

fn pairs(value: &Value) -> Vec<(i32, i32)> {
    let number = |v: &Value| i32::try_from(v.as_i64().unwrap()).unwrap();
    value
        .as_array()
        .unwrap()
        .iter()
        .map(|p| (number(&p[0]), number(&p[1])))
        .collect()
}

#[test]
fn sizes_are_placed_where_godot_placed_them() {
    let layouts: Value = serde_json::from_str(include_str!("fixtures/godot_layouts.json")).unwrap();
    for (name, group) in layouts.as_object().unwrap() {
        let sizes: Vec<Size> = pairs(&group["sizes"])
            .into_iter()
            .map(|(w, h)| Size { w, h })
            .collect();
        let layout = pack::plan(&sizes);
        let places: Vec<(i32, i32)> = layout.regions.iter().map(|r| (r.x, r.y)).collect();
        assert!(layout.fits, "{name}");
        assert_eq!(places, pairs(&group["places"]), "{name}");
        let page = (i64::from(layout.size.w), i64::from(layout.size.h));
        assert_eq!(
            page,
            (
                group["page"][0].as_i64().unwrap(),
                group["page"][1].as_i64().unwrap()
            ),
            "{name}"
        );
    }
}

#[test]
fn a_member_too_large_for_any_page_is_named() {
    let small = Size { w: 8, h: 8 };
    let layout = pack::plan(&[small, Size { w: 2045, h: 8 }]);
    assert!(!layout.fits);
    assert_eq!(layout.overflow, Some(1));
}

#[test]
fn members_together_too_large_for_a_page_do_not_fit() {
    let layout = pack::plan(&[Size { w: 1500, h: 1500 }; 3]);
    assert!(!layout.fits);
    assert_eq!(layout.overflow, None);
}
