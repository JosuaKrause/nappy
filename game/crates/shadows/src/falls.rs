//! Where the things on a roof throw their shadows, and what of them falls past its edge. Replaces the working out in
//! `src/city/roof_shadows.gd`.
//!
//! **A shadow that passes the roof's edge is moved down the screen by the height it falls**: by the wall's drawn height onto
//! the street, by the difference of the two walls onto a lower roof. It goes no farther along the light for falling farther,
//! as a house's own shadow is one tile whatever its height. A higher house in its way stops it. Where the next roof to the
//! south covers this house's front up to its head, no wall is drawn between the two, and the shadow runs on across it.

use crate::roofs::{LitRoof, TILE, outlines_of};
use base::{Cell, CellRect, Rect, TileGrid, Vec2, polygons};
use paint::{Shade, shade};

/// How far from a lot, in tiles, another's roof is looked for. The longest shadow, that of a stack of the power station,
/// reaches under five tiles past its roof's edge and lands as far past its lot's; the rest is for a roof drawn north of its
/// own lot, over the front of the house there.
pub(crate) const REACH: i32 = 10;

/// Where one roof's things throw their shadows.
#[derive(Clone, Debug, Default)]
pub(crate) struct Fall {
    pub(crate) own: Shade,
    /// On other roofs, by their line in the list.
    pub(crate) onto: Vec<(usize, Shade)>,
    pub(crate) street: Shade,
}

/// The roofs near these tiles, by their lines, but the one that stands on just them.
pub(crate) fn near(roofs: &[LitRoof], tiles: CellRect) -> impl Iterator<Item = usize> {
    let reach = tiles.grow(REACH);
    roofs
        .iter()
        .enumerate()
        .filter(move |(_, roof)| roof.lot != tiles && roof.lot.intersects(reach))
        .map(|(line, _)| line)
}

/// Where the things on the roof of this line throw their shadows.
pub(crate) fn fall_of(roofs: &[LitRoof], line: usize, grid: &TileGrid) -> Fall {
    let roof = &roofs[line];
    let mut fall = Fall::default();
    if roof.thrown.is_empty() {
        return fall;
    }
    let surface = roof.surface(grid);
    let mut lower = Vec::new();
    let mut higher = Vec::new();
    for other in near(roofs, roof.lot) {
        let there = &roofs[other];
        if there.wall_rows > roof.wall_rows && !there.is_one_with(roof) {
            let above = there.tiles_above(roof.wall_rows);
            higher.extend(above.into_iter().map(|tiles| grid.rect_of(tiles)));
        } else {
            lower.push(other);
        }
    }
    let mut past = Shade::default();
    let edge = outlines_of(&surface, Vec2::default());
    for thrown in &roof.thrown {
        fall.own.lay_all(&thrown.within(&surface));
        past.lay_all(&unstopped(thrown.without(&edge), &higher));
    }
    if past.is_empty() {
        return fall;
    }
    past = over_the_front(past, roofs, line, &lower, grid, &mut fall);
    let height = roof.height();
    for other in lower {
        let there = &roofs[other];
        let down = if there.is_one_with(roof) {
            Vec2::default()
        } else {
            Vec2::new(0.0, height - there.height())
        };
        let areas = there.surface(grid);
        lay_onto(&mut fall, other, &past.moved(down).within(&areas));
        past = past.without(&outlines_of(&areas, -down));
    }
    fall.street = past.moved(Vec2::new(0.0, height));
    fall
}

/// `past`, the part of one thing's shadow beyond its own roof, less what the higher houses stop: where the shadow meets one,
/// that spot and everything past it along the light. A house the shadow does not meet is not in its way, however near it
/// stands: to the east or the north of the thing it stands behind it.
fn unstopped(past: Shade, higher: &[Rect]) -> Shade {
    if past.is_empty() || higher.is_empty() {
        return past;
    }
    let stopped: Vec<Vec<Vec2>> = higher
        .iter()
        .flat_map(|mass| past.within(&[*mass]).triangles())
        .map(along_the_light)
        .collect();
    if stopped.is_empty() {
        past
    } else {
        past.without(&stopped)
    }
}

/// Three corners, and everything past them along the light.
fn along_the_light(patch: [Vec2; 3]) -> Vec<Vec2> {
    let farther = Vec2::new(-1.0, 1.0) * f64::from(REACH) * TILE;
    let mut points = patch.to_vec();
    points.extend(patch.map(|corner| corner + farther));
    let mut hull = polygons::convex_hull(&points);
    hull.pop();
    hull
}

/// Lays the part of `past` that runs over the roof's front where one of the lower roofs, the next one south, covers it up to
/// its head: no wall is drawn there, so nothing shows a height to fall. The rest is answered.
fn over_the_front(
    mut past: Shade,
    roofs: &[LitRoof],
    line: usize,
    lower: &[usize],
    grid: &TileGrid,
    fall: &mut Fall,
) -> Shade {
    let front = roofs[line].front();
    for other in lower {
        for run in roofs[*other].tiles() {
            let covered = run.intersection(front);
            if !covered.has_area() || run.position.y > front.position.y {
                continue;
            }
            let strip = [grid.rect_of(CellRect::at(
                Cell::new(covered.position.x, run.position.y),
                Cell::new(covered.size.x, run.size.y),
            ))];
            lay_onto(fall, *other, &past.within(&strip));
            past = past.without(&outlines_of(&strip, Vec2::default()));
        }
    }
    past
}

fn lay_onto(fall: &mut Fall, other: usize, dark: &Shade) {
    if dark.is_empty() {
        return;
    }
    if let Some((_, there)) = fall.onto.iter_mut().find(|(line, _)| *line == other) {
        there.lay_all(dark);
        return;
    }
    let mut there = Shade::default();
    there.lay_all(dark);
    fall.onto.push((other, there));
}

/// **The one tile a taller house casts on this roof**, by the rule of the ground: a tile is dark when a taller house stands to
/// its north-east, and half dark, cut on its slant, when one stands to its north and none to its north-east. The taller house
/// reaches down to where its wall comes through this roof, and where this roof starts at the foot of its front, down to that
/// foot. Where the taller roof reaches over a sidewalk, the shadow starts that much farther up. No taller house casts on a
/// roof's own reach: only one across the sidewalk could, and this roof is drawn on over that one's front.
pub(crate) fn lay_the_step_down(dark: &mut Shade, roofs: &[LitRoof], line: usize, grid: &TileGrid) {
    let roof = &roofs[line];
    let mut higher: Vec<CellRect> = Vec::new();
    let mut taller: Vec<&LitRoof> = Vec::new();
    for other in near(roofs, roof.lot).map(|other| &roofs[other]) {
        if other.wall_rows > roof.wall_rows && !other.is_one_with(roof) {
            taller.push(other);
            higher.extend(other.tiles_above(roof.wall_rows));
            if roof.stands_at_the_foot_of(other) {
                higher.push(other.foot_of_the_front(roof.wall_rows));
            }
        }
    }
    if higher.is_empty() {
        return;
    }
    let own = roof.tiles();
    let stands_higher = |tile: Cell| {
        higher.iter().any(|tiles| tiles.has_cell(tile)) && !own.iter().any(|run| run.has_cell(tile))
    };
    for tile in own.iter().flat_map(|run| run.cells()) {
        if stands_higher(tile + Cell::new(1, -1)) {
            dark.lay(shade::full_tile(tile, grid));
        } else if stands_higher(tile + Cell::new(0, -1)) {
            dark.lay(shade::corner_of_tile(tile, grid));
        } else {
            lay_the_shade_of_a_reach(dark, tile, &taller, grid);
        }
    }
}

/// The south end of a tile of a lower roof, as deep as the roof of a taller house right east of it reaches over the sidewalk:
/// the shadow of that much of its edge.
fn lay_the_shade_of_a_reach(dark: &mut Shade, tile: Cell, taller: &[&LitRoof], grid: &TileGrid) {
    let deep = taller
        .iter()
        .map(|other| other.reach_past(tile + Cell::new(1, 0)))
        .fold(0.0, base::floats::maxf);
    if deep > 0.0 {
        let here = grid.rect_of(CellRect::at(tile, Cell::new(1, 1)));
        let south = here.end().y() - deep;
        dark.lay(shade::corners(Rect::new(
            here.position.x(),
            south,
            here.size.x(),
            deep,
        )));
    }
}

#[cfg(test)]
mod tests;
