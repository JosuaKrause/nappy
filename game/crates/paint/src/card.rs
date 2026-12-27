//! What the graphics card is told: finished values which the painter fills and the shell carries out.
//!
//! The painter knows no browser and the shell no picture, so this is all that lies between them. **The shell reads it as it
//! stands and decides nothing**: at the start it makes what [`CardSetup`] names, and for each picture it uploads
//! [`CardWork::quads`] once and goes through [`CardWork::calls`] in order. Where the browser took the drawing surface away it
//! makes everything of the setup again and says so to the painter, which remembers what lay in the kept pictures.

use crate::SheetId;
use std::ops::Range;

/// How many pictures one call can read from, and so how many sheets can take turns in it: what every device with WebGL 2
/// can.
pub const READS: usize = 16;

/// Bytes of one quad in [`CardWork::quads`].
pub const QUAD_BYTES: i32 = 60;

/// What a quad is made of, in this order: one line for each attribute of the vertex shader, whose number is the line's.
/// A quad is drawn as a strip of four corners, `gl_VertexID` 0 to 3, one instance each. A program may read what a part
/// stands for otherwise, as long as its attribute takes the same kind of numbers.
pub const QUAD_PARTS: [QuadPart; 5] = [
    // The upper left corner and the upper right.
    QuadPart::floats(0),
    // The lower left corner; how it is drawn, as whole numbers, stands behind the floats.
    QuadPart::two_floats(16),
    // The part of the sheet, in its px.
    QuadPart::floats(24),
    // The tint.
    QuadPart::floats(40),
    // Which of the reads, how it is worked out (`painter`'s), and one number more; the last is a half of 16 bits.
    QuadPart::bytes(56),
];

/// One attribute.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct QuadPart {
    /// How many numbers it has.
    pub count: i32,
    /// Four whole numbers of a byte each (`vertexAttribIPointer`) and not floats of 32 bits.
    pub is_bytes: bool,
    /// Where in the quad it begins.
    pub from: i32,
}

impl QuadPart {
    const fn floats(from: i32) -> Self {
        Self {
            count: 4,
            is_bytes: false,
            from,
        }
    }
    const fn two_floats(from: i32) -> Self {
        Self {
            count: 2,
            ..Self::floats(from)
        }
    }
    const fn bytes(from: i32) -> Self {
        Self {
            is_bytes: true,
            ..Self::floats(from)
        }
    }
}

/// What is made once, and again after the surface was lost.
#[derive(Clone, Debug, PartialEq)]
pub struct CardSetup {
    /// The texts of each program, WebGL 2's language with its first line. The attributes stand at the lines of
    /// [`QUAD_PARTS`]; the samplers are called `read0` to `read15` and stay on the units 0 to 15; `vec4 numbers[]` is the one
    /// uniform beside `vec2 surface`, the size of what is drawn on in
    /// px, its height below zero on the canvas, whose lowest row is WebGL's first.
    pub programs: Vec<CardProgram>,
    /// The pictures the painter draws itself and reads again, eight bits a channel, clear at first, never cleared after.
    pub kept: Vec<KeptPicture>,
    /// The picture [`CardTexture::Noise`] is, a file the shell loads like a sheet. It goes round both ways and is smooth.
    pub noise: &'static str,
}

#[derive(Clone, Debug, PartialEq)]
pub struct CardProgram {
    pub name: &'static str,
    pub vertex: String,
    pub fragment: String,
}

/// Goes round to both sides, and is smooth where it is read as a texture.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct KeptPicture {
    pub width: i32,
    pub height: i32,
}

/// What a call reads.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CardTexture {
    /// A sheet: smooth, not going round, its colors not times their cover and changed by no color profile. One that is not
    /// loaded is read as clear, so what stands on it is not there yet and nothing else is wrong.
    Sheet(SheetId),
    /// A line of [`CardSetup::kept`].
    Kept(usize),
    Noise,
    /// The canvas as it is when the call's turn comes: the shell copies it before a call that reads this.
    Copied,
}

/// What a call draws on.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CardTarget {
    /// The canvas.
    Glass,
    /// A line of [`CardSetup::kept`]. Its row 0 is the picture's upper edge.
    Kept(usize),
}

/// `drawArraysInstanced(TRIANGLE_STRIP, 0, 4, quads.len())`.
#[derive(Clone, Debug, PartialEq)]
pub struct CardCall {
    /// A line of [`CardSetup::programs`].
    pub program: usize,
    pub on: CardTarget,
    /// Laid over what is there by `ONE, ONE_MINUS_SRC_ALPHA`, the colors coming times their cover; else written over it.
    pub is_laid_over: bool,
    /// Which of [`CardWork::quads`], by number and not by byte.
    pub quads: Range<usize>,
    /// Which of [`CardWork::numbers`], by four.
    pub numbers: Range<usize>,
    pub reads: [Option<CardTexture>; READS],
}

/// All the card is told for one picture. The canvas is cleared to black before it. One such value is filled anew for each
/// picture and keeps its room.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CardWork {
    /// The part of the canvas the game is shown on: how far from the left, how far from the upper edge, how wide and how
    /// high, in px. **Every call on [`CardTarget::Glass`] is cut to it**, so that what reaches past the picture's edge
    /// does not run into the black beside it. A picture that names none shows nothing.
    pub area: [i32; 4],
    pub quads: Vec<u8>,
    pub numbers: Vec<[f32; 4]>,
    pub calls: Vec<CardCall>,
}

impl CardWork {
    /// How many quads are in it.
    pub fn count(&self) -> usize {
        self.quads.len() / QUAD_BYTES as usize
    }

    /// Empties it and keeps its room.
    pub fn clear(&mut self) {
        self.quads.clear();
        self.numbers.clear();
        self.calls.clear();
    }
}
