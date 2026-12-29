//! Who is out in a staged scene: as many as its file says, and whoever it names, each where it says.

use super::{People, Streets};
use base::{Random, Vec2};
use crowd::DayOfTheCrowd;
use facts::DayStreets;
use ports::{Crowd as _, CrowdId, CrowdView};

/// Somebody the scene's file names, on foot or in a car.
#[derive(Clone, Debug, PartialEq)]
pub struct Actor {
    pub name: String,
    pub is_a_car: bool,
    pub at: Vec2,
    pub heading: Vec2,
    /// `None` for the speed of its own kind.
    pub speed: Option<f64>,
    pub seed: i64,
}

impl People {
    /// The crowd of `day` round her start, or nobody. How many are out after it.
    pub(crate) fn begin_a_scene(
        &mut self,
        streets: Streets<'_>,
        (day, crowd): (&DayStreets, &DayOfTheCrowd),
        view: &CrowdView,
        draws: &mut Random,
    ) -> usize {
        self.keeper
            .use_car_free_start(None, streets.city.map, false);
        self.lent(streets, (view, None, None), None, |keeper, around| {
            keeper.forget_her(around);
            keeper.start_day(around, Some(day), crowd, draws);
            keeper.bodies().len()
        })
    }

    /// Puts one down where the file has it, or says why it may not stand there.
    pub(crate) fn put_down(
        &mut self,
        streets: Streets<'_>,
        view: &CrowdView,
        actor: &Actor,
    ) -> Result<CrowdId, &'static str> {
        self.lent(streets, (view, None, None), None, |keeper, around| {
            let Actor {
                is_a_car,
                at,
                heading,
                speed,
                seed,
                ..
            } = *actor;
            keeper.add_an_actor(around, is_a_car, at, heading, speed, seed)
        })
    }

    /// The field is the piece of the city the scene cut out.
    pub(crate) fn walk_the_stretch(&mut self, streets: Streets<'_>) {
        self.keeper.use_stretch(streets.city);
    }
}
