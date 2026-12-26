//! **The seam "what is in view".**

use base::{Rect, Vec2};

/// What the camera shows, for whoever may not let a thing appear or vanish in front of her. Implemented by `her`, whose
/// camera it is. It answers from the camera's place **noted this step after the camera followed her**
/// ([`crate::StepPart::CameraPlace`]), so the events and the crowd read the same step's picture and the resistance,
/// which runs before her, the one of the step before. Replaces `src/world/visible_view.gd`.
///
/// **Two pictures.** The camera's own ([`InView::picture`]), from which every question here is answered; and the one a
/// thing is placed out of ([`InView::picture_to_place_out_of`]), larger by how far the drawn camera can stand off the
/// noted place. Whoever places something asks a view of the larger one ([`InView::to_place_out_of`]).
///
/// **The corners under the on-screen controls are not seen**, while the joystick is up: a thing under a thumb was shown
/// to nobody. Every question takes them off, and `picture()` alone does not.
pub trait InView {
    /// The ground the camera's picture lies over.
    fn picture(&self) -> Rect;
    /// How far the drawn picture can stand off the noted one, on each side, in px.
    fn margin(&self) -> f64;
    /// The ground under the two corners the controls cover, `None` while they cover none.
    fn covered(&self) -> Option<[Rect; 2]>;

    /// The picture grown by its margin; one with no size stays so.
    fn picture_to_place_out_of(&self) -> Rect {
        if self.picture().has_area() {
            self.picture().grow(self.margin())
        } else {
            self.picture()
        }
    }
    /// The questions of this trait over the larger picture. The covered corners stay those of the picture itself.
    fn to_place_out_of(&self) -> SeenGround {
        SeenGround {
            picture: self.picture_to_place_out_of(),
            margin: 0.0,
            covered: self.covered(),
        }
    }

    /// Whether `place` is in the picture, no margin taken, and under no thumb.
    fn sees(&self, place: Vec2) -> bool {
        self.picture().has_point(place)
            && !self
                .covered()
                .is_some_and(|corners| corners.iter().any(|corner| corner.has_point(place)))
    }
    /// How much of `area` is seen, 0 to 1; 0 for one with no size.
    fn share_seen(&self, area: Rect) -> f64 {
        let whole = area.area();
        if whole <= 0.0 {
            return 0.0;
        }
        let mut inside = area.intersection(self.picture()).area();
        if let (Some([left, right]), true) = (self.covered(), inside > 0.0) {
            inside -= area.intersection(left).area();
            inside -= area.intersection(right).area();
        }
        inside.max(0.0) / whole
    }
    /// Whether any of `area` is seen.
    fn sees_any(&self, area: Rect) -> bool {
        self.share_seen(area) > 0.0
    }
    /// Whether all of `area` is seen.
    fn sees_all(&self, area: Rect) -> bool {
        self.picture().encloses(area)
            && !self
                .covered()
                .is_some_and(|corners| corners.iter().any(|corner| area.intersects(*corner)))
    }
    /// How far along `way` (of length 1) from `from` a thing that draws `drawing` round its place first stands where
    /// nothing of it is seen, and no less than `at_least`. `from` is any place, as one level with her on another line.
    fn clear_of_sight(&self, from: Vec2, way: Vec2, drawing: Rect, at_least: f64) -> f64 {
        let out = leaves(self.picture(), from, way, drawing, at_least);
        if self.covered().is_none() || out <= at_least {
            return out;
        }
        let mut far = at_least;
        while far < out {
            if !self.sees_any(drawn_at(from + way * far, drawing)) {
                return (far + CLEAR_MARGIN).min(out);
            }
            far += SIGHT_STEP;
        }
        out
    }
    /// How far along `way` a thing that draws `drawing` comes into the picture, infinite where it never does.
    fn comes_into_view_after(&self, from: Vec2, way: Vec2, drawing: Rect) -> f64 {
        let picture = self.picture();
        let (low, high) = (
            picture.position - drawing.end(),
            picture.end() - drawing.position,
        );
        let (mut enters, mut leaves) = (0.0f64, f64::INFINITY);
        for (from, way, low, high) in [
            (from.x(), way.x(), low.x(), high.x()),
            (from.y(), way.y(), low.y(), high.y()),
        ] {
            if base::floats::is_zero_approx(way) {
                if from <= low || from >= high {
                    return f64::INFINITY;
                }
                continue;
            }
            let (to_low, to_high) = ((low - from) / way, (high - from) / way);
            enters = enters.max(to_low.min(to_high));
            leaves = leaves.min(to_low.max(to_high));
        }
        if enters < leaves {
            enters
        } else {
            f64::INFINITY
        }
    }
}

/// How finely a covered corner is walked out of, and how far past the edge counts as clear, in px.
const SIGHT_STEP: f64 = 2.0;
const CLEAR_MARGIN: f64 = 1.0;

fn leaves(picture: Rect, from: Vec2, way: Vec2, drawing: Rect, at_least: f64) -> f64 {
    let drawing = if drawing.has_area() {
        drawing
    } else {
        Rect::at(Vec2::new(0.0, 0.0), Vec2::new(0.0, 0.0))
    };
    let mut best = f64::INFINITY;
    if way.x() > 0.0 {
        best = best.min((picture.end().x() - drawing.position.x() - from.x()) / way.x());
    } else if way.x() < 0.0 {
        best = best.min((picture.position.x() - drawing.end().x() - from.x()) / way.x());
    }
    if way.y() > 0.0 {
        best = best.min((picture.end().y() - drawing.position.y() - from.y()) / way.y());
    } else if way.y() < 0.0 {
        best = best.min((picture.position.y() - drawing.end().y() - from.y()) / way.y());
    }
    (best + CLEAR_MARGIN).max(at_least)
}

fn drawn_at(feet: Vec2, drawing: Rect) -> Rect {
    if drawing.has_area() {
        Rect::at(feet + drawing.position, drawing.size)
    } else {
        Rect::at(feet - Vec2::new(0.5, 0.5), Vec2::new(1.0, 1.0))
    }
}

/// A picture as a value: what the camera's owner answers with, and what a test gives.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct SeenGround {
    pub picture: Rect,
    pub margin: f64,
    pub covered: Option<[Rect; 2]>,
}

impl SeenGround {
    /// The picture of a camera that stands over `her`, with no margin and nothing covered: what is asked where there is no
    /// camera, as in a rig.
    pub fn around(her: Vec2) -> Self {
        let half = base::tuning::VIEW_HALF_EXTENT;
        Self {
            picture: Rect::at(her - half, half * 2.0),
            margin: 0.0,
            covered: None,
        }
    }
}

impl InView for SeenGround {
    fn picture(&self) -> Rect {
        self.picture
    }
    fn margin(&self) -> f64 {
        self.margin
    }
    fn covered(&self) -> Option<[Rect; 2]> {
        self.covered
    }
}
