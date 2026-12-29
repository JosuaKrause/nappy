//! A day in the city: its ground, its routes, and she with the baby in it.

use crate::dawn::{EventsToPlace, PlacedBy, Planned, Sites, seal_the_streets, shut_the_streets};
use crate::made::FOUNTAIN;
use crate::{City, Made};
use atlas_and_ground::Ground;
use base::screen::DESIGN_SIZE;
use base::{BlockPurpose, Cell, DayPhase, Rect, RunTrace, Vec2};
use day_flow::{DayOver, DayRules, Ground as WalkedGround, StepOut};
use facts::{
    CityNow, DawnWishes, DayStreets, DayWalk, EventPlan, RouteTree, RunState, TutorialRoute,
    WorldMap as _,
};
use her::{Baby, Her, HerMakeup};
use ports::{
    Dressing, Fronts, HerFigure, HerOrder, LessonRoutes, ParkFolk, SeenGround, TakesOrders, Told,
};
use routes::{LaidWalks, routes_for_day};
use rows::day_spec::{Goal, Section};
use rows::{DaySpec, EventCatalogue, RunConfig};
use std::rc::Rc;
use street_things::roads_dug_up;
use the_event_manager::Blackout;

/// What there is of a day while it is walked.
pub struct Day {
    pub(crate) streets: DayStreets,
    pub(crate) planned: Planned,
    pub(crate) her: Her,
    pub(crate) baby: Baby,
    pub(crate) spec: DaySpec,
    /// Which moment the day is in, its clock and how it ends.
    pub(crate) flow: day_flow::Day,
    /// The parks' fountains, by their feet.
    pub(crate) fountains: Vec<Vec2>,
    /// A day begun with no title and no morning: she is walked down from outside her door and turned the way the lesson goes;
    /// `None` on a day with no lesson, where she begins somewhere else, and once a morning brings her out from inside.
    pub(crate) step_out: Option<StepOut>,
    /// The two corners of the screen the controls cover, in the layout's px: nothing is seen under them. `None` where they
    /// cover none.
    pub(crate) covered: Option<[Rect; 2]>,
    /// [`Day::last_look`], `None` before the first step.
    looked: Option<SeenGround>,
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

    /// Plans the run's day on `city` in one go and puts her down where it begins, `at` for another place than her own door.
    pub(crate) fn plan(
        city: &mut City,
        run: &mut RunState,
        config: &RunConfig,
        made: &Made,
        at: Option<Vec2>,
        trace: &mut RunTrace,
    ) -> Self {
        let mut streets = StreetsInTheMaking::begin(city, run, config, made, trace);
        let mut day = loop {
            match streets.go_on(city, run, made, trace) {
                Laid::MoreToCome(further) => streets = *further,
                Laid::Whole(day) => break day,
            }
        };
        while day.go_on(city, run) {}
        day.done(city, run, config, at, trace)
    }

    /// What lies on the ground, then the parks' people, in one go.
    pub(crate) fn lay(&self, city: &mut City, run: &RunState, made: &Made, plans: &[EventPlan]) {
        self.lay_the_ground(city, run, plans);
        self.stand_what_lies_there(city, run, made, plans);
    }

    /// What lies on the ground, which keeps clear of `plans`: everything that is planned by now, what was drawn round her
    /// start behind the dawn's own.
    pub(crate) fn lay_the_ground(&self, city: &mut City, run: &RunState, plans: &[EventPlan]) {
        // The run's day and not the walk's own number, which is none of the calendar's in the escape.
        let day = run.day();
        city.things.refresh_street_trees(&city.today);
        city.things.record_the_monuments(&mut city.today);
        let mut kept_free = city.houses.doorways();
        kept_free.extend_from_slice(city.things.ground_shut_off());
        let kept_open = city.houses.sheet_ground(run.posters());
        city.dressing
            .lay_the_day(&mut city.today, day, plans, &kept_free, &kept_open);
    }

    /// What was laid stands among the things of the street, and then the parks' people, who come last.
    pub(crate) fn stand_what_lies_there(
        &self,
        city: &mut City,
        run: &RunState,
        made: &Made,
        plans: &[EventPlan],
    ) {
        city.things
            .lay(&city.map, city.dressing.laid(), &made.pictures);
        // On the last night nobody is in the parks.
        if self.spec.crowd_share() <= 0.0 {
            return;
        }
        let arcs = run.attempt_spend().block_arcs();
        let now = facts::CityNow {
            map: &city.map,
            today: &city.today,
        };
        let shown = self.ground_of_the_park_shown(now, plans);
        city.park_people.dress(
            now,
            arcs,
            self.planned.plan.spoiled(),
            &shown,
            &made.pictures,
        );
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

    /// The day's own part of a step: its clock, what ground she has come to, and whether she stands at her goal.
    pub(crate) fn tick(&mut self, delta: f64, city: CityNow<'_>, told: &mut Vec<Told>) {
        let at = self.her.now().place;
        let ground = walked_ground(city, &self.streets, &self.spec);
        self.flow.tick(delta, at, ground, told);
    }

    /// What of `told` turns the day, heard before the next part of the step runs.
    pub(crate) fn hear(
        &mut self,
        told: &[Told],
        city: CityNow<'_>,
        run: &mut RunState,
        trace: &mut RunTrace,
    ) {
        let at = self.her.now().place;
        let ground = walked_ground(city, &self.streets, &self.spec);
        for told in told {
            self.flow.hear(told, at, ground, run, trace);
        }
    }

    /// How the day ended, `None` while it runs.
    pub fn end(&self) -> Option<&DayOver> {
        self.flow.over()
    }

    pub fn phase(&self) -> DayPhase {
        self.flow.phase()
    }

    pub fn flow(&self) -> &day_flow::Day {
        &self.flow
    }

    pub fn seconds_left(&self) -> f64 {
        self.flow.clock().seconds_left()
    }

    /// Nobody sets out over the ground before her door while she stands there. Held once the day's people are there, and
    /// given back in the first step in which she stands off it.
    pub(crate) fn hold_the_doorstep(&mut self, city: &mut City) {
        self.flow.hold_the_doorstep(&city.map, &mut city.today);
    }

    pub(crate) fn watch_the_doorstep(&mut self, city: &mut City) {
        let at = self.her.now().place;
        self.flow.watch_the_doorstep(&city.map, &mut city.today, at);
    }

    /// How much of the day is left, 1 to 0. **None of it on the last night**, whose light does not run down with its clock.
    pub fn left(&self) -> f64 {
        if self.spec.runs_the_daylight_down() {
            self.flow.clock().fraction_left()
        } else {
            0.0
        }
    }

    /// What the dawn stood in the streets. Nothing of it is drawn or steps yet.
    pub fn planned(&self) -> &Planned {
        &self.planned
    }

    /// What she sees: her camera's picture as it was noted last, but for the corners the controls cover.
    pub(crate) fn view(&self) -> SeenGround {
        let camera = self.her.camera();
        let picture = camera.view(None).picture;
        let share = picture.size / DESIGN_SIZE;
        let lay = |corner: Rect| Rect {
            position: picture.position + corner.position * share,
            size: corner.size * share,
        };
        camera.view(self.covered.map(|corners| corners.map(lay)))
    }

    /// What the events saw when they looked last, which is at the start of their own part of a step. **Whoever asks before they
    /// look again goes by the picture of the step before**: the start of who comes after her once a task is done lies out of
    /// that one, though she has walked on.
    pub(crate) fn last_look(&self) -> SeenGround {
        self.looked.unwrap_or_else(|| self.view())
    }

    /// The events look: from here on they see her picture of now.
    pub(crate) fn look(&mut self) {
        self.looked = Some(self.view());
    }

    /// The way of a day that walks a lesson, which the first thoughts are about.
    pub(crate) fn lesson_walked(&self) -> Option<&TutorialRoute> {
        let walks_it = self.spec.walks_the_tutorial();
        self.streets.tutorial().filter(|_| walks_it)
    }

    pub fn her(&self) -> &Her {
        &self.her
    }

    pub fn baby(&self) -> &Baby {
        &self.baby
    }
}

/// A day on its way to being planned: its ground and its streets stand, and what happens on it is placed a piece at a time.
/// The city stays as it is until the day is [`DayInTheMaking::done`].
pub(crate) struct DayInTheMaking {
    events: EventsToPlace,
    rows: Rc<EventCatalogue>,
    spec: DaySpec,
    streets: DayStreets,
    fountains: Vec<Vec2>,
}

/// A day whose ground is painted, on its way to its streets: the routes, then what shuts the streets off them, then the
/// seals, each a piece of the dawn. The city stays as it is in between.
pub(crate) struct StreetsInTheMaking {
    rows: Rc<EventCatalogue>,
    spec: DaySpec,
    fountains: Vec<Vec2>,
    lesson: Option<TutorialRoute>,
    is_blacked_out_on_demand: bool,
    laid: UpTo,
}

/// How far they are.
enum UpTo {
    TheGround,
    TheRoutes(Box<RouteTree>),
    WhatShutsThem(Box<DayStreets>),
}

/// What a piece of them came to.
pub(crate) enum Laid {
    MoreToCome(Box<StreetsInTheMaking>),
    Whole(Box<DayInTheMaking>),
}

impl StreetsInTheMaking {
    /// The ground of the run's day on `city`.
    ///
    /// **The order is the old game's** (`City.start_day()`, `Today`): the ground is painted before the lesson walks are asked
    /// for, since they are laid on it; then the routes, what shuts the streets off them, the seals and the day's events. The
    /// live events begin next, since the units round her start are drawn then, and [`Day::lay`] keeps clear of those too.
    pub fn begin(
        city: &mut City,
        run: &mut RunState,
        config: &RunConfig,
        made: &Made,
        trace: &mut RunTrace,
    ) -> Self {
        let PaintedDay {
            spec,
            spent,
            fountains,
        } = paint_the_day(city, run, config, made, trace);
        let walks = LaidWalks::on(city.now());
        // A park she has settled in this act is spoiled, and no lesson leads to one.
        let lesson = walks.route_for(spec.tutorial_walk());
        let lesson = lesson.filter(|walk| !walk.has_its_park_among(&spent));
        let lesson = lesson.cloned();
        Self {
            rows: Rc::clone(&city.rows),
            spec,
            fountains,
            lesson,
            is_blacked_out_on_demand: config.asks_for_the_blackout(),
            laid: UpTo::TheGround,
        }
    }

    /// The next piece.
    pub fn go_on(
        mut self,
        city: &mut City,
        run: &mut RunState,
        made: &Made,
        trace: &mut RunTrace,
    ) -> Laid {
        self.laid = match self.laid {
            UpTo::TheGround => {
                let day = self.spec.day_number();
                let tree = routes_for_day(city.now(), day, self.lesson.as_ref());
                UpTo::TheRoutes(Box::new(tree))
            }
            UpTo::TheRoutes(tree) => {
                let shut = (&self.rows, &self.spec, self.is_blacked_out_on_demand);
                let streets = shut_them(city, shut, (*tree, self.lesson.take()), run, made, trace);
                UpTo::WhatShutsThem(Box::new(streets))
            }
            UpTo::WhatShutsThem(streets) => {
                let of_the_day = (self.rows, self.spec, self.fountains);
                let day = seal_them(city, of_the_day, *streets, run, made, trace);
                return Laid::Whole(Box::new(day));
            }
        };
        Laid::MoreToCome(Box::new(self))
    }
}

// Three pieces of a morning are the same wherever she walks in the city, on a day and on the last night (`escape.rs`), so that
// what a morning gains there the last night has too.

/// The ground of the run's day, before a street of it is planned.
#[derive(Clone, Debug)]
pub(crate) struct PaintedDay {
    pub spec: DaySpec,
    /// The calm ground she has settled in this act.
    pub spent: Vec<Cell>,
    /// The parks' fountains, by their feet.
    pub fountains: Vec<Vec2>,
}

/// Begins the run's day and paints its ground on `city`, by a dawn or for a staged scene.
pub(crate) fn paint_the_day(
    city: &mut City,
    run: &mut RunState,
    config: &RunConfig,
    made: &Made,
    trace: &mut RunTrace,
) -> PaintedDay {
    run.begin_day(trace);
    let day = run.day();
    let fence = run.facts().fenced_park();
    let wishes = DawnWishes {
        spent_calm: run.settled_this_act(),
        fenced: (fence.x >= 0).then(|| (fence, run.facts().fenced_park_act())),
        act: run.current_act(),
        day,
    };
    paint_the_ground(city, run, Some(&wishes), made, trace);
    let fenced = city.today.fenced_park_block();
    let fountains = fountains_of(city, run);

    let length = config.day_length_for(day);
    let spec = DaySpec::for_day(day, length);
    if let Some(park) = fenced.filter(|_| spec.shuts_the_spent_calm()) {
        // Or the next dawn fences another.
        let act = city.today.fenced_park_act();
        run.facts_mut().remember_fenced_park(park, act);
    }
    PaintedDay {
        spec,
        spent: wishes.spent_calm,
        fountains,
    }
}

/// The city as its blocks have it this morning, painted by the day's `wishes` or, with none, as the last day left it; and what
/// stands in it by itself.
pub(crate) fn paint_the_ground(
    city: &mut City,
    run: &mut RunState,
    wishes: Option<&DawnWishes>,
    made: &Made,
    trace: &mut RunTrace,
) {
    let day = run.day();
    let arcs = run.attempt_spend_mut().block_arcs_mut();
    arcs.begin_day(city.map.plans_by_block(), day, trace);
    let arcs = run.attempt_spend().block_arcs();
    match wishes {
        Some(wishes) => city.today.repaint(&city.map, arcs, wishes, trace),
        None => city.today.repaint_for_the_escape(&city.map, arcs, trace),
    }
    city.ground = Ground::new(city.now());
    city.houses.begin_the_day(&city.map, run, day);
    let now = CityNow {
        map: &city.map,
        today: &city.today,
    };
    city.things.dress(now, arcs, &made.sizes, &made.pictures);
}

/// What shuts the streets stands on the ground and in the picture, nothing where the walk shuts none; whether the lights burn;
/// and the paper on the walls. The power is the city's for as long as it stands, and the last night has a city of its own.
pub(crate) fn show_what_is_shut(
    city: &mut City,
    (spec, shuts, is_blacked_out_on_demand): (&DaySpec, Option<&DayStreets>, bool),
    run: &mut RunState,
    made: &Made,
    trace: &mut RunTrace,
) {
    let closures = shuts.map_or(&[][..], DayStreets::closures);
    let lights_down = shuts.map_or(&[][..], |streets| streets.region_plan().lights_taken_down());
    let dug_up = roads_dug_up(&city.map, closures, &city.houses);
    city.today.close_streets(&city.map, closures, &dug_up);
    city.things
        .close_streets(&city.map, closures, &dug_up, lights_down, &made.pictures);
    let blackout = Blackout::of(city.now(), spec, is_blacked_out_on_demand);
    city.blackout.get_or_insert(blackout);
    city.paper_the_walls(spec, shuts.and_then(DayStreets::routes), run, trace);
}

/// Nothing of the walk before lies on the ground or holds it any more: the streets can be sealed.
pub(crate) fn clear_the_ground(city: &mut City) {
    city.dressing.begin_the_day(&mut city.today);
    city.today.clear_day_obstructions();
    city.today.clear_day_soft_seals();
    city.today.clear_day_holds();
}

/// What shuts the streets of a day off its routes, on the ground and in the picture, and the paper on its walls.
fn shut_them(
    city: &mut City,
    (rows, spec, is_blacked_out_on_demand): (&Rc<EventCatalogue>, &DaySpec, bool),
    (tree, lesson): (RouteTree, Option<TutorialRoute>),
    run: &mut RunState,
    made: &Made,
    trace: &mut RunTrace,
) -> DayStreets {
    let shut = shut_the_streets(
        (&city.map, &mut city.today),
        (rows, spec),
        &tree,
        &city.houses,
        run,
        trace,
    );
    let streets = DayStreets::new(
        city.now(),
        DayWalk::Routes(Box::new(tree)),
        lesson,
        shut.region,
        shut.closures,
        shut.fires,
    );
    let shown = (spec, Some(&streets), is_blacked_out_on_demand);
    show_what_is_shut(city, shown, run, made, trace);
    streets
}

/// The seals of a day whose streets are shut, and all its events are placed by from then on.
fn seal_them(
    city: &mut City,
    (rows, spec, fountains): (Rc<EventCatalogue>, DaySpec, Vec<Vec2>),
    streets: DayStreets,
    run: &mut RunState,
    made: &Made,
    trace: &mut RunTrace,
) -> DayInTheMaking {
    clear_the_ground(city);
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
    let by = PlacedBy {
        city: city.now(),
        rows: &rows,
        spec: &spec,
        streets: &streets,
        run,
    };
    let events = EventsToPlace::begin(by, sealed, (&city.dressing, sites, &made.sizes));
    DayInTheMaking {
        events,
        rows,
        spec,
        streets,
        fountains,
    }
}

impl DayInTheMaking {
    /// One piece more of what is placed on it. Answers whether another is to come.
    pub fn go_on(&mut self, city: &City, run: &RunState) -> bool {
        self.events.go_on(PlacedBy {
            city: city.now(),
            rows: &self.rows,
            spec: &self.spec,
            streets: &self.streets,
            run,
        })
    }

    /// The day with her in it, once no piece is to come: `at`, or where the day has her begin.
    pub fn done(
        self,
        city: &City,
        run: &RunState,
        config: &RunConfig,
        at: Option<Vec2>,
        trace: &mut RunTrace,
    ) -> Day {
        let Self {
            events,
            spec,
            streets,
            fountains,
            ..
        } = self;
        let planned = events.done(streets.region_plan(), trace);
        // Before a day that walks a lesson she has come down to the sidewalk and looks the way it goes.
        let mut begins = city.map.stepping_out_position();
        let mut facing = Vec2::DOWN;
        if let Some(lesson) = streets.tutorial() {
            let doorstep = city.map.doorstep_world_position();
            begins = Vec2::new(begins.x(), doorstep.y());
            facing = lesson.facing_from(doorstep);
        }
        let place = at.unwrap_or(begins);
        WalkToBegin::new(spec, streets, planned, fountains).put_her_down(
            city,
            run,
            config,
            (place, facing),
        )
    }
}

/// A walk that is planned and has nobody in it yet: a day's, or a section's of the escape.
pub(crate) struct WalkToBegin {
    spec: DaySpec,
    streets: DayStreets,
    planned: Planned,
    fountains: Vec<Vec2>,
}

impl WalkToBegin {
    pub fn new(spec: DaySpec, streets: DayStreets, planned: Planned, fountains: Vec<Vec2>) -> Self {
        Self {
            spec,
            streets,
            planned,
            fountains,
        }
    }

    /// The day with her at `place`, turned to `facing`, and the baby: in the stroller, or on her arm in the escape, which has
    /// it asleep from the start.
    pub fn put_her_down(
        self,
        city: &City,
        run: &RunState,
        config: &RunConfig,
        (place, facing): (Vec2, Vec2),
    ) -> Day {
        let Self {
            spec,
            streets,
            planned,
            fountains,
        } = self;
        let figure = HerFigure {
            is_the_father: run.header().parent_is_father(),
            is_carrying: spec.section_kind() != Section::None,
        };
        let makeup = HerMakeup {
            figure,
            step_rate: config.step_rate(),
            lead_grows: config.lead_growth(),
        };
        let mut her = Her::new(makeup, place, facing);
        her.camera_mut().be_steady(config.forces_steady_camera());
        her.carry_out(&[HerOrder::ResetAt(place, facing)]);
        let rules = DayRules {
            is_invincible: config.is_invincible(),
            // The night of the escape is not a share of a day.
            daylight: if spec.runs_the_daylight_down() {
                config.daylight()
            } else {
                1.0
            },
        };
        let ground = walked_ground(city.now(), &streets, &spec);
        let flow = day_flow::Day::new(spec.clone(), rules, place, ground);
        Day {
            streets,
            planned,
            her,
            baby: Baby::new(0.0, config.is_invincible()),
            spec,
            flow,
            fountains,
            step_out: None,
            covered: None,
            looked: None,
        }
    }
}

/// What the flow asks of the ground she walks: her front door's, on a walk that is won there.
pub(crate) fn walked_ground<'a>(
    city: CityNow<'a>,
    streets: &'a DayStreets,
    spec: &DaySpec,
) -> WalkedGround<'a> {
    WalkedGround {
        home: (spec.goal_kind() == Goal::Home).then_some(city),
        route: streets.tutorial(),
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
