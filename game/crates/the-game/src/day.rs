//! A day in the city: its ground, its routes, and she with the baby in it.

use crate::dawn::{Planned, Sites, plan_the_events, seal_the_streets, shut_the_streets};
use crate::made::FOUNTAIN;
use crate::{City, Made};
use atlas_and_ground::Ground;
use base::{BlockPurpose, DayPhase, DayResult, Rect, RunTrace, TileType, Vec2};
use day_flow::StepOut;
use facts::{
    BodyOwner, CityNow, DawnWishes, DayStreets, DayWalk, EventPlan, RouteTree, RunState, WalkPlace,
    WorldMap as _,
};
use her::{Baby, Her, HerMakeup};
use ports::{Dressing, Fronts, HerFigure, HerOrder, LessonRoutes, ParkFolk, TakesOrders, Told};
use routes::{LaidWalks, routes_for_day};
use rows::{DaySpec, RunConfig};
use std::rc::Rc;
use street_things::roads_dug_up;
use the_event_manager::Blackout;

/// How a day ended, for whoever goes on from there.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct DayEnd {
    pub result: DayResult,
    /// What struck or caught her, as [`Told::HardFail`] names it; empty for every other end.
    pub cause: String,
}

/// Where she stood in the step before, so that an arrival is told once.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct StoodOn {
    a_road: bool,
    calm_ground: bool,
    place: WalkPlace,
}

/// What there is of a day while it is walked.
pub struct Day {
    pub(crate) streets: DayStreets,
    pub(crate) planned: Planned,
    pub(crate) her: Her,
    pub(crate) baby: Baby,
    pub(crate) spec: DaySpec,
    /// The ground before her door is kept free of people until she has walked off it.
    is_doorstep_held: bool,
    /// The parks' fountains, by their feet.
    pub(crate) fountains: Vec<Vec2>,
    /// She is walked down from her door and turned the way the lesson goes; `None` on a day with no lesson, and where she
    /// begins somewhere else.
    pub(crate) step_out: Option<StepOut>,
    length: f64,
    seconds_left: f64,
    phase: DayPhase,
    end: Option<DayEnd>,
    is_invincible: bool,
    stood_on: StoodOn,
}

impl Day {
    /// A dawn with nobody live in it: [`Day::plan`] and [`Day::lay`] one after the other.
    pub fn dawn(
        city: &mut City,
        run: &mut RunState,
        config: &RunConfig,
        made: &Made,
        at: Option<Vec2>,
        trace: &mut RunTrace,
    ) -> Self {
        let day = Self::plan(city, run, config, made, at, trace);
        day.lay(city, run, made, day.planned.plan.plans());
        day
    }

    /// Plans the run's day on `city` and puts her down where it begins, `at` for another place than her own door.
    ///
    /// **The order is the old game's** (`City.start_day()`, `Today`): the ground is painted before the lesson walks are asked
    /// for, since they are laid on it; then the routes, what shuts the streets off them, the seals and the day's events. The
    /// live events begin next, since the units round her start are drawn then, and [`Day::lay`] keeps clear of those too.
    pub(crate) fn plan(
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
        let fenced = city.today.fenced_park_block();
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
        if let Some(park) = fenced.filter(|_| spec.shuts_the_spent_calm()) {
            // Or the next dawn fences another.
            let act = city.today.fenced_park_act();
            run.facts_mut().remember_fenced_park(park, act);
        }
        let walks = LaidWalks::on(city.now());
        // A park she has settled in this act is spoiled, and no lesson leads to one.
        let lesson = walks.route_for(spec.tutorial_walk());
        let lesson = lesson.filter(|walk| !walk.has_its_park_among(&wishes.spent_calm));
        let tree = routes_for_day(city.now(), day, lesson);
        let (rows, lesson) = (Rc::clone(&city.rows), lesson.cloned());
        let shut = shut_the_streets(
            (&city.map, &mut city.today),
            (&rows, &spec),
            &tree,
            &city.houses,
            run,
            trace,
        );
        let dug_up = roads_dug_up(&city.map, &shut.closures, &city.houses);
        let lights_down = shut.region.lights_taken_down().to_vec();
        let streets = DayStreets::new(
            city.now(),
            DayWalk::Routes(Box::new(tree)),
            lesson,
            shut.region,
            shut.closures,
            shut.fires,
        );
        let closures = streets.closures();
        city.today.close_streets(&city.map, closures, &dug_up);
        city.things
            .close_streets(&city.map, closures, &dug_up, &lights_down, &made.pictures);
        let blackout = Blackout::of(city.now(), &spec, config.asks_for_the_blackout());
        city.blackout.get_or_insert(blackout);
        city.paper_the_walls(&spec, Some(tree_of(&streets)), run, trace);
        city.dressing.begin_the_day(&mut city.today);
        city.today.clear_day_obstructions();
        city.today.clear_day_soft_seals();
        let (sealed, falls) = seal_the_streets(
            (&city.map, &mut city.today),
            (&rows, &spec),
            &streets,
            &city.houses,
            run,
            trace,
        );
        city.show_the_fallen(&falls, run, trace);
        let posters = city.papered.tiles();
        let sites = Sites {
            masts: &city.mast_sites,
            posters: &posters,
        };
        let planned = plan_the_events(
            city.now(),
            (&rows, &spec),
            &streets,
            sealed,
            (&city.dressing, sites, &made.sizes),
            run,
            trace,
        );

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
        her.camera_mut().be_steady(config.forces_steady_camera());
        her.carry_out(&[HerOrder::ResetAt(place, facing)]);
        let stood_on = standing_on(city.now(), &streets, place);
        Self {
            streets,
            planned,
            her,
            baby: Baby::new(0.0, config.is_invincible()),
            spec,
            is_doorstep_held: false,
            fountains,
            step_out: None,
            length,
            seconds_left: length * config.daylight(),
            phase: DayPhase::Walking,
            end: None,
            is_invincible: config.is_invincible(),
            stood_on,
        }
    }

    /// What lies on the ground, which keeps clear of `plans`: everything that is planned by now, what was drawn round her
    /// start behind the dawn's own.
    pub(crate) fn lay(&self, city: &mut City, run: &RunState, made: &Made, plans: &[EventPlan]) {
        let (day, planned) = (self.spec.day_number(), &self.planned);
        let arcs = run.attempt_spend().block_arcs();
        city.things.refresh_street_trees(&city.today);
        city.things.record_the_monuments(&mut city.today);
        let mut kept_free = city.houses.doorways();
        kept_free.extend_from_slice(city.things.ground_shut_off());
        let kept_open = city.houses.sheet_ground(run.posters());
        city.dressing
            .lay_the_day(&mut city.today, day, plans, &kept_free, &kept_open);
        city.things
            .lay(&city.map, city.dressing.laid(), &made.pictures);
        // The parks' people stand last, once everything is laid on the ground. The one walk with nobody in its parks, the escape's, is
        // not on the page.
        let now = facts::CityNow {
            map: &city.map,
            today: &city.today,
        };
        let shown = self.ground_of_the_park_shown(now, plans);
        city.park_people
            .dress(now, arcs, planned.plan.spoiled(), &shown, &made.pictures);
        city.things.seat(&city.park_people.seats_taken());
    }

    /// **The ground the park of the opening shot keeps for its animals**, of whose people none stands among the squirrels: on
    /// a day that opens on a shot, what the groups of `plans` in the park the first way leads to stand on. The people of no
    /// other park give way to a group.
    pub(crate) fn ground_of_the_park_shown(
        &self,
        city: CityNow<'_>,
        plans: &[EventPlan],
    ) -> Vec<Rect> {
        let route = self.streets.tutorial();
        let Some(route) = route.filter(|_| self.spec.opens_on_a_shot()) else {
            return Vec::new();
        };
        let park = city.tile_rect_to_world(city.map.calm_area_rect(route.park_block()));
        plans
            .iter()
            .filter(|plan| plan.is_ambient() && park.has_point(plan.placed_at()))
            .map(|plan| plan.flock_ground(EventPlan::AMBIENT_ROOM))
            .filter(|ground| ground.has_area())
            .collect()
    }

    /// Before a day that walks a lesson she stands at her door and is walked down, led from the day's first step on.
    pub(crate) fn begin_at_her_door(&mut self, city: &City, step: f64) {
        let Some(lesson) = self.streets.tutorial() else {
            return;
        };
        let doorstep = city.map.doorstep_world_position();
        let mut walk = StepOut::to(doorstep.y(), lesson.facing_from(doorstep));
        let door = city.map.stepping_out_position();
        self.her.carry_out(&[HerOrder::ResetAt(door, Vec2::DOWN)]);
        let mut orders = Vec::new();
        walk.step(step, self.her.now(), &mut orders);
        self.her.carry_out(&orders);
        self.step_out = Some(walk);
    }

    /// The clock of a page whose days do not end yet: the light stays as it is at dusk.
    pub(crate) fn pass(&mut self, delta: f64) {
        self.seconds_left = (self.seconds_left - delta).max(0.0);
    }

    /// The day's own part of a step: its clock, what ground she has come to, and whether she stands at her goal. Replaces
    /// `DayController.tick()`. An invincible day's clock stands, so that its light never runs down.
    pub(crate) fn tick(&mut self, delta: f64, city: CityNow<'_>, told: &mut Vec<Told>) {
        if !self.is_invincible {
            self.seconds_left -= delta;
        }
        if self.seconds_left <= 0.0 {
            if !self.is_invincible {
                self.ends(DayResult::LostTimeout, "");
                return;
            }
            self.seconds_left = 0.0;
        }
        let at = self.her.now().place;
        let before = std::mem::replace(&mut self.stood_on, standing_on(city, &self.streets, at));
        let now = self.stood_on;
        if now.a_road && !before.a_road {
            told.push(Told::RoadEntered);
        }
        if now.calm_ground && !before.calm_ground {
            told.push(Told::CalmGroundEntered);
        }
        if now.place != WalkPlace::None && now.place != before.place {
            told.push(Told::TutorialPlaceEntered(now.place));
        }
        if self.phase == DayPhase::Returning && self.is_home(city) {
            self.ends(DayResult::Won, "");
        }
    }

    /// What of `told` turns the day: the baby sleeps, wakes or cries, or something struck her. Told in one part of a step,
    /// and heard before the next one runs.
    pub(crate) fn hear(
        &mut self,
        told: &[Told],
        city: CityNow<'_>,
        run: &mut RunState,
        trace: &mut RunTrace,
    ) {
        for told in told {
            if self.phase == DayPhase::Over {
                return;
            }
            match told {
                Told::ReturnBegan if self.phase == DayPhase::Walking => {
                    let here = self.her.now().place;
                    if facts::Tile::is_calm(city.tile_type_at_world(here)) {
                        run.remember_where_she_settled(city.map.lot_holding(here), trace);
                    }
                    self.phase = DayPhase::Returning;
                    if self.is_home(city) {
                        self.ends(DayResult::Won, "");
                    }
                }
                Told::BabyStateChanged(base::BabyState::Awake) => self.phase = DayPhase::Walking,
                Told::BabyStateChanged(base::BabyState::Crying) if !self.is_invincible => {
                    self.ends(DayResult::LostCrying, "");
                }
                Told::HardFail(cause) if !self.is_invincible => {
                    self.ends(DayResult::LostHardFail, cause);
                }
                _ => {}
            }
        }
    }

    fn ends(&mut self, result: DayResult, cause: &str) {
        self.phase = DayPhase::Over;
        self.end = Some(DayEnd {
            result,
            cause: cause.to_owned(),
        });
    }

    fn is_home(&self, city: CityNow<'_>) -> bool {
        city.tile_type_at_world(self.her.now().place) == TileType::Home
    }

    /// How the day ended, `None` while it runs.
    pub fn end(&self) -> Option<&DayEnd> {
        self.end.as_ref()
    }

    pub fn phase(&self) -> DayPhase {
        self.phase
    }

    pub fn seconds_left(&self) -> f64 {
        self.seconds_left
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

    /// What the dawn stood in the streets. Nothing of it is drawn or steps yet.
    pub fn planned(&self) -> &Planned {
        &self.planned
    }

    pub fn her(&self) -> &Her {
        &self.her
    }

    pub fn baby(&self) -> &Baby {
        &self.baby
    }
}

/// The routes of a day the root dawns, which always grows some.
pub(crate) fn tree_of(streets: &DayStreets) -> &RouteTree {
    match streets.walk() {
        DayWalk::Routes(routes) => routes,
        DayWalk::Escape(_) => unreachable!("the root dawns only days that grow routes"),
    }
}

/// What she stands on at `at`.
fn standing_on(city: CityNow<'_>, streets: &DayStreets, at: Vec2) -> StoodOn {
    let tile = city.map.grid().tile_at(at);
    let place = streets.tutorial().map(|route| route.place_at(city, tile));
    StoodOn {
        a_road: facts::Tile::is_road(city.tile_type_at_world(at)),
        calm_ground: city.is_calm_zone(at),
        place: place.unwrap_or(WalkPlace::None),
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
