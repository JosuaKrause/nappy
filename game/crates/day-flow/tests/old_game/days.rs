//! Short days of the old game walked again (`days.gd`). The test stands where the root will: it makes a `Day` for each
//! walk, asks it in the order of a step, carries a day's end out, and holds what comes back to what the old game did in
//! that step, to the bit. Her place and facing are the old game's.
//!
//! **The walk out of her door is led before her step, and the old one led it after**, so what the new game's lead orders
//! and turns in a step is what the old one did in the step before: the same place read, the same step of hers answering
//! it. The walk into a way out of the city stands before her in both games, since the old game built the escape's city,
//! and her with it, after that walk's node.
//!
//! A file is lines, a step's ending in its `S`: `A` a press or a screen's continue, her put down somewhere, a save to
//! pick up or the screen turned; `T` what was told; `D` a walk about to start; `W` her door and the way out of it; `P`
//! the shot's way; `H` the ground the shot keeps cars off; `L` what had landed on the baby; `C` the car that struck her;
//! `E` the events that stand (two names, whether it is over, the place and what it landed) and `X` the one that struck
//! her; `K` what the beat on a loss framed; `U` whether the window left (`leave`), Escape (`esc`) or a pause owed from
//! the morning (`owed`) opened the pause; `O` an order to her; `S` how the day stands as the step ends. Behind a frame's
//! steps: `V` the picture's length, her door and whether she is drawn over it; `F` the morning fade's cover.
//!
//! A file whose name begins with `invincible` or `daylight` was played with that flag.

use std::path::Path;
use std::rc::Rc;

use base::{BabyState, CityExit, CitySizes, Color, DayPhase, DayResult, Json, OrderedMap, Rect};
use base::{RunTrace, StreetLattice, Vec2, tuning};
use day_flow::{
    Day, DayRules, Ground, LossFraming, LossView, Moment, OpeningShot, RunFlow, SceneNews, Step,
    StepOut, TheLoss, finish_day, what_ended_the_day,
};
use facts::{CityMap, CityNow, RunState, Today, TutorialRoute, WalkPlace};
use ports::{
    Alert, BabyCue, CarId, CrowdId, EventNow, EventPhase, ExcitementSources, FakeCrowd, FakeEvents,
    FakeEventsDay, FakeSources, FrontOrder, HerNow, HerOrder, HerPicture, HerSeen, Landed,
    LaneBodyNow, Pause, Told,
};
use rows::day_spec::{DEFAULT_ESCAPE_BAG, Goal, Section};
use rows::{DaySpec, EventCatalogue};

use crate::{files, folder, numbers, walks};

/// The kinds of order the walks give; the crowd's and the events' orders to her are others'.
const OURS: [f64; 7] = [2.0, 3.0, 5.0, 9.0, 10.0, 14.0, 15.0];
const LEAD: f64 = 2.0;
const RELEASE: f64 = 3.0;
const RESET_AT: f64 = 5.0;
const FOCUS_THE_CAMERA: f64 = 9.0;
const GO_INTO_THE_DARK: f64 = 15.0;

/// An order to her as the answers write it: its kind and four numbers.
type Order = [u64; 5];

#[derive(Clone, Copy)]
struct Line<'a> {
    kind: &'a str,
    rest: &'a str,
}

impl<'a> Line<'a> {
    fn words(self) -> Vec<&'a str> {
        self.rest
            .split(' ')
            .filter(|word| !word.is_empty())
            .collect()
    }

    fn numbers(self) -> Vec<f64> {
        numbers(self.rest)
    }
}

/// A step of the old game: what was said in it, how it ended, and what was said after its frame.
struct OldStep<'a> {
    said: Vec<Line<'a>>,
    state: Vec<f64>,
    /// Empty for a step whose frame held a second one.
    frame: Vec<f64>,
    fade: Option<Vec<f64>>,
}

impl<'a> OldStep<'a> {
    fn of_kind(&self, kind: &'static str) -> impl Iterator<Item = Line<'a>> {
        self.said
            .iter()
            .copied()
            .filter(move |line| line.kind == kind)
    }
}

/// The numbers of a line in which a `.` stands for that of the line before.
fn changed(rest: &str, last: &mut Vec<f64>) -> Vec<f64> {
    let words: Vec<&str> = rest.split(' ').collect();
    last.resize(words.len(), 0.0);
    for (at, word) in words.iter().enumerate() {
        if *word != "." {
            last[at] = numbers(word)[0];
        }
    }
    last.clone()
}

fn steps(text: &str) -> Vec<OldStep<'_>> {
    let mut steps: Vec<OldStep<'_>> = Vec::new();
    let mut said = Vec::new();
    let (mut last_state, mut last_frame) = (Vec::new(), Vec::new());
    for line in text.lines() {
        let (kind, rest) = line.split_once(' ').unwrap_or((line, ""));
        match kind {
            "S" => steps.push(OldStep {
                said: std::mem::take(&mut said),
                state: changed(rest, &mut last_state),
                frame: Vec::new(),
                fade: None,
            }),
            "V" => {
                let step = steps.last_mut().expect("a step before its frame");
                step.frame = changed(rest, &mut last_frame);
                // What was said as the frame was drawn belongs to the frame's last step.
                step.said.append(&mut said);
            }
            "F" => steps.last_mut().expect("a frame").fade = Some(numbers(rest)),
            _ => said.push(Line { kind, rest }),
        }
    }
    steps
}

fn place(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn across(at: Vec2) -> [f64; 2] {
    [at.x(), at.y()]
}

fn yes(said: bool) -> f64 {
    f64::from(u8::from(said))
}

fn order(of: &[f64]) -> Order {
    let mut order = [0; 5];
    for (at, one) in of.iter().enumerate() {
        order[at] = one.to_bits();
    }
    order
}

/// The new game's order as the old one noted it; none where the old recorder notes no such order.
fn noted(said: HerOrder) -> Option<Order> {
    Some(match said {
        HerOrder::Lead(way, speed) => order(&[LEAD, way.x(), way.y(), speed]),
        HerOrder::Release => order(&[RELEASE]),
        HerOrder::ResetAt(at, look) => order(&[RESET_AT, at.x(), at.y(), look.x(), look.y()]),
        HerOrder::ComeFromBehind { .. } => return None,
        HerOrder::FocusCameraOn(at) => order(&[FOCUS_THE_CAMERA, at.x(), at.y()]),
        HerOrder::ReleaseCameraFocus => order(&[10.0]),
        HerOrder::MuteAlert(is_muted) => order(&[14.0, yes(is_muted)]),
        HerOrder::GoIntoTheDark(share) => order(&[GO_INTO_THE_DARK, share]),
        other => panic!("the walks give no {other:?}"),
    })
}

/// The old game's orders of one step that a walk gives. Two things of its start are the root's and are left out: she
/// is put down before her door, and on the days that walk the lesson walk a walk outside is begun there at once
/// (`StepOut::to`), which her door drops again, giving her back, before she has taken a step of it. Putting her down
/// also takes the dark off her, in the old game by an order of its own right behind.
fn old_orders(step: &OldStep<'_>) -> Vec<Order> {
    let mut all: Vec<Vec<f64>> = step.of_kind("O").map(Line::numbers).collect();
    let mut behind_a_reset = false;
    all.retain(|of| {
        let comes_with_it = behind_a_reset && of[0] == GO_INTO_THE_DARK;
        behind_a_reset = of[0] == RESET_AT;
        !comes_with_it && OURS.contains(&of[0])
    });
    let kind = |at: usize| all.get(at).map(|of| of[0]);
    let mut orders: Vec<Order> = Vec::new();
    let mut at = 0;
    while at < all.len() {
        // She is put down by the start, and by nothing else unless her view is fixed there (her door) or she is let
        // go (a press that ends the walk out of her door).
        let by_the_start =
            kind(at) == Some(RESET_AT) && !matches!(kind(at + 1), Some(FOCUS_THE_CAMERA | RELEASE));
        // The walk outside that the start began is dropped by her door, which gives her back first.
        let drops_that_walk = kind(at) == Some(RELEASE)
            && kind(at + 1) == Some(RESET_AT)
            && kind(at + 2) == Some(FOCUS_THE_CAMERA);
        if by_the_start && kind(at + 1) == Some(LEAD) {
            at += 2;
            continue;
        }
        if !by_the_start && !drops_that_walk {
            orders.push(order(&all[at]));
        }
        at += 1;
    }
    orders.dedup();
    orders
}

struct City {
    lattice: StreetLattice,
    map: CityMap,
    today: Today,
    seed: i64,
}

fn city(seed: i64) -> City {
    let lattice = StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None);
    let file = files::text(&format!("city-{seed}.json"));
    let file = Json::parse(&file).unwrap_or_else(|why| panic!("{seed}: {why:?}"));
    let value = file.get("value").expect("a file holds a value");
    let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
    let today = Today::new(&map);
    City {
        lattice,
        map,
        today,
        seed,
    }
}

/// The lesson walk the old game laid on `day` of the city of `seed`.
fn walk_of(city: &City, day: i64) -> TutorialRoute {
    let file = files::text(&format!("routes-{}.json", city.seed));
    let line = file
        .lines()
        .nth(usize::from(day != 1))
        .expect("its two walks");
    TutorialRoute::laid(
        walks::walk(line).expect("a lesson day has its walk"),
        &city.map,
    )
}

/// Her picture as the old one answered: drawn over the doorway or not.
struct Covers(bool);

impl HerPicture for Covers {
    fn covers(&self, _: &HerSeen, _: f64, _: Rect) -> bool {
        self.0
    }
}

fn seen(at: Vec2, facing: Vec2) -> HerSeen {
    HerSeen {
        place_before: at,
        place: at,
        way: 0,
        facing,
        gait: 0.0,
        is_running: false,
        stride: 0.0,
        covered_last_step: 0.0,
        goes_in_a_cycle: Vec2::ZERO,
        rolled: 0.0,
        is_the_father: false,
        is_carrying: false,
        is_shown: true,
        cue: BabyCue::None,
        alert: Alert::None,
        alert_phase: 0.0,
        in_the_dark: 0.0,
        doorway: None,
    }
}

/// The door and the way out of it, from a `W` line: the doorway, where she comes to and the way she turns there.
struct Door {
    doorway: Rect,
    to: Vec2,
    facing: Vec2,
}

impl Door {
    fn of(line: Line<'_>) -> Self {
        let of = line.numbers();
        Self {
            doorway: Rect::new(of[0], of[1], of[2], of[3]),
            to: place(of[4], of[5]),
            facing: place(of[6], of[7]),
        }
    }

    fn walk(&self, orders: &mut Vec<HerOrder>) -> StepOut {
        StepOut::wait_behind(self.doorway, self.to, self.facing, orders)
    }
}

/// The number the old walk had for a place of a lesson walk.
fn number_of(place: WalkPlace) -> i64 {
    match place {
        WalkPlace::None => 0,
        WalkPlace::RememberedParkJunction => 1,
        WalkPlace::RememberedPark => 2,
        WalkPlace::DeadEnd => 3,
        WalkPlace::Park => 4,
    }
}

/// What the part told, as the old game's line of it; none for what another part is told by.
fn told_line(told: &Told) -> Option<String> {
    Some(match told {
        Told::RoadEntered => "road_entered".to_owned(),
        Told::CalmGroundEntered => "calm_ground_entered".to_owned(),
        Told::TutorialPlaceEntered(place) => {
            format!("tutorial_place_entered {}", number_of(*place))
        }
        Told::BriefOpened => "brief_opened".to_owned(),
        Told::DayEnded {
            day,
            result,
            cause,
            elapsed,
        } => {
            let bytes = elapsed.to_bits().to_le_bytes();
            let hex: String = bytes.iter().map(|one| format!("{one:02x}")).collect();
            format!("day_ended {day} {} cause={cause} {hex}", *result as i64)
        }
        _ => return None,
    })
}

/// What the old game told that turns a day, as the part hears it.
fn heard(line: Line<'_>) -> Option<Told> {
    let words = line.words();
    Some(match words[0] {
        "return_phase_started" => Told::ReturnBegan,
        "baby_state_changed" => Told::BabyStateChanged(match words[1] {
            "0" => BabyState::Awake,
            "1" => BabyState::Asleep,
            _ => BabyState::Crying,
        }),
        "hard_fail_triggered" => Told::HardFail(words[1].to_owned()),
        _ => return None,
    })
}

/// The walk under way, and whether it is told of the lesson walk.
struct Walk {
    day: Day,
    routed: bool,
}

/// What the day is told of the ground of `walk`.
fn ground<'a>(
    spec: &DaySpec,
    routed: bool,
    city: Option<&'a City>,
    route: Option<&'a TutorialRoute>,
) -> Ground<'a> {
    let is_home_goal = spec.goal_kind() == Goal::Home;
    Ground {
        home: city.filter(|_| is_home_goal).map(|city| CityNow {
            map: &city.map,
            today: &city.today,
        }),
        route: route.filter(|_| routed),
    }
}

/// An event of an `E` line.
struct Stood {
    name: String,
    name_at_a_loss: String,
    is_gone: bool,
    at: Vec2,
    lately: f64,
}

fn stood(line: Line<'_>) -> Vec<Stood> {
    line.words()
        .chunks(4)
        .map(|one| {
            let of = numbers(one[3]);
            Stood {
                name: one[0].to_owned(),
                name_at_a_loss: one[1].to_owned(),
                is_gone: one[2] == "1",
                at: place(of[0], of[1]),
                lately: of[2],
            }
        })
        .collect()
}

/// The test's root: the run and its screens, and the walk it has under way.
struct Root {
    name: String,
    flow: RunFlow,
    run: RunState,
    city: Option<City>,
    route: Option<TutorialRoute>,
    walk: Option<Walk>,
    door: Option<Door>,
    is_door_open: bool,
    place: Vec2,
    facing: Vec2,
    /// The orders of the step under way, and of the one before.
    orders: Vec<HerOrder>,
    before: Vec<HerOrder>,
    told: Vec<Told>,
    news: Vec<SceneNews>,
    fronts: Vec<FrontOrder>,
    /// The ground the shot kept cars off, over the whole file.
    held: Vec<Order>,
    landed: Vec<(String, f64)>,
    struck: Option<Vec2>,
    /// The events that stood as the day was lost, from the `E` line, and the one that struck her.
    stood: Vec<Stood>,
    striker: Option<usize>,
    /// The run is picked up from a save, behind its brief.
    is_resumed: bool,
    /// The step under way, and those in which a pause owed from the morning opened.
    at: usize,
    owed: Vec<usize>,
    /// The day ended in this step at a way out of the city.
    takes_a_way_out: bool,
    /// The old step whose running is held only after the next one's lead.
    late: Option<usize>,
}

impl Root {
    fn new(name: &str) -> Self {
        Self {
            name: name.to_owned(),
            flow: RunFlow::new(false),
            run: RunState::new(),
            city: None,
            route: None,
            walk: None,
            door: None,
            is_door_open: false,
            place: Vec2::ZERO,
            facing: Vec2::DOWN,
            orders: Vec::new(),
            before: Vec::new(),
            told: Vec::new(),
            news: Vec::new(),
            fronts: Vec::new(),
            held: Vec::new(),
            landed: Vec::new(),
            struck: None,
            stood: Vec::new(),
            striker: None,
            is_resumed: false,
            at: 0,
            owed: Vec::new(),
            takes_a_way_out: false,
            late: None,
        }
    }

    fn her(&self) -> HerNow {
        HerNow::standing(self.place, self.facing)
    }

    fn day(&mut self) -> &mut Day {
        &mut self.walk.as_mut().expect("a walk under way").day
    }

    /// A walk about to start, from its `D` line.
    fn start(&mut self, line: Line<'_>) {
        let words = line.words();
        let of = numbers(words[0]);
        let [
            number,
            section,
            length,
            run_day,
            nerves,
            seed,
            x,
            y,
            routed,
            road_px,
            row_px,
        ] = of[..]
        else {
            panic!("a walk's line");
        };
        let mut spec = if section == 0.0 {
            DaySpec::for_day(number as i64, length)
        } else {
            DaySpec::for_section(section as i64, length, "", DEFAULT_ESCAPE_BAG)
        };
        let mut exits = OrderedMap::new();
        if words[1] != "-" {
            for one in numbers(words[1]).chunks(3) {
                let exit = if one[0] == 0.0 {
                    CityExit::Tunnel
                } else {
                    CityExit::Bridge
                };
                exits.insert(exit, place(one[1], one[2]));
            }
        }
        spec.use_exits(&exits, road_px, row_px);
        if self.walk.is_none() {
            self.run.start_run(seed as i64);
            self.run.header_mut().set_day(run_day as i64);
        }
        assert_eq!(
            (self.run.header().day(), self.run.header().nerves()),
            (run_day as i64, nerves as i64),
            "{}: the run at a walk's start",
            self.name
        );
        if spec.photographs_the_dawn() {
            self.run.begin_day(&mut RunTrace::new());
        }
        if self
            .city
            .as_ref()
            .is_none_or(|city| city.seed != seed as i64)
        {
            self.city = Some(city(seed as i64));
        }
        let routed = routed != 0.0;
        if routed {
            let city = self.city.as_ref().expect("made above");
            self.route = Some(walk_of(city, number as i64));
        }
        self.place = place(x, y);
        let rules = DayRules {
            is_invincible: self.name.starts_with("invincible"),
            daylight: if self.name.starts_with("daylight") {
                0.3
            } else {
                1.0
            },
        };
        let under = ground(&spec, routed, self.city.as_ref(), self.route.as_ref());
        let day = Day::new(spec.clone(), rules, self.place, under);
        self.walk = Some(Walk { day, routed });
    }

    /// The boot's screen: the title, or a section's brief.
    fn boot(&mut self) {
        if self.day().spec().section_kind() == Section::None {
            self.flow.open_title();
        } else {
            self.flow.open_brief(&mut self.told);
        }
    }

    /// A morning at her door with no shot: it opens at once.
    fn open_the_door(&mut self) {
        let walk = self.door.as_ref().expect("a door").walk(&mut self.orders);
        let walking = self.walk.as_mut().expect("a morning");
        walking.day.open_the_door(walk, &mut self.fronts);
    }

    /// What the day asked in this step.
    fn take_the_news(&mut self) {
        for news in std::mem::take(&mut self.news) {
            match news {
                SceneNews::DayBegins => {
                    self.flow.engage();
                    if self.day().take_the_owed_pause() {
                        self.owed.push(self.at);
                    }
                }
                SceneNews::HoldCarsOn(held) => self.held.push(order(&[
                    held.area.position.x(),
                    held.area.position.y(),
                    held.area.size.x(),
                    held.area.size.y(),
                    held.drive,
                ])),
                SceneNews::LetCarsIn
                | SceneNews::ShotCutToHerDoor
                | SceneNews::ShotOver
                | SceneNews::LossShown
                | SceneNews::WalkedIn => {}
            }
        }
        for front in std::mem::take(&mut self.fronts) {
            if let FrontOrder::HomeDoor { is_open } = front {
                self.is_door_open = is_open;
            }
        }
    }

    fn tick(&mut self, delta: f64) {
        let Some(walk) = &mut self.walk else { return };
        let spec = walk.day.spec().clone();
        let under = ground(&spec, walk.routed, self.city.as_ref(), self.route.as_ref());
        walk.day.tick(delta, self.place, under, &mut self.told);
    }

    /// The part of a step in which a scene leads her.
    fn lead(&mut self, delta: f64, here: &str) {
        let her = self.her();
        let Some(walk) = &mut self.walk else { return };
        let spec = walk.day.spec().clone();
        let under = ground(&spec, walk.routed, self.city.as_ref(), self.route.as_ref());
        let is_walking_in = matches!(walk.day.moment(), Moment::WalkingIn(_));
        let orders = if is_walking_in {
            &mut self.orders
        } else {
            &mut self.before
        };
        let stand_at = walk
            .day
            .lead(delta, &her, under, orders, &mut self.told, &mut self.news);
        if let Some(height) = stand_at {
            assert_eq!(height, her.place.y(), "{here}: the height she is set on");
        }
        self.take_the_news();
    }

    fn hear(&mut self, told: &Told) {
        let Some(walk) = &mut self.walk else { return };
        let spec = walk.day.spec().clone();
        let under = ground(&spec, walk.routed, self.city.as_ref(), self.route.as_ref());
        let mut trace = RunTrace::new();
        walk.day
            .hear(told, self.place, under, &mut self.run, &mut trace);
    }

    /// A day that has just ended, if it has: settled, the screens told, and the beat or the walk out begun. `framed` is
    /// the beat's line, where the old game held one.
    fn settle(&mut self, framed: Option<Line<'_>>) {
        let Some(walk) = &self.walk else { return };
        let Some(over) = walk.day.end_to_settle().cloned() else {
            return;
        };
        let spec = walk.day.spec().clone();
        let mut events = FakeEvents::default();
        let rows = EventCatalogue::new(
            &EventCatalogue::shipped_charger_timing(),
            &Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None)),
        );
        let mut from_herself = 0.0;
        let mut ids = Vec::new();
        for one in &self.stood {
            let mut now = EventNow::standing(&rows.all()[0], one.at);
            now.logged_name.clone_from(&one.name);
            if one.is_gone {
                now.phase = EventPhase::Gone;
            }
            let id = events.stand(now);
            ids.push(id);
            let landed = Landed {
                lately: one.lately,
                ever: one.lately,
            };
            events.landed.push((id, landed));
        }
        for (name, points) in &self.landed {
            if name == "self" {
                from_herself = *points;
                continue;
            }
            // Where the events that stand are told, they are all of them.
            if !self.stood.is_empty() {
                continue;
            }
            let mut now = EventNow::standing(&rows.all()[0], Vec2::ZERO);
            now.logged_name.clone_from(name);
            let id = events.stand(now);
            let landed = Landed {
                lately: *points,
                ever: *points,
            };
            events.landed.push((id, landed));
        }
        let mut crowd = FakeCrowd::default();
        if let Some(at) = self.struck {
            let car = CrowdId::Car(CarId(7));
            crowd.struck = Some(CarId(7));
            crowd
                .bodies
                .push(LaneBodyNow::standing(car, at, Vec2::DOWN));
        }
        let sources = FakeSources(Vec::new());
        let loss = TheLoss {
            struck: self
                .striker
                .map(|at| (ids[at], self.stood[at].name_at_a_loss.as_str())),
            events: Some(&events),
            crowd: Some((&crowd, &sources as &dyn ExcitementSources)),
            from_herself,
        };
        let (cause, behind) = what_ended_the_day(&over, &loss);
        let day = &mut self.walk.as_mut().expect("the walk that ended").day;
        let end = finish_day(
            day,
            (&cause, behind),
            self.place,
            self.flow.escape_follows(),
            &mut self.run,
            &mut FakeEventsDay::default(),
            &mut Vec::new(),
            &mut self.told,
            &mut RunTrace::new(),
        )
        .expect("a day that is over");
        match spec.section_kind() {
            Section::None => self.flow.day_ended(&end),
            _ if over.result != DayResult::Won => {
                let goes_on = self.run.finish_day(
                    over.result,
                    Some(&spec),
                    &mut Vec::new(),
                    &mut RunTrace::new(),
                );
                assert_eq!(self.flow.section_lost(!goes_on), Step::ShowOutcome);
            }
            _ if spec.a_win_leads_into() == Section::None => self.flow.escape_won(),
            _ => {}
        }
        if let Some(framed) = framed {
            let of = framed.numbers();
            let [
                from_x,
                from_y,
                zoom,
                turned,
                width,
                height,
                x,
                y,
                cause_x,
                cause_y,
                words_end,
            ] = of[..]
            else {
                panic!("a beat's line");
            };
            let cause_at = place(cause_x, cause_y);
            let her = place(x, y);
            let shown = (words_end == 0.0).then_some(cause_at);
            assert_eq!(
                behind.map(|behind| across(behind.at)),
                shown.map(across),
                "{}: what stands behind the loss ({cause})",
                self.name
            );
            let framing = LossFraming {
                drawn: LossView {
                    center: place(from_x, from_y),
                    zoom,
                },
                turned,
                view_size: place(width, height),
                her,
                cause: shown,
                words_end,
            };
            let source = behind.map(|behind| behind.source);
            let walk = self.walk.as_mut().expect("the walk that ended");
            walk.day.hold_the_loss(framing, source, &mut self.orders);
        }
        self.takes_a_way_out = over.exit.is_some();
    }

    /// A day won at a way out of the city has her walked on into it, from the step it ended in on.
    fn walk_out(&mut self) {
        if std::mem::take(&mut self.takes_a_way_out) {
            let her = self.her();
            let walk = self.walk.as_mut().expect("the walk that ended");
            walk.day.walk_into_the_way_out(&her, &mut self.orders);
        }
    }

    /// The press and the screens' continues that stand at a step's start. Answers whether a walk was started here.
    fn press_or_continue(
        &mut self,
        step: &OldStep<'_>,
        door: Option<Door>,
        shot: Option<Line<'_>>,
    ) -> bool {
        let Some(words) = start_action(step) else {
            return false;
        };
        let mut started = false;
        match words[0] {
            "title" => {
                if self.is_resumed {
                    self.flow.open_brief(&mut self.told);
                } else if self.day().spec().opens_on_a_shot() {
                    self.day().fade_from_the_title();
                } else {
                    self.door = door;
                    self.open_the_door();
                }
            }
            "press" => {
                let her = self.her();
                let walk = self.walk.as_mut().expect("a morning");
                walk.day
                    .press(&her, &mut self.orders, &mut self.fronts, &mut self.news);
            }
            _ => {
                let raised_in: u32 = words[1].parse().expect("a mode's number");
                let next_walk = step.of_kind("D").next();
                match self.flow.continued(raised_in) {
                    Step::NextDay => {
                        self.start(next_walk.expect("the next walk"));
                        self.door = door;
                        self.open_the_door();
                        started = true;
                    }
                    Step::RetrySection => {
                        self.start(next_walk.expect("the section again"));
                        self.flow.open_brief(&mut self.told);
                        started = true;
                    }
                    // A resumed day is begun behind its brief as a title's press begins a fresh one.
                    Step::Engage if self.day().spec().section_kind() == Section::None => {
                        self.door = door;
                        if self.day().spec().opens_on_a_shot() {
                            let shot = shot.expect("the shot after the brief").numbers();
                            self.open_with_a_shot(&shot);
                        } else {
                            self.open_the_door();
                        }
                    }
                    Step::Engage => {
                        let walk = self.walk.as_mut().expect("a brief's walk");
                        walk.day.engage(&mut self.news);
                    }
                    // The ending's screen alone comes up.
                    Step::ShowEnding => {}
                    other => panic!("{}: a continue to {other:?}", self.name),
                }
            }
        }
        self.take_the_news();
        started
    }

    /// Day 1's morning from the old game's line of the shot: the walk waits at the door and the view starts back.
    fn open_with_a_shot(&mut self, shot: &[f64]) {
        let route = self.route.as_ref().expect("day 1's walk");
        let lattice = &self.city.as_ref().expect("a city").lattice;
        let line = OpeningShot::line_for(route, lattice);
        let old_line: Vec<[f64; 2]> = shot[6..].chunks(2).map(|at| [at[0], at[1]]).collect();
        let ours: Vec<[f64; 2]> = line.iter().copied().map(across).collect();
        assert_eq!(ours, old_line, "{}: the shot's way", self.name);
        let walk = self.door.as_ref().expect("a door behind the shot");
        let walk = walk.walk(&mut self.orders);
        let her = self.her();
        let picture = Rect::new(shot[2], shot[3], shot[4], shot[5]);
        let her_view = place(shot[0], shot[1]);
        let day = &mut self.walk.as_mut().expect("a morning").day;
        day.open_with_a_shot(walk, &line, her_view, picture, &her, &mut self.news);
    }

    /// The window left, Escape and a turned screen of a step: the pause opens where the old game opened it.
    fn pause_and_turn(&mut self, step: &OldStep<'_>, here: &str) {
        for line in step.of_kind("U") {
            let words = line.words();
            let opens = match words[0] {
                "leave" => self.day().focus_lost(),
                "esc" => {
                    let day = &self.walk.as_ref().expect("a walk").day;
                    self.flow.takes_a_pause(day)
                }
                _ => continue,
            };
            assert_eq!(opens, words[1] == "1", "{here}: the pause at {}", words[0]);
        }
        for line in step.of_kind("A") {
            match line.words()[0] {
                "turn" => self.day().screen_turned(0.0, place(720.0, 1280.0)),
                "turn_back" => self.day().screen_turned(0.0, place(1280.0, 720.0)),
                "resume" => self.is_resumed = true,
                _ => {}
            }
        }
    }

    /// What happens in a step after her own: what was told of the baby and of what hit her, the building's way out,
    /// and the walk that follows a section won.
    fn after_her_step(&mut self, step: &OldStep<'_>, framed: Option<Line<'_>>) {
        for &line in &step.said {
            match line.kind {
                "T" => {
                    if let Some(told) = heard(line) {
                        self.hear(&told);
                        self.settle(framed);
                    }
                }
                "A" if line.words()[0] == "reach" => {
                    if let Some(walk) = &mut self.walk {
                        walk.day.reach_the_exit();
                    }
                    self.settle(framed);
                }
                "A" if line.words()[0] == "tasks" => {
                    let resistance = self.run.resistance_mut();
                    for step in 0..tuning::RESISTANCE_GOAL {
                        resistance.complete(step, true);
                    }
                    resistance.record_the_sabotage();
                }
                "D" => {
                    self.start(line);
                    self.flow.open_brief(&mut self.told);
                }
                _ => {}
            }
        }
    }

    /// The frame's part of a step: her door watches her picture, and the morning fade goes on. `shot` is the old
    /// game's line of the shot that stands behind the black, and `door` the walk that waits there.
    fn draw_the_picture(
        &mut self,
        step: &OldStep<'_>,
        shot: Option<Line<'_>>,
        door: Option<Door>,
        here: &str,
    ) {
        let [picture, is_open, covers] = step.frame[..] else {
            return;
        };
        let her_seen = seen(self.place, self.facing);
        let doorway = self.door.as_ref().map(|door| door.doorway);
        if let (Some(walk), Some(doorway)) = (&mut self.walk, doorway) {
            walk.day.watch_the_door(
                &her_seen,
                1.0,
                &Covers(covers != 0.0),
                doorway,
                &mut self.fronts,
            );
        }
        self.take_the_news();
        assert_eq!(yes(self.is_door_open), is_open, "{here}: her door");
        if self.day().advance_the_fade(picture) {
            let shot = shot.expect("the shot behind the black").numbers();
            self.door = door;
            self.open_with_a_shot(&shot);
            self.take_the_news();
        }
        let cover = self.day().fade().map(|fade| {
            let Color { r, g, b, a } = fade.0.cover();
            [r, g, b, a].map(f64::from)
        });
        let old_cover = step.fade.as_ref().map(|of| [of[0], of[1], of[2], of[3]]);
        assert_eq!(cover, old_cover, "{here}: the morning fade");
    }

    /// The screen, whether the game runs, the day's phase and the opening shot, as the old game had them at the end of
    /// `step`.
    fn hold_how_it_runs(&self, step: &OldStep<'_>, here: &str) {
        let [
            _,
            mode,
            paused,
            running,
            phase,
            _,
            _,
            _,
            _,
            _,
            shot,
            looks_x,
            looks_y,
            ..,
        ] = step.state[..]
        else {
            panic!("a step's line");
        };
        assert_eq!(
            f64::from(self.flow.mode().number()),
            mode,
            "{here}: the screen"
        );
        let today = &self.walk.as_ref().expect("a walk").day;
        let ours_phase = match today.phase() {
            DayPhase::Walking => 0.0,
            DayPhase::Returning => 1.0,
            DayPhase::Over => 2.0,
        };
        assert_eq!(
            [
                yes(today.pause() != Pause::No),
                yes(today.is_running()),
                ours_phase
            ],
            [paused, running, phase],
            "{here}: paused, running and the phase"
        );
        assert_eq!(
            today.shot().map(|shot| across(shot.looks_at())),
            (shot != 0.0).then_some([looks_x, looks_y]),
            "{here}: where the shot looks"
        );
    }

    /// Whether the old game had her by the end of `step` and the new one has her still in her morning: the walk out of
    /// her door hands her over in the next step's lead, and is held to it there.
    fn is_not_yet_hers(&self, step: &OldStep<'_>) -> bool {
        let is_running_there = step.state[2] == 0.0;
        is_running_there
            && matches!(
                self.walk.as_ref().map(|walk| walk.day.moment()),
                Some(Moment::Morning(_))
            )
    }

    /// How the day stands at a step's end, against the old game's `S` line.
    fn hold_to(&mut self, step: &OldStep<'_>, here: &str) {
        let [
            _,
            _,
            _,
            _,
            _,
            left,
            _,
            _,
            _,
            _,
            _,
            _,
            _,
            _,
            loss,
            frame_x,
            frame_y,
            zoom,
            walk_in,
            nerves,
            day,
        ] = step.state[..]
        else {
            panic!("a step's line");
        };
        let today = &self.walk.as_ref().expect("a walk").day;
        let seconds = today.clock().seconds_left();
        assert_eq!(
            seconds.to_bits(),
            left.to_bits(),
            "{here}: the clock, {seconds} and not {left}"
        );
        assert_eq!(
            today.framed(1.0).map(|view| (
                across(view.center),
                view.zoom,
                today.loss_hold().is_some()
            )),
            (loss != 0.0).then_some(([frame_x, frame_y], zoom, loss == 1.0)),
            "{here}: the beat's view"
        );
        assert_eq!(
            yes(matches!(today.moment(), Moment::WalkingIn(_))),
            walk_in,
            "{here}: the walk into the way out"
        );
        assert_eq!(
            (self.run.header().nerves(), self.run.header().day()),
            (nerves as i64, day as i64),
            "{here}: the run"
        );
        let ours: Vec<String> = std::mem::take(&mut self.told)
            .iter()
            .filter_map(told_line)
            .collect();
        let old: Vec<&str> = step
            .of_kind("T")
            .filter(|line| heard(*line).is_none())
            .map(|line| line.rest)
            .collect();
        assert_eq!(ours, old, "{here}: what was told");
    }
}

/// To the last bit with the old machine's angles. Without them the way a car drives may be off by a hundred thousandth of
/// a px: it goes by the angle her turn at the door has left, whose last digit another library puts elsewhere.
fn is_the_same_ground(ours: &Order, old: &Order) -> bool {
    let ([area @ .., drive], [old_area @ .., old_drive]) = (ours, old);
    let apart = (f64::from_bits(*drive) - f64::from_bits(*old_drive)).abs();
    area == old_area && (drive == old_drive || !cfg!(feature = "old-game-angles") && apart < 1e-5)
}

/// The words of the press or the continue that stands at `step`'s start.
fn start_action<'a>(step: &OldStep<'a>) -> Option<Vec<&'a str>> {
    step.of_kind("A")
        .map(Line::words)
        .find(|words| matches!(words[0], "title" | "continue" | "press"))
}

/// The first line of `kind` from the step `at` on: what a later step of the old game shows that this one needs.
fn ahead<'a>(old: &[OldStep<'a>], at: usize, kind: &'static str) -> Option<Line<'a>> {
    old[at..].iter().find_map(|step| step.of_kind(kind).next())
}

/// One file walked: every step asked in the order of a step, and held to the old game's.
fn walk_again(name: &str, text: &str) -> usize {
    let old = steps(text);
    let mut root = Root::new(name);
    let mut old_held = Vec::new();
    let mut old_owed = Vec::new();
    for (at, step) in old.iter().enumerate() {
        let here = format!("{name}, step {}", at + 1);
        let [delta, _, _, _, _, _, x, y, face_x, face_y, ..] = step.state[..] else {
            panic!("a step's line");
        };
        for line in step.of_kind("L") {
            root.landed = line
                .words()
                .chunks(2)
                .map(|one| (one[0].to_owned(), numbers(one[1])[0]))
                .collect();
        }
        for line in step.of_kind("C") {
            let of = line.numbers();
            root.struck = Some(place(of[0], of[1]));
        }
        for line in step.of_kind("E") {
            root.stood = stood(line);
            root.striker = None;
        }
        for line in step.of_kind("X") {
            root.striker = line.words()[0].parse().ok();
        }
        if step
            .of_kind("U")
            .any(|line| line.words()[..] == ["owed", "1"])
        {
            old_owed.push(at);
        }
        root.at = at;
        old_held.extend(step.of_kind("H").map(|line| order(&line.numbers())));
        if let Some(line) = step.of_kind("W").next() {
            root.door = Some(Door::of(line));
        }
        let framed = step.of_kind("K").next();
        if at == 0 {
            root.start(step.of_kind("D").next().expect("the boot's walk"));
            root.boot();
        }
        let door = ahead(&old, at, "W").map(Door::of);
        // Asked before the step as the old game was, but where its walk out had handed her over already and this
        // one's lead has not yet: then behind that lead.
        let asks_behind_the_lead = root.late.is_some();
        if !asks_behind_the_lead {
            root.pause_and_turn(step, &here);
        }
        let started = at > 0 && root.press_or_continue(step, door, ahead(&old, at, "P"));
        // A walk begun by a continue has its own lines, which are not the new day's to hear.
        let mut heard_in_step = OldStep {
            said: step.said.clone(),
            state: step.state.clone(),
            frame: step.frame.clone(),
            fade: step.fade.clone(),
        };
        if at == 0 || started {
            heard_in_step
                .said
                .retain(|line| line.kind != "D" && (line.kind != "T" || heard(*line).is_none()));
        }

        // The day's tick, over where she stood after the step before.
        root.tick(delta);
        root.settle(framed);
        // The walks that lead her, over the same place.
        root.lead(delta, &here);
        if asks_behind_the_lead {
            root.pause_and_turn(step, &here);
        }
        root.walk_out();
        if at > 0 {
            let mut ours: Vec<Order> = std::mem::take(&mut root.before)
                .into_iter()
                .filter_map(noted)
                .collect();
            ours.dedup();
            let mut orders = old_orders(&old[at - 1]);
            // The old game had led her for this step already as a press at her door dropped the walk, unwalked.
            if start_action(step).is_some_and(|words| words[0] == "press")
                && matches!(root.day().moment(), Moment::Walking(_))
                && orders.last().is_some_and(|of| of[0] == LEAD.to_bits())
            {
                orders.pop();
            }
            assert_eq!(ours, orders, "{here}: the orders of the step before");
        }
        if let Some(step_before) = root.late.take() {
            root.hold_how_it_runs(&old[step_before], &here);
        }
        root.before.clear();

        root.place = place(x, y);
        root.facing = place(face_x, face_y);
        root.after_her_step(&heard_in_step, framed);
        let her = root.her();
        // A day that ended in this step is held from it on, and its time counts from the next.
        if framed.is_none()
            && let Some(walk) = &mut root.walk
        {
            walk.day.scenes(
                delta,
                &her,
                &mut root.orders,
                &mut root.fronts,
                &mut root.news,
            );
        }
        root.take_the_news();
        if root.is_not_yet_hers(step) {
            assert!(root.late.is_none(), "{here}: two steps late");
            root.late = Some(at);
            // In the step the old game had handed her over in, its shot asked for no ground any more.
            if root.day().shot().is_some() {
                root.held.pop();
            }
        } else {
            root.hold_how_it_runs(step, &here);
        }
        root.hold_to(step, &here);
        root.draw_the_picture(
            step,
            ahead(&old, at, "P"),
            ahead(&old, at, "W").map(Door::of),
            &here,
        );
        // What this step ordered waits for the next, whose lead may add to it.
        root.before = std::mem::take(&mut root.orders);
    }
    // Her walk out hands her over one step later here, and a pause owed from the morning opens with it.
    assert_eq!(
        root.owed.len(),
        old_owed.len(),
        "{name}: the pauses owed from the morning"
    );
    for (ours, old) in root.owed.iter().zip(&old_owed) {
        assert!(
            *ours == *old || *ours == *old + 1,
            "{name}: the owed pause at step {ours}, {old}"
        );
    }
    // The old game's recorder hears the ground from the step after the shot began: two asks late.
    if !old_held.is_empty() {
        let ours = &root.held[2..];
        for (at, (ours, old)) in ours.iter().zip(&old_held).enumerate() {
            assert!(
                is_the_same_ground(ours, old),
                "{name}, ask {at}: the ground the shot keeps cars off, {:?} and not {:?}",
                ours.map(f64::from_bits),
                old.map(f64::from_bits)
            );
        }
        assert_eq!(
            ours.len(),
            old_held.len(),
            "{name}: the asks for that ground"
        );
    }
    old.len()
}

#[test]
fn short_days_go_as_the_old_games_do() {
    let mut names: Vec<String> = std::fs::read_dir(folder())
        .expect("the answers")
        .map(|entry| {
            let name = entry.expect("a file").file_name();
            name.into_string().expect("a name")
        })
        .filter(|name| Path::new(name).extension().is_some_and(|end| end == "days"))
        .collect();
    names.sort();
    assert!(!names.is_empty(), "no days");
    let mut walked = 0;
    for name in &names {
        walked += walk_again(name, &crate::answers(name));
    }
    println!("{walked} steps of {} files", names.len());
}
