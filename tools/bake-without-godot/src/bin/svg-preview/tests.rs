//! The command line's two paths, and that a preview at scale 1 is the baked picture.

use std::fs;

use bake_without_godot::picture::Picture;
use bake_without_godot::svg::rasterize;

use super::godot::not_read_by_godot;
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

/// Each form as drawings made for it showed Godot's reader to take it.
#[test]
fn a_paint_godot_does_not_read_is_told_from_one_it_does() {
    let drawing = |paint: &str| {
        format!("<svg xmlns=\"http://www.w3.org/2000/svg\"><rect fill=\"{paint}\"/></svg>")
    };
    for read in [
        "red",
        "RED",
        "cornflowerblue",
        "none",
        "currentColor",
        "url(#g)",
        "#abc",
        "#AABBCC",
        "rgb(1,2,3)",
        "RGB( 200 , 60 , 40 )",
        "rgb(80%,20%,20%)",
        "hsl(10,80%,50%)",
        "hsl(10 80% 50%)",
        "hsl(-10,80%,50%)",
    ] {
        assert_eq!(
            not_read_by_godot(&drawing(read)),
            Vec::<String>::new(),
            "{read}"
        );
    }
    for unread in [
        "transparent",
        "inherit",
        "#C438",
        "#c0403080",
        "rgba(1,2,3,0.5)",
        "rgb(200 60 40)",
        "rgb(200,60,40,0.5)",
        "rgb(200 60 40 / 0.5)",
        "rgb(300,60,40)",
        "rgb(80%,20,20)",
        "hsla(10,80%,50%,0.5)",
        "hsl(10deg,80%,50%)",
        "hsl(0.25turn 80% 50%)",
        "hsl(10,80%,50%,0.5)",
        "hsl(10,80,50)",
        "hwb(10 20% 20%)",
    ] {
        assert_eq!(
            not_read_by_godot(&drawing(unread)),
            [format!("fill: {unread}")],
            "{unread}"
        );
    }
}

#[test]
fn a_paint_is_found_wherever_it_is_written_and_named_once() {
    let source = "<svg xmlns=\"http://www.w3.org/2000/svg\" color=\"#c408\">\
        <!-- transparent in words -->\
        <rect fill=\"transparent\" stroke=\"#123456\"/><rect fill=\"transparent\"/>\
        <path style=\"stroke: rgb(1 2 3); fill: red\" data-note=\"inherit\"/>\
        <stop stop-color=\"#c0403080\"/></svg>";
    assert_eq!(
        not_read_by_godot(source),
        [
            "color: #c408",
            "fill: transparent",
            "stroke: rgb(1 2 3)",
            "stop-color: #c0403080"
        ]
    );
    assert_eq!(not_read_by_godot("<svg"), Vec::<String>::new());
}
