//! The list of what is drawn.

use crate::{HarborPicture, Layer, Overhangs, PictureId, PictureNow, Pictures, SheetId, Shine};
use base::{Color, DrawKind, Rect, Vec2, sort};

/// What a line is of the thing whose look writes it: whether the glow round what costs her traces it, and whether it keeps
/// its colors over the grey of a loss the thing brought about.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum PartOf {
    /// The thing itself, traced and in color.
    #[default]
    TheThing,
    /// Who comes with it and costs her nothing, or a lamp that flashes on it: in color with it, and no glow is his.
    ItsCompany,
    /// What it stirs up and who stands about it: neither.
    ItsSurroundings,
}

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
    /// Its pictures' px are mixed with those beside them where they are laid between two of the canvas's, not taken one by
    /// one. The old game draws so: a steam vent's whole drawing and its last puffs, the burning stairwell's smoke, and all of
    /// a thought bubble; the harbor's water is smooth by itself. Whoever draws one of those says so on each line.
    pub is_smooth: bool,
    pub of: PartOf,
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
            is_smooth: false,
            of: PartOf::TheThing,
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

    /// The same drawn smooth ([`Drawn::is_smooth`]).
    pub fn smooth(self) -> Self {
        Self {
            is_smooth: true,
            ..self
        }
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
    /// The part of a picture inside `corners`, in their order round it, when the whole picture fills `whole`, at each
    /// corner's share of its own strength and evenly in between: a picture that fades toward an edge that is not upright,
    /// which the smoke over a burning front does. The picture is whole on its sheet.
    Faded {
        picture: PictureId,
        whole: Rect,
        corners: Vec<(Vec2, f32)>,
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
    /// the street. **The outline is laid at its color's alpha times the line's tint's**, so the tint alone fades a
    /// whole line, and an outline's color says nothing of the fade; its alpha may pass 1 where the letters are
    /// thinner than their outline is to be.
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
    /// Nothing has its caret: the beat on a loss picks out its cause and no danger.
    hides_carets: bool,
    /// From which line on what is drawn counts as what.
    kinds: Vec<(usize, DrawKind)>,
    /// What [`DrawList::sort`] orders in the place of the lines themselves, empty at any other time and kept for its room.
    order: Vec<Place>,
}

/// What a line is put in order by.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Place {
    layer: Layer,
    /// The feet as the old game's engine holds them, in the y of a place of 32 bits; nothing where the layer does not go
    /// by them.
    feet: Vec2,
    /// Where the line was added.
    line: usize,
}

/// **Two feet are level where the old game's engine takes them for level** (`ItemYSort` in its `renderer_canvas_cull.h`):
/// in 32 bits, nearer than a hundred thousandth of the first, which is 0.04 px at y 4,000. Level, the one added first
/// is drawn first, though it stand a hair farther down.
fn comes_first(one: &Place, two: &Place) -> bool {
    if one.layer != two.layer {
        one.layer < two.layer
    } else if one.feet.is_equal_approx(two.feet) {
        one.line < two.line
    } else {
        one.feet.y < two.feet.y
    }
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

    /// Everything written from line `from` on is this of its thing. Its look says so, behind what it wrote.
    pub fn all_are(&mut self, from: usize, of: PartOf) {
        for drawn in &mut self.drawn[from..] {
            drawn.of = of;
        }
    }

    /// What of everything written from line `from` on stands among the things of the street lies over them, on
    /// [`Layer::Warning`], instead. Shadows and whatever else is on another layer stay where they are.
    pub fn raise_to_the_warning_layer(&mut self, from: usize) {
        for drawn in &mut self.drawn[from..] {
            if drawn.layer == Layer::Entities {
                drawn.layer = Layer::Warning;
            }
        }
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

    /// Adds what was written once and kept, in its order: a front is laid when something of it changes and is on every
    /// picture that shows it.
    pub fn add_all(&mut self, kept: &[Drawn]) {
        self.drawn.extend_from_slice(kept);
    }

    /// Puts what was added from line `end` on before line `from`: what stands level is drawn in the order of the lines.
    pub(crate) fn lay_the_end_under(&mut self, from: usize, end: usize) {
        self.drawn[from..].rotate_left(end - from);
    }

    /// Adds a picture that stands on the ground: its lower edge's middle at `feet`, in its own size and colors.
    pub fn stand(&mut self, picture: PictureId, feet: Vec2, pictures: &dyn Pictures) {
        self.add(Drawn::standing(picture, feet, None, false, pictures));
    }

    /// Puts the list in the order it is drawn in: by layer, in a layer that stands on the ground by feet, and what stands
    /// level, or as near as the old game's engine takes for level, in the order it was added. Sorted by the engine's own
    /// steps (`base::sort`): three feet of which only the neighbors are level have no one order, and Rust's sort may stop
    /// on that. Called once, by the root, when every look has written.
    pub fn sort(&mut self) {
        let places = self.drawn.iter().enumerate().map(|(line, drawn)| {
            let feet = if drawn.layer.is_sorted_by_feet() {
                Vec2::new(0.0, drawn.feet)
            } else {
                Vec2::ZERO
            };
            Place {
                layer: drawn.layer,
                feet,
                line,
            }
        });
        self.order.extend(places);
        sort::sort_custom(&mut self.order, comes_first);
        // Each line is moved to its place along the ring of those that take each other's, so that none is copied.
        for start in 0..self.order.len() {
            let mut to = start;
            loop {
                let from = std::mem::replace(&mut self.order[to].line, to);
                if from == start {
                    break;
                }
                self.drawn.swap(to, from);
                to = from;
            }
        }
        self.order.clear();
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
            | Shape::Slanted { picture, .. }
            | Shape::Faded { picture, .. } = thing.what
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
    /// Whether what is written from now on has its caret. The root says it for each picture.
    pub fn show_carets(&mut self, shows: bool) {
        self.hides_carets = !shows;
    }

    pub(crate) fn hides_carets(&self) -> bool {
        self.hides_carets
    }

    pub fn clear(&mut self) {
        self.drawn.clear();
        self.kinds.clear();
    }
}

#[cfg(test)]
mod tests;
