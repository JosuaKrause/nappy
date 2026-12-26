//! **The seam "what is in view".**

use base::{Rect, Vec2};

/// What the camera shows, for whoever may not let a thing appear or vanish in front of her. Implemented by `her`, whose
/// camera it is. It answers from the camera's place **noted this step after the camera followed her**
/// ([`crate::StepPart::CameraPlace`]), so the events and the crowd read the same step's picture and the resistance,
/// which runs before her, the one of the step before.
///
/// Every answer takes in the turned phone, and the margin the drawn picture can stand off the noted place, since a
/// picture is drawn between two steps. Replaces `src/world/visible_view.gd`.
pub trait InView {
    /// The ground the picture shows, with the margin.
    fn seen(&self) -> Rect;
    /// The ground the picture shows, without the margin: what is drawn for certain.
    fn plainly_seen(&self) -> Rect;
    /// The middle of the noted picture.
    fn middle(&self) -> Vec2;
    /// How far from her a thing that comes along `way` (of length 1) leaves the picture, wherever her camera leads.
    fn edge_along(&self, way: Vec2) -> f64;

    /// Whether the picture may show `place`.
    fn sees(&self, place: Vec2) -> bool {
        self.seen().has_point(place)
    }
    /// Whether the picture may show any of `area`.
    fn sees_any_of(&self, area: Rect) -> bool {
        self.seen().intersects(area)
    }
    /// Whether the picture shows all of `area` for certain.
    fn sees_whole(&self, area: Rect) -> bool {
        self.plainly_seen().encloses(area)
    }
    /// How much of `area` is shown for certain, 0 to 1. Half is what a thought about a thing needs.
    fn share_seen(&self, area: Rect) -> f64 {
        if area.has_area() {
            self.plainly_seen().intersection(area).area() / area.area()
        } else {
            0.0
        }
    }
}

/// A picture that shows what it is told, with a margin of its own.
#[derive(Clone, Copy, Debug)]
pub struct FakeView {
    pub shown: Rect,
    pub margin: f64,
}

impl InView for FakeView {
    fn seen(&self) -> Rect {
        self.shown.grow(self.margin)
    }
    fn plainly_seen(&self) -> Rect {
        self.shown
    }
    fn middle(&self) -> Vec2 {
        self.shown.center()
    }
    fn edge_along(&self, way: Vec2) -> f64 {
        let seen = self.seen();
        let half = seen.end() - seen.center();
        let to = |half: f64, way: f64| {
            if way == 0.0 {
                f64::INFINITY
            } else {
                half / way.abs()
            }
        };
        to(half.x(), way.x()).min(to(half.y(), way.y()))
    }
}
