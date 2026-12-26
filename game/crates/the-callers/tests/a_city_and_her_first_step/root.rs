//! The root's step 1: the page starts, a city is made, she walks a step against walls, the frame's list goes to the shell.
use crate::{
    city_making,
    houses::{self, Houses},
    routes,
};
use base::{
    BabyState, Cell, CitySizes, DrawKind, GroundRule, GroundShape, HerGround, Rect, RunTrace,
    StreetLattice, Vec2, tuning,
};
use facts::*;
use paint::{
    DrawList, Look, Overhangs, PictureNow, Pictures, Roof, RoofOutlines, Shades, SheetId,
    light_of_the_day, lit_by_a_blast, street_lamps_strength,
};
use ports::*;
use std::rc::Rc;

/// The parts of step 1 as the root names them: what the contracts give no trait for is a function of the part.
struct Her {
    now: HerNow,
    seen: HerSeen,
    shove: Vec2,
}
impl Her {
    fn at(place: Vec2, facing: Vec2, figure: HerFigure) -> Self {
        let now = HerNow {
            is_carrying: figure.is_carrying,
            ..HerNow::standing(place, facing)
        };
        let seen = HerSeen {
            place_before: place,
            place,
            way: figure.way_after(None, facing),
            facing,
            gait: 0.0,
            is_running: false,
            stride: 0.0,
            covered_last_step: 0.0,
            goes_in_a_cycle: Vec2::ZERO,
            rolled: 0.0,
            is_the_father: figure.is_the_father,
            is_carrying: figure.is_carrying,
            is_shown: true,
            cue: BabyCue::None,
            alert: Alert::None,
            alert_phase: 0.0,
            in_the_dark: 0.0,
            doorway: None,
        };
        Self {
            now,
            seen,
            shove: Vec2::ZERO,
        }
    }
    fn step(
        &mut self,
        delta: f64,
        keys: HerKeys,
        solid: &SolidNearHer,
        slide: &dyn Slide,
        world: &dyn WorldMap,
    ) {
        let before = self.now.place;
        let stroller =
            (!self.now.is_carrying).then_some(self.now.facing * tuning::PLAYER_BODY_RADIUS);
        self.now.velocity = if self.now.hold.is_free() {
            keys.way * 92.0
        } else {
            Vec2::ZERO
        };
        let slid = slide.slide(
            before,
            stroller,
            self.now.velocity * delta,
            solid,
            world.goes_along_a_wall_from(),
        );
        self.now.place = slid.to;
        if !self.shove.is_zero_approx() {
            self.now.place = slide
                .push(self.now.place, stroller, self.shove * delta, solid)
                .to;
        }
        self.now.went = (self.now.place - before) / delta;
        self.now.ground = HerGround::new(self.now.place);
        self.now.body = GroundShape::point(tuning::PLAYER_BODY_RADIUS);
        self.seen.place_before = before;
        self.seen.place = self.now.place;
        let figure = HerFigure {
            is_the_father: self.seen.is_the_father,
            is_carrying: self.now.is_carrying,
        };
        self.seen.way = figure.way_after(Some(self.seen.way), self.now.facing);
        self.seen.covered_last_step = before.distance_to(self.now.place) / figure.cycle(keys.runs);
        self.seen.stride += self.seen.covered_last_step;
    }
}
impl TakesOrders for Her {
    fn carry_out(&mut self, orders: &[HerOrder]) -> HerNow {
        for order in orders {
            match order {
                HerOrder::Shove(push) if push.length() > self.shove.length() => self.shove = *push,
                HerOrder::ResetAt(at, facing) => {
                    self.now.place = *at;
                    self.now.facing = *facing;
                    self.seen.place_before = *at;
                    self.seen.place = *at;
                }
                _ => {}
            }
        }
        self.now.clone()
    }
}
struct Baby(BabyNow);
impl Baby {
    fn step(
        &mut self,
        delta: f64,
        her: &HerNow,
        owners: &mut [&mut dyn ExcitementSources],
        world: &dyn WorldMap,
        ground: &GroundForTheBaby,
        told: &mut Vec<Told>,
    ) {
        let lent: Vec<&dyn ExcitementSources> = owners.iter().map(|o| &**o).collect();
        let costs = everything_at(&lent, world, her.place);
        self.0.incoming = 0.0;
        for (source, gives) in costs {
            self.0.incoming += gives;
            if let Some(owner) = owners.iter_mut().find(|o| o.sources().contains(&source)) {
                owner.take_what_landed(source, gives * delta, told);
            }
        }
        self.0.decay = ground.quiets * self.0.decay_rate;
        self.0.sleepiness += ground.lulls * delta;
        self.0.excitement = base::floats::clampf(
            self.0.excitement + (self.0.incoming - self.0.decay) * delta,
            0.0,
            100.0,
        );
        if self.0.state == BabyState::Awake && ground.is_an_alley {
            self.0.excitement += delta;
        }
    }
}
struct Camera {
    place: Vec2,
    noted: Rect,
    margin: f64,
}
impl InView for Camera {
    fn picture(&self) -> Rect {
        self.noted
    }
    fn margin(&self) -> f64 {
        self.margin
    }
    fn covered(&self) -> Option<[Rect; 2]> {
        None
    }
}
type MakesShades = dyn Fn(&[Roof], &CityMap) -> Box<dyn Shades>;
/// What step 1 is lent by parts that a sketch does not write.
pub struct Kit<'a> {
    pub slide: &'a dyn Slide,
    pub pictures: &'a dyn Pictures,
    pub outlines: &'a dyn RoofOutlines,
    pub shades: &'a MakesShades,
    pub fixtures: &'a dyn Fn(CityNow<'_>, &dyn LessonRoutes) -> CityFixtures,
    pub her_look: &'a dyn Look<HerSeen>,
    pub ground: &'a dyn Fn(CityNow<'_>, &dyn Dressing, &mut DrawList),
}
struct City {
    map: Rc<CityMap>,
    houses: Houses,
    shades: Box<dyn Shades>,
    windows: Box<dyn Windows>,
    dressing: Box<dyn Dressing>,
    street_things: Vec<Box<dyn SolidThings>>,
}
struct Day {
    today: Today,
    streets: DayStreets,
    her: Her,
    baby: Baby,
    camera: Camera,
    seconds_left: f64,
}
pub struct Game {
    run: RunState,
    city: City,
    day: Day,
    list: DrawList,
    trace: RunTrace,
    clock: f64,
    told: Vec<Told>,
    orders: HerOrders,
}

impl Game {
    pub fn start(
        seed: i64,
        kit: &Kit<'_>,
        mut windows: Box<dyn Windows>,
        mut dressing: Box<dyn Dressing>,
        lessons: &dyn LessonRoutes,
    ) -> Self {
        let mut run = RunState::new();
        run.start_run(seed);
        let mut trace = RunTrace::new();
        let lattice = StreetLattice::new(&CitySizes::of_the_game(), Some(&GroundRule::shipped()));
        let (mut draft, problem) =
            city_making::generate(seed, &lattice, &GroundRule::shipped(), &routes::Checks);
        trace.note("city", problem);
        // The root dresses the city it was handed unfinished: a finished one takes no fixtures.
        let fixtures = (kit.fixtures)(draft.so_far(), lessons);
        draft.lay_fixtures(fixtures);
        let map = Rc::new(draft.finish());
        let (mut houses, roofs) = houses::put_up(&map, &mut *windows, kit.outlines);
        let shades = (kit.shades)(&roofs, &map);
        houses.take_the_light(&*shades);
        let mut today = Today::new(&map);
        let state = CityState::new();
        today.repaint(
            &map,
            &state,
            &DawnWishes {
                day: 1,
                spent_calm: Vec::new(),
                fenced: None,
                act: 1,
            },
            &mut trace,
        );
        let now = CityNow {
            map: &map,
            today: &today,
        };
        let tree = routes::for_day(now, 1, None, true);
        let streets = DayStreets::new(
            now,
            DayWalk::Routes(Box::new(tree)),
            None,
            RegionPlan::new(),
            Vec::new(),
            FireStreets::default(),
        );
        houses.begin_the_day(now, &*windows, &*dressing, &run);
        let _ = dressing.alley_piles(now, 1);
        let _nothing_gives_way = &mut dressing;
        let at = map.doorstep_world_position();
        let mut her = Her::at(
            at,
            Vec2::DOWN,
            HerFigure {
                is_the_father: false,
                is_carrying: false,
            },
        );
        her.carry_out(&[HerOrder::ResetAt(at, Vec2::DOWN)]);
        let camera = Camera {
            place: at,
            noted: Rect::at(
                at - tuning::VIEW_HALF_EXTENT,
                tuning::VIEW_HALF_EXTENT * 2.0,
            ),
            margin: 0.0,
        };
        let day = Day {
            today,
            streets,
            her,
            baby: Baby(BabyNow::awake()),
            camera,
            seconds_left: 300.0,
        };
        let city = City {
            map,
            houses,
            shades,
            windows,
            dressing,
            street_things: Vec::new(),
        };
        Self {
            run,
            city,
            day,
            list: DrawList::default(),
            trace,
            clock: 0.0,
            told: Vec::new(),
            orders: Vec::new(),
        }
    }
    /// One function, over the order of `ports`.
    pub fn step(
        &mut self,
        delta: f64,
        keys: HerKeys,
        kit: &Kit<'_>,
        sources: &mut [&mut dyn ExcitementSources],
    ) {
        let mut solid: SolidNearHer = Vec::new();
        let mut fronts_do: Vec<FrontOrder> = Vec::new();
        let mut is_over = false;
        for part in CITY_STEP {
            if is_over && !part.still_runs_once_the_day_is_over(Pause::Still) {
                continue;
            }
            let now = CityNow {
                map: &self.city.map,
                today: &self.day.today,
            };
            match part {
                StepPart::Day => self.day.seconds_left -= delta,
                StepPart::SolidNearHer => {
                    solid.clear();
                    let reach = Rect::at(self.day.her.now.place, Vec2::ZERO).grow(64.0);
                    self.city.houses.solid_within(reach, &mut solid);
                    for owner in &self.city.street_things {
                        owner.solid_within(reach, &mut solid);
                    }
                }
                StepPart::Her => self.day.her.step(delta, keys, &solid, kit.slide, &now),
                StepPart::Baby => {
                    let ground = GroundForTheBaby::of_the_city(now, self.day.her.now.place, false);
                    self.day.baby.step(
                        delta,
                        &self.day.her.now,
                        sources,
                        &now,
                        &ground,
                        &mut self.told,
                    );
                    self.day.her.now.baby_is_awake = self.day.baby.0.state == BabyState::Awake;
                }
                StepPart::CameraPlace => {
                    self.day.camera.place = self.day.camera.place.lerp(self.day.her.now.place, 0.2);
                    self.day.camera.noted = Rect::at(
                        self.day.camera.place - tuning::VIEW_HALF_EXTENT,
                        tuning::VIEW_HALF_EXTENT * 2.0,
                    );
                }
                StepPart::FrontOrders => {
                    self.city.houses.carry_out(&fronts_do, now, &self.run);
                    fronts_do.clear();
                }
                StepPart::HerOrders | StepPart::CrowdsOrders => {
                    self.day.her.carry_out(&self.orders);
                    self.orders.clear();
                }
                StepPart::Contact => {
                    let _routes = self.day.streets.routes().map(|t| {
                        t.is_ahead(self.day.her.now.place, self.day.her.now.facing, Vec2::ZERO)
                    });
                }
                _ => {}
            }
            is_over |= part.may_end_the_day()
                && (self.day.seconds_left <= 0.0 || self.day.baby.0.state == BabyState::Crying);
        }
        self.clock += delta;
    }
    /// One picture: what the painter is handed, and the sheets the shell has to have loaded.
    pub fn picture(&mut self, between: f64, kit: &Kit<'_>) -> (&DrawList, Vec<SheetId>) {
        let left = self.day.seconds_left / 300.0;
        let view = self.day.camera.picture_to_place_out_of();
        let list = &mut self.list;
        list.begin(PictureNow {
            view,
            seconds: self.clock,
            light: lit_by_a_blast(light_of_the_day(left, 1), 0.0),
            daylight: left,
            lamps: street_lamps_strength(left, true),
            is_powered: true,
        });
        list.lie_under(&Overhangs::default());
        list.count_as(DrawKind::Scenery);
        let now = CityNow {
            map: &self.city.map,
            today: &self.day.today,
        };
        (kit.ground)(now, &*self.city.dressing, list);
        self.city
            .shades
            .on_the_ground(view)
            .draw(paint::Layer::Ground, 0.0, list);
        self.city
            .houses
            .draw(&*self.city.windows, kit.pictures, list);
        list.count_as(DrawKind::Player);
        kit.her_look
            .draw(&self.day.her.seen, between, kit.pictures, list);
        list.sort();
        let sheets = list.sheets(kit.pictures);
        (&self.list, sheets)
    }
    pub fn trace(&mut self) -> Vec<base::run_trace::TraceNote> {
        self.trace.take()
    }
}
fn _cell(_: Cell) {}
