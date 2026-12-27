//! One square of tiles as it is laid: every picture of it in the order it is drawn, and the cells the harbor draws.
//!
//! Each tile is a picture of the ground drawn into its own rectangle, by what the picture is (`pieces.rs`), and on
//! it the parts of whatever lies over the tile ([`Region::put`]). The repeats are cut here, once, so that a picture
//! of the game only copies.
//!
//! Replaces `src/city/scenery_region.gd`.

use crate::pieces::{Kind, row_of};
use base::{Rect, Vec2};
use paint::{PictureId, Pictures, cut};

/// One picture, or a part of it in its own px, laid into a rectangle of the world.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Piece {
    pub(crate) picture: PictureId,
    pub(crate) part: Rect,
    pub(crate) on: Rect,
}

/// A square of tiles laid: the pieces, the open water and the sea wall the splash stands over, in laying order.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Region {
    pub(crate) pieces: Vec<Piece>,
    /// The cells of open water, which the harbor draws.
    pub(crate) water: Vec<Rect>,
    /// The cells of sea wall with open water south of them.
    pub(crate) wall: Vec<Rect>,
}

/// A picture of the ground with how large it is. None for a number without a picture, which the table tells the log.
fn picture_of(source: i64, which: u32, pictures: &dyn Pictures) -> Option<(PictureId, Vec2)> {
    let picture = pictures.of_the_ground(source, which)?;
    Some((picture, pictures.region(picture).size))
}

impl Region {
    /// Lays a tile as `source`, variant `which` of its picture, into `rect`, the rectangle the map gives it. The
    /// repeats of its floor start at `floor_from`. A number the ground has no row for leaves the tile bare; its
    /// number is asked of the table all the same, which writes what is missing into the log.
    pub(crate) fn lay(
        &mut self,
        rect: Rect,
        source: i64,
        which: u32,
        floor_from: Vec2,
        pictures: &dyn Pictures,
    ) {
        let Some(row) = row_of(source) else {
            picture_of(source, which, pictures);
            return;
        };
        match row.kind {
            Kind::Floor => self.lay_floor_under(rect, row.floor, floor_from, pictures),
            Kind::Edge(side) => {
                self.lay_edge(rect, (source, which, side), row.floor, false, pictures);
            }
            Kind::OpenEdge(side) => {
                self.lay_floor_under(rect, row.floor, Vec2::ZERO, pictures);
                self.lay_edge(rect, (source, which, side), row.floor, true, pictures);
            }
            Kind::Mark => self.lay_mark(rect, source, which, row.floor, pictures),
        }
    }

    /// Lays the picture of `source` over what is laid already, repeated into `rect` from `anchor`: a part of a strip
    /// or of a thing that lies over the tile `rect` is in.
    pub(crate) fn put(&mut self, source: i64, rect: Rect, anchor: Vec2, pictures: &dyn Pictures) {
        if let Some(picture) = picture_of(source, 0, pictures) {
            self.repeat(rect, picture, anchor);
        }
    }

    /// Lays a picture repeated into `rect`, its repeats starting at `anchor`, one piece for each repeat the
    /// rectangle crosses.
    fn repeat(&mut self, rect: Rect, (picture, size): (PictureId, Vec2), anchor: Vec2) {
        if size.x <= 0.0 || size.y <= 0.0 {
            return;
        }
        // The rectangle that is one whole repeat of the picture, every tile of a block, is the picture itself.
        if rect.size == size && cut::offset_of(rect.position, size, anchor) == Vec2::ZERO {
            self.pieces.push(Piece {
                picture,
                part: Rect::at(Vec2::ZERO, size),
                on: rect,
            });
            return;
        }
        for on in cut::parts(rect, size, anchor) {
            let from = cut::offset_of(on.position, size, anchor);
            self.pieces.push(Piece {
                picture,
                part: Rect::at(from, on.size),
                on,
            });
        }
    }

    /// The floor repeated into `rect` from `floor_from`.
    fn lay_floor_under(
        &mut self,
        rect: Rect,
        floor: i64,
        floor_from: Vec2,
        pictures: &dyn Pictures,
    ) {
        if let Some(picture) = picture_of(floor, 0, pictures) {
            self.repeat(rect, picture, floor_from);
        }
    }

    /// An edge: the picture, 32 px across, flush with the side of `rect` its line is on, and the floor it lies beside
    /// in what is left of the rectangle. A rectangle narrower than the picture has the part of it at the line. Along
    /// the line it is laid by its place in the world, as a floor is, so the line runs on over a tile's joint whatever
    /// the tiles along it measure. With `is_floored` the floor lies under all of it already.
    fn lay_edge(
        &mut self,
        rect: Rect,
        (source, which, side): (i64, u32, base::Cell),
        floor: i64,
        is_floored: bool,
        pictures: &dyn Pictures,
    ) {
        let Some((picture, size)) = picture_of(source, which, pictures) else {
            return;
        };
        let mut edge = rect;
        let mut rest = rect;
        let mut anchor = Vec2::ZERO;
        if side.x != 0 {
            anchor.x = if side.x > 0 {
                Vec2::new(rect.end().x() - size.x(), 0.0).x
            } else {
                rect.position.x
            };
            if rect.size.x > size.x {
                edge.position.x = anchor.x;
                edge.size.x = size.x;
                rest.size = Vec2::new(rect.size.x() - size.x(), rest.size.y());
                rest.position.x = if side.x > 0 {
                    rect.position.x
                } else {
                    edge.end().x
                };
            }
        } else {
            anchor.y = if side.y > 0 {
                Vec2::new(0.0, rect.end().y() - size.y()).y
            } else {
                rect.position.y
            };
            if rect.size.y > size.y {
                edge.position.y = anchor.y;
                edge.size.y = size.y;
                rest.size = Vec2::new(rest.size.x(), rect.size.y() - size.y());
                rest.position.y = if side.y > 0 {
                    rect.position.y
                } else {
                    edge.end().y
                };
            }
        }
        if rest != rect && !is_floored {
            self.lay_floor_under(rest, floor, Vec2::ZERO, pictures);
        }
        self.repeat(edge, (picture, size), anchor);
    }

    /// A mark: its picture on the middle of `rect`, over its floor wherever that is not the whole rectangle.
    fn lay_mark(
        &mut self,
        rect: Rect,
        source: i64,
        which: u32,
        floor: i64,
        pictures: &dyn Pictures,
    ) {
        let Some((picture, size)) = picture_of(source, which, pictures) else {
            return;
        };
        if rect.size != size {
            self.lay_floor_under(rect, floor, Vec2::ZERO, pictures);
        }
        let at = rect.center() - size * 0.5;
        let shown = Rect::at(at, size).intersection(rect);
        self.pieces.push(Piece {
            picture,
            part: Rect::at(shown.position - at, shown.size),
            on: shown,
        });
    }
}

#[cfg(test)]
mod tests;
