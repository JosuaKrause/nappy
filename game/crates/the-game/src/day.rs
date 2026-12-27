//! A day in the city: its ground, its routes, and she with the baby in it.

use crate::made::FOUNTAIN;
use crate::{City, Made};
use atlas_and_ground::Ground;
use base::{BlockPurpose, RunTrace, Vec2};
use facts::{
    BodyOwner, DawnWishes, DayStreets, DayWalk, FallPlaces, FireStreets, RegionPlan, RunState,
};
use her::{Baby, Her, HerMakeup};
use ports::{Dressing, Fronts, HerFigure, HerOrder, LessonRoutes, ParkFolk, TakesOrders};
use routes::{LaidWalks, routes_for_day};
use rows::{DaySpec, RunConfig};

/// What there is of a day while it is walked.
pub struct Day {
    pub(crate) streets: DayStreets,
    pub(crate) her: Her,
    pub(crate) baby: Baby,
    pub(crate) spec: DaySpec,
    /// The ground before her door is kept free of people until she has walked off it.
    is_doorstep_held: bool,
    /// The parks' fountains, by their feet.
    pub(crate) fountains: Vec<Vec2>,
    length: f64,
    seconds_left: f64,
}

impl Day {
    /// Dawns the run's day on `city` and puts her down where it begins, `at` for another place than her own door.
    ///
    /// **The order is the old game's** (`City.start_day()`, `Today`): the ground is painted before the lesson walks are asked
    /// for, since they are laid on it, and what lies on it comes after the routes. No street is closed, walled or sealed and
    /// no event stands yet: those planners come with step 3.
    pub fn dawn(
        city: &mut City,
        run: &mut RunState,
        config: &RunConfig,
        made: &Made,
        at: Option<Vec2>,
        trace: &mut RunTrace,
    ) -> Self {
        run.begin_day(trace);
        let day = run.day();
        let arcs = run.attempt_spend_mut().block_arcs_mut();
        arcs.begin_day(city.map.plans_by_block(), day, trace);
        let fence = run.facts().fenced_park();
        let wishes = DawnWishes {
            spent_calm: run.settled_this_act(),
            fenced: (fence.x >= 0).then(|| (fence, run.facts().fenced_park_act())),
            act: run.current_act(),
            day,
        };
        let arcs = run.attempt_spend().block_arcs();
        city.today.repaint(&city.map, arcs, &wishes, trace);
        city.ground = Ground::new(city.now());
        city.houses.begin_the_day(&city.map, run, day);
        let now = facts::CityNow {
            map: &city.map,
            today: &city.today,
        };
        city.things.dress(now, arcs, &made.sizes, &made.pictures);
        let fountains = fountains_of(city, run);

        let length = config.day_length_for(day);
        let spec = DaySpec::for_day(day, length);
        let walks = LaidWalks::on(city.now());
        // A park she has settled in this act is spoiled, and no lesson leads to one.
        let lesson = walks.route_for(spec.tutorial_walk());
        let lesson = lesson.filter(|walk| !walk.has_its_park_among(&wishes.spent_calm));
        let tree = routes_for_day(city.now(), day, lesson);
        let streets = DayStreets::new(
            city.now(),
            DayWalk::Routes(Box::new(tree)),
            lesson.cloned(),
            RegionPlan::new(),
            Vec::new(),
            FireStreets::default(),
        );
        city.today.set_closure_tree_pits(&[]);
        city.today.close_streets(&city.map, &[], &[]);
        city.dressing.begin_the_day(&mut city.today);
        city.today.clear_day_obstructions();
        city.today.clear_day_holds();
        city.today.clear_day_soft_seals();
        city.today.set_seal_tree_pits(&[]);
        city.things
            .close_streets(&city.map, &[], &[], &[], &made.pictures);
        city.things.refresh_street_trees(&city.today);
        city.things.record_the_monuments(&mut city.today);
        let kept_free = city.houses.doorways();
        let kept_open = city.houses.sheet_ground();
        city.dressing
            .lay_the_day(&mut city.today, day, &[], &kept_free, &kept_open);
        city.things
            .lay(&city.map, city.dressing.laid(), &made.pictures);
        // The seals are who asks the houses which walls can fall and lets some of them fall. They come with step 3, so none does.
        let falls = FallPlaces::default();
        city.show_the_fallen(&falls, run, trace);
        // The parks' people stand last, once everything is laid on the ground. No event is planned yet, so no park is
        // spoiled and none keeps ground for the dawn's animals. The one walk with nobody in its parks, the escape's, is
        // not on the page.
        let now = facts::CityNow {
            map: &city.map,
            today: &city.today,
        };
        city.park_people.dress(now, arcs, &[], &[], &made.pictures);
        city.things.seat(&city.park_people.seats_taken());

        // Before a day that walks a lesson she has come down to the sidewalk and looks the way it goes.
        let mut begins = city.map.stepping_out_position();
        let mut facing = Vec2::DOWN;
        if let Some(lesson) = streets.tutorial() {
            let doorstep = city.map.doorstep_world_position();
            begins = Vec2::new(begins.x(), doorstep.y());
            facing = lesson.facing_from(doorstep);
        }
        let place = at.unwrap_or(begins);
        let figure = HerFigure {
            is_the_father: run.header().parent_is_father(),
            is_carrying: false,
        };
        let makeup = HerMakeup {
            figure,
            step_rate: config.step_rate(),
            lead_grows: config.lead_growth(),
        };
        let mut her = Her::new(makeup, place, facing);
        her.carry_out(&[HerOrder::ResetAt(place, facing)]);
        Self {
            streets,
            her,
            baby: Baby::new(0.0, false),
            spec,
            is_doorstep_held: false,
            fountains,
            length,
            seconds_left: length * config.daylight(),
        }
    }

    /// The day's clock goes on. Nothing ends at dusk yet: the light stays as it is then.
    pub(crate) fn pass(&mut self, delta: f64) {
        self.seconds_left = (self.seconds_left - delta).max(0.0);
    }

    /// Nobody sets out over the ground before her door while she stands there. Held once the day's people are there, and
    /// given back in the first step in which she stands off it. Replaces `src/day/doorstep_hold.gd`.
    pub(crate) fn hold_the_doorstep(&mut self, city: &mut City) {
        let tiles = city.map.doorstep_tiles();
        city.today
            .obstruct_tiles(BodyOwner::Doorstep, &tiles, false);
        self.is_doorstep_held = true;
    }

    /// Gives the doorstep back once she is off it, from where the step before left her.
    pub(crate) fn watch_the_doorstep(&mut self, city: &mut City) {
        if !self.is_doorstep_held {
            return;
        }
        let stands_on = city.map.grid().tile_at(self.her.now().place);
        if !city.map.doorstep_tiles().contains(&stands_on) {
            city.today.release_obstruction(BodyOwner::Doorstep);
            self.is_doorstep_held = false;
        }
    }

    /// How much of the day is left, 1 to 0.
    pub fn left(&self) -> f64 {
        self.seconds_left / self.length
    }

    pub fn her(&self) -> &Her {
        &self.her
    }
}

/// The feet of every fountain whose water moves, in the parks as they are today.
fn fountains_of(city: &City, run: &RunState) -> Vec<Vec2> {
    let (map, arcs) = (&city.map, run.attempt_spend().block_arcs());
    let blocks = map.blocks_with_plans().into_iter();
    blocks
        .filter(|block| arcs.purpose_of(map.plans_by_block(), *block) == BlockPurpose::Park)
        .filter_map(|block| map.park_furniture(block))
        .flat_map(|park| park.others())
        .filter(|thing| thing.thing() == FOUNTAIN)
        .map(|thing| thing.at())
        .collect()
}
