//! **What the four keys that move her ask for**, as the old engine worked it out (`Input.get_vector()`): how strongly
//! each is held, made into one way. The controls ask it for the keys and buttons, and a scripted walk for what it
//! presses, so that both walk her the same.

use crate::Vec2;

/// Below this a way is none: the average of what the project's file says for the four, each 0.2.
pub const fn no_way() -> f32 {
    0.2
}

/// The way, no longer than 1, of four strengths of 0 to 1: left, right, up and down.
pub fn held_way([left, right, up, down]: [f32; 4]) -> Vec2 {
    let way = Vec2 {
        x: right - left,
        y: down - up,
    };
    let length = way.length();
    if length <= f64::from(no_way()) {
        Vec2::ZERO
    } else if length > 1.0 {
        way / length
    } else {
        // Each number in 32 bits, as the engine has them.
        let length = length as f32;
        way * f64::from((length - no_way()) / (1.0 - no_way()) / length)
    }
}

#[cfg(test)]
mod tests;
