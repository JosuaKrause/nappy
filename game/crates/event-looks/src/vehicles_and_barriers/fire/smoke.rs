//! The smoke over what burns on a front's top floor: a column from the head of every burning opening there, no wider at
//! its foot than the opening, wider over the ledge and leaning east as it rises, its sides fading along the lean, and cut
//! where the strip of smoke begins again. What burns on the roof has its smoke in its own loop. Replaces the smoke of
//! `src/events/simulation/views/building_fire.gd`.

use crate::common::Stage;
use base::{Rect, Vec2, floats, floats::floori, sort};
use paint::{Drawn, Layer, PictureId, Shape};
use ports::FrontParts;
use rows::city_kit::{self, Cage, Door, Part, WindowLook};
use rows::kit_fire;

/// The strip of smoke, its pictures numbered round the loop.
const PICTURE: &str = "illustrated/burning-building/smoke_";
/// The height on the strip that lies on the head of the opening the smoke comes from.
const FOOT_ON_THE_STRIP: f64 = 120.0;
/// How wide the strip is, which goes on into itself, and the middle of the foot of each of its two columns.
const STRIP: f64 = 160.0;
const COLUMNS: [f64; 2] = [38.0, 121.0];
/// How far to each side of its middle a column is at its foot, the opening with its stone, and over the ledge, where it is
/// as wide as a bay and the fade it shares with the next.
const FOOT_HALF: f64 = 26.0;
const HALF: f64 = 39.0;
/// How far over the head of the opening it is full wide.
const OPENS_OVER: f64 = 18.0;
/// What the lean is given at the wall's east end.
const LEANS_OVER: f64 = 14.0;
/// How far it leans for each px it rises, and how far each side of it fades.
const LEAN: f64 = 0.22;
const FADE: f64 = 14.0;
/// The old game's engine cuts polygons on a grid this fine.
const GRID: f64 = 1e5;

/// A line up a column, along which one share of the smoke is left.
#[derive(Clone, Copy, Debug)]
struct UpALine {
    head: Vec2,
    bottom: f64,
    foot_x: f64,
    wide_x: f64,
    share: f64,
}

impl UpALine {
    /// Where it is at the height `y`: out from its place at the foot to its place over the ledge, and leaning all the way.
    fn x_at(&self, y: f64) -> f64 {
        let up = floats::clampf(
            (self.bottom - y) / (self.bottom - self.head.y() + OPENS_OVER),
            0.0,
            1.0,
        );
        floats::lerpf(self.foot_x, self.wide_x, up) + LEAN * (self.head.y() - y)
    }
}

/// Lays every column of a front's smoke at the picture `step` of the fire.
pub(super) fn lay(stage: &mut Stage<'_>, front: &FrontParts, step: i64) {
    let Some(first) = stage.pictures.find(&picture_name(0)) else {
        return;
    };
    let size = stage.pictures.region(first).size;
    let mut heads = burning_heads(front);
    sort::sort_custom(&mut heads, |a, b| a.x() < b.x());
    for (which, head) in heads.iter().enumerate() {
        for &stretch in &front.open_wall {
            if head.x() > stretch.0 && head.x() < stretch.1 {
                column(stage, front.foot, *head, stretch, which, step, size);
            }
        }
    }
}

/// The name of the picture `frame` of the strip, counted round the loop.
fn picture_name(frame: i64) -> String {
    format!("{PICTURE}{}", frame.rem_euclid(kit_fire::FRAMES))
}

/// The middle of the head of every opening that burns right under the wall's head: the windows of the top floor, and on a
/// house of one floor the door, the shops' doors and windows and a portico's porch.
fn burning_heads(front: &FrontParts) -> Vec<Vec2> {
    let mut heads = Vec::new();
    for &(cell, at) in &front.windows {
        if front.kept_from_fire.contains(&cell) {
            continue;
        }
        let look = if front.tall.contains(&cell) {
            WindowLook::TallBurnt
        } else {
            WindowLook::Burnt
        };
        add_heads(
            front,
            &city_kit::window(look, false, Cage::Box),
            at,
            &mut heads,
        );
    }
    for &shop in &front.shops {
        add_heads(front, &city_kit::burnt_shop(false), shop, &mut heads);
    }
    if let Some(at) = front.entrance {
        add_heads(
            front,
            &city_kit::door(Door::Burnt, false, false),
            at,
            &mut heads,
        );
    }
    if let Some(at) = front.portico {
        add_heads(front, &city_kit::portico(true, false), at, &mut heads);
    }
    heads
}

fn add_heads(front: &FrontParts, part: &Part, at: Vec2, heads: &mut Vec<Vec2>) {
    if at.y() - city_kit::FLOOR > front.head {
        return;
    }
    for opening in part.openings() {
        heads.push(at + Vec2::new(opening.center().x(), opening.position.y()));
    }
}

/// The column number `which`, its foot on `head` in the `stretch` of wall that shows, so that no smoke begins over another
/// building. It is cut into its two faded sides and its middle, each under the height where it is full wide and over it.
fn column(
    stage: &mut Stage<'_>,
    foot: Vec2,
    head: Vec2,
    stretch: (f64, f64),
    which: usize,
    step: i64,
    size: Vec2,
) {
    let opens = head.y() - OPENS_OVER;
    let top = head.y() - FOOT_ON_THE_STRIP;
    let bottom = top + size.y();
    let west = floats::maxf(head.x() - HALF, stretch.0 - LEAN * OPENS_OVER);
    let east = floats::minf(head.x() + HALF, stretch.1 - LEANS_OVER);
    let line = |aside: f64, wide_x: f64, share: f64| UpALine {
        head,
        bottom,
        foot_x: head.x() + aside,
        wide_x,
        share,
    };
    let lines = [
        line(-FOOT_HALF, west, 0.0),
        line(-FOOT_HALF + FADE, west + FADE, 1.0),
        line(FOOT_HALF - FADE, east - FADE, 1.0),
        line(FOOT_HALF, east, 0.0),
    ];
    let strip = Vec2::new(head.x() - COLUMNS[which % COLUMNS.len()], top);
    // The whole column shows one picture of the strip, so it is looked for once.
    let frame = floori(step as f64 / 2.0) + 3 * which as i64;
    let Some(picture) = stage.pictures.find(&picture_name(frame)) else {
        return;
    };
    for pair in lines.windows(2) {
        for level in [Vec2::new(opens, bottom), Vec2::new(top, opens)] {
            between(stage, foot, [pair[0], pair[1]], level, strip, picture, size);
        }
    }
}

/// The smoke between two lines from the height `level.x` down to `level.y`, off a strip whose west end is at `strip`: a
/// piece of each repeat of the strip it crosses.
fn between(
    stage: &mut Stage<'_>,
    foot: Vec2,
    [west, east]: [UpALine; 2],
    level: Vec2,
    strip: Vec2,
    picture: PictureId,
    size: Vec2,
) {
    let part = [
        Vec2::new(west.x_at(level.x()), level.x()),
        Vec2::new(east.x_at(level.x()), level.x()),
        Vec2::new(east.x_at(level.y()), level.y()),
        Vec2::new(west.x_at(level.y()), level.y()),
    ];
    let pieces = uncrossed(part);
    let mut x =
        strip.x() + ((floats::minf(part[0].x(), part[3].x()) - strip.x()) / STRIP).floor() * STRIP;
    while x < floats::maxf(part[1].x(), part[2].x()) {
        let left = Vec2::new(x, level.x()).x();
        let right = Vec2::new(x + STRIP, level.x()).x();
        for piece in &pieces {
            let outline = within(piece, left, right);
            if !outline.is_empty() {
                let whole = Rect::at(foot + Vec2::new(x, strip.y()), size);
                let corners = outline
                    .into_iter()
                    .map(|corner| {
                        let (from, to) = (west.x_at(corner.y()), east.x_at(corner.y()));
                        let across = (corner.x() - from) / (to - from);
                        let share = floats::lerpf(west.share, east.share, across);
                        (foot + corner, floats::clampf(share, 0.0, 1.0) as f32)
                    })
                    .collect();
                let what = Shape::Faded {
                    picture,
                    whole,
                    corners,
                };
                let feet = foot.y() + super::BEFORE_THE_WALL;
                stage.list.add(Drawn::new(Layer::Entities, feet, what));
            }
        }
        x += STRIP;
    }
}

/// The narrow middle of a column whose stretch of wall is narrow has its two sides crossing: the two triangles it then
/// is, the lower first, and else `part` itself.
fn uncrossed(part: [Vec2; 4]) -> Vec<Vec<Vec2>> {
    let [west_up, east_up, east_down, west_down] = part;
    let (up, down) = (east_up.x() - west_up.x(), east_down.x() - west_down.x());
    if up * down >= 0.0 {
        return vec![part.to_vec()];
    }
    let share = up / (up - down);
    let cross = east_up + (east_down - east_up) * share;
    vec![
        vec![cross, east_down, west_down],
        vec![west_up, east_up, cross],
    ]
}

/// The part of the trapezoid `part`, its upper and lower edge level, that lies between `left` and `right`, on the old
/// engine's grid; empty where nothing with an area is left.
fn within(part: &[Vec2], left: f64, right: f64) -> Vec<Vec2> {
    let on_the_grid = |number: f64| (number * GRID).round() / GRID;
    let mut corners: Vec<(f64, f64)> = part
        .iter()
        .map(|corner| (on_the_grid(corner.x()), on_the_grid(corner.y())))
        .collect();
    let (left, right) = (on_the_grid(left), on_the_grid(right));
    for (edge, keeps_right) in [(left, true), (right, false)] {
        let is_in = |x: f64| {
            if keeps_right { x >= edge } else { x <= edge }
        };
        let mut kept = Vec::with_capacity(corners.len() + 1);
        for (index, &one) in corners.iter().enumerate() {
            let next = corners[(index + 1) % corners.len()];
            if is_in(one.0) {
                kept.push(one);
            }
            if is_in(one.0) != is_in(next.0) {
                // The old engine goes up the edge from its lower end and drops what is past the grid.
                let (low, high) = if one.1 >= next.1 {
                    (one, next)
                } else {
                    (next, one)
                };
                let share = (edge - low.0) / (high.0 - low.0);
                let rise = ((high.1 - low.1) * share * GRID).trunc() / GRID;
                kept.push((edge, on_the_grid(low.1 + rise)));
            }
        }
        corners = kept;
    }
    corners.dedup();
    if corners.len() > 1 && corners.first() == corners.last() {
        corners.pop();
    }
    let area: f64 = (0..corners.len())
        .map(|index| {
            let (one, next) = (corners[index], corners[(index + 1) % corners.len()]);
            one.0 * next.1 - next.0 * one.1
        })
        .sum();
    if corners.len() < 3 || area.abs() < 1.0 / GRID {
        return Vec::new();
    }
    // The old engine turns every outline the same way round.
    if area < 0.0 {
        corners.reverse();
    }
    // The old engine's outline begins after the east end of its upper edge, and where it begins says which triangles it
    // is cut into.
    let east_end = (0..corners.len()).max_by(|&one, &two| {
        let (one, two) = (corners[one], corners[two]);
        two.1.total_cmp(&one.1).then(one.0.total_cmp(&two.0))
    });
    let count = corners.len();
    corners.rotate_left(east_end.map_or(0, |at| (at + 1) % count));
    corners.into_iter().map(|(x, y)| Vec2::new(x, y)).collect()
}

#[cfg(test)]
mod tests;
