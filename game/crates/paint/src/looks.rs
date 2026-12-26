//! What a look is, and the shapes every look shares: a shadow, a halo, a caret, a slice.

use crate::{DrawList, Drawn, Pictures};
use base::{Color, Rect, Vec2};

/// Draws one kind of thing from a value and nothing else. `Seen` is made once a step by whoever owns the thing
/// (`EventSeen`, `CrowdSeen` and their like in `ports`); a look holds the numbers of its pictures and no state of the
/// thing. What it needs of a picture drawn between two steps is in the value too: the place before and the place now.
///
/// A look of a house, a lamp, a tree or a screen is the same trait over that thing's value, so that whoever lays out a
/// street or a screen is handed boxed looks by the root and names no part that draws.
pub trait Look<Seen: ?Sized> {
    /// Writes what it draws of `seen` on the list, `between` of the way from the step before (0) to this one (1).
    fn draw(&self, seen: &Seen, between: f64, pictures: &dyn Pictures, list: &mut DrawList);
}

/// A look that lays the pictures it is given at the place it is told, for whoever is handed a look.
#[derive(Clone, Debug, Default)]
pub struct FakeLook(pub Vec<Drawn>);

impl<Seen: ?Sized> Look<Seen> for FakeLook {
    fn draw(&self, _seen: &Seen, _between: f64, _pictures: &dyn Pictures, list: &mut DrawList) {
        for drawn in &self.0 {
            list.add(drawn.clone());
        }
    }
}

/// A shadow on the ground: always in one color, and always on [`crate::Layer::Shadows`]. Two that lie on each other are
/// darker there, as in the old game.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Shadow {
    /// A level oval, of whatever has no shadow of its own rendered.
    Oval(Rect),
    /// The long shadow rendered from the thing's model, by the way it faces, its upper left corner here. Never mirrored: the sun
    /// stands in one place.
    Rendered(crate::PictureId, Vec2),
}

/// The word each way of eight has in the name of a rendered shadow, in the order of [`base::eight_direction`]: the way the
/// one who casts it faces.
pub const SHADOW_WAYS: [&str; 8] = [
    "east",
    "south-east",
    "south",
    "south-west",
    "west",
    "north-west",
    "north",
    "north-east",
];

/// Lays the shadows of one thing that stands at `feet`. Replaces `src/visuals/ground_shadow.gd`; the picture of the oval
/// is the one baked circle.
pub fn cast(shadows: &[Shadow], feet: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
    let _ = (shadows, feet, pictures, list);
    todo!()
}

/// How many times a thing is drawn round itself for its halo, each [`rows::picture_sizes::HALO_MARGIN`] px out.
pub const HALO_PLACES: usize = 12;

/// The glow round a thing that is charging her meter now, as it is shown: the color and how strong, both eased toward
/// what is wanted a little each picture. Whoever draws the thing keeps one of these beside it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HaloNow {
    pub color: Color,
    /// 0 to 1.
    pub strength: f64,
}

impl HaloNow {
    /// Goes toward `wanted` for `delta` seconds: 0.3 s to its full strength and 0.8 s away, the color at the same rate.
    pub fn ease_toward(&mut self, wanted: HaloNow, delta: f64) {
        let _ = (wanted, delta);
        todo!()
    }
}

/// Draws everything a thing has put on `list` from line `from` on once more, as its halo: every picture of it at each of
/// [`HALO_PLACES`] places round it, on [`crate::Layer::Halo`], in the glow's color. Traced from what is drawn, so a rim
/// is never the wrong shape and says nothing about a reach (**cues**). `number` tells one halo from the next.
/// Replaces `src/ui/entity_halo.gd`.
pub fn trace_halo(glow: HaloNow, number: u32, from: usize, list: &mut DrawList) {
    let _ = (glow, number, from, list);
    todo!()
}

/// The one caret, over whatever has one: a triangle whose point is half of `width` under `at`. Hollow while the thing
/// has not started. Nothing else draws a chevron over a thing (**cues**). Replaces `Sprites.draw_caret()`.
pub fn caret(at: Vec2, width: f64, color: Color, hollow: bool, feet: f64, list: &mut DrawList) {
    let _ = (at, width, color, hollow, feet, list);
    todo!()
}

/// The carets over a thing of the world: one, or two over each other for what may end the day, so that it is told at a
/// glance and never by the color alone. Filled, the upper is drawn over the lower; hollow, the lower last, or the upper's
/// point would stand in its middle. Both an event and a car draw theirs with it.
pub fn carets(
    at: Vec2,
    width: f64,
    color: Color,
    is_hollow: bool,
    is_doubled: bool,
    feet: f64,
    list: &mut DrawList,
) {
    let upper = at - Vec2::new(0.0, width * CARETS_APART);
    let tips = match (is_doubled, is_hollow) {
        (false, _) => vec![at],
        (true, true) => vec![upper, at],
        (true, false) => vec![at, upper],
    };
    for tip in tips {
        caret(tip, width, color, is_hollow, feet, list);
    }
}

/// How far the upper of two carets stands over the lower, in widths.
pub const CARETS_APART: f64 = 0.85;

/// The ground of the picture that [`carets`] cover, for asking whether something hangs over them ([`Overhangs::covers`]).
pub fn carets_rect(at: Vec2, width: f64, is_doubled: bool) -> Rect {
    let _ = (at, width, is_doubled);
    todo!()
}

/// The feet of `count` slices of a thing that runs from `from` to `to`, farthest from the camera first. The nearest one
/// of a thing that runs away from the camera stands at its very end, so that whoever stands before it is drawn over it.
/// Replaces `DrawLayer.slice_feet()`.
pub fn slice_feet(from: Vec2, to: Vec2, count: u32) -> Vec<Vec2> {
    let (far, near) = if from.y() > to.y() {
        (to, from)
    } else {
        (from, to)
    };
    let runs_away = (near.y() - far.y()).abs() > (near.x() - far.x()).abs();
    let along = |far: f64, near: f64, slice: u32| {
        far + (near - far) / f64::from(count)
            * (f64::from(slice) + if runs_away { 1.0 } else { 0.5 })
    };
    (0..count)
        .map(|slice| {
            if runs_away && slice == count - 1 {
                near
            } else {
                Vec2::new(
                    along(far.x(), near.x(), slice),
                    along(far.y(), near.y(), slice),
                )
            }
        })
        .collect()
}

/// What hangs over the street: a mark under it is raised to [`crate::Layer::Warning`], and one over a thing of which
/// nothing is out of its dark yet is not drawn. The root lays the day's on the list before the looks draw
/// ([`DrawList::lie_under`]), and a look that draws a mark asks the list for it. Replaces `src/world/overhangs.gd`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Overhangs {
    /// The ground each lies over, and the part of it that is dark, with no size for none.
    pub areas: Vec<(Rect, Rect)>,
}

impl Overhangs {
    /// Whether any of it lies over `area`.
    pub fn covers(&self, area: Rect) -> bool {
        self.areas.iter().any(|(over, _)| over.intersects(area))
    }

    /// Whether a thing is still in the dark whole. `foremost` is the place of its ground that is farthest down the picture,
    /// where it would come out first.
    pub fn hides(&self, foremost: Vec2) -> bool {
        self.areas
            .iter()
            .any(|(_, dark)| dark.has_area() && dark.has_point(foremost))
    }
}

#[cfg(test)]
mod tests {
    use super::{Overhangs, slice_feet};
    use base::{Rect, Vec2};

    #[test]
    #[ignore = "runs once the bodies of base are in"]
    fn a_thing_in_a_tunnel_has_its_mark_as_soon_as_its_foremost_edge_is_out_of_the_dark() {
        let rect = |y, height| Rect::at(Vec2::new(0.0, y), Vec2::new(100.0, height));
        let mut list = crate::DrawList::default();
        list.lie_under(&Overhangs {
            areas: vec![(rect(0.0, 60.0), rect(0.0, 40.0))],
        });
        assert!(list.overhangs().hides(Vec2::new(50.0, 39.0)));
        assert!(!list.overhangs().hides(Vec2::new(50.0, 41.0)));
        list.clear();
        assert!(list.overhangs().covers(rect(50.0, 9.0)), "it stays there");
    }

    #[test]
    fn slices_come_from_far_to_near_whichever_end_is_named_first() {
        let [top, foot] = [Vec2::new(10.0, 0.0), Vec2::new(10.0, 90.0)];
        let feet = slice_feet(foot, top, 3);
        assert_eq!(feet, slice_feet(top, foot, 3));
        assert!(feet.windows(2).all(|pair| pair[0].y() < pair[1].y()));
        assert_eq!(feet[2], foot);
    }
}
