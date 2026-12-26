//! The lesson walks of a run. Replaces `src/routes/tutorial_walks.gd`.

use facts::{CityNow, TutorialRoute, TutorialWalks};
use ports::LessonRoutes;
use rows::day_spec::TutorialWalk;

/// The walks the city's laid ground names, each with its own lessons.
#[derive(Debug)]
pub struct LaidWalks {
    walks: TutorialWalks,
}

impl LaidWalks {
    /// The walks of `city`; neither on a city with no laid ground.
    pub fn on(_city: CityNow<'_>) -> Self {
        todo!("laid next")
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
