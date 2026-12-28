//! What a look is, and the shapes every look shares: a shadow, a halo, a caret, a slice.

use crate::{DrawList, Drawn, Layer, PartOf, Pictures, Shape, Shine};
use base::{Color, Rect, Vec2, angles, floats, palette};
use rows::picture_sizes::HALO_MARGIN;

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
    let mut lay = |what| {
        list.add(Drawn::new(Layer::Shadows, feet.y(), what).tinted(palette::SHADOW));
    };
    // The rendered ones first, as the old game draws them.
    for shadow in shadows {
        if let Shadow::Rendered(picture, at) = *shadow {
            lay(Shape::picture(
                picture,
                Rect::at(at, pictures.region(picture).size),
            ));
        }
    }
    // The circle is looked up by its name for a thing that has an oval alone: it costs more than all else here, and no
    // body that walks has one.
    let mut ovals = shadows
        .iter()
        .filter_map(|shadow| match *shadow {
            Shadow::Oval(on) => Some(on),
            Shadow::Rendered(..) => None,
        })
        .peekable();
    if ovals.peek().is_some()
        && let Some(circle) = pictures.find(SHADOW_OVAL_PICTURE)
    {
        for on in ovals {
            lay(Shape::picture(circle, on));
        }
    }
}

/// The one baked circle every oval is drawn from.
pub const SHADOW_OVAL_PICTURE: &str = "shadows/oval";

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

/// The seconds a halo takes to its full strength, and away from it.
pub const HALO_COMES_IN: f64 = 0.3;
pub const HALO_GOES_IN: f64 = 0.8;
/// How solid one of the [`HALO_PLACES`] is at full strength. They lie on each other, so the rim is more solid near the
/// thing than at its outer edge.
pub const HALO_MOST: f64 = 0.75;

impl HaloNow {
    /// Goes toward `wanted` for `delta` seconds: 0.3 s to its full strength and 0.8 s away, the color at the same rate.
    pub fn ease_toward(&mut self, wanted: HaloNow, delta: f64) {
        let color_is_there = [
            (self.color.r, wanted.color.r),
            (self.color.g, wanted.color.g),
            (self.color.b, wanted.color.b),
        ]
        .into_iter()
        .all(|(now, then)| floats::is_equal_approx(f64::from(now), f64::from(then)));
        // Near enough is there: a hair over nothing would be drawn for good.
        if color_is_there && floats::is_equal_approx(self.strength, wanted.strength) {
            *self = Self {
                color: wanted.color.faded_to(f64::from(self.color.a)),
                ..wanted
            };
            return;
        }
        let seconds = if wanted.strength > self.strength {
            HALO_COMES_IN
        } else {
            HALO_GOES_IN
        };
        let by = delta / seconds;
        let nearer =
            |now: f32, then: f32| floats::move_toward(f64::from(now), f64::from(then), by) as f32;
        self.strength = floats::move_toward(self.strength, wanted.strength, by);
        self.color.r = nearer(self.color.r, wanted.color.r);
        self.color.g = nearer(self.color.g, wanted.color.g);
        self.color.b = nearer(self.color.b, wanted.color.b);
    }
}

/// Draws everything a thing has put on `list` from line `from` on once more, as its halo: every picture of it at each of
/// [`HALO_PLACES`] places round it, in the glow's color, **right behind it on its own layer**: over what stands farther off, and
/// under the thing and all that stands nearer. Traced from what is drawn, so a rim
/// is never the wrong shape and says nothing about a reach (**cues**). What a look says is only with its thing or round it
/// ([`PartOf`]) has none. `number` tells one halo from the next.
/// Replaces `src/ui/entity_halo.gd`.
pub fn trace_halo(glow: HaloNow, number: u32, from: usize, list: &mut DrawList) {
    if glow.strength <= 0.0 {
        return;
    }
    let tint = glow.color.faded_to(glow.strength * HALO_MOST);
    let to = list.drawn().len();
    // Of a thing drawn in slices each has its own feet: the rim goes behind the farthest, or it would lie over it.
    let is_loud = |drawn: &Drawn| drawn.of == PartOf::TheThing;
    let of_the_thing = |drawn: &&Drawn| is_loud(drawn) && traced(drawn, Vec2::ZERO).is_some();
    let feet = list.drawn()[from..].iter().filter(of_the_thing);
    let feet = feet.map(|drawn| drawn.feet).reduce(floats::minf);
    let Some(feet) = feet else {
        return;
    };
    for place in 0..HALO_PLACES {
        let angle = std::f64::consts::TAU * place as f64 / HALO_PLACES as f64;
        let by = Vec2::new(angles::cos(angle), angles::sin(angle)) * HALO_MARGIN;
        for line in from..to {
            if !is_loud(&list.drawn()[line]) {
                continue;
            }
            let Some(what) = traced(&list.drawn()[line], by) else {
                continue;
            };
            let Drawn {
                layer, is_smooth, ..
            } = list.drawn()[line];
            list.add(Drawn {
                is_smooth,
                ..Drawn::new(layer, feet, what)
                    .tinted(tint)
                    .shining(Shine::Halo(number))
            });
        }
    }
    list.lay_the_end_under(from, to);
}

/// Lays the pictures of the one thing that `thing` holds over the whole world of `list`, and over the grey a loss lays on it: a
/// thing in its own colors while all else has lost them. What is only round it ([`PartOf`]) stays grey; its caret, its shadow and the light it gives stay where they are.
/// Replaces `src/run/loss_cause_copy.gd`.
pub fn lay_over_the_grey(thing: &DrawList, list: &mut DrawList) {
    let pictures = thing.drawn().iter();
    let is_its = |drawn: &&Drawn| drawn.of != PartOf::ItsSurroundings;
    for drawn in pictures.filter(|drawn| is_its(drawn) && traced(drawn, Vec2::ZERO).is_some()) {
        let shine = match drawn.shine {
            Shine::Plain => Shine::InItsOwnColor,
            kept => kept,
        };
        list.add(Drawn {
            layer: Layer::Overhead,
            shine,
            ..drawn.clone()
        });
    }
}

/// The same `by` farther on, for a picture of the thing itself: its caret, its shadow and the light it gives have no rim.
fn traced(drawn: &Drawn, by: Vec2) -> Option<Shape> {
    if drawn.layer == Layer::Shadows || drawn.shine == Shine::Light {
        return None;
    }
    let mut what = match &drawn.what {
        Shape::Picture { .. }
        | Shape::Part { .. }
        | Shape::Tiled { .. }
        | Shape::Slanted { .. }
        | Shape::Faded { .. } => drawn.what.clone(),
        Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Harbor { .. }
        | Shape::Text { .. } => return None,
    };
    match &mut what {
        Shape::Picture { on, .. } | Shape::Part { on, .. } => on.position += by,
        Shape::Tiled { on, anchor, .. } => {
            on.position += by;
            *anchor += by;
        }
        Shape::Slanted { at, .. } => *at += by,
        Shape::Faded { whole, corners, .. } => {
            whole.position += by;
            for (corner, _) in corners {
                *corner += by;
            }
        }
        Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Harbor { .. }
        | Shape::Text { .. } => {}
    }
    Some(what)
}

/// The one caret, over whatever has one: a triangle whose point is half of `width` under `at`. Hollow while the thing
/// has not started. Nothing else draws a chevron over a thing (**cues**). Replaces `Sprites.draw_caret()`.
pub fn caret(at: Vec2, width: f64, color: Color, hollow: bool, feet: f64, list: &mut DrawList) {
    let layer = layer_of_a_mark(carets_rect(at, width, false), list);
    caret_on(layer, at, width, color, hollow, feet, list);
}

/// Over what hangs over the street, where any of it lies over the mark.
fn layer_of_a_mark(room: Rect, list: &DrawList) -> Layer {
    if list.overhangs().covers(room) {
        Layer::Warning
    } else {
        Layer::Entities
    }
}

/// How deep a hollow caret's band of color is, as a share of its `width`: a band of so many px would fill the middle of a
/// small one, which is what a caret is while its thing has not started.
const HOLLOW_BAND_SHARE: f64 = 0.3;
/// How wide the dark line round a caret is, and the one round its hollow middle, in px.
const CARET_LINE: f64 = 2.0;
const HOLLOW_LINE: f64 = 1.0;

fn caret_on(
    layer: Layer,
    at: Vec2,
    width: f64,
    color: Color,
    hollow: bool,
    feet: f64,
    list: &mut DrawList,
) {
    if list.hides_carets() {
        return;
    }
    let points = [
        at + Vec2::new(-width, -width * 0.8),
        at + Vec2::new(width, -width * 0.8),
        at + Vec2::new(0.0, width * 0.5),
    ];
    let mut lay = |what, tint| list.add(Drawn::new(layer, feet, what).tinted(tint));
    let round = |[a, b, c]: [Vec2; 3], wide| Shape::Line(vec![a, b, c, a], wide);
    lay(Shape::Outline(points.to_vec()), color);
    if hollow {
        let middle = inset(points, width * HOLLOW_BAND_SHARE);
        lay(Shape::Outline(middle.to_vec()), palette::MARK_HOLLOW_MIDDLE);
        lay(round(middle, HOLLOW_LINE), palette::OUTLINE);
    }
    lay(round(points, CARET_LINE), palette::OUTLINE);
}

/// The triangle left when every edge moves `band` inward: shrunk about the middle of the circle it holds.
fn inset([a, b, c]: [Vec2; 3], band: f64) -> [Vec2; 3] {
    let (across_a, across_b, across_c) = (b.distance_to(c), a.distance_to(c), a.distance_to(b));
    let perimeter = across_a + across_b + across_c;
    let middle = (a * across_a + b * across_b + c * across_c) / perimeter;
    let radius = (b - a).cross(c - a).abs() / perimeter;
    let shrink = floats::maxf(radius - band, 0.0) / radius;
    [a, b, c].map(|corner| middle + (corner - middle) * shrink)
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
    // The two stand on one layer, whichever of them is under the bridge.
    let layer = layer_of_a_mark(carets_rect(at, width, is_doubled), list);
    for tip in tips {
        caret_on(layer, tip, width, color, is_hollow, feet, list);
    }
}

/// How far the upper of two carets stands over the lower, in widths.
pub const CARETS_APART: f64 = 0.85;

/// The ground of the picture that [`carets`] cover, for asking whether something hangs over them ([`Overhangs::covers`]).
pub fn carets_rect(at: Vec2, width: f64, is_doubled: bool) -> Rect {
    let outline = CARET_LINE * 0.5;
    let mut top = at.y() - width * 0.8;
    if is_doubled {
        top -= width * CARETS_APART;
    }
    Rect::new(
        at.x() - width - outline,
        top - outline,
        (width + outline) * 2.0,
        at.y() + width * 0.5 + outline - (top - outline),
    )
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
mod tests;
