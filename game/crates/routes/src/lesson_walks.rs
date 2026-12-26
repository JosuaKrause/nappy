//! The lesson walks of a run. Replaces `src/routes/tutorial_walks.gd`.

use crate::lesson_walk::lesson_route;
use facts::{CityNow, TutorialGround, TutorialRoute, TutorialWalks};
use ports::LessonRoutes;
use rows::{day_spec::TutorialWalk, tutorial_lessons::layout_for};

/// The walks the city's laid ground names, each with its own lessons.
#[derive(Debug)]
pub struct LaidWalks {
    walks: TutorialWalks,
}

impl LaidWalks {
    /// The walks of `city`, on the ground of the run's first day; neither on a city with no laid ground.
    pub fn on(city: CityNow<'_>) -> Self {
        let ground = city.map.tutorial_ground();
        let laid = ground.map(TutorialGround::walks).unwrap_or_default();
        let route_of = |index: usize, walk: TutorialWalk| {
            lesson_route(city, laid.get(index)?, &layout_for(walk))
        };
        Self {
            walks: TutorialWalks {
                first: route_of(0, TutorialWalk::First),
                second: route_of(1, TutorialWalk::Second),
            },
        }
    }

    /// Both, as whoever keeps them takes them.
    pub fn walks(&self) -> &TutorialWalks {
        &self.walks
    }
}

impl LessonRoutes for LaidWalks {
    fn route_for(&self, walk: TutorialWalk) -> Option<&TutorialRoute> {
        match walk {
            TutorialWalk::None => None,
            TutorialWalk::First => self.walks.first.as_ref(),
            TutorialWalk::Second => self.walks.second.as_ref(),
        }
    }
}

#[cfg(test)]
mod tests;
