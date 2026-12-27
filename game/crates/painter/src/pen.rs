//! Writes quads, and breaks them into as few calls as the order of the list allows.

use base::{Color, Rect, Vec2, floats};
use paint::card::{CardCall, CardTarget, CardTexture, CardWork, QUAD_BYTES, READS};

/// How a quad's pixels are worked out: the numbers `pictures.frag` knows them by.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub(crate) enum Way {
    /// The px of the picture that lies there, mixed with none beside it.
    ByThePx = 0,
    Smooth = 1,
    /// Its red is a column of the sheet's rows of colors.
    ByNumber = 2,
    /// The tint alone, in the picture's shape.
    Outline = 3,
    /// The tint alone.
    Flat = 4,
    /// The harbor's picture, whose colors come times their cover.
    Water = 5,
    /// [`Way::Outline`] of a picture that is read smooth.
    SmoothOutline = 6,
    /// The tint in the shape of a letter, whose sheet says how far its edge is ([`sharp`]).
    Letter = 7,
}

/// Added to a [`Way`]: `quad.vert` and `pictures.frag` read them.
pub(crate) const LIGHT: u8 = 16;
pub(crate) const TRIANGLE: u8 = 32;
pub(crate) const CUT: u8 = 64;

/// How many sheets the smaller programs read.
const FEW: usize = 4;

/// One quad, on the canvas or on a kept picture.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Quad {
    /// Its upper left, its upper right and its lower left corner, or a triangle's three.
    pub corners: [[f32; 2]; 3],
    /// Of the sheet, in its px; a side is negative where the picture is mirrored.
    pub part: [f32; 4],
    pub tint: Color,
    pub way: Way,
    /// Any of the three above.
    pub also: u8,
    /// The first of the sheet's rows of colors; of a letter, how sharp its edge is and where ([`sharp`]).
    pub row: u16,
}

/// How a letter's edge is told in [`Quad::row`]: over how many px of the canvas its cover goes from none to whole, in halves
/// of a px, and how many px outside its edge its outline ends, in sixteenths.
pub(crate) fn sharp(reach: f64, outline: f64) -> u16 {
    let byte = |number: f64| floats::clampf(number.round(), 0.0, 255.0) as u8;
    u16::from_le_bytes([byte(reach * 2.0), byte(outline * 16.0)])
}

/// The numbers of a rectangle, as the card is told them.
pub(crate) fn part_of(rect: Rect) -> [f32; 4] {
    [rect.position.x, rect.position.y, rect.size.x, rect.size.y]
}

/// The call under way.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Pen {
    first: usize,
    reads: [Option<CardTexture>; READS],
    /// Whether any quad of it is read smooth.
    is_mixed: bool,
}

impl Pen {
    /// Goes on after what `work` holds.
    pub(crate) fn after(work: &CardWork) -> Self {
        Self {
            first: work.count(),
            reads: [None; READS],
            is_mixed: false,
        }
    }

    /// Lays one quad over what is on the canvas. A call ends only where a seventeenth picture would have to be read.
    pub(crate) fn lay(&mut self, quad: &Quad, from: Option<CardTexture>, work: &mut CardWork) {
        let read = from.map_or(0, |texture| self.read_of(texture, work));
        self.is_mixed |= matches!(
            quad.way,
            Way::Smooth | Way::Water | Way::SmoothOutline | Way::Letter
        );
        write(quad, read, work);
    }

    /// The least of the four that can do it.
    fn program(&self) -> usize {
        let is_many = self.reads[FEW..].iter().any(Option::is_some);
        crate::PICTURES + usize::from(is_many) + 2 * usize::from(self.is_mixed)
    }

    fn read_of(&mut self, texture: CardTexture, work: &mut CardWork) -> u8 {
        let free = self
            .reads
            .iter()
            .position(|read| read.is_none_or(|here| here == texture));
        let line = free.unwrap_or_else(|| {
            self.end(work);
            0
        });
        self.reads[line] = Some(texture);
        line as u8
    }

    /// Ends the call, so that what comes next lies over all of it.
    pub(crate) fn end(&mut self, work: &mut CardWork) {
        let to = work.count();
        if to > self.first {
            work.calls.push(CardCall {
                program: self.program(),
                on: CardTarget::Glass,
                is_laid_over: true,
                quads: self.first..to,
                numbers: 0..0,
                reads: self.reads,
            });
        }
        *self = Self::after(work);
    }
}

/// Writes a quad as [`paint::card::QUAD_PARTS`] says.
pub(crate) fn write(quad: &Quad, read: u8, work: &mut CardWork) {
    let mut bytes = [0; QUAD_BYTES as usize];
    let [upper_left, upper_right, lower_left] = quad.corners;
    let dye = [quad.tint.r, quad.tint.g, quad.tint.b, quad.tint.a];
    let numbers = upper_left
        .into_iter()
        .chain(upper_right)
        .chain(lower_left)
        .chain(quad.part)
        .chain(dye);
    for (four, number) in bytes.as_chunks_mut::<4>().0.iter_mut().zip(numbers) {
        *four = number.to_le_bytes();
    }
    let [low, high] = quad.row.to_le_bytes();
    bytes[56..].copy_from_slice(&[read, quad.way as u8 | quad.also, low, high]);
    work.quads.extend_from_slice(&bytes);
}

/// The corners of a quad that lies straight on what it is drawn on.
pub(crate) fn straight(x: f64, y: f64, width: f64, height: f64) -> [[f32; 2]; 3] {
    let place = |x: f64, y: f64| {
        let place = Vec2::new(x, y);
        [place.x, place.y]
    };
    [place(x, y), place(x + width, y), place(x, y + height)]
}

#[cfg(test)]
mod tests;
