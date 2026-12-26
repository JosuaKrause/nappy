//! The list of what is drawn.

use crate::{Layer, Overhangs, PictureId, Pictures, SheetId, Shine};
use base::{Color, Rect, Vec2};

/// One thing to draw.
#[derive(Clone, Debug, PartialEq)]
pub struct Drawn {
    pub layer: Layer,
    /// Where it stands: its feet, by which it is sorted where the layer is ([`Layer::is_sorted_by_feet`]). Its mark, its glow and its shadow carry
    /// their owner's feet too.
    pub feet: f64,
    pub what: Shape,
    /// Laid over the picture's own colors, white for none; its alpha is the whole thing's.
    pub tint: Color,
    pub shine: Shine,
}

/// What it is. Places are in the world's px, in the screen's for [`Layer::Screen`].
#[derive(Clone, Debug, PartialEq)]
pub enum Shape {
    /// A picture laid into `on`, turned about its middle and mirrored.
    Picture {
        picture: PictureId,
        on: Rect,
        turn: Turn,
    },
    /// A part of a picture, in the picture's own px, laid into `on`: a cut ground piece, a bar's fill.
    Part {
        picture: PictureId,
        part: Rect,
        on: Rect,
    },
    /// A picture laid again and again into `on` from `anchor` on.
    Tiled {
        picture: PictureId,
        on: Rect,
        anchor: Vec2,
    },
    Filled(Rect),
    /// An outline, its corners in order, bent any way.
    Outline(Vec<Vec2>),
    /// A line through these points, this many px wide.
    Line(Vec<Vec2>, f64),
    /// A picture, or a part of one in its own px, laid on a slant: its upper left corner at `at`, its upper edge along
    /// `right` and its left edge along `down`, each as long as the side is. The cordon's tape between two poles.
    Slanted {
        picture: PictureId,
        part: Rect,
        at: Vec2,
        right: Vec2,
        down: Vec2,
    },
    /// A line of text already broken, its left end on its base line. The painter lays its letters, and under them their
    /// outline, so many px wide on every side and in this color, where there is one: what makes a line readable over
    /// the street.
    Text {
        words: String,
        at: Vec2,
        size: f64,
        outline: Option<(f64, Color)>,
    },
}

/// How a picture is laid.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Turn {
    /// Clockwise on the screen, in radians.
    pub angle: f64,
    pub is_mirrored: bool,
}

/// What a step or a picture has drawn, filled by the looks and read by the painter, by the fingerprint and by a test. It
/// is a plain list: a look decides everything before it writes here, and the painter decides nothing but how few calls
/// it takes.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct DrawList {
    drawn: Vec<Drawn>,
    overhangs: Overhangs,
}

impl DrawList {
    /// What hangs over the street from now on; it stays through [`DrawList::clear`], since it changes with the day alone.
    pub fn lie_under(&mut self, overhangs: &Overhangs) {
        self.overhangs.clone_from(overhangs);
    }

    /// What hangs over the street, for a look that draws a mark.
    pub fn overhangs(&self) -> &Overhangs {
        &self.overhangs
    }

    /// Adds one thing.
    pub fn add(&mut self, drawn: Drawn) {
        self.drawn.push(drawn);
    }

    /// Adds a picture that stands on the ground: its lower edge's middle at `feet`, in its own size and colors.
    pub fn stand(&mut self, picture: PictureId, feet: Vec2, pictures: &dyn Pictures) {
        let size = pictures.region(picture).size;
        let on = Rect::at(feet - Vec2::new(size.x() / 2.0, size.y()), size);
        self.add(Drawn {
            layer: Layer::Entities,
            feet: feet.y(),
            what: Shape::Picture {
                picture,
                on,
                turn: Turn::default(),
            },
            tint: Color::new(1.0, 1.0, 1.0),
            shine: Shine::Plain,
        });
    }

    /// Puts the list in the order it is drawn in: by layer, in a layer that stands on the ground by feet, and what stands level in the
    /// order it was added. Called once, by the root, when every look has written.
    pub fn sort(&mut self) {
        self.drawn.sort_by(|one, two| {
            one.layer.cmp(&two.layer).then_with(|| {
                if one.layer.is_sorted_by_feet() {
                    one.feet.total_cmp(&two.feet)
                } else {
                    std::cmp::Ordering::Equal
                }
            })
        });
    }

    /// What is on it.
    pub fn drawn(&self) -> &[Drawn] {
        &self.drawn
    }

    /// Every sheet it draws from, each once, in the order first met: what has to be loaded before it can be shown.
    pub fn sheets(&self, pictures: &dyn Pictures) -> Vec<SheetId> {
        let mut met = Vec::new();
        for thing in &self.drawn {
            if let Shape::Picture { picture, .. }
            | Shape::Part { picture, .. }
            | Shape::Tiled { picture, .. }
            | Shape::Slanted { picture, .. } = thing.what
            {
                let sheet = pictures.region(picture).sheet;
                if !met.contains(&sheet) {
                    met.push(sheet);
                }
            }
        }
        met
    }

    /// Empties it for the next picture and keeps its room.
    pub fn clear(&mut self) {
        self.drawn.clear();
    }
}

#[cfg(test)]
mod tests {
    use super::{DrawList, Shape};
    use crate::{FakePictures, Layer, PictureId, Pictures};
    use base::Vec2;

    fn street() -> (FakePictures, [PictureId; 3]) {
        let names = ["tree", "man", "chalk"];
        let table = FakePictures(
            names
                .map(|name| (name.to_owned(), Vec2::new(16.0, 32.0)))
                .into(),
        );
        let ids = names.map(|name| table.find(name).expect("in the table"));
        (table, ids)
    }

    fn order(list: &DrawList) -> Vec<PictureId> {
        let picture = |shape: &Shape| {
            if let Shape::Picture { picture, .. } = shape {
                Some(*picture)
            } else {
                None
            }
        };
        list.drawn()
            .iter()
            .filter_map(|thing| picture(&thing.what))
            .collect()
    }

    #[test]
    fn who_stands_nearer_is_drawn_later_and_who_stands_level_as_they_were_added() {
        let (table, [tree, man, _]) = street();
        let mut list = DrawList::default();
        list.stand(man, Vec2::new(0.0, 50.0), &table);
        list.stand(tree, Vec2::new(9.0, 40.0), &table);
        list.stand(tree, Vec2::new(3.0, 50.0), &table);
        list.sort();
        assert_eq!(order(&list), [tree, man, tree]);
    }

    #[test]
    fn a_layer_goes_before_the_feet() {
        let (table, [tree, _, chalk]) = street();
        let mut list = DrawList::default();
        list.stand(tree, Vec2::new(0.0, 10.0), &table);
        list.stand(chalk, Vec2::new(0.0, 90.0), &table);
        list.drawn[1].layer = Layer::GroundMarks;
        list.sort();
        assert_eq!(order(&list), [chalk, tree]);
    }

    #[test]
    fn a_sheet_is_asked_for_once_however_often_it_is_drawn_from() {
        let (table, [tree, man, _]) = street();
        let mut list = DrawList::default();
        for picture in [man, tree, man, tree] {
            list.stand(picture, Vec2::default(), &table);
        }
        assert_eq!(
            list.sheets(&table),
            [table.region(man).sheet, table.region(tree).sheet]
        );
    }
}
