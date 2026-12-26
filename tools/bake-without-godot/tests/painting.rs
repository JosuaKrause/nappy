//! What the painter does as Godot's loader does, each on a drawing made for it, and that every
//! drawing of the game is one it can paint.

use std::fs;
use std::path::Path;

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
fn what_is_not_painted_stops_the_bake_and_is_named() {
    let text = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"4\" height=\"4\">\
        <mask id=\"m\"><rect width=\"4\" height=\"4\" fill=\"#fff\"/></mask>\
        <rect width=\"2\" height=\"2\" mask=\"url(#m)\"/></svg>";
    assert!(rasterize(text).unwrap_err().contains("mask"));
}

#[test]
fn every_drawing_of_the_game_is_painted() {
    fn walk(folder: &Path, painted: &mut usize) {
        for entry in fs::read_dir(folder).unwrap() {
            let path = entry.unwrap().path();
            if path.is_dir() {
                walk(&path, painted);
            } else if path.extension().is_some_and(|e| e == "svg") {
                let text = fs::read_to_string(&path).unwrap();
                rasterize(&text).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
                *painted += 1;
            }
        }
    }
    let mut painted = 0;
    walk(
        &Path::new(env!("CARGO_MANIFEST_DIR")).join("../../art"),
        &mut painted,
    );
    assert!(painted > 0);
}
