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

/// Carried over from `tests/test_atlas_packer.gd`, past what Godot's own layouts hold: whatever the sizes, each
/// region and the px round it lies on the page and over no other, and the page is never narrower than its widest.
#[test]
fn every_region_and_its_border_has_the_page_to_itself() {
    let sizes: Vec<Size> = (0..300)
        .map(|n| Size {
            w: 1 + (n * 37) % 91 + if n == 7 { 500 } else { 0 },
            h: 1 + (n * 53) % 61 + if n == 3 { 400 } else { 0 },
        })
        .collect();
    let layout = pack::plan(&sizes);
    assert!(layout.fits);
    let grown: Vec<(i32, i32, i32, i32)> = layout
        .regions
        .iter()
        .map(|r| (r.x - 1, r.y - 1, r.x + r.w + 1, r.y + r.h + 1))
        .collect();
    for (at, (size, region)) in sizes.iter().zip(&layout.regions).enumerate() {
        assert_eq!((region.w, region.h), (size.w, size.h), "{at}");
        let a = grown[at];
        assert!(
            a.0 >= 0 && a.1 >= 0 && a.2 <= layout.size.w && a.3 <= layout.size.h,
            "region {at} and its border leave the page: {a:?}"
        );
        for (other, b) in grown.iter().enumerate().skip(at + 1) {
            assert!(
                a.2 <= b.0 || b.2 <= a.0 || a.3 <= b.1 || b.3 <= a.1,
                "regions {at} and {other} overlap"
            );
        }
    }
    assert!(layout.size.w >= 502, "narrower than its widest member");
}

#[test]
fn a_group_of_nothing_fits() {
    let layout = pack::plan(&[]);
    assert!(layout.fits && layout.regions.is_empty());
}
