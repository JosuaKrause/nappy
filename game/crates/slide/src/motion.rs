//! One move of her two circles until something is in the way.
//!
//! From `GodotSpace2D::test_body_motion()` of Godot's `godot_space_2d.cpp` (MIT, `LICENSE-godot.txt`). It never answers
//! a place in which she is deeper in something than she was.

use crate::Near;
use crate::body::{Contact, EPSILON};
use base::{Vec2, her_numbers::PRAM_BODY_RADIUS, tuning::PLAYER_BODY_RADIUS};
use ports::SolidOf;

/// How far off a wall she is kept, in px (`CharacterBody2D.safe_margin`).
pub const MARGIN: f32 = 0.08;

/// How deep in that margin she may stand before she is moved out of it: a twentieth, by a number of 64 bits.
const RESTS_AT: f32 = (MARGIN as f64 * 0.05) as f32;

/// How often she is moved out of what she stands in, how much of the depth each time, and how many contacts are looked
/// at.
const TIMES_OUT: usize = 4;
const SHARE_OUT: f64 = 0.4;
const CONTACTS: usize = 32;

/// How often the way to a thing is halved.
const HALVINGS: usize = 8;

/// What a move came to.
#[derive(Clone, Copy, Debug)]
pub struct Motion {
    pub travel: Vec2,
    pub remainder: Vec2,
    /// The largest share of the way with nothing in it and the smallest that met something, as far as was looked.
    pub safe_share: f32,
    pub unsafe_share: f32,
    pub hit: Option<Hit>,
}

/// What stopped her: the way out of it, and how deep she would have been.
#[derive(Clone, Copy, Debug)]
pub struct Hit {
    pub normal: Vec2,
    /// The point of her circle deepest in it, which the engine calls the place of the collision.
    pub at: Vec2,
    pub depth: f32,
    pub of: SolidOf,
}

/// Moves her body round `from`, and the stroller's round `stroller` beside it, by `by`. With `out_counts` being moved out
/// of something counts as touching it, also where nothing is in the way afterwards.
pub fn test_motion(
    from: Vec2,
    stroller: Option<Vec2>,
    by: Vec2,
    near: &Near<'_>,
    out_counts: bool,
) -> Motion {
    let circles = [
        Some((Vec2::ZERO, PLAYER_BODY_RADIUS)),
        stroller.map(|off| (off, PRAM_BODY_RADIUS)),
    ];
    let (at, was_in) = move_out(from, circles, near);
    let (safe, over, by_which) = how_far(at, circles, by, near);
    let hit = if (out_counts && was_in) || safe < 1.0 {
        let asked = |index: usize| safe >= 1.0 || by_which == Some(index);
        deepest(at + by * f64::from(over), circles, asked, by, near)
    } else {
        None
    };
    let out = at - from;
    if hit.is_none() {
        return Motion {
            travel: by + out,
            remainder: Vec2::ZERO,
            safe_share: safe,
            unsafe_share: over,
            hit,
        };
    }
    let gone = by * f64::from(safe);
    Motion {
        travel: gone + out,
        remainder: by - gone,
        safe_share: safe,
        unsafe_share: over,
        hit,
    }
}

type Circles = [Option<(Vec2, f64)>; 2];

/// Moves her out of what she stands in, a part of the depth at a time; whether she stood in anything.
fn move_out(from: Vec2, circles: Circles, near: &Near<'_>) -> (Vec2, bool) {
    let (mut at, mut was_in) = (from, false);
    for _ in 0..TIMES_OUT {
        let mut contacts = [None::<Contact>; CONTACTS];
        let mut count = 0;
        for (off, radius) in circles.into_iter().flatten() {
            for body in near.bodies() {
                if let Some(contact) = body.contact(at + off, radius, MARGIN)
                    && count < CONTACTS
                {
                    contacts[count] = Some(contact);
                    count += 1;
                }
            }
        }
        if count == 0 {
            break;
        }
        was_in = true;
        let mut out = Vec2::ZERO;
        for contact in contacts.into_iter().flatten() {
            let into = (contact.inside - contact.edge).normalized();
            let depth = (into.dot(contact.inside + out) - into.dot(contact.edge)) as f32;
            if f64::from(depth) > f64::from(RESTS_AT) + EPSILON {
                out -= into * f64::from(depth - RESTS_AT) * SHARE_OUT;
            }
        }
        if out == Vec2::ZERO {
            break;
        }
        at += out;
    }
    (at, was_in)
}

/// The share of `by` she can go, the share at which she is in something, and which of the circles that is. A circle that
/// stands in something already goes nowhere.
fn how_far(at: Vec2, circles: Circles, by: Vec2, near: &Near<'_>) -> (f32, f32, Option<usize>) {
    let mut answer = (1.0, 1.0, None);
    // Of each shorter way the engine asks the direction of the whole one first.
    let way = by.normalized();
    for (index, circle) in circles.into_iter().enumerate() {
        let Some((off, radius)) = circle else {
            continue;
        };
        let place = at + off;
        let (mut safe, mut over) = (1.0, 1.0);
        for body in near.bodies() {
            if !body.is_touched(place, radius, by, None) {
                continue;
            }
            if body.is_touched(place, radius, Vec2::ZERO, None) {
                return (0.0, 0.0, Some(index));
            }
            let (low, high) =
                halve(|share| body.is_touched(place, radius, by * f64::from(share), Some(way)));
            if low < safe {
                (safe, over) = (low, high);
            }
        }
        if safe < 1.0 && safe < answer.0 {
            answer = (safe, over, Some(index));
        }
    }
    answer
}

/// Between which two shares the first touch lies. It goes toward the end it keeps finding by three quarters at once.
fn halve(touches: impl Fn(f32) -> bool) -> (f32, f32) {
    let (mut low, mut high, mut step) = (0.0, 1.0, 0.5);
    for turn in 0..HALVINGS {
        let share = low + (high - low) * step;
        if touches(share) {
            high = share;
            step = if turn == 0 || low > 0.0 { 0.5 } else { 0.25 };
        } else {
            low = share;
            step = if turn == 0 || high < 1.0 { 0.5 } else { 0.75 };
        }
    }
    (low, high)
}

/// What she is deepest in with her body round `at`, asked of the circles `asked` names.
fn deepest(
    at: Vec2,
    circles: Circles,
    asked: impl Fn(usize) -> bool,
    by: Vec2,
    near: &Near<'_>,
) -> Option<Hit> {
    let least = RESTS_AT.min(by.length() as f32);
    let mut best: Option<Hit> = None;
    for (index, circle) in circles.into_iter().enumerate() {
        let Some((off, radius)) = circle.filter(|_| asked(index)) else {
            continue;
        };
        for body in near.bodies() {
            let Some(contact) = body.contact(at + off, radius, MARGIN) else {
                continue;
            };
            let out = contact.edge - contact.inside;
            let depth = out.length() as f32;
            if depth >= least && depth > best.map_or(0.0, |hit| hit.depth) {
                best = Some(Hit {
                    normal: out / f64::from(depth),
                    at: contact.inside,
                    depth,
                    of: body.whose(),
                });
            }
        }
    }
    best
}
