//! The chain of a dawn: which result is made from which.
//!
//! | Result | Made from | By the part | Kept in |
//! |---|---|---|---|
//! | the city | the seed and the sizes | `city-making`, its fixtures by `city-dressing` | `CityMap` |
//! | the regions of the city | the city half made | `closures-and-regions` | `CityMap`, by `CityDraft::record_junction_regions()` |
//! | the ground today | the city, the run's blocks (`CityState`), what she used | `Today::repaint()`, here | `Today` |
//! | the lesson walk | the city, the day | `routes` | `TutorialRoute` |
//! | the routes | the city today, the lesson walk | `routes` | `RouteTree` with its `Corridor` |
//! | the walls and doors | the city today, the routes | `closures-and-regions`, with the bodies by `seals` | `RegionPlan` |
//! | the fires' streets | the routes, the walls and doors | `closures-and-regions` | `FireStreets` |
//! | the closures | all of the above | `closures-and-regions` | `Vec<RoadClosure>` |
//! | the seals | all of the above | `seals` | plans in the `DayPlan` |
//! | the day's plan | all of the above, the resistance's wishes | `dawn-phases` | `DayPlan` |
//!
//! A builder reads the files of the rows above theirs and must give the file of their own.

use crate::below::*;

/// The results of one dawn as far as they are made. The root fills it from top to bottom; a proof fills it from files
/// up to the result it is about. Each is there once the row before it is.
#[derive(Clone, Debug, Default)]
pub struct Dawn {
    pub city: Option<Rc<CityMap>>,
    pub today: Option<Today>,
    pub tutorial: Option<TutorialRoute>,
    pub routes: Option<RouteTree>,
    pub region_plan: Option<RegionPlan>,
    pub fires: Option<FireStreets>,
    pub closures: Option<Vec<RoadClosure>>,
    pub plan: Option<DayPlan>,
}

impl Dawn {
    /// The city and the ground on it; none until both are made.
    pub fn city_now(&self) -> Option<CityNow<'_>> {
        Some(CityNow {
            map: self.city.as_deref()?,
            today: self.today.as_ref()?,
        })
    }
}
