//! A play that begins from a staged scene in place of a dawn: the ground is painted and its streets are shut as any day's,
//! then whoever reads the scene's file says what stands on it ([`Stages`]), and nothing else does.
//!
//! **The root names no scene**: it is handed one. The order is the old game's `SceneRecipeRuntime._install()` in
//! `src/dev/scene_recipe_runtime.gd`, behind `City.start_recipe_day()`.

use super::section::first_section;
use super::{Opens, Play, Plays, STEPS_BEFORE_THE_FIRST_DAY};
use crate::city::shades_of;
use crate::dawn::Planned;
use crate::day::{PaintedDay, WalkToBegin, clear_the_ground, paint_the_day, show_what_is_shut};
use crate::escape;
use crate::events::AmongTheOthers;
use crate::people::{Streets, seen_from};
use crate::{City, Day, Events, Made, People};
use base::{Cell, CellRect, Rect, RunTrace, Vec2, tuning};
use closures_and_regions::{DayToPlan, plan_walls_and_doors};
use crowd::DayOfTheCrowd;
use dawn_draws::DawnDraws;
use facts::{
    CalmAreas, CityMap, CityNow, DayEvents, DayPlan, DayStreets, DayWalk, EventId, EventPlan,
    FallPlaces, FireStreets, PlanId, RegionPlan, RunState, Today, WorldMap as _,
};
use park_people::ParkPeople;
use picture_tables::PlacementPictures;
use ports::{
    CrowdId, DawnsDraw, DrawnStreet, EventPhase, EventWord, EventsAtHand as _, Fronts as _,
    GroundAndPlans, HerOrders, LessonRoutes as _, LiveEvents as _, MakesTheDraw as _,
    MakesTheRules as _, PlaceBook, Readiness, RouteBag, UnitId,
};
use resistance::PinnedTask;
use routes::{LaidWalks, routes_for_day};
use rows::day_spec::Section;
use rows::{DaySpec, RunConfig};
use std::rc::Rc;
use street_judge::StreetRules;

pub use crate::people::Actor;

/// What a scene is stood on, once the streets of its day are planned over the whole city.
#[derive(Clone, Copy)]
pub struct SceneDawn<'a> {
    pub spec: &'a DaySpec,
    pub run: &'a RunState,
    pub streets: &'a DayStreets,
    /// The calm ground she has not used, which no event stands on.
    pub leave_alone: &'a [Rect],
    /// The tiles before a wall that takes a poster.
    pub poster_walls: &'a [Cell],
}

/// How many are out.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct CrowdOfAScene {
    pub is_out: bool,
    /// Over the whole city rather than round her.
    pub is_the_citys: bool,
    pub walkers_uniformly: bool,
    pub walkers_by: f64,
}

/// An event the scene names, by its place among the plans.
#[derive(Clone, Debug, PartialEq)]
pub struct StagedEvent {
    pub name: String,
    pub at: usize,
    /// It stays in the world for the whole scene, however far she goes from it.
    pub is_held: bool,
    pub charges: bool,
}

/// Everything that stands as the scene begins.
#[derive(Clone, Debug)]
pub struct Staged {
    pub starts_at: Vec2,
    pub facing: Vec2,
    /// The walls and doors that stand, in place of the day's own.
    pub region: RegionPlan,
    pub plans: Vec<EventPlan>,
    pub events: Vec<StagedEvent>,
    /// Each sheet by its tile and the number of its kind.
    pub posters: Vec<(Cell, i64)>,
    /// Where the army column's front truck stands and which way it goes (1 south, -1 north).
    pub column: Option<(Vec2, f64)>,
    pub crowd: CrowdOfAScene,
    pub actors: Vec<Actor>,
    pub signal_time: f64,
    pub is_dark: bool,
    pub sleep: f64,
    pub excitement: f64,
    /// What her route is owed; with `None` she is sent nothing.
    pub route_bag: Option<RouteBag>,
    /// The day's task, `None` for a scene without one.
    pub task: Option<PinnedTask>,
}

/// Whoever reads a scene's file.
pub trait Stages {
    /// The tree pits its fallen trees leave empty.
    fn emptied_pits(&self) -> &[Cell];
    /// What stands on which roofs in place of what was rolled, each by the house's lot.
    fn roofs(&self) -> Vec<(CellRect, Vec<(String, Cell)>)>;
    /// What stands on `today`, written there where it holds or empties something; or all that may not stand as it is asked
    /// for, in words.
    fn stand(&self, today: &mut Today, dawn: SceneDawn<'_>) -> Result<Staged, Vec<String>>;
}

/// Somebody the scene named, for whoever asks after it while it plays.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum OnAScene {
    Event(EventId),
    Crowd(CrowdId),
}

/// A scene that stands, with whom its file names in the file's order: the events, the actors, then the column's trucks as
/// `truck_1` and on.
pub struct SceneBegins {
    play: Play,
    named: Vec<(String, OnAScene)>,
}

impl SceneBegins {
    pub fn named(&self) -> &[(String, OnAScene)] {
        &self.named
    }

    pub fn into_parts(self) -> (Play, Vec<(String, OnAScene)>) {
        (self.play, self.named)
    }
}

impl Play {
    /// The game with the scene `stages` stood in `city`, she the player's from the first step on; or why it does not stand.
    pub fn of_a_scene(
        mut plays: Plays,
        config: RunConfig,
        made: Rc<Made>,
        mut run: RunState,
        mut city: City,
        stages: &dyn Stages,
    ) -> Result<SceneBegins, Vec<String>> {
        plays.opens = Opens::OnHerWalk;
        if config.day_override() > 0 {
            // A scene of the escape has a day of its own as well, which the escape on demand has not.
            run.header_mut().set_day(config.day_override());
        }
        plays.steps_before = STEPS_BEFORE_THE_FIRST_DAY;
        let mut trace = RunTrace::new();
        let mut people = People::of(&city.map, &made);
        people.nobody_was_out_for(plays.steps_before);
        let mut told = vec![ports::Told::DayStarted];

        let of_the_run = (&mut run, &config, &*made);
        // A day is planned over the whole city, and what she walks in is the piece of it the scene shows.
        let whole = Rc::new(city.map.whole_city());
        let (planned, staged) = plan_the_scene(&mut city, &whole, of_the_run, stages, &mut trace)?;
        let mut day = planned;
        people.clear_for_the_day(staged.region.gates().clone());
        let parts = day.planned.parts.take();
        let parts = parts.expect("the scene's planning has just made them");
        let mut orders = HerOrders::new();
        let mut errors = Vec::new();
        let mut named = Vec::new();
        let scene = std::mem::replace(&mut city.map, Rc::clone(&whole));
        let mut among = AmongTheOthers {
            city: &mut city,
            building: None,
            day: &mut day,
            run: &mut run,
            people: &mut people,
            made: &made,
            is_she_here: &true,
            lands: None,
            orders: &mut orders,
            told: &mut told,
            trace: &mut trace,
        };
        let mut events = Events::begin(parts, Rc::clone(&plays.clock), &mut among);
        while events.draw_a_few_round_her(&mut among) {}
        events.stand_round_her(&mut among);
        let plans = events.plans().plans();
        among.day.lay(among.city, among.run, &made, plans);
        among.city.map = scene;
        // Nobody sits or plays in the parks of a scene.
        among.city.park_people = ParkPeople::new(&made.pictures);
        among.city.things.seat(&[]);

        events.send_her_nothing();
        if let Some(bag) = &staged.route_bag {
            events.owe_her_a_route(bag.clone(), &mut among);
        }
        for event in &staged.events {
            let plan = PlanId(u32::try_from(event.at).expect("a scene has few plans"));
            let Some(id) = events.living().of_plan(plan) else {
                errors.push(format!(
                    "event {} is not live at its required initial position",
                    event.name
                ));
                continue;
            };
            named.push((event.name.clone(), OnAScene::Event(id)));
            if event.is_held {
                events.keep_in_the_world(plan);
            }
            if event.charges {
                let word = EventWord::NoticeHer {
                    her: staged.starts_at,
                    notice: Some(0.0),
                    stand: false,
                };
                events.say(id, word, &mut among);
            }
        }
        if !errors.is_empty() {
            return Err(errors);
        }

        let who = (&mut people, &mut city);
        put_the_crowd_down(who, (&day, &run), &staged, &mut named)?;
        city.signals.restart_cycle();
        city.signals.advance(staged.signal_time);
        if staged.is_dark {
            city.signals.use_power(false);
        }
        day.baby.reset(&mut told);
        day.baby.set_meters(staged.sleep, staged.excitement);
        if day.spec.starts_with_the_baby_asleep() || staged.sleep >= tuning::METER_MAX {
            day.baby.fall_asleep(&mut told);
        }
        if let Some(column) = staged.column {
            let mut among = AmongTheOthers {
                city: &mut city,
                building: None,
                day: &mut day,
                run: &mut run,
                people: &mut people,
                made: &made,
                is_she_here: &true,
                lands: None,
                orders: &mut orders,
                told: &mut told,
                trace: &mut trace,
            };
            let trucks = events.bring_the_column(column, &mut among);
            let boards = events.take_what_the_fronts_do();
            city.houses.carry_out(&boards, &city.map, &run, &mut trace);
            let numbered = (1..).zip(trucks);
            named.extend(numbered.map(|(n, id)| (format!("truck_{n}"), OnAScene::Event(id))));
        }
        for (tile, kind) in &staged.posters {
            run.posters_mut().paste(*tile, *kind, false, 1);
        }
        let of_the_run = (run, trace, told);
        let mut play = Self::of_a_day(
            plays,
            (config, made),
            of_the_run,
            (city, people, None),
            (day, events),
        );
        if let Some(task) = staged.task {
            play.begin_the_task(task)?;
        }
        Ok(SceneBegins { play, named })
    }

    /// The day's task as a scene pins it. **It is planned over the whole city**, as a day's is: whether a mark can be
    /// reached from home is asked of the city and not of the stretch, which ends on the way there. The last night's task
    /// is offered only to whoever has met the goal, so such a scene has met it.
    fn begin_the_task(&mut self, pinned: PinnedTask) -> Result<(), Vec<String>> {
        if self.run.is_final_day() {
            let goal = tuning::RESISTANCE_GOAL;
            self.run.resistance_mut().set_progress(goal);
        }
        let whole = Rc::new(self.city.map.whole_city());
        let scene = std::mem::replace(&mut self.city.map, whole);
        let mut refused = Vec::new();
        self.with_the_events(|events, among| refused = events.the_task_begins(pinned, among));
        self.city.map = scene;
        if refused.is_empty() {
            Ok(())
        } else {
            Err(refused)
        }
    }
}

/// What a scene has its people do while it plays.
impl Play {
    /// The camera is on her with her lead as in the middle of a walk, at once: the first picture is of her, and none of a
    /// camera on its way to her.
    pub fn settle_her_camera(&mut self) {
        self.day.her.rest_the_look_ahead();
        let place = self.day.her.now().place;
        self.day.her.camera_mut().arrive_over(place);
    }

    /// Whether the event `id` walks off, its part in the day over.
    pub fn is_leaving(&self, id: EventId) -> bool {
        let now = self.events.living().now(id);
        now.is_some_and(|now| now.phase == EventPhase::Leaving)
    }

    /// From here on `id` steps only as [`Play::walk_on`] walks it, so that no day's rule takes it out of the picture.
    pub fn hold_by_hand(&mut self, id: EventId) {
        self.with_the_events(|events, among| events.say(id, EventWord::HoldByHand, among));
    }

    pub fn walk_on(&mut self, id: EventId, delta: f64) {
        self.with_the_events(|events, among| events.say(id, EventWord::WalkOnByHand(delta), among));
    }

    /// One that comes for her does not give up because she runs.
    pub fn keep_it_coming(&mut self, id: EventId) {
        self.with_the_events(|events, among| events.say(id, EventWord::ForgetHerRun, among));
    }
}

/// What a scene is stood on: its walk's spec and its streets, with what is shut shut.
struct Ground {
    spec: DaySpec,
    streets: DayStreets,
    /// The parks' fountains, by their feet.
    fountains: Vec<Vec2>,
}

/// The ground of the run's day. **Its streets are planned over the `whole` city**, as the day's would be, and what is shut is
/// what the scene closes.
fn ground_of_the_day(
    city: &mut City,
    whole: &CityMap,
    (run, config, made): (&mut RunState, &RunConfig, &Made),
    stages: &dyn Stages,
    trace: &mut RunTrace,
) -> Ground {
    let PaintedDay {
        spec,
        spent,
        fountains,
    } = paint_the_day(city, run, config, made, trace);
    let rows = Rc::clone(&city.rows);
    let now = CityNow {
        map: whole,
        today: &city.today,
    };
    let walks = LaidWalks::on(now);
    let lesson = walks.route_for(spec.tutorial_walk());
    let lesson = lesson.filter(|walk| !walk.has_its_park_among(&spent));
    let tree = routes_for_day(now, spec.day_number(), lesson);
    let asked = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    let region = plan_walls_and_doors(asked, &rows, now, Some(city.houses.house_doors()));
    let closures = city.map.scene().map(|scene| scene.closures.clone());
    let streets = DayStreets::new(
        now,
        DayWalk::Routes(Box::new(tree)),
        lesson.cloned(),
        region,
        closures.unwrap_or_default(),
        FireStreets::default(),
    );
    city.today.set_closure_tree_pits(stages.emptied_pits());
    if city.map.has_stretch() {
        // Its sheets are the file's own.
        run.posters_mut().mark_pasted_through(spec.day_number());
    }
    let shown = (&spec, Some(&streets), config.asks_for_the_blackout());
    show_what_is_shut(city, shown, run, made, trace);
    clear_the_ground(city);
    Ground {
        spec,
        streets,
        fountains,
    }
}

/// The ground of the escape's section in the city, which shuts no street. The seals along its ways are the file's reader's.
fn ground_of_the_escape(
    city: &mut City,
    (run, config, made): (&mut RunState, &RunConfig, &Made),
    trace: &mut RunTrace,
) -> Ground {
    run.facts_mut().set_escape_section(Section::City as i64);
    let (spec, _, streets) = escape::ground_of_the_city(city, run, config, made, trace);
    Ground {
        spec,
        streets,
        fountains: Vec::new(),
    }
}

/// The scene's ground and streets, what it stands on them, and she where it has her start.
fn plan_the_scene(
    city: &mut City,
    whole: &CityMap,
    (run, config, made): (&mut RunState, &RunConfig, &Made),
    stages: &dyn Stages,
    trace: &mut RunTrace,
) -> Result<(Day, Staged), Vec<String>> {
    let is_the_escape = match first_section(config, run) {
        Section::None => false,
        Section::City => true,
        Section::Building => return Err(vec!["a scene stands in a city".to_owned()]),
    };
    let ground = if is_the_escape {
        ground_of_the_escape(city, (run, config, made), trace)
    } else {
        ground_of_the_day(city, whole, (run, config, made), stages, trace)
    };
    let Ground {
        spec,
        mut streets,
        fountains,
    } = ground;
    city.show_the_fallen(&FallPlaces::default(), run, trace);

    let mut errors = Vec::new();
    let roofs = stages.roofs();
    for (lot, fixtures) in &roofs {
        if let Err(why) = city.houses.furnish_a_roof(*lot, fixtures) {
            errors.extend(why.into_iter().map(str::to_owned));
        }
    }
    if !errors.is_empty() {
        return Err(errors);
    }
    if !roofs.is_empty() {
        city.shades = shades_of(&city.houses, &city.map, made);
    }
    let whole_now = CityNow {
        map: whole,
        today: &city.today,
    };
    let calm = CalmAreas::of(whole_now, &run.settled_this_act(), spec.day_number(), &[]);
    let poster_walls = city.papered.tiles();
    let staged = stages.stand(
        &mut city.today,
        SceneDawn {
            spec: &spec,
            run,
            streets: &streets,
            leave_alone: &calm.unused_ground(),
            poster_walls: &poster_walls,
        },
    )?;
    let whole_now = CityNow {
        map: whole,
        today: &city.today,
    };
    streets.replace_region_plan(whole_now, staged.region.clone());
    let rules = StreetRules::new(Rc::new(PlacementPictures::new(Rc::clone(&made.sizes))));
    let walk = streets.walk();
    let corridor = walk.corridor();
    let clear = spec.keeps_the_home_streets_clear();
    let parts = (
        DayEvents::over(calm.clone(), Vec::new()),
        DawnDraws.book(whole_now, walk),
        rules.ground(whole_now, corridor, clear),
        Box::new(NoUnits) as Box<dyn DawnsDraw>,
    );
    let doors = staged.region.door_plans().iter();
    let doors = doors.map(EventPlan::placed_at).collect();
    let plans = staged.plans.clone();
    let planned = Planned {
        plan: if is_the_escape {
            DayPlan::of_the_escape(plans, calm, Vec::new())
        } else {
            let gates = staged.region.gates().clone();
            DayPlan::new(plans, gates, doors, calm, Vec::new())
        },
        parts: Some(parts),
    };
    let begins = (staged.starts_at, staged.facing);
    let walk = WalkToBegin::new(spec, streets, planned, fountains);
    Ok((walk.put_her_down(city, run, config, begins), staged))
}

/// The crowd the scene asks for, then whoever it names.
fn put_the_crowd_down(
    (people, city): (&mut People, &mut City),
    (day, run): (&Day, &RunState),
    staged: &Staged,
    named: &mut Vec<(String, OnAScene)>,
) -> Result<(), Vec<String>> {
    let number = run.day();
    let asked = staged.crowd;
    let crowd = DayOfTheCrowd {
        day: number,
        focus: Some(staged.starts_at),
        is_empty: !asked.is_out,
        is_city_view: asked.is_the_citys,
        walkers_uniformly: asked.walkers_uniformly,
        walkers_by: asked.walkers_by,
        cars_by: 1.0,
    };
    let view = seen_from(day.her.camera().place());
    let mut draws = run.day_rng(number, "crowd");
    let out = people.begin_a_scene(streets_of(city), (&day.streets, &crowd), &view, &mut draws);
    if asked.walkers_uniformly && out != asked_for(city.now(), number, asked) {
        return Err(vec![
            "setup.background: too few eligible sidewalk positions for the requested uniform population"
                .to_owned(),
        ]);
    }
    let mut errors = Vec::new();
    for actor in &staged.actors {
        match people.put_down(streets_of(city), &view, actor) {
            Ok(id) => named.push((actor.name.clone(), OnAScene::Crowd(id))),
            Err(why) => errors.push(format!("actor {}: {why}", actor.name)),
        }
    }
    if !errors.is_empty() {
        return Err(errors);
    }
    if city.map.has_stretch() {
        people.walk_the_stretch(streets_of(city));
    }
    Ok(())
}

fn streets_of(city: &mut City) -> Streets<'_> {
    Streets {
        city: CityNow {
            map: &city.map,
            today: &city.today,
        },
        lights: &mut city.signals,
    }
}

/// How many bodies a crowd spread evenly is, walkers and cars.
fn asked_for(city: CityNow<'_>, day: i64, asked: CrowdOfAScene) -> usize {
    let field = tuning::CROWD_FIELD_RADIUS * 2.0;
    let size = city.world_size();
    let share = if asked.is_the_citys {
        size.x() * size.y() / (field * field)
    } else {
        1.0
    };
    let act = tuning::act_for_day(day);
    let walkers = tuning::crowd_pedestrians(act) as f64 * share * asked.walkers_by;
    let cars = tuning::crowd_cars(act) as f64 * share;
    (walkers.round() + cars.round()) as usize
}

/// No unit of the city waits to be drawn in a scene: what stands there is what its file names.
struct NoUnits;

impl DawnsDraw for NoUnits {
    fn undrawn_within(&self, _: Vec2, _: f64) -> Vec<UnitId> {
        Vec::new()
    }
    fn ground_of(&self, _: UnitId) -> CellRect {
        CellRect::default()
    }
    fn name_of(&self, _: UnitId) -> String {
        String::new()
    }
    fn distance_from(&self, _: UnitId, _: Vec2) -> f64 {
        f64::INFINITY
    }
    fn draw_ahead(&self) -> f64 {
        0.0
    }
    fn next_towards(&self, unit: UnitId) -> UnitId {
        unit
    }
    fn readiness(&self, _: UnitId, _: DrawnStreet<'_>) -> Readiness {
        Readiness::Ready
    }
    fn work_towards(&mut self, _: UnitId, _: DrawnStreet<'_>, _: &mut dyn FnMut() -> bool) -> bool {
        true
    }
    fn rows_worked_out(&self, _: UnitId) -> Vec<&EventPlan> {
        Vec::new()
    }
    fn read_one_again(&mut self, _: DrawnStreet<'_>) -> bool {
        false
    }
    fn draw(
        &mut self,
        _: UnitId,
        _: &mut GroundAndPlans<'_>,
        _: &mut dyn PlaceBook,
    ) -> Vec<PlanId> {
        Vec::new()
    }
    fn draw_them_all(
        &mut self,
        _: CityNow<'_>,
        _: &[&EventPlan],
        _: PlanId,
        _: &mut dyn PlaceBook,
    ) -> Vec<EventPlan> {
        Vec::new()
    }
}
