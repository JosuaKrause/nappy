//! The dark the houses throw on each other and on the street: what is handed over, and the reckoning with outlines.

use crate::{DrawList, Drawn, Layer, Shape};
use base::{CellRect, Color, Rect, TileGrid, Vec2, palette};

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
        todo!()
    }
    /// Adds what of this outline is not dark yet.
    pub fn lay(&mut self, outline: Vec<Vec2>) {
        let _ = outline;
        todo!()
    }
    /// Adds what of `other` is not dark yet.
    pub fn lay_all(&mut self, other: &Self) {
        for outline in &other.0 {
            self.lay(outline.clone());
        }
    }
    /// What of it lies in these.
    pub fn within(&self, areas: &[Rect]) -> Self {
        let _ = areas;
        todo!()
    }
    /// What is left of it beside these outlines.
    pub fn without(&self, outlines: &[Vec<Vec2>]) -> Self {
        let _ = outlines;
        todo!()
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
    /// Draws it dark. On a roof it is drawn on the house's own layer and feet, after the roof and before what stands on it.
    pub fn draw(&self, layer: Layer, feet: f64, list: &mut DrawList) {
        let dark = Color {
            a: HOUSES_SHADE as f32,
            ..palette::SHADOW
        };
        for outline in &self.0 {
            list.add(Drawn::new(layer, feet, Shape::Outline(outline.clone())).tinted(dark));
        }
    }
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

/// How large an outline is, in square px.
pub fn size_of(outline: &[Vec2]) -> f64 {
    let _ = outline;
    todo!()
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
