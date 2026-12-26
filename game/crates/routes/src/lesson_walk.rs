//! Lays a lesson day's walk on a map. Replaces the laying half of `src/routes/tutorial_route.gd`.

use facts::{CityNow, LessonWalk, TutorialRoute};
use rows::tutorial_lessons::Layout;

/// `walk` as it lies on `city`, with the lessons of `layout`; none where a street or a park of it is missing.
pub fn lesson_route(
    _city: CityNow<'_>,
    _walk: &LessonWalk,
    _layout: &Layout,
) -> Option<TutorialRoute> {
    todo!("laid next")
}
