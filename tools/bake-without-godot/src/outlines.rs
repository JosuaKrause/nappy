//! The outlines of what stands on a roof, for the shadows it throws: the record `roof_outlines` of the file
//! that holds the pictures' sizes, which the new game reads since it has no pixels of its own.
//!
//! The tracing follows the engine's `scene/resources/bit_map.cpp` (`BitMap.opaque_to_polygons()`), in 32
//! bits as the engine does; its notice stands in `LICENSE-godot.txt` beside the crate. `tests/outlines.rs`
//! holds it to what the engine answers for every picture of the record.

use std::collections::BTreeMap;

use base::{Cell, Vec2};
use serde_json::{Map, Value, json};

use crate::picture::Picture;

/// The group whose page these pictures stand on (`RoofSilhouettes.ATLAS_GROUP`).
pub const GROUP: &str = "buildings";

/// Every picture whose outline is traced: all that stands on a roof but the duct, whose shadow is a box
/// (`Building.CASTS_ITS_OUTLINE`).
pub const TRACED: [&str; 11] = [
    "buildings/power_station_stack",
    "illustrated/roof-equipment/condenser",
    "illustrated/roof-equipment/exhaust_fan",
    "illustrated/roof-equipment/hvac_large",
    "illustrated/roof-equipment/industrial_vent",
    "illustrated/roof-equipment/pipe_manifold",
    "illustrated/roof-equipment/service_bulkhead",
    "illustrated/roof-equipment/skylight_long",
    "illustrated/roof-equipment/skylight_pyramid",
    "illustrated/roof-equipment/vent_stack",
    "illustrated/roof-equipment/water_tank",
];

/// A px belongs to the thing, and not to a soft shade round its foot, where it is more than half opaque
/// (`RoofSilhouettes.SOLID_ALPHA`).
const SOLID_ALPHA: f64 = 0.5;
/// How far an outline may stand from the picture's own edge, in px (`RoofSilhouettes.OUTLINE_SLACK`).
const SLACK: f32 = 0.75;

/// The record's entries for the pictures of [`TRACED`]: under each name its outlines, each a flat list of
/// whole numbers `x, y, x, y, ...` from the picture's upper left corner. `find` answers with a member of the
/// buildings' page by its name.
///
/// # Errors
/// Names the picture that is on no page, or that has nothing solid in it.
pub fn record<'a>(
    find: impl Fn(&str) -> Option<&'a Picture>,
) -> Result<Map<String, Value>, String> {
    TRACED
        .iter()
        .map(|name| {
            let picture = find(name).ok_or_else(|| {
                format!("the buildings' page has no {name}, which the shadows on the roofs need")
            })?;
            let outlines = traced(picture);
            if outlines.is_empty() {
                return Err(format!("{name} has nothing solid to trace"));
            }
            Ok(((*name).to_owned(), json!(outlines)))
        })
        .collect()
}

/// The outlines of a picture's solid px, as flat lists of whole numbers.
#[must_use]
pub fn traced(picture: &Picture) -> Vec<Vec<i32>> {
    traced_with(picture, SLACK)
}

/// The same, with no corner left that stands less than `slack` px from the line past it.
fn traced_with(picture: &Picture, slack: f32) -> Vec<Vec<i32>> {
    let solid = Solid {
        wide: picture.width,
        high: picture.height,
        is_solid: picture
            .data
            .as_chunks::<4>()
            .0
            .iter()
            .map(|px| f64::from(px[3]) / 255.0 > SOLID_ALPHA)
            .collect(),
    };
    solid
        .outlines(slack)
        .iter()
        .map(|outline| {
            outline
                .iter()
                .flat_map(|at| [at.x as i32, at.y as i32])
                .collect()
        })
        .collect()
}

/// The solid px of a picture.
struct Solid {
    wide: i32,
    high: i32,
    is_solid: Vec<bool>,
}

impl Solid {
    fn at(&self, x: i32, y: i32) -> bool {
        (0..self.wide).contains(&x)
            && (0..self.high).contains(&y)
            && self.is_solid[(y * self.wide + x) as usize]
    }

    /// The outline of each patch of solid px that touch by a side or a corner, found row by row, with no
    /// corner that stands less than `slack` px from the line past it.
    fn outlines(&self, slack: f32) -> Vec<Vec<Vec2>> {
        let mut seen = vec![false; self.is_solid.len()];
        let mut found = Vec::new();
        for y in 0..self.high {
            for x in 0..self.wide {
                if !self.at(x, y) || seen[(y * self.wide + x) as usize] {
                    continue;
                }
                self.fill(x, y, &mut seen);
                for outline in self.walk_round(x, y) {
                    let least = self.wide.min(self.high) as f32;
                    let outline = reduced(outline, slack.min(least / 2.0));
                    if outline.len() >= 3 {
                        found.push(outline);
                    }
                }
            }
        }
        found
    }

    fn fill(&self, x: i32, y: i32, seen: &mut [bool]) {
        let mut open = vec![(x, y)];
        while let Some((x, y)) = open.pop() {
            let line = y * self.wide + x;
            if !self.at(x, y) || seen[line as usize] {
                continue;
            }
            seen[line as usize] = true;
            for (east, south) in [-1, 0, 1]
                .into_iter()
                .flat_map(|e| [-1, 0, 1].map(|s| (e, s)))
            {
                open.push((x + east, y + south));
            }
        }
    }

    /// Marching squares round one patch, from its first px on. Where two of its parts touch by a corner
    /// alone, what lies between two visits of that corner is an outline of its own.
    fn walk_round(&self, x: i32, y: i32) -> Vec<Vec<Vec2>> {
        let start = Cell::new(x, y);
        let (mut here, mut before) = (start, Cell::ZERO);
        let mut crossed: BTreeMap<(i32, i32), usize> = BTreeMap::new();
        let mut places: Vec<Vec2> = Vec::new();
        let mut found = vec![Vec::new()];
        loop {
            let (x, y) = (here.x, here.y);
            let square = u8::from(self.at(x - 1, y - 1))
                | u8::from(self.at(x, y - 1)) << 1
                | u8::from(self.at(x - 1, y)) << 2
                | u8::from(self.at(x, y)) << 3;
            let step = match square {
                1 | 5 | 13 => Cell::UP,
                8 | 10 | 11 => Cell::DOWN,
                4 | 12 | 14 => Cell::LEFT,
                2 | 3 | 7 => Cell::RIGHT,
                9 if before.x == 1 => Cell::DOWN,
                9 => Cell::UP,
                6 if before.y == 1 => Cell::LEFT,
                6 => Cell::RIGHT,
                _ => return Vec::new(),
            };
            if square == 6 || square == 9 {
                if let Some(since) = crossed.get(&(x, y)).copied() {
                    found.push(places.split_off(since));
                    crossed.retain(|_, at| *at <= since);
                } else {
                    crossed.insert((x, y), places.len());
                }
            }
            here += step;
            let at = Vec2::new(f64::from(here.x), f64::from(here.y));
            match places.last_mut() {
                Some(last) if step == before => *last = at,
                _ => places.push(at),
            }
            before = step;
            if here == start {
                break;
            }
        }
        found[0] = places;
        found
    }
}

fn reduced(places: Vec<Vec2>, slack: f32) -> Vec<Vec2> {
    if places.len() < 9 {
        return places;
    }
    let mut kept = straightened(&places, slack);
    let last = kept[kept.len() - 1];
    if last.y > kept[0].y && last.distance_to(kept[0]) < f64::from(slack * 0.5) {
        kept[0].y = last.y;
        kept.pop();
    }
    kept
}

/// The line through `places` with every place left out that lies within `slack` of the ones kept round it.
/// The farthest place begins the second half and is no end of the first, so the place before it is kept
/// too: the engine's own way.
fn straightened(places: &[Vec2], slack: f32) -> Vec<Vec2> {
    if places.len() < 3 {
        return places.to_vec();
    }
    let (first, last) = (places[0], places[places.len() - 1]);
    let (mut most, mut line) = (0.0, 0);
    for (at, place) in places.iter().enumerate().take(places.len() - 1).skip(1) {
        let far = distance_to_the_line(*place, first, last);
        if far > most {
            (most, line) = (far, at);
        }
    }
    if most <= slack {
        return vec![first, last];
    }
    let mut kept = straightened(&places[..line], slack);
    kept.extend(straightened(&places[line..], slack));
    kept
}

fn distance_to_the_line(place: Vec2, from: Vec2, to: Vec2) -> f32 {
    if from.x == to.x {
        return (place.x - to.x).abs();
    }
    if from.y == to.y {
        return (place.y - to.y).abs();
    }
    let slope = (to.y - from.y) / (to.x - from.x);
    let meets = from.y - slope * from.x;
    let far = f64::from((slope * place.x - place.y + meets).abs());
    (far / (f64::from(slope * slope) + 1.0).sqrt()) as f32
}

#[cfg(test)]
mod tests;
