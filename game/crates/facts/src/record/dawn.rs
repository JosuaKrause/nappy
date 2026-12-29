//! The chain of a dawn: which result is made from which.
//!
//! | File | Made from | By the part | Kept in |
//! |---|---|---|---|
//! | `city` | the seed and the sizes | `city-making`, its regions by `closures-and-regions`, its fixtures by `city-dressing` | `CityMap` |
//! | `today-painted` | the city, the run's blocks (`CityState`), what she used | `Today::repaint()`, here | `Today` |
//! | `lesson-walk` | the city, the day | `routes` | `TutorialRoute` |
//! | `routes` | `today-painted`, the lesson walk | `routes` | `RouteTree` with its `Corridor` |
//! | `house-doors` | the city's buildings as the day dresses them | `houses` | `base::FrontPlaces` |
//! | `upper-windows` | the city's buildings as the day dresses them | `houses` | `base::FrontPlaces` |
//! | `region-plan` | `today-painted`, the routes, the houses' doors | `closures-and-regions`, with `plan::barriers` | `RegionPlan` |
//! | `fires` | `today-painted`, the routes, the walls and doors | `closures-and-regions` | `FireStreets` |
//! | `closures` | `today-painted` and all of the above | `closures-and-regions` | `Vec<RoadClosure>` |
//! | `today-closed` | the closures taken out, their streets, the walls', the doors' and the home's held | `Today`, here | `Today` |
//! | `falls` | the city's buildings as the day dresses them, on a day that may have a fallen front | `houses` | `FallPlaces` |
//! | (no file: in the day's plan) the seals | `today-closed`, the houses' doors and windows, the walls that can fall, all of the above | `seals` | plans in the `DayPlan` |
//! | `fallen` | the same, as the seals are laid | `seals` | `FallPlaces::fallen()` |
//! | `today-sealed` | the seals' streets held, their soft tiles marked | `Today`, here | `Today` |
//! | `day-plan` | `today-sealed` and all of the above, the resistance's wishes | `dawn-phases` | `DayPlan` |
//! | `locations` | the day's plan as dawn answers it | `dawn-phases` | `plan::Location`, one each |
//! | `draws` | `locations`, the day's plan, the routes | `dawn-draws` | plans in the `DayPlan` |
//! | `tags` | the walls' cells, once a run | `city-dressing` | the part's own |
//! | `dressing` | the day's plan, the draws, the houses' doorways, the closures' ground | `city-dressing` | the part's own |
//! | `run` | | `day-flow` | `RunState` |
//!
//! **`today` is written once for each moment it is read at** (`TODAY_MOMENTS`), since a part that read the ground from after
//! its own work would read its own answer. `Dawn::today` holds the moment the part is handed.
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
    /// The walls that can fall today. The seals let some of them fall, and the houses are then shown without those.
    pub falls: Option<FallPlaces>,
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
