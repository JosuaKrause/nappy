//! The shadow each thing that stands on a roof throws on flat ground, about its foot. Replaces
//! `src/city/roof_silhouettes.gd`.
//!
//! **The light stands to the north-east**: a point `h` px up a picture falls [`FALL`]` * h` to the west and as far to the
//! south. A duct is no upright thing but a low box along the roof, so it throws the shadow of the ground it covers; all else
//! throws the outline of its own picture, pressed flat along the light.
//!
//! **The outlines are a table the bake makes**, since a page has no pixels to read: the record `roof_outlines` of the data file
//! that also holds the pictures' sizes ([`rows::PictureSizes::read`]). See [`RoofSilhouettes::read`].

use crate::roof_units::{Furniture, STATION_STACK, TILE};
use base::{Json, OrderedMap, Rect, Vec2, floats, polygons};
use paint::{RoofOutlines, Shade, shade};

/// How far a point falls to the west, and to the south, for each px it stands up the picture: the modelled people's shadow
/// falls half their height each way, and their pictures show 0.766 px of height for each of the model's.
const FALL: f64 = 0.65;
/// How deep a thing is from front to back, in px of its picture: its shadow is its outline's and that of all up to so far
/// behind it, so that a cabinet's falls from its west side too and a chimney's is as broad as the chimney.
const DEPTH: f64 = 8.0;
/// A duct's height on the roof and half its width.
const DUCT_HEIGHT: f64 = 14.0;
const DUCT_HALF_WIDTH: f64 = 5.0;

/// Every picture whose outline the bake has to trace: all that stands on a roof but the duct.
pub fn traced_pictures() -> impl Iterator<Item = &'static str> {
    Furniture::ALL
        .into_iter()
        .filter(|kind| *kind != Furniture::DuctRun)
        .map(Furniture::picture)
        .chain([STATION_STACK])
}

/// The shadows of everything that stands on a roof, each worked out once.
#[derive(Clone, Debug, Default)]
pub struct RoofSilhouettes {
    /// Each picture's outlines about its foot, the middle of its lower edge.
    outlines: OrderedMap<String, Vec<Vec<Vec2>>>,
    /// What each throws at the size it is drawn on a roof.
    thrown: OrderedMap<String, (f64, Shade)>,
    ducts: Vec<Shade>,
}

impl RoofSilhouettes {
    /// Reads the table: under each name of [`traced_pictures`] the outlines of the picture's px that are at least half opaque,
    /// each a flat list of whole numbers `x, y, x, y, ...` from the picture's upper left corner, going round as
    /// `BitMap.opaque_to_polygons()` of the engine gives them with a slack of 0.75 px. `sizes` answers how large each picture
    /// is. Answers what is wrong with the table, as a sentence.
    pub fn read(file: &Json, sizes: &rows::PictureSizes) -> Result<Self, String> {
        let table = file.get("roof_outlines").and_then(Json::as_record);
        let table = table.ok_or("the record roof_outlines is missing")?;
        let mut outlines = OrderedMap::new();
        for name in traced_pictures() {
            let size = sizes.picture(name).map(|size| size.native.to_vec2());
            let size = size.ok_or_else(|| format!("the picture {name} has no size"))?;
            let foot = Vec2::new(size.x() * 0.5, size.y());
            let its = table.get(&name.to_owned()).and_then(Json::as_list);
            let its = its.ok_or_else(|| format!("the picture {name} has no outlines"))?;
            let about_its_foot = its.iter().map(|outline| places_of(outline, foot));
            let about_its_foot = about_its_foot.collect::<Option<Vec<_>>>();
            let about_its_foot = about_its_foot
                .ok_or_else(|| format!("an outline of the picture {name} is no list of places"))?;
            outlines.insert(name.to_owned(), about_its_foot);
        }
        Ok(Self::of(outlines))
    }

    fn of(outlines: OrderedMap<String, Vec<Vec<Vec2>>>) -> Self {
        let mut thrown = OrderedMap::new();
        let scales = Furniture::ALL.map(|kind| (kind.picture(), kind.scale()));
        for (name, scale) in scales.into_iter().chain([(STATION_STACK, 1.0)]) {
            if let Some(its) = outlines.get(&name.to_owned()) {
                thrown.insert(name.to_owned(), (scale, pressed(its, scale)));
            }
        }
        Self {
            outlines,
            thrown,
            ducts: (0..16).map(shadow_of_a_duct).collect(),
        }
    }
}

impl RoofOutlines for RoofSilhouettes {
    /// Nothing for a picture the table does not have.
    fn shadow_of(&self, picture: &str, scale: f64, links: Option<u32>) -> Shade {
        if let Some(links) = links {
            let duct = self.ducts.get(links as usize);
            return duct.cloned().unwrap_or_default();
        }
        let name = picture.to_owned();
        match self.thrown.get(&name) {
            Some((of, shade)) if *of == scale => shade.clone(),
            Some(_) | None => self
                .outlines
                .get(&name)
                .map_or_else(Shade::default, |its| pressed(its, scale)),
        }
    }
}

fn places_of(outline: &Json, foot: Vec2) -> Option<Vec<Vec2>> {
    let numbers = outline.as_list()?;
    let numbers: Option<Vec<f64>> = numbers.iter().map(Json::as_f64).collect();
    let numbers =
        numbers.filter(|numbers| numbers.len() >= 6 && numbers.len().is_multiple_of(2))?;
    let (places, _) = numbers.as_chunks::<2>();
    let about_the_foot = places.iter().map(|[x, y]| Vec2::new(*x, *y) - foot);
    Some(about_the_foot.collect())
}

/// The outlines of an upright thing pressed flat, each with all that lies up to [`DEPTH`] behind it. It stands on its lowest
/// solid row, which a soft shade round its foot can leave above the picture's lower edge.
fn pressed(outlines: &[Vec<Vec2>], scale: f64) -> Shade {
    let ground = outlines
        .iter()
        .flatten()
        .fold(f64::NEG_INFINITY, |lowest, at| floats::maxf(lowest, at.y()));
    let mut shade = Shade::default();
    for outline in outlines {
        let falls = |at: &Vec2| {
            where_it_falls(Vec2::new(at.x(), ground) * scale, (ground - at.y()) * scale)
        };
        let front: Vec<Vec2> = outline.iter().map(falls).collect();
        let back = Vec2::new(0.0, -DEPTH * scale);
        let mut swept = front.clone();
        for (line, to) in front.iter().enumerate() {
            let from = front[line.checked_sub(1).unwrap_or(front.len() - 1)];
            swept = joined(swept, &[from, *to, *to + back, from + back]);
        }
        shade.lay(swept);
    }
    shade
}

/// The outline round two that overlap or share an edge. A gap closed in by them is filled, since a shadow is cut against every
/// roof and every other shadow and so is kept to one outline.
fn joined(one: Vec<Vec2>, other: &[Vec2]) -> Vec<Vec2> {
    let mut largest = one.clone();
    for outline in polygons::merge(&one, other) {
        if shade::size_of(&outline) > shade::size_of(&largest) {
            largest = outline;
        }
    }
    largest
}

/// Where the light drops a point `height` over the spot `over`.
fn where_it_falls(over: Vec2, height: f64) -> Vec2 {
    over + Vec2::new(-FALL, FALL) * height
}

/// A duct section's shadow by its neighbors, bits 0 to 3 for west, east, south and north: each of its two runs is a box on the
/// ground it covers.
fn shadow_of_a_duct(links: u32) -> Shade {
    let has = |bit: u32| links & bit != 0;
    let (west, east, south, north) = (has(1), has(2), has(4), has(8));
    let half = TILE * 0.5;
    let mut shade = Shade::default();
    if north || south {
        let top = if north { -TILE } else { -half };
        let wide = DUCT_HALF_WIDTH * 2.0;
        shade.lay(shadow_of_a_box(Rect::new(
            -DUCT_HALF_WIDTH,
            top,
            wide,
            -top,
        )));
    }
    if west || east {
        let left = if west { -half } else { -DUCT_HALF_WIDTH };
        let right = if east { half } else { DUCT_HALF_WIDTH };
        let deep = DUCT_HALF_WIDTH * 2.0;
        shade.lay(shadow_of_a_box(Rect::new(left, -deep, right - left, deep)));
    }
    shade
}

/// The ground a box [`DUCT_HEIGHT`] high covers and everything between that and where its top falls.
fn shadow_of_a_box(on: Rect) -> Vec<Vec2> {
    let corners = shade::corners(on);
    let mut places = corners.clone();
    places.extend(corners.iter().map(|at| where_it_falls(*at, DUCT_HEIGHT)));
    let mut hull = polygons::convex_hull(&places);
    hull.pop();
    hull
}

#[cfg(test)]
mod tests;
