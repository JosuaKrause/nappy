//! The command line's two paths, and that a preview at scale 1 is the baked picture.

use std::fs;

use bake_without_godot::picture::Picture;
use bake_without_godot::svg::rasterize;

use super::{parse, render};

fn words(line: &str) -> Vec<String> {
    line.split_whitespace().map(str::to_owned).collect()
}

#[test]
fn help_is_asked_for_and_nothing_else_happens() {
    assert_eq!(parse(&words("--help")), Ok(None));
    assert_eq!(parse(&words("--out x -h")), Ok(None));
}

#[test]
fn what_is_not_understood_is_refused() {
    for line in [
        "",
        "--out o a.svg",
        "--out o --scale 0 a.svg",
        "--out o --scale one a.svg",
        "--out o --scale 1",
        "--scale 1 a.svg",
        "--out o --scale 1 --loud a.svg",
    ] {
        assert!(parse(&words(line)).is_err(), "{line}");
    }
}

#[test]
fn a_render_at_one_is_what_is_baked_and_a_scale_grows_the_canvas() {
    let folder = std::env::temp_dir().join(format!("svg-preview-{}", std::process::id()));
    fs::create_dir_all(&folder).unwrap();
    let file = folder.join("dot.svg");
    let source = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"10\" height=\"8\">\
        <circle cx=\"5\" cy=\"4\" r=\"3\" fill=\"#c04030\"/></svg>";
    fs::write(&file, source).unwrap();
    let (to, _) = render(&folder, &file, "1", 1.0).unwrap();
    assert_eq!(to, folder.join("dot@1x.png"));
    let mut baked = rasterize(source).unwrap();
    baked.fix_alpha_edges();
    assert_eq!(Picture::from_png(&fs::read(to).unwrap()).unwrap(), baked);
    let (to, picture) = render(&folder, &file, "2.5", 2.5).unwrap();
    assert_eq!(to, folder.join("dot@2.5x.png"));
    assert_eq!((picture.width, picture.height), (25, 20));
    fs::remove_dir_all(&folder).unwrap();
}
