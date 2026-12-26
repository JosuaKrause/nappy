//! Cutting a rectangle of the world by a grid: how a picture that repeats is laid over ground of any size.

use base::{Rect, Vec2, floats};

/// `rect` cut at every line of a grid of `period` steps through `anchor`, row by row. Each part lies in one repeat of the
/// picture, so it can be laid as a part of it ([`offset_of`] says from where). Replaces `src/city/rect_cut.gd`.
pub fn parts(rect: Rect, period: Vec2, anchor: Vec2) -> Vec<Rect> {
    let columns = spans(rect.position.x(), rect.end().x(), period.x(), anchor.x());
    let rows = spans(rect.position.y(), rect.end().y(), period.y(), anchor.y());
    rows.iter()
        .flat_map(|(top, foot)| {
            columns
                .iter()
                .map(move |(left, right)| Rect::new(*left, *top, right - left, foot - top))
        })
        .collect()
}

/// How far into a repeat of the picture `place` is.
pub fn offset_of(place: Vec2, period: Vec2, anchor: Vec2) -> Vec2 {
    Vec2::new(
        floats::fposmod(place.x() - anchor.x(), period.x()),
        floats::fposmod(place.y() - anchor.y(), period.y()),
    )
}

/// The ends are kept in 32 bits, as the old game keeps them, and each next one is reckoned from the one before.
fn spans(low: f64, high: f64, period: f64, anchor: f64) -> Vec<(f64, f64)> {
    let mut spans = Vec::new();
    let mut at = low;
    while at < high {
        let next = floats::minf(
            anchor + (((at - anchor) / period).floor() + 1.0) * period,
            high,
        );
        // A step too small to be told from nothing would never come to the end.
        if next <= at {
            break;
        }
        let kept = Vec2::new(at, next);
        spans.push((kept.x(), kept.y()));
        at = next;
    }
    spans
}

#[cfg(test)]
mod tests;
