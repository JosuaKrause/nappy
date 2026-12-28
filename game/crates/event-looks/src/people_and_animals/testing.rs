//! What the suites of the looks of people and animals share: an event of a row of the catalogue with its facts set by
//! hand, a table that has a picture for every name it is asked, and what a look then laid.

use base::{CitySizes, Color, Rect, StreetLattice, Vec2};
use paint::{
    DrawList, Drawn, Layer, Look, PartOf, PictureId, PictureNow, Pictures, Region, Shape, SheetId,
};
use ports::{EventNow, EventSeen};
use rows::EventCatalogue;
use std::cell::RefCell;
use std::rc::Rc;

/// How large every picture of [`Every`] is.
pub(crate) fn size() -> Vec2 {
    Vec2::new(20.0, 30.0)
}

/// Where every event of these suites stands.
pub(crate) fn place() -> Vec2 {
    Vec2::new(100.0, 100.0)
}

/// An event of the row `id`, facing east along a street that runs east, standing at [`place`].
pub(crate) fn seen(id: &str) -> EventSeen {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = if id == "building_rat" {
        Rc::clone(rows.building_rat())
    } else {
        rows.by_id(id).expect("a row")
    };
    let mut seen = EventSeen::of(&EventNow::standing(&row, place()));
    seen.facing = Vec2::RIGHT;
    seen.axis = Vec2::RIGHT;
    seen.way = 0;
    seen
}

/// A table with a picture for every name it is asked, each [`size`] large.
#[derive(Default)]
pub(crate) struct Every(RefCell<Vec<&'static str>>);

impl Pictures for Every {
    fn find(&self, name: &str) -> Option<PictureId> {
        let mut names = self.0.borrow_mut();
        let line = names
            .iter()
            .position(|here| *here == name)
            .unwrap_or_else(|| {
                names.push(name.to_owned().leak());
                names.len() - 1
            });
        u32::try_from(line).ok().map(PictureId)
    }
    fn region(&self, _: PictureId) -> Region {
        Region {
            sheet: SheetId(0),
            rect: Rect::at(Vec2::default(), size()),
            at: Vec2::default(),
            size: size(),
            is_by_number: false,
        }
    }
    fn name(&self, picture: PictureId) -> &str {
        self.0.borrow()[picture.0 as usize]
    }
    fn of_the_ground(&self, _: i64, _: u32) -> Option<PictureId> {
        None
    }
}

/// A list that shows everything near the events of these suites.
pub(crate) fn list() -> DrawList {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-3000.0, -3000.0, 6000.0, 6000.0),
        ..PictureNow::default()
    });
    list
}

/// One picture laid: its name, where, turned over or not, and its tint.
#[derive(Clone, Debug, PartialEq)]
pub(crate) struct Picture {
    pub(crate) name: String,
    pub(crate) on: Rect,
    pub(crate) is_mirrored: bool,
    pub(crate) tint: Color,
}

/// What a look laid, and the table it asked.
pub(crate) struct Shot {
    pub(crate) lines: Vec<Drawn>,
    pub(crate) table: Every,
}

impl Shot {
    pub(crate) fn of(look: &dyn Look<EventSeen>, seen: &EventSeen) -> Self {
        Self::between(look, seen, 1.0)
    }

    pub(crate) fn between(look: &dyn Look<EventSeen>, seen: &EventSeen, between: f64) -> Self {
        let (table, mut list) = (Every::default(), list());
        look.draw(seen, between, &table, &mut list);
        Self {
            lines: list.drawn().to_vec(),
            table,
        }
    }

    /// The pictures on `layer`, in the order added.
    pub(crate) fn on_layer(&self, layer: Layer) -> Vec<Picture> {
        let lines = self.lines.iter().filter(|line| line.layer == layer);
        lines
            .filter_map(|line| match line.what {
                Shape::Picture { picture, on, turn } => Some(Picture {
                    name: self.table.name(picture).to_owned(),
                    on,
                    is_mirrored: turn.is_mirrored,
                    tint: line.tint,
                }),
                _ => None,
            })
            .collect()
    }

    /// The pictures that stand among the things of the street.
    pub(crate) fn pictures(&self) -> Vec<Picture> {
        self.on_layer(Layer::Entities)
    }

    pub(crate) fn names(&self) -> Vec<String> {
        self.pictures().into_iter().map(|p| p.name).collect()
    }

    /// The pictures of the thing itself, which a glow goes round.
    pub(crate) fn loud(&self) -> Vec<String> {
        let lines = self.lines.iter();
        let its = lines.filter(|line| line.layer == Layer::Entities && line.of == PartOf::TheThing);
        its.filter_map(|line| match line.what {
            Shape::Picture { picture, .. } => Some(self.table.name(picture).to_owned()),
            _ => None,
        })
        .collect()
    }

    /// The pictures of the shadows.
    pub(crate) fn shadows(&self) -> Vec<Picture> {
        self.on_layer(Layer::Shadows)
    }

    /// The filled outlines: points and color.
    pub(crate) fn outlines(&self) -> Vec<(Vec<Vec2>, Color)> {
        self.lines
            .iter()
            .filter_map(|line| match &line.what {
                Shape::Outline(points) => Some((points.clone(), line.tint)),
                _ => None,
            })
            .collect()
    }

    /// The lines: points, color and width.
    pub(crate) fn strokes(&self) -> Vec<(Vec<Vec2>, Color, f64)> {
        self.lines
            .iter()
            .filter_map(|line| match &line.what {
                Shape::Line(points, width) => Some((points.clone(), line.tint, *width)),
                _ => None,
            })
            .collect()
    }
}

/// The box of a picture of [`size`] whose lower edge's middle is at `foot`.
pub(crate) fn standing_at(foot: Vec2) -> Rect {
    Rect::at(foot - Vec2::new(size().x() * 0.5, size().y()), size())
}

pub(crate) fn near(a: Vec2, b: Vec2) -> bool {
    a.distance_to(b) < 0.001
}
