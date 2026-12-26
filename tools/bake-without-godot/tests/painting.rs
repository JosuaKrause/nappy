//! What the painter does as Godot's loader does, each on a drawing made for it, and that every
//! drawing of the game is one it can paint.

use std::fs;
use std::path::{Path, PathBuf};

use bake_without_godot::picture::Picture;
use bake_without_godot::svg::rasterize;

fn svg(body: &str) -> Picture {
    rasterize(&format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"10\" height=\"10\">{body}</svg>"
    ))
    .unwrap()
}

fn alpha(picture: &Picture, x: i32, y: i32) -> u8 {
    picture.data[picture.at(x, y) + 3]
}

#[test]
fn an_upright_rectangle_takes_whole_pixels_a_half_going_up() {
    let p = svg(r##"<rect x="1" y="2.5" width="4" height="4" fill="#000"/>"##);
    let column: Vec<u8> = (0..10).map(|y| alpha(&p, 2, y)).collect();
    assert_eq!(column, [0, 0, 0, 255, 255, 255, 255, 0, 0, 0]);
}

#[test]
fn a_rectangle_thinner_than_its_pixel_vanishes() {
    let p = svg(r##"<path d="M1.6 0H2.3V10H1.6Z" fill="#000"/>"##);
    assert!(p.used_rect().is_none());
}

#[test]
fn another_shape_is_smoothed_by_what_it_covers() {
    let p = svg(r##"<path d="M0 0H2.5V4H1L0 3Z" fill="#000"/>"##);
    assert_eq!(alpha(&p, 1, 1), 255);
    assert_eq!(alpha(&p, 2, 1), 127);
}

#[test]
fn a_dashed_stroke_has_its_gaps() {
    let p = svg(r##"<path d="M0 5H10" stroke="#000" stroke-width="2" stroke-dasharray="3 2"/>"##);
    assert_eq!(
        (alpha(&p, 1, 4), alpha(&p, 3, 4), alpha(&p, 6, 4)),
        (255, 0, 255)
    );
}

#[test]
fn a_rectangle_in_a_gradient_takes_whole_pixels_as_a_plain_one_does() {
    let gradient = "<defs><linearGradient id=\"g\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"1\">\
        <stop offset=\"0\" stop-color=\"#ff0000\"/><stop offset=\"1\" stop-color=\"#0000ff\"/>\
        </linearGradient></defs>";
    let p = svg(&format!(
        "{gradient}<rect x=\"2.5\" y=\"2.5\" width=\"4\" height=\"4\" fill=\"url(#g)\"/>"
    ));
    let whole_or_nothing: Vec<u8> = (0..10).map(|y| alpha(&p, 4, y)).collect();
    assert_eq!(whole_or_nothing, [0, 0, 0, 255, 255, 255, 255, 0, 0, 0]);
    assert_eq!(
        (alpha(&p, 2, 4), alpha(&p, 3, 4), alpha(&p, 7, 4)),
        (0, 255, 0)
    );
    // It is the gradient and not one color: red above, blue below.
    let red = |y| p.data[p.at(4, y)];
    assert!(red(3) > 180 && red(6) < 80, "{} {}", red(3), red(6));

    let thin = svg(&format!(
        "{gradient}<rect x=\"4.6\" y=\"0\" width=\"0.7\" height=\"10\" fill=\"url(#g)\"/>"
    ));
    assert!(thin.used_rect().is_none());
}

#[test]
fn a_rectangle_with_a_stroke_in_a_gradient_is_snapped_too() {
    // Two stops: a gradient of one is read as a plain color.
    let p = svg(
        r##"<defs><linearGradient id="g"><stop offset="0" stop-color="#ff0000"/>
        <stop offset="1" stop-color="#0000ff"/></linearGradient></defs>
        <rect x="2.5" y="2.5" width="4" height="4" fill="#000" stroke="url(#g)"
        stroke-width="0.2"/>"##,
    );
    // The fill is hard-edged; outside it there is only the thin stroke's own faint share.
    assert_eq!(alpha(&p, 4, 3), 255);
    assert!(alpha(&p, 2, 4) <= 64, "{}", alpha(&p, 2, 4));
}

#[test]
fn a_clip_rectangle_on_a_half_pixel_takes_the_even_pixel() {
    let row = |x: &str| {
        let p = svg(&format!(
            "<clipPath id=\"c\"><rect x=\"{x}\" y=\"0\" width=\"4\" height=\"10\"/></clipPath>\
             <g clip-path=\"url(#c)\"><circle cx=\"5\" cy=\"5\" r=\"20\" fill=\"#000\"/></g>"
        ));
        (0..10).map(|x| alpha(&p, x, 5)).collect::<Vec<u8>>()
    };
    // Edges at 1.5 and 5.5 go up to 2 and 6; at 2.5 and 6.5 they go down to the same.
    for x in ["1.5", "2.5"] {
        assert_eq!(row(x), [0, 0, 255, 255, 255, 255, 0, 0, 0, 0], "{x}");
    }
}

#[test]
fn what_is_not_painted_stops_the_bake_and_is_named() {
    let gradient = r#"<linearGradient id="g"><stop offset="0"/></linearGradient>"#;
    let clip = r#"<clipPath id="c"><rect width="4" height="4"/></clipPath>"#;
    let rect = r#"<rect width="2" height="2"/>"#;
    for (body, named) in [
        (
            r#"<mask id="m"/><rect width="2" height="2" mask="url(#m)"/>"#,
            "<mask>",
        ),
        (r#"<text x="1" y="8">z</text>"#, "<text>"),
        (
            r#"<image href="other.png" width="4" height="4"/>"#,
            "<image>",
        ),
        (r##"<use href="#gone"/>"##, "<use>"),
        (r#"<circel cx="2" cy="2" r="2"/>"#, "<circel>"),
        (r#"<style>rect { fill: red }</style>"#, "<style>"),
        (r#"<svg width="4" height="4"/>"#, "<svg>"),
        (
            r#"<g filter="url(#nope)"><rect width="2" height="2"/></g>"#,
            "'filter'",
        ),
        (r#"<rect width="2" height="2" fil="red"/>"#, "'fil'"),
        (
            r#"<rect width="2" height="2" style="mix-blend-mode: multiply"/>"#,
            "'mix-blend-mode'",
        ),
        (
            r#"<g clip-path="url(#nope)"><rect width="2" height="2"/></g>"#,
            "url(#nope)",
        ),
        (
            r#"<rect width="2" height="2" fill="url(#nope)"/>"#,
            "url(#nope)",
        ),
        (
            r#"<rect width="2" height="2" style="fill: url(#nope)"/>"#,
            "url(#nope)",
        ),
        (
            r#"<rect width="2" height="2" fill="url(other.svg#g)"/>"#,
            "other.svg",
        ),
        (r##"<linearGradient id="h" href="#gone"/>"##, "#gone"),
        (
            r#"<rect width="2" height="2" fill="url(#c)"/>"#,
            "<clipPath>",
        ),
        (
            r#"<g clip-path="url(#g)"><rect width="2" height="2"/></g>"#,
            "<linearGradient>",
        ),
        (
            r#"<g clip-path="inset(1px)"><rect width="2" height="2"/></g>"#,
            "inset(1px)",
        ),
        // A value the reader cannot read: it warns and goes on without the part.
        (r#"<path d="M0 0H4V4 Q oops" fill="red"/>"#, "left out"),
        (r#"<rect width="wide" height="2"/>"#, "left out"),
    ] {
        let refused = rasterize(&format!(
            "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"10\" height=\"10\">\
             {gradient}{clip}{body}</svg>"
        ))
        .err()
        .unwrap_or_else(|| panic!("painted: {body}"));
        assert!(refused.contains(named), "{body}: {refused}");
    }
    // Words about the drawing are not a part of it, and a drawing with none of the above passes.
    svg(&format!(
        "<title>a text</title><desc>and more</desc>{gradient}{clip}{rect}"
    ));
}

/// The drawings under `art/` that the bake cannot paint, with why each may stand. None is on a
/// page: the list of members (`assets/atlases/membership.json`) names neither, the game loads
/// neither, and Godot's bake does not read them. Their PNGs under `art/` are what is used.
const NOT_BAKED: [(&str, &str); 2] = [
    (
        "art/logo.svg",
        "the wordmark, whose title and subtitle are text",
    ),
    (
        "art/icon_stroller.svg",
        "the stroller badge, whose sleeping z's are text",
    ),
];

#[test]
fn every_drawing_of_the_game_is_painted() {
    fn walk(folder: &Path, found: &mut Vec<PathBuf>) {
        for entry in fs::read_dir(folder).unwrap() {
            let path = entry.unwrap().path();
            if path.is_dir() {
                walk(&path, found);
            } else if path.extension().is_some_and(|e| e == "svg") {
                found.push(path);
            }
        }
    }
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let mut drawings = Vec::new();
    walk(&root.join("art"), &mut drawings);
    assert!(!drawings.is_empty());
    for path in &drawings {
        let text = fs::read_to_string(path).unwrap();
        let painted = rasterize(&text);
        match NOT_BAKED.iter().find(|(file, _)| path.ends_with(file)) {
            None => {
                painted.unwrap_or_else(|e| panic!("{}: {e}", path.display()));
            }
            Some((file, why)) => assert!(
                painted.as_ref().is_err_and(|e| e.contains("<text>")),
                "{file} stands on the list as {why}, and is not refused for a text: {painted:?}"
            ),
        }
    }
    for (file, _) in NOT_BAKED {
        assert!(
            drawings.iter().any(|path| path.ends_with(file)),
            "{file} is gone"
        );
    }
}
