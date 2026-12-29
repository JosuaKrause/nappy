//! The pictures the old game puts together as it starts, made here once instead, so that the new game
//! composes none: the grass with its clumps and each curb in the route's yellow, on the ground's page, and
//! the mountain above its foot, on the page the mountain is on. Each has a name of its own.
//!
//! Replaces the composing of `src/visuals/ground_layers.gd`, to the pixel: `tests/composed.rs` holds the
//! grass and the curbs to what that script makes (`game/recordings/bake/ask.sh`).

use std::fs;
use std::path::Path;

use base::{CellRect, Color, Random, hash, palette};
use rows::ground_kit;
use serde_json::Value;

use crate::pack::Rect;
use crate::picture::Picture;

/// The group whose page these pictures stand on, `GroundLayers.ATLAS_GROUP`.
pub const GROUP: &str = "ground";

/// The grass is one of so many tiles by its place (`GroundLayers.GRASS_VARIANTS`).
pub const GRASS_VARIANTS: i64 = 8;

/// The names the grass is under, one for each of the two numbers of ground that share its pictures.
const GRASS_NAMES: [&str; 2] = ["tiles/grass", "tiles/forest"];

/// How far a route's curbstone is moved toward the yellow (`GroundLayers.ROUTE_KERB_TINT_ALPHA`).
const ROUTE_KERB_TINT_ALPHA: f64 = 0.45;

/// Which layers the grass is put together from.
pub(crate) const RECIPE: &str = "assets/ground_layers.json";
/// Where those layers are on the page, by their file's name.
const LAYERS: &str = "tiles/layers/";
/// A tile of ground, in px.
const TILE: i32 = 32;

/// The mountain's picture, and the new name for all of it but its foot.
const MOUNTAIN: &str = "illustrated/city-edge/mountain";
const MOUNTAIN_UPPER: &str = "illustrated/city-edge/mountain_upper";
/// How high that upper part is (`assets/ground_tileset.tres`, the source of the mountain).
const MOUNTAIN_UPPER_HIGH: i32 = 352;

/// What is added to the ground's page.
#[derive(Debug, Default)]
pub struct Composed {
    /// Each picture to lay on the page, under every name it goes by.
    pub pictures: Vec<(Vec<String>, Picture)>,
    pub aliases: Vec<Alias>,
}

/// A further name for a picture that is on the page, or for its upper part.
#[derive(Debug, PartialEq, Eq)]
pub struct Alias {
    pub name: String,
    pub of: String,
    /// The rows from the top that the name stands for, where it is not all of them.
    pub high: Option<i32>,
}

/// Puts together what the ground's page owes beside its members. `find` answers with a member by the name
/// it is baked under. The local bake from the drawings (`svg_mode`) has the grass as whole tiles, so its
/// eight names all stand for that tile, as the old game shows it there.
///
/// # Errors
/// Names the picture or the recipe that is missing or is not what it should be.
pub fn make<'a>(
    root: &Path,
    find: impl Fn(&str) -> Option<&'a Picture>,
    svg_mode: bool,
) -> Result<Composed, String> {
    let need = |name: &str, what: &str| {
        find(name).ok_or_else(|| format!("the ground's page has no {name}, which {what} needs"))
    };
    let mut made = Composed::default();

    if svg_mode {
        for whole in GRASS_NAMES {
            need(whole, "the grass")?;
            for variant in 0..GRASS_VARIANTS {
                made.aliases.push(Alias {
                    name: format!("{whole}_{variant}"),
                    of: whole.to_owned(),
                    high: None,
                });
            }
        }
    } else {
        let (base_name, feature_names) = recipe(root)?;
        let tile = |name: &str| {
            let picture = need(name, "the grass")?;
            if (picture.width, picture.height) != (TILE, TILE) {
                return Err(format!("{name} is not a tile of {TILE} by {TILE}"));
            }
            Ok(picture)
        };
        let base = tile(&base_name)?;
        let features = feature_names
            .iter()
            .map(|name| tile(name))
            .collect::<Result<Vec<_>, _>>()?;
        for variant in 0..GRASS_VARIANTS {
            let names = GRASS_NAMES.map(|name| format!("{name}_{variant}"));
            made.pictures
                .push((names.to_vec(), grass_variant(base, &features, variant)));
        }
    }

    for curb in ground_kit::names() {
        if ground_kit::tinted_source_of(curb) == ground_kit::source_of(curb) {
            continue;
        }
        let plain = need(
            &format!("{}{curb}", ground_kit::FOLDER),
            "the route's yellow",
        )?;
        let name = format!("{}{curb}_on_the_route", ground_kit::FOLDER);
        made.pictures
            .push((vec![name], tinted(plain, ground_kit::tinted_part(curb))));
    }

    Ok(made)
}

/// The mountain above its foot, for the page the mountain is on, whichever that is; none for every other. `find` answers
/// with a member of the page.
///
/// # Errors
/// Where the mountain is too low to have a foot.
pub fn mountain_above_its_foot<'a>(
    find: impl Fn(&str) -> Option<&'a Picture>,
) -> Result<Option<Alias>, String> {
    let Some(mountain) = find(MOUNTAIN) else {
        return Ok(None);
    };
    if mountain.height < MOUNTAIN_UPPER_HIGH {
        return Err(format!(
            "{MOUNTAIN} is less than {MOUNTAIN_UPPER_HIGH} high"
        ));
    }
    Ok(Some(Alias {
        name: MOUNTAIN_UPPER.to_owned(),
        of: MOUNTAIN.to_owned(),
        high: Some(MOUNTAIN_UPPER_HIGH),
    }))
}

/// The region names of the grass's base and of its clumps, in the recipe's order, which the draws go by.
fn recipe(root: &Path) -> Result<(String, Vec<String>), String> {
    let text = fs::read_to_string(root.join(RECIPE)).map_err(|e| format!("no {RECIPE}: {e}"))?;
    let recipe: Value = serde_json::from_str(&text).map_err(|e| format!("{RECIPE}: {e}"))?;
    let region = |kind: &str, name: Option<&str>| {
        name.and_then(|name| recipe[kind][name].as_str())
            .map(|file| format!("{LAYERS}{}", file.trim_end_matches(".png")))
            .ok_or_else(|| format!("{RECIPE} names no file for a layer of its {kind}"))
    };
    let base = region("bases", Some("grass"))?;
    let features = recipe["grass_features"]
        .as_array()
        .filter(|features| !features.is_empty())
        .ok_or_else(|| format!("{RECIPE} lists no grass_features"))?
        .iter()
        .map(|name| region("components", name.as_str()))
        .collect::<Result<_, _>>()?;
    Ok((base, features))
}

/// `GroundLayers._grass_variant()`: the base with `variant % 3` clumps over it, each whole inside the tile,
/// drawn from a generator of the variant's own.
#[must_use]
pub fn grass_variant(base: &Picture, features: &[&Picture], variant: i64) -> Picture {
    let mut tile = base.clone();
    let mut rng = Random::new(hash::hash_text(&format!("grass-variant:{variant}")));
    let last = i64::try_from(features.len()).unwrap_or(0) - 1;
    for _ in 0..variant % 3 {
        let which = usize::try_from(rng.randi_range(0, last)).unwrap_or(0);
        let feature = features[which];
        let Some(used) = feature.used_rect() else {
            continue;
        };
        let across = rng.randi_range(0, i64::from(tile.width - used.w));
        let down = rng.randi_range(0, i64::from(tile.height - used.h));
        let at = |place: i64| i32::try_from(place).unwrap_or(0);
        tile.blend(feature, used, at(across), at(down));
    }
    tile
}

/// `GroundLayers._tinted()`: every pixel of `part` with something drawn in it moved toward the route's
/// yellow, keeping how solid it is.
#[must_use]
pub fn tinted(curb: &Picture, part: CellRect) -> Picture {
    let mut tinted = curb.clone();
    let part = Rect {
        x: part.position.x,
        y: part.position.y,
        w: part.size.x,
        h: part.size.y,
    };
    tinted.change(part, |pixel| {
        if pixel.a == 0.0 {
            return None;
        }
        let color = pixel.lerp(palette::ROUTE_KERB_TINT, ROUTE_KERB_TINT_ALPHA);
        Some(Color {
            a: pixel.a,
            ..color
        })
    });
    tinted
}
