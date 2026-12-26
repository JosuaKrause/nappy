//! A picture of four bytes a pixel, straight alpha, and what the bake does to one.
//!
//! The operations are the ones `tools/bake_atlases.gd` asks of Godot's `Image`: the PNG reader,
//! `fix_alpha_edges()`, `get_used_rect()`, `blit_rect()` (a plain copy, no blending) and the PNG
//! writer. They are copied from what Godot does, so that a picture that is already a PNG comes out
//! of the bake pixel for pixel as Godot lays it.

use std::fs::File;
use std::io::{BufWriter, Cursor};
use std::path::Path;

use crate::pack::{Rect, Size};

/// Godot's `Image.fix_alpha_edges()`: a pixel fainter than this takes a neighbor's color.
const ALPHA_THRESHOLD: u8 = 20;
/// How far that neighbor may be, along each axis.
const MAX_RADIUS: i32 = 4;

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Picture {
    pub width: i32,
    pub height: i32,
    /// Red, green, blue and alpha, row by row.
    pub data: Vec<u8>,
}

impl Picture {
    #[must_use]
    pub fn new(width: i32, height: i32) -> Self {
        Self {
            width,
            height,
            data: vec![0; offset(width, 0, height)],
        }
    }

    #[must_use]
    pub const fn size(&self) -> Size {
        Size {
            w: self.width,
            h: self.height,
        }
    }

    /// Where a pixel's four bytes start.
    #[must_use]
    pub fn at(&self, x: i32, y: i32) -> usize {
        offset(self.width, x, y)
    }

    /// Reads a PNG, whatever its color type, as four bytes a pixel.
    ///
    /// # Errors
    /// Says what the decoder found wrong.
    pub fn from_png(bytes: &[u8]) -> Result<Self, String> {
        let mut decoder = png::Decoder::new(Cursor::new(bytes));
        decoder.set_transformations(png::Transformations::EXPAND | png::Transformations::STRIP_16);
        let mut reader = decoder.read_info().map_err(|e| e.to_string())?;
        let length = reader
            .output_buffer_size()
            .ok_or_else(|| "too large to read".to_owned())?;
        let mut buffer = vec![0; length];
        let info = reader.next_frame(&mut buffer).map_err(|e| e.to_string())?;
        buffer.truncate(info.buffer_size());
        let data = match info.color_type {
            png::ColorType::Rgba => buffer,
            png::ColorType::Rgb => buffer
                .as_chunks::<3>()
                .0
                .iter()
                .flat_map(|p| [p[0], p[1], p[2], 255])
                .collect(),
            png::ColorType::GrayscaleAlpha => buffer
                .as_chunks::<2>()
                .0
                .iter()
                .flat_map(|p| [p[0], p[0], p[0], p[1]])
                .collect(),
            png::ColorType::Grayscale => buffer.iter().flat_map(|&g| [g, g, g, 255]).collect(),
            png::ColorType::Indexed => return Err("an indexed PNG was not expanded".to_owned()),
        };
        Ok(Self {
            width: i32::try_from(info.width).map_err(|e| e.to_string())?,
            height: i32::try_from(info.height).map_err(|e| e.to_string())?,
            data,
        })
    }

    /// Gives every nearly clear pixel the color of the nearest pixel that is not, so that a
    /// filtered sample beside an edge finds that color and not black. Alpha is not changed.
    pub fn fix_alpha_edges(&mut self) {
        let source = self.data.clone();
        for y in 0..self.height {
            for x in 0..self.width {
                let here = self.at(x, y);
                if source[here + 3] >= ALPHA_THRESHOLD {
                    continue;
                }
                let mut closest: Option<(i32, usize)> = None;
                for ny in (y - MAX_RADIUS).max(0)..=(y + MAX_RADIUS).min(self.height - 1) {
                    for nx in (x - MAX_RADIUS).max(0)..=(x + MAX_RADIUS).min(self.width - 1) {
                        let distance = (y - ny) * (y - ny) + (x - nx) * (x - nx);
                        if closest.is_some_and(|(d, _)| distance >= d) {
                            continue;
                        }
                        let there = self.at(nx, ny);
                        if source[there + 3] >= ALPHA_THRESHOLD {
                            closest = Some((distance, there));
                        }
                    }
                }
                if let Some((_, there)) = closest {
                    self.data[here..here + 3].copy_from_slice(&source[there..there + 3]);
                }
            }
        }
    }

    /// The smallest rectangle holding every pixel that is not quite clear, if there is one.
    #[must_use]
    pub fn used_rect(&self) -> Option<Rect> {
        let (mut min_x, mut min_y, mut max_x, mut max_y) = (i32::MAX, i32::MAX, -1, -1);
        for y in 0..self.height {
            for x in 0..self.width {
                if self.data[self.at(x, y) + 3] > 0 {
                    min_x = min_x.min(x);
                    min_y = min_y.min(y);
                    max_x = max_x.max(x);
                    max_y = max_y.max(y);
                }
            }
        }
        (max_x >= 0).then(|| Rect {
            x: min_x,
            y: min_y,
            w: max_x - min_x + 1,
            h: max_y - min_y + 1,
        })
    }

    /// Copies `from`'s rectangle `source` to `(x, y)` here, what falls outside either left out.
    pub fn blit(&mut self, from: &Self, source: Rect, x: i32, y: i32) {
        for row in 0..source.h {
            let (sy, ty) = (source.y + row, y + row);
            if sy < 0 || sy >= from.height || ty < 0 || ty >= self.height {
                continue;
            }
            let first = (-source.x).max(-x).max(0);
            let last = source.w.min(from.width - source.x).min(self.width - x);
            if last <= first {
                continue;
            }
            let length = offset(1, 0, last - first);
            let to = self.at(x + first, ty);
            let start = from.at(source.x + first, sy);
            self.data[to..to + length].copy_from_slice(&from.data[start..start + length]);
        }
    }
}

/// The byte where pixel `(x, y)` of a picture `width` wide starts.
#[must_use]
pub fn offset(width: i32, x: i32, y: i32) -> usize {
    usize::try_from(i64::from(y) * i64::from(width) + i64::from(x)).unwrap_or(0) * 4
}

/// Writes `data` as an 8-bit PNG, colored or gray.
///
/// # Errors
/// Says why the file could not be written.
pub fn write_png(
    path: &Path,
    width: i32,
    height: i32,
    color: png::ColorType,
    data: &[u8],
) -> Result<(), String> {
    let fail = |e: String| format!("could not write {}: {e}", path.display());
    let file = File::create(path).map_err(|e| fail(e.to_string()))?;
    let mut encoder = png::Encoder::new(
        BufWriter::new(file),
        u32::try_from(width).map_err(|e| fail(e.to_string()))?,
        u32::try_from(height).map_err(|e| fail(e.to_string()))?,
    );
    encoder.set_color(color);
    encoder.set_depth(png::BitDepth::Eight);
    let mut writer = encoder.write_header().map_err(|e| fail(e.to_string()))?;
    writer
        .write_image_data(data)
        .map_err(|e| fail(e.to_string()))?;
    writer.finish().map_err(|e| fail(e.to_string()))
}
