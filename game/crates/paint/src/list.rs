//! The list of what is drawn.

use crate::{HarborPicture, Layer, Overhangs, PictureId, PictureNow, Pictures, SheetId, Shine};
use base::{Color, DrawKind, Rect, Vec2};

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

impl Drawn {
    /// In its own colors, under the light of the world.
    pub fn new(layer: Layer, feet: f64, what: Shape) -> Self {
        Self {
            layer,
            feet,
            what,
            tint: Color::WHITE,
            shine: Shine::Plain,
        }
    }

    /// A picture that stands on the ground, its lower edge's middle at `foot`: `size` large, in its own size where that is
    /// `None`. Mirrored, it is its own picture about its middle. Replaces `Sprites.draw_standing()`.
    pub fn standing(
        picture: PictureId,
        foot: Vec2,
        size: Option<Vec2>,
        is_mirrored: bool,
        pictures: &dyn Pictures,
    ) -> Self {
        let size = size.unwrap_or_else(|| pictures.region(picture).size);
        let on = Rect::at(foot - Vec2::new(size.x() / 2.0, size.y()), size);
        let turn = Turn {
            angle: 0.0,
            is_mirrored,
        };
        let what = Shape::Picture { picture, on, turn };
        Self::new(Layer::Entities, foot.y(), what)
    }

    /// The same under this tint; its alpha is the whole thing's.
    pub fn tinted(self, tint: Color) -> Self {
        Self { tint, ..self }
    }

    pub fn shining(self, shine: Shine) -> Self {
        Self { shine, ..self }
    }
}

impl Shape {
    /// A picture laid into `on` as it is.
    pub fn picture(picture: PictureId, on: Rect) -> Self {
        Self::Picture {
            picture,
            on,
            turn: Turn::default(),
        }
    }

    /// A picture laid by a point of its own: `ground_point`, in its px, comes to `at`. So every picture of the city's kits
    /// is laid, whose ground is not its lower edge.
    pub fn by_its_point(
        picture: PictureId,
        ground_point: Vec2,
        at: Vec2,
        pictures: &dyn Pictures,
    ) -> Self {
        let on = Rect::at(at - ground_point, pictures.region(picture).size);
        Self::picture(picture, on)
    }

    /// `part` of a picture, laid where the whole picture would have it with its corner at `corner`: a front's piece cut at
    /// the roof or at the house's side.
    pub fn part_in_place(picture: PictureId, part: Rect, corner: Vec2) -> Self {
        Self::Part {
            picture,
            part,
            on: Rect::at(corner + part.position, part.size),
        }
    }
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
    /// A piece of the harbor, `part` in the px of its picture, laid into `on` or on its head. Along the wall the picture goes
    /// round, so `part` may reach past its end. [`crate::Harbor`] writes these.
    Harbor {
        picture: HarborPicture,
        part: Rect,
        on: Rect,
        is_upside_down: bool,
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
    now: PictureNow,
    drawn: Vec<Drawn>,
    overhangs: Overhangs,
    /// From which line on what is drawn counts as what.
    kinds: Vec<(usize, DrawKind)>,
}

impl DrawList {
    /// Begins the next picture: the list is empty and `now` holds for all that is written on it. The root calls it before
    /// the first look draws.
    pub fn begin(&mut self, now: PictureNow) {
        self.clear();
        self.now = now;
    }

    /// What every look of this picture shares.
    pub fn now(&self) -> PictureNow {
        self.now
    }

    /// Whether anything in `area` can be seen, which a look asks for a thing's whole drawing before it draws it. What the
    /// old game kept as pieces of scenery near the view, laid out and let go of again, is this question.
    pub fn shows(&self, area: Rect) -> bool {
        self.now.view.intersects(area)
    }

    /// What is added from now on counts as this in the frame's record. The root says it before each look.
    pub fn count_as(&mut self, kind: DrawKind) {
        self.kinds.push((self.drawn.len(), kind));
    }

    /// How many things of each kind were added, each kind once, in the order they were first named; asked before
    /// [`DrawList::sort`], which mixes them.
    pub fn counts(&self) -> Vec<(DrawKind, usize)> {
        let ends = self.kinds.iter().skip(1).map(|(from, _)| *from);
        let mut counts: Vec<(DrawKind, usize)> = Vec::new();
        for ((from, kind), end) in self.kinds.iter().zip(ends.chain([self.drawn.len()])) {
            if let Some(line) = counts.iter_mut().find(|(of, _)| of == kind) {
                line.1 += end - from;
            } else {
                counts.push((*kind, end - from));
            }
        }
        counts
    }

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
        self.add(Drawn::standing(picture, feet, None, false, pictures));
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
        self.kinds.clear();
    }
}

#[cfg(test)]
mod tests {
    use super::{DrawList, Shape};
    use crate::{FakePictures, Layer, PictureId, Pictures};
    use base::{DrawKind, Vec2};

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
    fn a_kind_is_counted_once_however_often_its_looks_draw() {
        let (table, [tree, man, _]) = street();
        let mut list = DrawList::default();
        for (kind, picture) in [
            (DrawKind::Scenery, tree),
            (DrawKind::Crowd, man),
            (DrawKind::Scenery, tree),
        ] {
            list.count_as(kind);
            list.stand(picture, Vec2::default(), &table);
        }
        assert_eq!(
            list.counts(),
            [(DrawKind::Scenery, 2), (DrawKind::Crowd, 1)]
        );
        list.clear();
        assert!(list.counts().is_empty());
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
