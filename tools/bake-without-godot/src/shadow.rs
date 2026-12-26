//! The one picture of the shadow page that is drawn and not read: the disc every level oval shadow
//! is stretched from.
//!
//! Replaces `GroundShape.shadow_oval_image()` in `src/ground_shape.gd`, with its radius, its sixteen
//! samples a pixel and its name. The sample places are 32-bit floats, as a Godot `Vector2`'s are.

use crate::picture::Picture;

/// The region the disc is baked under.
pub const NAME: &str = "shadows/oval";
const RADIUS: i32 = 48;
const SUPERSAMPLES: u8 = 4;

#[must_use]
pub fn oval() -> Picture {
    let side = 2 * RADIUS;
    let mut picture = Picture::new(side, side);
    let step = 1.0 / f64::from(SUPERSAMPLES);
    #[allow(clippy::cast_precision_loss, reason = "a radius of 48")]
    let centre = RADIUS as f32;
    let radius_squared = f64::from(RADIUS * RADIUS);
    for y in 0..side {
        for x in 0..side {
            let mut inside = 0_u32;
            for sy in 0..SUPERSAMPLES {
                for sx in 0..SUPERSAMPLES {
                    #[allow(
                        clippy::cast_possible_truncation,
                        reason = "Godot keeps the sample's place in 32 bits"
                    )]
                    let (px, py) = (
                        (f64::from(x) + (f64::from(sx) + 0.5) * step) as f32,
                        (f64::from(y) + (f64::from(sy) + 0.5) * step) as f32,
                    );
                    let (dx, dy) = (px - centre, py - centre);
                    if f64::from(dx * dx + dy * dy) <= radius_squared {
                        inside += 1;
                    }
                }
            }
            let samples = u32::from(SUPERSAMPLES) * u32::from(SUPERSAMPLES);
            // Godot's set_pixel() cuts the fraction of alpha * 255 off.
            let alpha = u8::try_from(inside * 255 / samples).unwrap_or(255);
            let here = picture.at(x, y);
            picture.data[here..here + 4].copy_from_slice(&[255, 255, 255, alpha]);
        }
    }
    picture
}
