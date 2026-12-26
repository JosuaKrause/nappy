//! What stands and lies in a park against the pictures it names, carried over from `tests/test_park_things.gd`:
//! every picture it can name is on the family's page, every picture installed is named by it, and each lies where
//! the scripts that rendered it say; which piece of hedge a tile gets is held to what the render built under that
//! name, and that there is one for each tile the game's streets have, since a park that takes a street in has its
//! tiles in its rim.

use std::collections::BTreeSet;

use base::{Json, Rect, StreetLattice, Vec2, city_sizes::CitySizes, tuning};

use super::*;
use crate::city_kit::drawn_art;

const PICTURES_AT: &str = "illustrated/park-things";
const SHADOWS_AT: &str = "illustrated/long-shadows";
const ALONE: &[&str] = &[
    "gatepost",
    "park_lamp",
    "round_bed",
    "long_bed",
    "fountain",
    "fountain_large",
    "statue",
    "swing",
    "slide",
    "seesaw",
    "sandbox",
    "pond",
];
const PARTS: &[&str] = &["first", "middle", "last", "path"];
const SIDES: &[&str] = &["n", "s", "w", "e"];

/// Every tile a hedge can stand on in the game's city: the sides it goes on, and how long the tile is along it.
/// A corner is a block's own tile; a straight piece or an end lies on that or on any tile of the street it runs
/// across.
fn rim_tiles() -> Vec<(i64, i64)> {
    let corners = [EAST | SOUTH, WEST | SOUTH, EAST | NORTH, WEST | NORTH];
    let mut tiles: Vec<(i64, i64)> = corners.map(|links| (links, tuning::TILE_SIZE)).to_vec();
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let ways = [
        ([WEST | EAST, EAST, WEST], lattice.up()),
        ([NORTH | SOUTH, SOUTH, NORTH], lattice.across()),
    ];
    for (of_way, street) in ways {
        for links in of_way {
            for coordinate in 0..street.period() {
                let tile = (links, street.axis().size_of(coordinate) as i64);
                if !tiles.contains(&tile) {
                    tiles.push(tile);
                }
            }
        }
    }
    tiles
}

fn pictures() -> BTreeSet<String> {
    let mut named = BTreeSet::new();
    let more = [
        "park_lamp_lit",
        "park_lamp_glass",
        "sandbox_front",
        "pit",
        "round_wide",
    ];
    for thing in ALONE.iter().chain(TREES).chain(&more) {
        named.insert(picture(thing));
    }
    for (links, long) in rim_tiles() {
        for low in [false, true] {
            for turn in 0..3 {
                named.insert(hedge(links, low, long, turn));
            }
        }
    }
    for frame in 0..WATER_FRAMES {
        named.insert(water("fountain", frame));
        named.insert(water("fountain_large", frame));
    }
    for breath in BREATHS {
        for frame in 0..RIPPLE_FRAMES {
            named.insert(ripple(breath, frame));
        }
    }
    for side in SIDES {
        named.insert(opening(side));
        for part in PARTS {
            named.insert(way_in(side, part));
        }
    }
    for &(clump, _) in REEDS {
        named.insert(reeds(clump));
    }
    named
}

fn shadows() -> BTreeSet<String> {
    let mut named = BTreeSet::new();
    for thing in ALONE.iter().chain(TREES) {
        if *thing != "gatepost" {
            named.insert(shadow(thing));
        }
    }
    for &(clump, _) in REEDS {
        named.insert(shadow(&format!("pond_reeds_{clump}")));
    }
    for low in [false, true] {
        for (links, long) in rim_tiles() {
            named.insert(hedge_shadow(links, low, long, false));
        }
        let under = hedge_shadow(NORTH | SOUTH, low, tuning::TILE_SIZE, true);
        named.insert(under);
    }
    named
}

fn same_set(named: &BTreeSet<String>, folder: &str, beginning: &str, page: &str) {
    let baked = drawn_art::members_of(page);
    let missing: Vec<&String> = named
        .iter()
        .filter(|region| !drawn_art::has_picture(region) || !baked.contains(*region))
        .collect();
    assert!(
        missing.is_empty(),
        "every picture the table names is baked ({} named, not {missing:?})",
        named.len()
    );
    let unnamed: Vec<String> = drawn_art::pictures_in(folder)
        .into_iter()
        .filter(|file| file.starts_with(beginning))
        .filter(|file| !named.contains(&format!("{folder}/{file}")))
        .collect();
    assert!(
        unnamed.is_empty(),
        "and every picture installed is named by it (not {unnamed:?})"
    );
}

#[test]
fn names_and_pictures_are_the_same_set() {
    same_set(&pictures(), PICTURES_AT, "", "park");
    same_set(&shadows(), SHADOWS_AT, "in_park_", "shadows");
}

fn written() -> Json {
    drawn_art::json(&format!("{PICTURES_AT}/places.json"))
}

fn pair(value: Option<&Json>) -> Vec2 {
    match drawn_art::numbers(value)[..] {
        [x, y] => Vec2::new(x, y),
        _ => Vec2::INF,
    }
}

/// The ground point of the group that lists the picture `region`.
fn point_of(groups: Option<&Json>, region: &str) -> Vec2 {
    let file = region.rsplit('/').next().expect("a name");
    let groups = groups.and_then(Json::as_record).expect("groups");
    for (_, place) in groups.iter() {
        let names = place.get("names").and_then(Json::as_list).expect("names");
        if names.iter().any(|name| name.as_str() == Some(file)) {
            return pair(place.get("ground"));
        }
    }
    Vec2::INF
}

#[test]
fn every_ground_point_is_the_renders() {
    let written = written();
    let mut unlike = Vec::new();
    for region in pictures() {
        if ground(&region) != point_of(written.get("pictures"), &region) {
            unlike.push(region);
        }
    }
    for region in shadows() {
        if shadow_ground(&region) != point_of(written.get("shadows"), &region) {
            unlike.push(region);
        }
    }
    let clumps = written.get("reeds").expect("the clumps");
    for &(clump, at) in REEDS {
        if at != pair(clumps.get(clump)) {
            unlike.push(clump.to_owned());
        }
    }
    assert!(
        unlike.is_empty(),
        "every ground point is the render's (not {unlike:?})"
    );
}

/// `hedges` says of each picture which hedge it is: the sides it goes on, how long its tile is and where the post
/// beside it stands.
#[test]
fn a_tile_gets_the_piece_built_for_it() {
    let written = written();
    let hedges = written
        .get("hedges")
        .and_then(Json::as_record)
        .expect("the hedges");
    let mut unlike = Vec::new();
    for (piece, built) in hedges.iter() {
        let whole = |key: &str| built.get(key).and_then(Json::as_i64).expect("a number");
        let (links, long) = (whole("links"), whole("long"));
        let low = built.get("low").and_then(Json::as_bool).expect("a flag");
        let lettered = piece.len() > 1 && piece[piece.len() - 2..].starts_with('_');
        let turn = if lettered {
            piece
                .chars()
                .next_back()
                .and_then(|letter| "abc".find(letter))
                .map_or(0, |at| at as i64)
        } else {
            0
        };
        let named = hedge(links, low, long, turn);
        let post_is_right = built
            .get("post")
            .is_none_or(|post| gatepost_at(links, long) == pair(Some(post)));
        if named != picture(piece) || !post_is_right {
            unlike.push(piece.clone());
        }
    }
    assert!(
        !hedges.is_empty() && unlike.is_empty(),
        "a tile gets the hedge that goes on where it does, its post at the way in (not {unlike:?})"
    );
}

/// The post stands half the tile's length from its middle, so a tile one px longer puts it half a px further out,
/// an odd length too.
#[test]
fn a_gatepost_stands_half_the_tile_from_its_middle() {
    for (links, further) in [(WEST, Vec2::new(0.5, 0.0)), (NORTH, Vec2::new(0.0, 0.5))] {
        assert_eq!(gatepost_at(links, 41) - gatepost_at(links, 40), further);
    }
}

#[test]
fn the_water_is_timed_as_it_was_shown() {
    let written = written();
    let timed = |key: &str| {
        written
            .get("times")
            .and_then(|times| times.get(key))
            .and_then(Json::as_f64)
            .expect("a time")
    };
    assert_eq!(
        (
            timed("picture_seconds"),
            timed("breath_every"),
            timed("breath_step")
        ),
        (PICTURE_SECONDS, BREATH_EVERY as f64, BREATH_STEP as f64),
        "the water moves as fast as in the clip the player judges"
    );
}

/// `things` says of each model the ground it covers, from its left and far edge to its right and near one. A
/// seesaw's foot is all its plank hangs over, and a slide's goes on to the end of its chute.
#[test]
fn a_foot_is_what_the_model_covers() {
    let written = written();
    let things = written.get("things").expect("the models");
    let mut unlike = Vec::new();
    for &(thing, foot) in FEET {
        let covers = things.get(thing).and_then(|model| model.get("covers"));
        let sides = match drawn_art::numbers(covers)[..] {
            [left, top, right, bottom] => [left, top, right, bottom],
            _ => [0.0; 4],
        };
        let [left, top, right, bottom] = sides;
        let (from, to) = (Vec2::new(left, top), Vec2::new(right, bottom));
        let model = Rect::at(from, to - from);
        let reaches_on = ["seesaw", "slide"].contains(&thing) && foot.grow(0.01).encloses(model);
        if !foot.is_equal_approx(model) && !reaches_on {
            unlike.push(thing);
        }
    }
    assert!(
        things.get("park_oak").is_some() && unlike.is_empty(),
        "each foot is the ground its model covers (not {unlike:?})"
    );
}

/// What a tree hides is asked of its outline (`tree_covers()`): it covers what the picture's own px do, but for
/// the roughness of strips 8 px high, a tenth of the picture or for the small bush a strip's worth.
#[test]
fn a_trees_outline_is_its_pictures() {
    for kind in TREES {
        let region = picture(kind);
        let image = drawn_art::picture(&region);
        let (mut opaque, mut unlike) = (0, 0);
        for y in 0..image.height() {
            for x in 0..image.width() {
                let is_drawn = image.alpha(x, y) > 0.5;
                let at = Vec2::new(x as f64 + 0.5, y as f64 + 0.5) - ground(&region);
                opaque += i64::from(is_drawn);
                unlike += i64::from(is_drawn != tree_covers(kind, at));
            }
        }
        let roughness = (opaque as f64 * 0.13).max(8.0 * tree_drawn(kind).size.x());
        assert!(
            opaque > 0 && unlike as f64 <= roughness,
            "'{kind}' covers what its picture does ({unlike} of {opaque} px differ)"
        );
    }
}

/// The swings somebody is on are drawn in place of the whole ones, on the same canvas.
#[test]
fn the_swings_with_somebody_on_them_are_as_large_as_the_empty_ones() {
    for (taken, whole) in [
        (SWINGS_TAKEN, picture("swing")),
        (SWINGS_TAKEN_SHADOW, shadow("swing")),
    ] {
        let (taken, whole) = (drawn_art::picture(taken), drawn_art::picture(&whole));
        assert_eq!(
            (taken.width(), taken.height()),
            (whole.width(), whole.height())
        );
    }
}
