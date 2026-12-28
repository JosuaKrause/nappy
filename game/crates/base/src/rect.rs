//! A rectangle in px and a rectangle of tiles: Godot's `Rect2` and `Rect2i`, with the same edges counted in and out.
//!
//! Follows the engine's `core/math/rect2.h`; its notice stands in the crate's `LICENSE-godot.txt`.

use crate::{Cell, Vec2};

/// A rectangle in px: its corner of least `x` and `y`, and its size. The size is never negative in this game.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Rect {
    pub position: Vec2,
    pub size: Vec2,
}

impl Rect {
    pub const fn new(x: f64, y: f64, width: f64, height: f64) -> Self {
        Self {
            position: Vec2::new(x, y),
            size: Vec2::new(width, height),
        }
    }

    pub const fn at(position: Vec2, size: Vec2) -> Self {
        Self { position, size }
    }

    /// The corner opposite `position`: their sum in 32 bits.
    pub fn end(self) -> Vec2 {
        self.position + self.size
    }

    /// The same corner, the size changed so that the opposite one is `end`.
    pub fn with_end(self, end: Vec2) -> Self {
        Self {
            position: self.position,
            size: end - self.position,
        }
    }

    /// The ground a picture of `size` is drawn over that stands on `at`: `at` is the middle of its lower edge. The one place
    /// where that is worked out, so what keeps clear of a standing picture measures it as it is drawn. The old
    /// `Sprites.standing_rect()`.
    pub fn standing_on(at: Vec2, size: Vec2) -> Self {
        Self::at(at - Vec2::new(size.x() * 0.5, size.y()), size)
    }

    /// `position + size * 0.5`.
    pub fn center(self) -> Vec2 {
        self.position + self.size * 0.5
    }

    pub fn area(self) -> f64 {
        f64::from(self.size.x * self.size.y)
    }

    /// Whether both sides are longer than nothing.
    pub fn has_area(self) -> bool {
        self.size.x > 0.0 && self.size.y > 0.0
    }

    /// Whether `place` is in it: the near edges count as in, the far ones as out.
    pub fn has_point(self, place: Vec2) -> bool {
        let end = self.end();
        !(place.x < self.position.x
            || place.y < self.position.y
            || place.x >= end.x
            || place.y >= end.y)
    }

    /// Whether the two share ground: with only an edge in common they do not.
    pub fn intersects(self, other: Self) -> bool {
        let (end, other_end) = (self.end(), other.end());
        !(self.position.x >= other_end.x
            || end.x <= other.position.x
            || self.position.y >= other_end.y
            || end.y <= other.position.y)
    }

    /// The same with an edge in common counted: Godot's `intersects(other, true)`.
    pub fn touches(self, other: Self) -> bool {
        let (end, other_end) = (self.end(), other.end());
        !(self.position.x > other_end.x
            || end.x < other.position.x
            || self.position.y > other_end.y
            || end.y < other.position.y)
    }

    /// Whether all of `other` lies in it, common edges allowed.
    pub fn encloses(self, other: Self) -> bool {
        let (end, other_end) = (self.end(), other.end());
        other.position.x >= self.position.x
            && other.position.y >= self.position.y
            && other_end.x <= end.x
            && other_end.y <= end.y
    }

    /// The ground the two share, or an empty rect at zero.
    pub fn intersection(self, other: Self) -> Self {
        if !self.intersects(other) {
            return Self::default();
        }
        let position = other.position.max(self.position);
        Self {
            position,
            size: other.end().min(self.end()) - position,
        }
    }

    /// The least rect that holds both.
    pub fn merge(self, other: Self) -> Self {
        let position = other.position.min(self.position);
        Self {
            position,
            size: other.end().max(self.end()) - position,
        }
    }

    /// The least rect that holds it and `place`.
    pub fn expand(self, place: Vec2) -> Self {
        let end = self.end();
        // The place first: where it ties, or is no number, the rect's own corner stays.
        let position = place.min(self.position);
        Self {
            position,
            size: place.max(end) - position,
        }
    }

    /// `by` px further out on all four sides.
    pub fn grow(self, by: f64) -> Self {
        let by = by as f32;
        Self {
            position: Vec2 {
                x: self.position.x - by,
                y: self.position.y - by,
            },
            size: Vec2 {
                x: self.size.x + by * 2.0,
                y: self.size.y + by * 2.0,
            },
        }
    }

    pub fn grow_individual(self, left: f64, top: f64, right: f64, bottom: f64) -> Self {
        let (left, top, right, bottom) = (left as f32, top as f32, right as f32, bottom as f32);
        Self {
            position: Vec2 {
                x: self.position.x - left,
                y: self.position.y - top,
            },
            size: Vec2 {
                x: self.size.x + (left + right),
                y: self.size.y + (top + bottom),
            },
        }
    }

    /// `by` px further out on one side.
    pub fn grow_side(self, side: Edge, by: f64) -> Self {
        match side {
            Edge::Left => self.grow_individual(by, 0.0, 0.0, 0.0),
            Edge::Top => self.grow_individual(0.0, by, 0.0, 0.0),
            Edge::Right => self.grow_individual(0.0, 0.0, by, 0.0),
            Edge::Bottom => self.grow_individual(0.0, 0.0, 0.0, by),
        }
    }

    /// The same rect with a size that is not negative.
    pub fn abs(self) -> Self {
        Self {
            position: self.position + self.size.min(Vec2::ZERO),
            size: self.size.abs(),
        }
    }

    pub fn is_equal_approx(self, other: Self) -> bool {
        self.position.is_equal_approx(other.position) && self.size.is_equal_approx(other.size)
    }

    /// Both corners cut toward zero: `Rect2i(rect)`.
    pub fn to_cells(self) -> CellRect {
        CellRect {
            position: self.position.to_cell(),
            size: self.size.to_cell(),
        }
    }
}

/// One edge of a [`Rect`], for [`Rect::grow_side`]: Godot's `SIDE_LEFT` and its three siblings.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Edge {
    Left,
    Top,
    Right,
    Bottom,
}

/// A rectangle of tiles, or of blocks: its first cell and how many it holds each way.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct CellRect {
    pub position: Cell,
    pub size: Cell,
}

impl CellRect {
    pub const fn new(x: i32, y: i32, width: i32, height: i32) -> Self {
        Self {
            position: Cell::new(x, y),
            size: Cell::new(width, height),
        }
    }

    pub const fn at(position: Cell, size: Cell) -> Self {
        Self { position, size }
    }

    /// The first cell past it both ways. **The sums of a rect of cells wrap**, as `Rect2i`'s do: a rect written by hand
    /// may hold any number.
    pub fn end(self) -> Cell {
        Cell {
            x: self.position.x.wrapping_add(self.size.x),
            y: self.position.y.wrapping_add(self.size.y),
        }
    }

    pub fn with_end(self, end: Cell) -> Self {
        Self {
            position: self.position,
            size: end - self.position,
        }
    }

    /// `position + size / 2`, cut toward zero.
    pub fn center(self) -> Cell {
        self.position + self.size / 2
    }

    pub fn area(self) -> i64 {
        i64::from(self.size.x.wrapping_mul(self.size.y))
    }

    pub fn has_area(self) -> bool {
        self.size.x > 0 && self.size.y > 0
    }

    pub fn has_cell(self, cell: Cell) -> bool {
        let end = self.end();
        cell.x >= self.position.x && cell.y >= self.position.y && cell.x < end.x && cell.y < end.y
    }

    pub fn intersects(self, other: Self) -> bool {
        let (end, other_end) = (self.end(), other.end());
        self.position.x < other_end.x
            && end.x > other.position.x
            && self.position.y < other_end.y
            && end.y > other.position.y
    }

    pub fn encloses(self, other: Self) -> bool {
        let (end, other_end) = (self.end(), other.end());
        other.position.x >= self.position.x
            && other.position.y >= self.position.y
            && other_end.x <= end.x
            && other_end.y <= end.y
    }

    /// The cells the two share, or an empty rect at zero.
    pub fn intersection(self, other: Self) -> Self {
        if !self.intersects(other) {
            return Self::default();
        }
        let position = other.position.max(self.position);
        Self {
            position,
            size: other.end().min(self.end()) - position,
        }
    }

    pub fn merge(self, other: Self) -> Self {
        let position = other.position.min(self.position);
        Self {
            position,
            size: other.end().max(self.end()) - position,
        }
    }

    pub fn expand(self, cell: Cell) -> Self {
        let position = self.position.min(cell);
        Self {
            position,
            size: self.end().max(cell) - position,
        }
    }

    pub fn grow(self, by: i32) -> Self {
        self.grow_individual(by, by, by, by)
    }

    pub fn grow_individual(self, left: i32, top: i32, right: i32, bottom: i32) -> Self {
        Self {
            position: Cell {
                x: self.position.x.wrapping_sub(left),
                y: self.position.y.wrapping_sub(top),
            },
            size: Cell {
                x: self.size.x.wrapping_add(left).wrapping_add(right),
                y: self.size.y.wrapping_add(top).wrapping_add(bottom),
            },
        }
    }

    /// The same numbers as a rect of floats: `Rect2(cells)`.
    pub const fn to_rect(self) -> Rect {
        Rect {
            position: self.position.to_vec2(),
            size: self.size.to_vec2(),
        }
    }

    /// Its cells, row by row from the top, each row from the left: the order the old code's two loops go in.
    pub fn cells(self) -> impl Iterator<Item = Cell> {
        (self.position.y..self.end().y)
            .flat_map(move |y| (self.position.x..self.end().x).map(move |x| Cell { x, y }))
    }
}

#[cfg(test)]
mod tests;
