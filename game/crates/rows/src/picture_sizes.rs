//! How big the pictures are: the one table of every size that comes from a picture.
//!
//! A row's box, a tree's trunk and the ground a van's work takes are worked out from the pictures of them. **The table is
//! made when the sheets are baked** and is loaded as data, so a day is planned with no sheet loaded, and nobody asks a
//! part or `paint` for a size. The bake writes the pictures' sizes, the part picture-tables the figures' boxes.
//!
//! Replaces `AtlasTable.native_size()`, `region_rect()` and `part_at()` of `src/visuals/atlas_table.gd`, and `box()` and
//! `shadow_box()` of `src/world/modelled_figure.gd`.

use crate::event_def;
use base::{Cell, CellRect, Json, OrderedMap, Rect};

/// How far the halo's rim reaches past what it is drawn round, in px. A box that has to hold a picture with its rim adds
/// it, and `paint` draws the rim by it.
pub const HALO_MARGIN: f64 = 4.0;

/// The sizes of all pictures and the boxes of the modelled figures. Read only, one for the whole game, handed to
/// whoever works out a box.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct PictureSizes {
    pictures: OrderedMap<String, PictureSize>,
    figures: OrderedMap<event_def::Look, Vec<FigureBoxes>>,
}

/// One picture: the size it was drawn at, and the part of that which is on the sheet, its empty edges cut off.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct PictureSize {
    /// The whole canvas in px, from which a place on the picture is counted.
    pub native: Cell,
    /// Where on the canvas something is drawn: what the sheet holds.
    pub drawn: CellRect,
}

/// How much one modelled figure covers about its feet in px, over every step of its gaits and every way it faces.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FigureBoxes {
    /// The figure itself: the old `ModelledFigure.box()`.
    pub body: Rect,
    /// The shadow under it: the old `ModelledFigure.shadow_box()`.
    pub shadow: Rect,
}

impl PictureSizes {
    /// From what the bake and picture-tables work out.
    pub fn new(
        pictures: OrderedMap<String, PictureSize>,
        figures: OrderedMap<event_def::Look, Vec<FigureBoxes>>,
    ) -> Self {
        Self { pictures, figures }
    }

    /// Reads the data file, a record of two:
    ///
    /// - `pictures`: under each picture's name `[wide, high, x, y, drawn wide, drawn high]`, whole numbers;
    /// - `figures`: under each look's name ([`Look::name`]) a list with `[x, y, wide, high]` of the body and the same
    ///   four of the shadow for each of its figures, eight numbers in one list, in the order they are drawn.
    ///
    /// Answers what is wrong with the file, as a sentence, where it is not that.
    pub fn read(file: &Json) -> Result<Self, String> {
        todo!()
    }

    /// The same record [`PictureSizes::read`] reads: what the bake writes.
    pub fn to_json(&self) -> Json {
        todo!()
    }

    /// The size of `picture`, or `None` for a name no sheet has.
    pub fn picture(&self, picture: &str) -> Option<PictureSize> {
        self.pictures.get(&picture.to_owned()).copied()
    }

    /// The boxes of the modelled figures `look` is drawn with, in the order they are drawn; empty for one drawn from
    /// flat pictures.
    pub fn figures(&self, look: event_def::Look) -> &[FigureBoxes] {
        self.figures.get(&look).map_or(&[], Vec::as_slice)
    }
}

impl event_def::Look {
    /// The look's name in the data file: the old enum's in small letters, `unmarked_van`.
    pub fn name(self) -> &'static str {
        todo!()
    }

    /// The look `name` names, or `None`.
    pub fn named(name: &str) -> Option<Self> {
        todo!()
    }
}
