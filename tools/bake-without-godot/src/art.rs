//! **The rules of the art that only the bake can read**: of the pictures drawn as SVGs, which nothing but the bake's
//! painter makes into pixels. Each is read as the bake reads it (`bake::member_picture`), one picture at a time, and
//! nothing is baked. The rules of the pictures that are PNGs stand beside the part whose numbers they compare with,
//! in `game/`.
//!
//! Carried over from `tests/test_closure_marker.gd`, `tests/test_visuals.gd`, `tests/test_hint_pictures.gd`,
//! `tests/test_event_views.gd`, `tests/test_atlas_events.gd`, `tests/test_atlas_library.gd` and
//! `tests/test_atlas_ground.gd`.

use std::fs;
use std::path::{Path, PathBuf};
use std::rc::Rc;

use base::{CitySizes, StreetLattice};
use rows::{EventCatalogue, event_pictures};

use crate::bake::member_picture;
use crate::membership;
use crate::pack::Rect;
use crate::picture::Picture;

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../..")
}

/// The picture the default bake lays for the member at `path`.
fn member(path: &str) -> Picture {
    member_picture(&root(), path, false, false).unwrap_or_else(|why| panic!("{why}"))
}

fn alpha(picture: &Picture, x: i32, y: i32) -> u8 {
    picture.data[picture.at(x, y) + 3]
}

/// The smallest rectangle round the pixels of `picture` whose alpha is `least` or more.
fn shown(picture: &Picture, least: u8) -> Rect {
    let mut ends: Option<(i32, i32, i32, i32)> = None;
    for y in 0..picture.height {
        for x in 0..picture.width {
            if alpha(picture, x, y) < least {
                continue;
            }
            let (left, top, right, bottom) = ends.unwrap_or((x, y, x + 1, y + 1));
            ends = Some((left.min(x), top.min(y), right.max(x + 1), bottom.max(y + 1)));
        }
    }
    let (left, top, right, bottom) = ends.expect("something drawn");
    Rect {
        x: left,
        y: top,
        w: right - left,
        h: bottom - top,
    }
}

/// The most transparent and the least transparent pixel of a picture.
fn alphas(picture: &Picture) -> (u8, u8) {
    let all = picture.data.iter().skip(3).step_by(4);
    all.fold((u8::MAX, 0), |(low, high), &a| (low.min(a), high.max(a)))
}

/// The pictures of what each closure leaves in the road come in pairs: the one that lies across the screen is wider
/// than tall, and its `_vertical` twin, lying down it, taller than wide, and tall enough for the length of road the
/// across picture spans, since a cause lying down the screen covers that length up from its feet.
#[test]
fn what_a_closure_leaves_in_the_road_lies_the_way_it_is_named() {
    let folder = root().join("art/closures");
    let mut pairs = 0;
    for entry in fs::read_dir(folder).expect("the closures' folder") {
        let file = entry.expect("a file").file_name();
        let Some(cause) = file.to_str().and_then(|f| f.strip_suffix("_vertical.svg")) else {
            continue;
        };
        pairs += 1;
        let across = member(&format!("art/closures/{cause}.svg"));
        let down = member(&format!("art/closures/{cause}_vertical.svg"));
        let (wide, tall) = (shown(&across, 1), shown(&down, 1));
        assert!(
            wide.w > wide.h,
            "{cause}: it does not lie across the screen"
        );
        assert!(
            tall.h > tall.w,
            "{cause}_vertical: it does not lie down the screen"
        );
        assert!(
            down.height >= across.width,
            "{cause}_vertical: {} px tall holds no {} px of road",
            down.height,
            across.width
        );
    }
    assert!(pairs >= 3, "only {pairs} causes");
}

/// The baby's cues are drawn over the pram on a canvas wider than the outlined glyph, so that no stroke is cut off at
/// its edge: the outermost row and column carry no part of it.
#[test]
fn the_babys_cues_keep_a_clear_border() {
    for cue in ["baby_zzz", "baby_fuss", "baby_cry"] {
        let picture = member(&format!("art/props/{cue}.svg"));
        let (w, h) = (picture.width, picture.height);
        let edge = (0..w)
            .flat_map(|x| [(x, 0), (x, h - 1)])
            .chain((0..h).flat_map(|y| [(0, y), (w - 1, y)]));
        for (x, y) in edge {
            assert!(
                alpha(&picture, x, y) <= 2,
                "{cue}: its stroke reaches the edge of its canvas at ({x}, {y})"
            );
        }
    }
}

/// A ground decal is placed by its canvas's middle and a standing thing by its canvas's bottom, so where the drawing
/// sits inside its canvas is where it sits in the world.
#[test]
fn a_prop_sits_on_the_point_it_is_drawn_from() {
    let bollard = member("art/props/bollard.svg");
    let at = shown(&bollard, 3);
    let off = (
        f64::from(at.x) + f64::from(at.w) / 2.0 - f64::from(bollard.width) / 2.0,
        f64::from(at.y) + f64::from(at.h) / 2.0 - f64::from(bollard.height) / 2.0,
    );
    assert!(
        off.0.hypot(off.1) <= 1.5,
        "the bollard is drawn {off:?} px off the middle of its canvas"
    );
    for tree in ["tree_a", "tree_b"] {
        let picture = member(&format!("art/props/{tree}.svg"));
        let (least, most) = alphas(&picture);
        assert!(
            least <= 2 && most >= 243,
            "{tree}: no solid art with clear air round it"
        );
        let at = shown(&picture, 3);
        assert_eq!(
            at.y + at.h,
            picture.height,
            "{tree} does not stand on the bottom of its canvas"
        );
    }
    // The pit a street tree stands in is ground: a clear pixel would show the paving through the soil.
    let (least, _) = alphas(&member("art/props/tree_pit.svg"));
    assert!(least >= 253, "the tree pit has a hole in it");
}

/// The grass is put together from layers of one tile: the base under all covers it whole, and a clump laid over it is
/// clear where it is not drawn, or it would paint the base out. The ground that was spoiled is a tile of its own, and
/// covers its cell.
#[test]
fn the_grass_layers_keep_their_tile_and_the_base_covers_it() {
    let layer = |name: &str| member(&format!("art/tiles/layers/{name}.svg"));
    for name in [
        "grass_base",
        "grass_feature_a",
        "grass_feature_b",
        "grass_feature_c",
    ] {
        let picture = layer(name);
        assert_eq!((picture.width, picture.height), (32, 32), "{name}");
        let (least, most) = alphas(&picture);
        if name == "grass_base" {
            assert!(least >= 253, "{name}: a hole in every tile built on it");
        } else {
            assert!(
                least <= 2 && most >= 243,
                "{name}: no detail over clear air"
            );
        }
    }
    let (least, _) = alphas(&member("art/tiles/spoiled.svg"));
    assert!(least >= 253, "the spoiled ground has a hole in it");
}

/// The chalk mark stands in the hint's bubble alone: the part the bubble shows holds every pixel the drawing has, with
/// no more than two to spare on any side.
#[test]
fn the_part_of_the_chalk_mark_a_hint_shows_holds_the_whole_mark() {
    let mark = member("art/props/chalk_mark.svg");
    let drawn = shown(&mark, 1);
    let part = hints::CHALK_DRAWING;
    let (left, top) = (part.position.x(), part.position.y());
    let (right, bottom) = (part.end().x(), part.end().y());
    let held = [
        f64::from(drawn.x) - left,
        f64::from(drawn.y) - top,
        right - f64::from(drawn.x + drawn.w),
        bottom - f64::from(drawn.y + drawn.h),
    ];
    assert!(
        held.iter().all(|spare| (0.0..=2.0).contains(spare)),
        "the bubble shows {part:?} of the mark, which is drawn at {drawn:?}: {held:?} to spare"
    );
}

/// The pelican cyclist stays SVG: the bake rasterizes it like any SVG, and it is never a converted PNG ("converted to
/// PNG during atlas creation but otherwise it will always stay SVG never become a converted PNG", inbox #437 in
/// minty-hedgehog). A PNG reaches the game two ways, and neither may hold one.
#[test]
fn the_pelican_has_no_png() {
    let events = root().join("art/events");
    let mut views = 0;
    for entry in fs::read_dir(events).expect("the events' folder") {
        let file = entry.expect("a file").file_name();
        let Some(file) = file.to_str().filter(|f| f.starts_with("pelican")) else {
            continue;
        };
        views += 1;
        let transfer = membership::illustrated_path(&format!("art/events/{file}")).expect("an SVG");
        assert!(!root().join(&transfer).exists(), "{transfer}");
    }
    assert!(views >= 10, "only {views} pictures of the pelican");
    let mut folders = vec![root().join("art/illustrated")];
    while let Some(folder) = folders.pop() {
        for entry in fs::read_dir(folder).expect("a folder of the art") {
            let path = entry.expect("a file").path();
            if path.is_dir() {
                folders.push(path);
                continue;
            }
            let name = path.file_name().and_then(|n| n.to_str()).unwrap_or("");
            assert!(!name.contains("pelican"), "{}", path.display());
        }
    }
}

/// Carried over from `tests/test_atlas_library.gd`: a PNG stands in for its own SVG and for no other. No two members
/// share a transfer's path and each keeps its source's own name, state and view included, so a view with no PNG of its
/// own draws its own SVG and never a neighbour's picture.
#[test]
fn every_svg_has_a_transfer_of_its_own_name() {
    let text = fs::read_to_string(root().join("assets/atlases/membership.json")).expect("the file");
    let groups = membership::read(&text, false).expect("a membership");
    let mut claimed = std::collections::BTreeSet::new();
    for member in groups.values().flat_map(|group| &group.members) {
        let Some(transfer) = membership::illustrated_path(member) else {
            continue;
        };
        let stem = |path: &str| Path::new(path).file_stem().map(ToOwned::to_owned);
        assert_eq!(stem(member), stem(&transfer), "{member}");
        assert!(
            claimed.insert(transfer.clone()),
            "two sources at {transfer}"
        );
    }
    assert!(claimed.len() > 300, "only {} SVGs", claimed.len());
    for view in ["thing_side", "thing_side_b", "thing_front_diagonal"] {
        assert_eq!(
            membership::illustrated_path(&format!("art/made_up/{view}.svg")),
            Some(format!("art/illustrated/svg-transfer/made_up/{view}.png"))
        );
    }
}

/// The unmarked van and the army truck are drawn from these pictures, which stand with their canvas's bottom on the
/// ground: seen from an end or at a slant, the lowest of the body and its wheels is within 8 px of it, or the vehicle
/// floats over its own shadow.
#[test]
fn a_drawn_vehicle_stands_at_the_bottom_of_its_canvas() {
    for (views, wheels) in [
        (
            event_pictures::UNMARKED_VAN_BY_VIEW,
            event_pictures::UNMARKED_VAN_WHEELS_BY_VIEW,
        ),
        (
            event_pictures::ARMY_TRUCK_BY_VIEW,
            event_pictures::ARMY_TRUCK_WHEELS_BY_VIEW,
        ),
    ] {
        for &(view, body) in views.iter().filter(|(view, _)| *view != "side") {
            let wheels = wheels.iter().find(|(of, _)| *of == view);
            let (_, wheels) = wheels.expect("wheels for every view");
            let picture = member(&format!("art/{body}.svg"));
            let under = member(&format!("art/{wheels}.svg"));
            let lowest = |of: &Picture| {
                let at = shown(of, 1);
                at.y + at.h
            };
            let gap = picture.height - lowest(&picture).max(lowest(&under));
            assert!(
                gap <= 8,
                "{body} stands {gap} px over the bottom of its canvas"
            );
        }
    }
}

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

/// The unmarked van collides as long as its side picture is, bumper to bumper, and as wide as it is seen from either
/// end, flank to flank, within a px once the outline's px on either side is taken off. The raid's van and the
/// escape's are one body.
#[test]
fn the_unmarked_vans_body_is_as_long_and_wide_as_its_pictures() {
    let ink = |picture: &str| f64::from(shown(&member(&format!("art/{picture}.svg")), 1).w) - 2.0;
    let length = ink(event_pictures::UNMARKED_VAN);
    let widths = [
        ink(event_pictures::UNMARKED_VAN_FRONT),
        ink(event_pictures::UNMARKED_VAN_BACK),
    ];
    let rows = catalogue();
    let abduction = rows.by_id("abduction").expect("the row");
    for van in [&abduction, rows.escape_van()] {
        let shape = van.ground_shape().expect("a body");
        let along = (shape.spine_half_length() + shape.rounding_radius()) * 2.0;
        let across = shape.rounding_radius() * 2.0;
        assert!(
            (along - length).abs() <= 1.0,
            "{}: {along} px along its heading, its picture {length}",
            van.id()
        );
        for width in widths {
            assert!(
                (across - width).abs() <= 1.0,
                "{}: {across} px across, its picture {width}",
                van.id()
            );
        }
    }
}

/// The food cart lies along its curb and meets the ground inside its body, in the picture of either street: what its
/// bottom three rows show is no wider than twice what it obstructs as. Its umbrella may reach further.
#[test]
fn the_food_cart_meets_the_ground_inside_its_body() {
    let row = catalogue().by_id("food_cart").expect("the row");
    let most = row.obstructs_within() * 2.0;
    for picture in [event_pictures::FOOD_CART, event_pictures::FOOD_CART_END] {
        let art = member(&format!("art/{picture}.svg"));
        let at = shown(&art, 1);
        let columns: Vec<i32> = (at.y + at.h - 3..at.y + at.h)
            .flat_map(|y| (0..art.width).map(move |x| (x, y)))
            .filter(|&(x, y)| alpha(&art, x, y) >= 128)
            .map(|(x, _)| x)
            .collect();
        let left = columns.iter().min().expect("something on the ground");
        let right = columns.iter().max().expect("something on the ground");
        let width = right - left + 1;
        assert!(
            f64::from(width) <= most,
            "{picture} meets the ground across {width} px, its body {most}"
        );
    }
}
