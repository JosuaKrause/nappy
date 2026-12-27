//! The dark the houses throw on each other and on the street: what is handed over, and the reckoning with outlines.

use crate::{DrawList, Drawn, Layer, Shape};
use base::{CellRect, Color, Rect, TileGrid, Vec2, palette, polygons};

/// Dark ground or a dark part of a roof: outlines, each bent outward or in, **none of which lie on another**, so that what
/// two houses shade is no darker than what one does. Replaces `src/city/shade_area.gd`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Shade(pub Vec<Vec<Vec2>>);

/// How solid the houses' dark is, over the ground and on a roof alike.
pub const HOUSES_SHADE: f64 = 0.22;

impl Shade {
    /// The least piece that is kept, in square px; and how near two corners are one, in px.
    pub const LEAST_PIECE: f64 = 0.25;
    pub const ONE_CORNER: f64 = 0.01;

    pub fn is_empty(&self) -> bool {
        self.0.is_empty()
    }
    /// The box round all of it, of no size for none.
    pub fn bounds(&self) -> Rect {
        let mut boxes = self.0.iter().map(|piece| box_of(piece));
        let first = boxes.next().unwrap_or_default();
        boxes.fold(first, Rect::merge)
    }
    /// Adds what of this outline is not dark yet.
    pub fn lay(&mut self, outline: Vec<Vec2>) {
        let mut fresh = vec![outline];
        for piece in &self.0 {
            fresh = cut_all(fresh, piece);
            if fresh.is_empty() {
                return;
            }
        }
        for piece in &fresh {
            self.keep(piece);
        }
    }
    /// Adds what of `other` is not dark yet.
    pub fn lay_all(&mut self, other: &Self) {
        for outline in &other.0 {
            self.lay(outline.clone());
        }
    }
    /// What of it lies in these.
    pub fn within(&self, areas: &[Rect]) -> Self {
        let mut inside = Self::default();
        for piece in &self.0 {
            let around = box_of(piece);
            for area in areas {
                if area.encloses(around) {
                    inside.keep(piece);
                    break;
                }
                if area.intersects(around) {
                    for part in polygons::intersect(piece, &corners(*area)) {
                        inside.keep(&part);
                    }
                }
            }
        }
        inside
    }
    /// What is left of it beside these outlines.
    pub fn without(&self, outlines: &[Vec<Vec2>]) -> Self {
        let mut left = self.0.clone();
        for outline in outlines {
            left = cut_all(left, outline);
        }
        let mut outside = Self::default();
        for piece in &left {
            outside.keep(piece);
        }
        outside
    }
    /// The same, `by` farther on: a thing's own shadow put to its foot.
    pub fn moved(&self, by: Vec2) -> Self {
        Self(
            self.0
                .iter()
                .map(|outline| outline.iter().map(|corner| *corner + by).collect())
                .collect(),
        )
    }
    /// The triangles it is filled with, three corners each.
    pub fn triangles(&self) -> Vec<[Vec2; 3]> {
        self.0
            .iter()
            .flat_map(|piece| {
                polygons::triangulate(piece)
                    .into_iter()
                    .map(|corners| corners.map(|corner| piece[corner]))
            })
            .collect()
    }
    /// Adds a piece that lies on none already here, without the corners that stand on the one before them; none that is
    /// less than [`Shade::LEAST_PIECE`], which is what rounding leaves between two pieces with one edge.
    fn keep(&mut self, piece: &[Vec2]) {
        let tidy = tidied(piece);
        if tidy.len() >= 3 && size_of(&tidy) >= Self::LEAST_PIECE {
            self.0.push(tidy);
        }
    }
    /// Draws it dark. On a roof it is drawn on the house's own layer and feet, after the roof and before what stands on it.
    pub fn draw(&self, layer: Layer, feet: f64, list: &mut DrawList) {
        for outline in &self.0 {
            draw_outline(outline.clone(), layer, feet, list);
        }
    }
}

/// Draws one outline of shade: the one place that says how dark the houses' shade is.
pub fn draw_outline(outline: Vec<Vec2>, layer: Layer, feet: f64, list: &mut DrawList) {
    let dark = Color {
        a: HOUSES_SHADE as f32,
        ..palette::SHADOW
    };
    list.add(Drawn::new(layer, feet, Shape::Outline(outline)).tinted(dark));
}

/// The four corners of an area, as an outline.
pub fn corners(area: Rect) -> Vec<Vec2> {
    let end = area.end();
    vec![
        area.position,
        Vec2::new(end.x(), area.position.y()),
        end,
        Vec2::new(area.position.x(), end.y()),
    ]
}

/// The half of this tile up and to the left of its slant, which is dark at the edge of a house's shadow.
pub fn corner_of_tile(tile: base::Cell, grid: &TileGrid) -> Vec<Vec2> {
    let (origin, size) = (grid.start_of(tile), grid.size_of(tile));
    vec![
        origin,
        origin + Vec2::new(size.x(), 0.0),
        origin + Vec2::new(0.0, size.y()),
    ]
}

/// The whole of a tile, as an outline.
pub fn full_tile(tile: base::Cell, grid: &TileGrid) -> Vec<Vec2> {
    corners(grid.rect_of(CellRect::at(tile, base::Cell::new(1, 1))))
}

/// How large an outline is, in square px.
pub fn size_of(outline: &[Vec2]) -> f64 {
    let mut twice = 0.0;
    let mut before = outline.last().copied().unwrap_or_default();
    for corner in outline {
        twice += before.cross(*corner);
        before = *corner;
    }
    twice.abs() * 0.5
}

/// The box round an outline, of no size for one with no corner.
fn box_of(outline: &[Vec2]) -> Rect {
    let first = outline.first().copied().unwrap_or_default();
    outline
        .iter()
        .fold(Rect::at(first, Vec2::default()), |all, corner| {
            all.expand(*corner)
        })
}

fn cut_all(from: Vec<Vec<Vec2>>, by: &[Vec2]) -> Vec<Vec<Vec2>> {
    let around = box_of(by);
    let mut left = Vec::with_capacity(from.len());
    for piece in from {
        if box_of(&piece).intersects(around) {
            left.extend(cut(&piece, by));
        } else {
            left.push(piece);
        }
    }
    left
}

/// `piece` less `by`, in pieces with no hole, since a filled outline cannot show one. Where `by` lies wholly inside
/// `piece` the cut is a ring, so `piece` is halved through the hole first and each half is left with a notch.
fn cut(piece: &[Vec2], by: &[Vec2]) -> Vec<Vec<Vec2>> {
    let mut left = polygons::clip(piece, by);
    // A hole is answered as an outline that goes round the other way.
    let hole = left
        .iter()
        .find(|part| polygons::is_clockwise(part) && size_of(part) >= Shade::LEAST_PIECE);
    let Some(hole) = hole else {
        left.retain(|part| !polygons::is_clockwise(part));
        return left;
    };
    let around = box_of(piece).grow(1.0);
    let middle = box_of(hole).center().x();
    let (start, end) = (around.position, around.end());
    let west = Rect::at(start, Vec2::new(middle - start.x(), around.size.y()));
    let east = Rect::at(
        Vec2::new(middle, start.y()),
        Vec2::new(end.x() - middle, around.size.y()),
    );
    [west, east]
        .into_iter()
        .flat_map(|half| polygons::intersect(piece, &corners(half)))
        .flat_map(|half| cut(&half, by))
        .collect()
}

/// `piece` without the corners that stand on the one before them, which no triangle can be cut from.
fn tidied(piece: &[Vec2]) -> Vec<Vec2> {
    let mut kept: Vec<Vec2> = Vec::with_capacity(piece.len());
    for corner in piece {
        if kept
            .last()
            .is_none_or(|last| last.distance_to(*corner) > Shade::ONE_CORNER)
        {
            kept.push(*corner);
        }
    }
    while let [first, .., last] = kept[..]
        && first.distance_to(last) <= Shade::ONE_CORNER
    {
        kept.pop();
    }
    kept
}

/// A roof as it stands in the light. `houses` makes one for each house and the root hands them all to `shadows`, which
/// makes the city's [`Shades`] from them; where a roof is furnished anew, they are made anew. Replaces
/// `RoofShadows.Roof`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Roof {
    pub lot: CellRect,
    /// How many rows of the lot are the front's wall and not roof.
    pub wall_rows: i32,
    /// By column, how many rows the roof goes on to the north over the covered yard behind.
    pub goes_on: Vec<i32>,
    /// By column, how many px it reaches out over the sidewalk.
    pub reaches_out: Vec<f64>,
    /// The first column of wall and roof and the one after the last: the whole front, but for the power station, whose yard
    /// is one block of it.
    pub hall: (i32, i32),
    /// The houses of one number have one roof between them, and none throws a shadow on another; `None` for a roof of its
    /// own.
    pub piece_of: Option<u32>,
    pub things: Vec<RoofThing>,
}

/// A thing that stands on a roof and throws a shadow: a tank, a vent, a duct, a chimney. Replaces `RoofShadows.Thing`.
#[derive(Clone, Debug, PartialEq)]
pub struct RoofThing {
    pub picture: &'static str,
    /// How many times its picture's size it is drawn.
    pub scale: f64,
    /// Of a duct, how many links it has.
    pub links: Option<u32>,
    /// In the world.
    pub foot: Vec2,
}

/// The shade of the houses, worked out once for a city. Implemented by `shadows` over the [`Roof`]s `houses` gives.
pub trait Shades {
    /// What falls on the roof of the house that stands on this lot, in the world's px.
    fn on_roof(&self, lot: CellRect) -> &Shade;
    /// What falls on the ground inside `area`, in the world's px.
    fn on_the_ground(&self, area: Rect) -> Shade;
}

/// The outline of a picture's shadow on a roof, a table made with the sheets. Implemented by `houses`.
pub trait RoofOutlines {
    /// Of the picture of this name, this many times its size, a duct with so many links.
    fn shadow_of(&self, picture: &str, scale: f64, links: Option<u32>) -> Shade;
}

/// No shade anywhere.
#[derive(Clone, Debug, Default)]
pub struct FakeShades(pub Shade);

impl Shades for FakeShades {
    fn on_roof(&self, _lot: CellRect) -> &Shade {
        &self.0
    }
    fn on_the_ground(&self, _area: Rect) -> Shade {
        self.0.clone()
    }
}

impl RoofOutlines for FakeShades {
    fn shadow_of(&self, _picture: &str, _scale: f64, _links: Option<u32>) -> Shade {
        self.0.clone()
    }
}

#[cfg(test)]
mod tests;
