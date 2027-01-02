//! The crowd with her in it beside the old game's own answers, to the bit and step by step: where she walked is given,
//! and what is held is what the crowd told her and said had happened, every body, the booms and the huts' lines, and
//! what she gets from each body. What asked the old game is `game/recordings/crowd/her.gd`.
//!
//! All of it is one hash that runs on from step to step and is written at each tenth; the lines themselves stand at the
//! steps at which something happened to her. A mismatch names the first written step that differs. To find the body, ask
//! the old game again with `HER_FULL` naming the steps up to it, which writes every line of them.

use super::{PICTURES, SMALL, all_bits, bits, city, from_bits, number, written};
use base::hash::hash_text;
use base::{
    Cell, CellRect, HerGround, OrderedMap, OrderedSet, Random, Rect, StreetId, Vec2, her_numbers,
    tuning,
};
use crowd::{Arcs, Curbs, DayOfTheCrowd, Huts, Keeper, Kit};
use facts::{
    CityMap, CityNow, DrivenWay, GateId, GateState, Gates, LaidLessonWalk, LaneRun, MoveId,
    MoveProposal, Mover, Moves, Today, TrafficSignals, TutorialRoute, WorldMap,
};
use ports::{
    Alert, AlertSource, AroundTheCrowd, BerthAsk, Brakes, CameraWay, CarsMakeWay, Crowd, CrowdId,
    CrowdView, ExcitementSources, HeldGround, HerCrossing, HerNow, HerOnTheStreet, HerOrder,
    HutLines, LanePlaces, PanOverTheCity, PannedCar, PastHer, PastHerAnswer, PathAsk, SourceId,
    Told, Walked, WayFinder,
};
use rows::tutorial_lessons::Lesson;
use rows::{EventCatalogue, PictureSizes};
use std::cell::RefCell;
use std::path::PathBuf;
use std::rc::Rc;

/// Within how far of her a body is asked what she gets of it, as `her.gd` asks.
const REACH: f64 = 600.0;

#[derive(Default)]
struct Case {
    seed: i64,
    day: i64,
    kind: String,
    draws_from: i64,
    steps: usize,
    start: Vec2,
    route: Option<Vec<i32>>,
    huts: Vec<Vec2>,
    gates: Vec<(Vec2, bool)>,
    shot: Option<Shot>,
    walked: Vec<Step>,
}

/// An opening shot: where its camera sets out, the two streams it draws from, and the cars of its way with how many
/// numbers of the second stream they took.
#[derive(Clone)]
struct Shot {
    from: Vec2,
    walkers: i64,
    cars: i64,
    drawn: usize,
    timetable: Vec<PannedCar>,
}

/// The camera's straight way to her door, as `her.gd`'s `ShotWay`.
#[derive(Clone, Copy)]
struct ShotWay {
    from: Vec2,
    to: Vec2,
    elapsed: f64,
}

impl ShotWay {
    const SPEED: f64 = 300.0;
    fn picture_round(at: Vec2) -> Rect {
        Rect::at(
            at - tuning::VIEW_HALF_EXTENT,
            tuning::VIEW_HALF_EXTENT * 2.0,
        )
    }
    fn patch(&self) -> HeldGround {
        let to_go = (self.ends_at() - self.elapsed).max(0.0);
        HeldGround {
            area: Self::picture_round(self.to),
            drive: tuning::CAR_SPEED.y() * to_go + 100.0,
        }
    }
}

impl CameraWay for ShotWay {
    fn now(&self) -> f64 {
        self.elapsed
    }
    fn point_at(&self, moment: f64) -> Vec2 {
        self.from.lerp(self.to, (moment / self.ends_at()).min(1.0))
    }
    fn ends_at(&self) -> f64 {
        self.from.distance_to(self.to) / Self::SPEED
    }
    fn lets_a_car_drive(&self, _: Vec2, _: Vec2, _: f64, _: f64) -> bool {
        true
    }
    fn kept(&self) -> Box<dyn CameraWay> {
        Box::new(*self)
    }
}

/// The old game's own timetable of a shot's cars, which `figures` will lay out.
struct Timetable {
    way: ShotWay,
    drawn: usize,
    cars: std::vec::IntoIter<PannedCar>,
}

impl PanOverTheCity for Timetable {
    fn plan(
        &mut self,
        _: CityNow<'_>,
        _: &dyn CameraWay,
        _: &dyn LanePlaces,
        _: f64,
        draws: &mut Random,
    ) {
        for _ in 0..self.drawn {
            draws.randi();
        }
    }
    fn picture_at(&self, moment: f64) -> Rect {
        ShotWay::picture_round(self.way.point_at(moment))
    }
    fn is_unseen(&self, at: Vec2, moment: f64) -> bool {
        !self.picture_at(moment).grow(80.0).has_point(at)
    }
    fn next(&mut self, now: f64) -> Option<PannedCar> {
        while self.cars.as_slice().first()?.since <= now {
            let car = self.cars.next()?;
            if car.leaves > now {
                return Some(car);
            }
        }
        None
    }
}

/// A figure of an event as it stands from a step on: which, where, how wide, whether one goes round it, and for a long
/// one its half and the way it drives.
#[derive(Clone, Copy)]
struct Figure {
    number: usize,
    place: Vec2,
    radius: f64,
    is_walked_round: bool,
    half: Vec2,
    drives: Vec2,
}

/// What is done to the crowd between two steps.
#[derive(Clone, Copy, PartialEq)]
enum Between {
    /// The view is hers and she is there, before the step.
    Hers,
    /// The cars are let in again, before the step.
    LetIn,
}

/// What a car was told of her, as the old game's car holds it.
#[derive(Clone, Copy)]
struct CarTold {
    answer: PastHerAnswer,
    over: f64,
    /// How far off its line its turn ends, and where that is after the step, which ours is held to.
    off: f64,
    lands: Vec2,
}

/// A car before a step, with what it is told in that step.
struct CarThere {
    place: Vec2,
    /// Where the turn it is committed to would end by what it knew before the step: it asks from there how far over it is to
    /// end, and ends elsewhere once it is answered.
    lands: Option<Vec2>,
    told: CarTold,
}

/// The old game's answers about the way past her, which `finding-the-way` will give. A car is found by where it stands or
/// by where its turn ends, since a question names none: the keeper's cars are written down before each step.
#[derive(Default)]
struct Replayed {
    cars: RefCell<Vec<CarThere>>,
    /// What a car that is brought to the second crossing in this step holds of her: it has no place before the step.
    brought: std::cell::Cell<Option<CarTold>>,
}

impl Replayed {
    fn near(&self, at: Vec2) -> Option<CarTold> {
        let cars = self.cars.borrow();
        let near = cars.iter().min_by(|one, two| {
            let (one, two) = (one.place.distance_to(at), two.place.distance_to(at));
            one.total_cmp(&two)
        });
        near.filter(|car| car.place.distance_to(at) < 14.0)
            .map(|car| car.told)
            .or(self.brought.get())
    }
}

impl PastHer for Replayed {
    fn of(
        &self,
        way: &DrivenWay,
        _: Brakes,
        _: &HerOnTheStreet,
        _: &[HerCrossing],
    ) -> PastHerAnswer {
        let car = self.near(way.pieces()[0].place(0.0));
        let answer = car.map_or(PastHerAnswer::NOTHING, |car| car.answer);
        PastHerAnswer {
            may_set_off: true,
            ..answer
        }
    }
    fn may_set_off(&self, way: &DrivenWay, _: &HerOnTheStreet, _: f64) -> bool {
        let car = self.near(way.pieces()[0].place(0.0));
        car.is_none_or(|car| car.answer.may_set_off)
    }
    fn berth_beside(&self, asked: &BerthAsk) -> f64 {
        let cars = self.cars.borrow();
        if let Some(car) = cars.iter().find(|car| car.lands == Some(asked.at)) {
            // The old car keeps where its turn ends, which is this answer times the way of the curb.
            return -asked.lane.curb_side() * car.told.off;
        }
        self.near(asked.at).map_or(0.0, |car| car.over)
    }
}

/// Where the old game's ground stopped a walker whom she pushed, which `finding-the-way` will answer: every push it says
/// nothing of was taken whole.
#[derive(Default)]
struct Slides {
    now: RefCell<Vec<[Vec2; 3]>>,
}

const ONLY_A_STEP: &str = "the crowd asks the way-finder for a step and for nothing else";

impl WayFinder for Slides {
    fn step(&self, _: &dyn WorldMap, from: Vec2, by: Vec2, _: Mover) -> Vec2 {
        let slides = self.now.borrow();
        let slide = slides.iter().find(|slide| slide[..2] == [from, by]);
        from + slide.map_or(by, |slide| slide[2])
    }
    fn passable_at(&self, _: &dyn WorldMap, _: Vec2, _: Mover) -> bool {
        unreachable!("{ONLY_A_STEP}")
    }
    fn move_to(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover) -> Vec2 {
        unreachable!("{ONLY_A_STEP}")
    }
    fn walk(&self, _: &dyn WorldMap, _: Vec2, _: &[Vec2], _: f64, _: Mover) -> Walked {
        unreachable!("{ONLY_A_STEP}")
    }
    fn clear_line(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover, _: &[Cell]) -> bool {
        unreachable!("{ONLY_A_STEP}")
    }
    fn is_open_way(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover) -> bool {
        unreachable!("{ONLY_A_STEP}")
    }
    fn path(&self, _: &dyn WorldMap, _: &PathAsk) -> Vec<Vec2> {
        unreachable!("{ONLY_A_STEP}")
    }
    fn reaches(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover, _: f64, _: &[Cell]) -> bool {
        unreachable!("{ONLY_A_STEP}")
    }
    fn way_out(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: f64,
        _: Mover,
        _: CellRect,
    ) -> Vec<Vec2> {
        unreachable!("{ONLY_A_STEP}")
    }
    fn trim(&self, _: &dyn WorldMap, _: &[Vec2], _: Mover) -> Vec<Vec2> {
        unreachable!("{ONLY_A_STEP}")
    }
}

#[derive(Default)]
struct Step {
    /// The pushes the ground did not let a walker take whole: from where, by how much, and how much he took.
    slides: Vec<[Vec2; 3]>,
    place: Vec2,
    velocity: Vec2,
    facing: Vec2,
    before: Vec<Between>,
    is_cut_after: bool,
    /// The running hash, where it is written.
    sum: Option<i64>,
    figures: Vec<Figure>,
    orders: Vec<String>,
    told: Vec<String>,
    /// Bodies written whole, each with its place in the list.
    body_lines: Vec<(usize, String)>,
    given_lines: Vec<String>,
    /// What cars hold of her from this step on, by the car's number.
    answers: Vec<(u32, CarTold)>,
}

impl Step {
    /// The step that follows from the last one, but for the words that say otherwise.
    fn after(last: &Step, words: &[&str]) -> Self {
        let told = |sign: char| words.iter().find_map(|word| word.strip_prefix(sign));
        let velocity = told('v').map_or(last.velocity, long_place);
        let goes_on = if velocity == Vec2::ZERO {
            last.facing
        } else {
            velocity.normalized()
        };
        Self {
            place: told('p').map_or(last.place + velocity * (1.0 / 60.0), long_place),
            velocity,
            facing: told('f').map_or(goes_on, long_place),
            sum: told('h').map(number),
            ..Self::default()
        }
    }
}

fn long_place(word: &str) -> Vec2 {
    place(&word[..8], &word[8..])
}

fn place(x: &str, y: &str) -> Vec2 {
    Vec2::new(from_bits(x), from_bits(y))
}

fn cases(text: &str) -> Vec<Case> {
    let mut found: Vec<Case> = Vec::new();
    let mut before: Vec<Between> = Vec::new();
    let mut told_of_her: OrderedMap<u32, CarTold> = OrderedMap::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "case" {
            told_of_her.clear();
            found.push(Case {
                seed: number(words[1]),
                day: number(words[2]),
                kind: words[3].to_owned(),
                draws_from: number(words[4]),
                steps: number(words[5]),
                start: place(words[6], words[7]),
                ..Case::default()
            });
            continue;
        }
        let case = found.last_mut().expect("a case first");
        match words[0] {
            "route" => case.route = Some(words[1..].iter().map(|word| number(word)).collect()),
            "hut" => case.huts.push(place(words[1], words[2])),
            "gate" => case
                .gates
                .push((place(words[1], words[2]), words[3] == "1")),
            "shot" => {
                case.shot = Some(Shot {
                    from: place(words[1], words[2]),
                    walkers: number(words[3]),
                    cars: number(words[4]),
                    drawn: number(words[5]),
                    timetable: Vec::new(),
                });
            }
            "car" => {
                let of_it: [f64; 6] =
                    std::array::from_fn(|which| long_bits(&words[5][which * 16..][..16]));
                let [across, speed, along, since, enters, leaves] = of_it;
                let shot = case.shot.as_mut().expect("a shot before its cars");
                shot.timetable.push(PannedCar {
                    lane: LaneRun {
                        vertical: words[1] == "1",
                        corridor: number(words[2]),
                        offset: number(words[3]),
                        direction: number(words[4]),
                    },
                    across,
                    speed,
                    along,
                    since,
                    enters,
                    leaves,
                });
            }
            "hers" => before.push(Between::Hers),
            "let" => before.push(Between::LetIn),
            "s" => {
                let first = Step {
                    place: case.start,
                    facing: Vec2::RIGHT,
                    ..Step::default()
                };
                let mut step = Step::after(case.walked.last().unwrap_or(&first), &words[1..]);
                step.before = std::mem::take(&mut before);
                case.walked.push(step);
            }
            what => {
                let step = case.walked.last_mut().expect("a step first");
                let rest = line.get(2..).unwrap_or_default().to_owned();
                match what {
                    "cut" => step.is_cut_after = true,
                    "o" => step.orders.push(rest),
                    "n" => step.slides.push(std::array::from_fn(|which| {
                        long_place(&rest[which * 16..][..16])
                    })),
                    "t" => step.told.push(rest),
                    "b" => {
                        let (index, body) = rest.split_once(' ').expect("a body behind its place");
                        step.body_lines.push((number(index), body.to_owned()));
                    }
                    "x" => step.given_lines.push(rest),
                    "m" => step.figures.push(Figure {
                        number: number(words[1]),
                        place: long_place(words[2]),
                        radius: long_bits(words[3]),
                        is_walked_round: words[4] == "1",
                        half: long_place(words[5]),
                        drives: long_place(words[6]),
                    }),
                    "a" => {
                        let car = number(words[1]);
                        let mut told = told_of_her.get(&car).copied().unwrap_or(CarTold::NOTHING);
                        told.change(&words[2..]);
                        told_of_her.insert(car, told);
                        step.answers.push((car, told));
                    }
                    _ => panic!("a line of an unknown kind: {line}"),
                }
            }
        }
    }
    found
}

fn long_bits(word: &str) -> f64 {
    let bits = u64::from_str_radix(word, 16).expect("eight bytes in hex");
    f64::from_bits(bits.swap_bytes())
}

impl CarTold {
    const NOTHING: Self = Self {
        answer: PastHerAnswer::NOTHING,
        over: 0.0,
        off: 0.0,
        lands: Vec2::ZERO,
    };

    /// Takes over what a line says is another now.
    fn change(&mut self, words: &[&str]) {
        for word in words {
            let (what, now) = word.split_at(1);
            match what {
                "p" => self.answer.pace = long_bits(now),
                "r" => self.answer.room = long_bits(now),
                "f" => {
                    let flags: u8 = number(now);
                    self.answer.is_worked_out = flags & 1 != 0;
                    self.answer.holds_before_the_junction = flags & 2 != 0;
                    self.answer.may_set_off = flags & 4 != 0;
                }
                "o" => self.over = long_bits(now),
                "t" => self.off = long_bits(now),
                "l" => self.lands = long_place(now),
                _ => panic!("what of a car's answer is this: {word}"),
            }
        }
    }
}

/// The city's tutorial route as `her.gd` writes down what of it the car-free start reads: the doorstep's street, which
/// lesson street she crosses with cars about, each lesson street with her side of it, and the junctions.
fn route(words: &[i32], map: &CityMap) -> TutorialRoute {
    let street = |at: usize| StreetId {
        junction: Cell::new(words[at], words[at + 1]),
        runs_up: words[at + 2] == 1,
    };
    let many = usize::try_from(words[4]).expect("so many streets");
    let each = |which: usize| 5 + which * 4;
    let mut lessons = OrderedMap::new();
    lessons.insert(Lesson::CrossingWithCars, i64::from(words[3]));
    let laid = LaidLessonWalk {
        doorstep_street: street(0),
        junctions: (0..=many)
            .map(|which| {
                Cell::new(
                    words[each(many) + which * 2],
                    words[each(many) + which * 2 + 1],
                )
            })
            .collect(),
        lesson_streets: (0..many).map(|which| street(each(which))).collect(),
        lessons,
        sides: (0..many)
            .map(|which| i64::from(words[each(which) + 3]))
            .collect(),
        also_open: Vec::new(),
        left_open: Vec::new(),
        park_block: Cell::ZERO,
        park_rect: CellRect::default(),
        park_street: None,
        remembered_park: CellRect::default(),
        units: Vec::new(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: OrderedSet::new(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, map)
}

/// Her as `her.gd`'s `Her` is to the old crowd.
fn her_of(step: &Step) -> HerNow {
    let mut her = HerNow::standing(step.place, step.facing);
    her.velocity = step.velocity;
    let pram = step.place + step.facing * tuning::PLAYER_BODY_RADIUS;
    her.ground = HerGround::with_stroller(step.place, pram, her_numbers::PRAM_BODY_RADIUS);
    her
}

fn order_line(order: &HerOrder) -> String {
    match order {
        HerOrder::Shove(push) => format!("shove {}{}", bits(push.x()), bits(push.y())),
        HerOrder::Warn(Alert::Soon, hold, AlertSource::Crowd) => {
            format!("warn 1 {}", all_bits(*hold))
        }
        HerOrder::StandDown(AlertSource::Crowd) => "down".to_owned(),
        other => format!("{other:?}"),
    }
}

fn told_line(told: &Told) -> String {
    match told {
        Told::CrowdBumped(at, _) => format!("bumped {} {}", bits(at.x()), bits(at.y())),
        Told::CarNearMiss(at, _) => format!("nearmiss {} {}", bits(at.x()), bits(at.y())),
        Told::HardFail(why) => format!("hardfail {why}"),
        other => format!("{other:?}"),
    }
}

/// What she gets of every body near her, as `her.gd`'s `_write_step()` writes it.
fn given(keeper: &Keeper, world: CityNow<'_>, her: &HerNow, step: usize) -> Vec<String> {
    let gives = keeper.sources_at(&world, her.place);
    let mut lines = Vec::new();
    for (index, body) in keeper.bodies().iter().enumerate() {
        if body.place.distance_squared_to(her.place) > REACH * REACH {
            continue;
        }
        let source = SourceId::Crowd(body.id);
        if let Some((_, gives)) = gives.iter().find(|given| given.0 == source) {
            lines.push(format!("{index} g {}", all_bits(*gives)));
        }
        if step.is_multiple_of(10) {
            let impact = keeper.expected_impact(source, &world, her.place, None);
            if impact != 0.0 {
                lines.push(format!("{index} e {}", all_bits(impact)));
            }
            if keeper.will_be_lethal(source, &world, her) {
                lines.push(format!("{index} l"));
            }
        }
    }
    lines
}

/// The first line of two lists that differs, both shown.
fn apart(what: &str, old: &[String], new: &[String]) -> Option<String> {
    if old == new {
        return None;
    }
    let at = old.iter().zip(new).position(|(old, new)| old != new);
    let at = at.unwrap_or(old.len().min(new.len()));
    Some(format!(
        "{what}: {} lines, the old game {}; at {at}\n  old {:?}\n  new {:?}",
        new.len(),
        old.len(),
        old.get(at),
        new.get(at)
    ))
}

/// What a case came to meet, so that an asking that meets nothing is not taken for a proof.
#[derive(Debug, Default)]
struct Met {
    shoves: usize,
    bumps: usize,
    near_misses: usize,
    strikes: usize,
    warnings: usize,
    slides: usize,
    /// The most bodies beyond the day's that were there at once in a shot.
    over_the_day: usize,
    /// The most cars brought to the second crossing in one case.
    brought: u32,
}

/// The view that goes with her or with the shot's camera, as `walks.gd`'s `MovingView`.
fn view_at(at: Vec2) -> CrowdView {
    let shown = Vec2::new(640.0, 360.0);
    let shown = Rect::at(at - shown * 0.5, shown);
    let square = Vec2::new(640.0, 640.0);
    CrowdView {
        drawn: shown.grow(64.0),
        shown,
        square: Rect::at(at - square * 0.5, square),
    }
}

/// The figures of events where they are from this step on.
fn move_the_figures(figures: &[Figure], moves: &mut Moves, there: &mut OrderedMap<usize, MoveId>) {
    for figure in figures {
        let id = there.get(&figure.number).copied().unwrap_or_else(|| {
            let id = moves.proposed.join(MoveProposal::new(false), figure.place);
            there.insert(figure.number, id);
            id
        });
        let there = moves.proposed.the_move_mut(id).expect("it is listed");
        if figure.half == Vec2::ZERO {
            there.use_body_radius(figure.radius);
        } else {
            there.use_a_long_body(figure.half, figure.drives);
        }
        there.be_walked_round(figure.is_walked_round);
        there.place(figure.place);
    }
}

/// The first car whose turn ends in another place than the old game's, which its body shows only once it drives there.
fn ends_elsewhere(keeper: &Keeper, told_of_her: &OrderedMap<u32, CarTold>) -> Option<String> {
    keeper.bodies().iter().find_map(|body| {
        let CrowdId::Car(car) = body.id else {
            return None;
        };
        let old = told_of_her.get(&car.0)?.lands;
        let new = body.turn.map_or(Vec2::ZERO, |turn| turn.exit);
        (old != new).then(|| {
            format!(
                "car {}: its turn ends at {new:?}, the old game's at {old:?}",
                car.0
            )
        })
    })
}

/// The first difference of a case, `None` where it is the same to the last step.
fn asked(case: &Case, sizes: &PictureSizes, met: &mut Met) -> Option<String> {
    let (lattice, map) = city(case.seed);
    let today = Today::new(&map);
    let shared = Rc::new(lattice.clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &shared);
    let boom = rows.by_id("checkpoint_gate").expect("the gate's row");
    let kit = Kit::new(&map, sizes);
    let mut keeper = Keeper::new(
        &map,
        boom,
        Curbs::new(&map, kit.curb_grounds()),
        Box::new(kit.places_of_cars()),
    );
    let mut lights = TrafficSignals::new(&map);
    let mut gates = Gates::default();
    let mut moves = Moves::default();
    let mut huts = Huts::new(&lattice);
    let ways = Slides::default();
    let turns = Arcs::new(&lattice);
    let past_her = Replayed::default();
    let mut told_of_her: OrderedMap<u32, CarTold> = OrderedMap::new();
    let mut focus = case.start;
    let mut view = view_at(focus);
    let mut way = case.shot.as_ref().map(|shot| ShotWay {
        from: shot.from,
        to: case.start,
        elapsed: 0.0,
    });
    macro_rules! around {
        () => {
            AroundTheCrowd {
                city: CityNow {
                    map: &map,
                    today: &today,
                },
                lights: &mut lights,
                gates: &mut gates,
                moves: &mut moves,
                huts: &mut huts,
                ways: &ways,
                turns: &turns,
                past_her: &past_her,
                view: &view,
                focus: Some(&focus),
                shot: way.as_ref().map(|way| way as &dyn CameraWay),
                lands: None,
                makes: &kit,
            }
        };
    }
    if let Some(words) = &case.route {
        keeper.use_car_free_start(Some(&route(words, &map)), &map, true);
    }
    let day = DayOfTheCrowd {
        day: case.day,
        focus: Some(case.start),
        is_empty: false,
        is_city_view: false,
        walkers_uniformly: false,
        walkers_by: 1.0,
        cars_by: 1.0,
    };
    let mut draws = Random::new(case.draws_from);
    keeper.start_day(&mut around!(), None, &day, &mut draws);
    // The old script stands its huts and booms into a crowd that is made.
    let huts_there: Vec<(GateId, Vec2)> = case
        .huts
        .iter()
        .zip(0..)
        .map(|(at, number)| (GateId(number), *at))
        .collect();
    huts.open_for_the_day(&huts_there);
    let booms: Vec<GateId> = case
        .gates
        .iter()
        // The old crowd keeps only the booms that hold cars.
        .filter(|gate| gate.1)
        .map(|&(at, holds_cars)| gates.add(GateState::new(at, holds_cars)))
        .collect();
    let of_the_day = keeper.bodies().len();
    // All the day's cars are made as it starts, those held aside among them.
    let cars_at_start = u32::try_from(tuning::crowd_cars(tuning::act_for_day(case.day)))
        .expect("a day's cars are few");
    if let (Some(shot), Some(way)) = (&case.shot, way) {
        focus = way.from;
        view = view_at(focus);
        keeper.seat_walkers_for_the_shot(&mut around!(), Random::new(shot.walkers));
        let timetable = Timetable {
            way,
            drawn: shot.drawn,
            cars: shot.timetable.clone().into_iter(),
        };
        keeper.seat_cars_for_the_shot(
            &mut around!(),
            &way,
            Box::new(timetable),
            &kit.places_of_cars(),
            Random::new(shot.cars),
        );
        keeper.hold_new_cars(&mut around!(), Some(way.patch()));
    }
    let mut figures = OrderedMap::new();
    let mut sum = 0_i64;
    let (mut orders, mut told) = (Vec::new(), Vec::new());
    for (before, step) in case.walked.iter().enumerate() {
        let number_of = before + 1;
        let her = her_of(step);
        for between in &step.before {
            match between {
                Between::Hers => {
                    keeper.let_go_of_the_shot_cars(&mut around!());
                    keeper.hold_new_cars(&mut around!(), None);
                    keeper.let_go_of_the_shot_walkers(&mut around!());
                    way = None;
                }
                Between::LetIn => keeper.let_cars_in(),
            }
        }
        focus = her.place;
        if let Some(way) = &mut way {
            let is_cut = step.is_cut_after;
            way.elapsed = if is_cut {
                way.ends_at()
            } else {
                way.elapsed + 1.0 / 60.0
            };
            focus = way.point_at(way.elapsed);
        }
        view = view_at(focus);
        if let Some(way) = way {
            keeper.hold_new_cars(&mut around!(), Some(way.patch()));
        }
        move_the_figures(&step.figures, &mut moves, &mut figures);
        orders.clear();
        told.clear();
        for &(car, answer) in &step.answers {
            told_of_her.insert(car, answer);
        }
        ways.now.borrow_mut().clone_from(&step.slides);
        // A car brought by after the day's start takes the next number: what the old game first says of it is replayed
        // to whoever is in no place yet.
        let there: Vec<u32> = keeper
            .bodies()
            .iter()
            .filter_map(|body| match body.id {
                CrowdId::Car(car) => Some(car.0),
                CrowdId::Walker(_) => None,
            })
            .collect();
        let is_new = |car: &(u32, CarTold)| {
            case.route.is_some() && car.0 >= cars_at_start && !there.contains(&car.0)
        };
        past_her
            .brought
            .set(step.answers.iter().find(|car| is_new(car)).map(|car| car.1));
        if way.is_none() && case.route.is_some() {
            let numbers = there.iter().filter(|&&car| car >= cars_at_start);
            met.brought = met.brought.max(
                numbers
                    .map(|&car| car - cars_at_start + 1)
                    .max()
                    .unwrap_or(0),
            );
        }
        *past_her.cars.borrow_mut() = keeper
            .bodies()
            .iter()
            .filter_map(|body| match body.id {
                CrowdId::Car(car) => told_of_her.get(&car.0).map(|&told| CarThere {
                    place: body.place,
                    lands: body.turn.map(|turn| turn.exit),
                    told,
                }),
                CrowdId::Walker(_) => None,
            })
            .collect();
        keeper.step(
            &mut around!(),
            way.is_none().then_some(&her),
            1.0 / 60.0,
            &mut orders,
            &mut told,
        );
        let at = || {
            let (seed, day, kind) = (case.seed, case.day, &case.kind);
            format!("city {seed} day {day} {kind} step {number_of}")
        };
        if let Some(how) = ends_elsewhere(&keeper, &told_of_her) {
            return Some(format!("{}: {how}", at()));
        }
        let ours: Vec<String> = orders.iter().map(order_line).collect();
        // A strike's figure is for the run log, and the old game told it by no signal.
        let signals = told
            .iter()
            .filter(|told| !matches!(told, Told::CarStruck(_)));
        let happened: Vec<String> = signals.map(told_line).collect();
        if !step.told.is_empty() || !step.body_lines.is_empty() {
            let how = apart("what she is told", &step.orders, &ours)
                .or_else(|| apart("what happened", &step.told, &happened));
            if let Some(how) = how {
                return Some(format!("{}: {how}", at()));
            }
        }
        let of = |lines: &[String], kind: &str| {
            lines.iter().filter(|line| line.starts_with(kind)).count()
        };
        met.shoves += of(&ours, "shove");
        met.warnings += of(&ours, "warn");
        met.bumps += of(&happened, "bumped");
        met.near_misses += of(&happened, "nearmiss");
        met.strikes += of(&happened, "hardfail");
        let mut bodies = written(&keeper);
        for &id in &booms {
            let gate = gates.gate(id);
            let up = u8::from(gate.is_boom_up());
            bodies.push(format!("g {up} {}", all_bits(gate.held_for())));
        }
        for &(hut, _) in &huts_there {
            bodies.push(format!("h {}", huts.committed(hut)));
        }
        let world = CityNow {
            map: &map,
            today: &today,
        };
        let gets = given(&keeper, world, &her, number_of);
        for (index, old) in &step.body_lines {
            let new = bodies.get(*index);
            if new != Some(old) {
                return Some(format!(
                    "{}: body {index}\n  old {old}\n  new {new:?}",
                    at()
                ));
            }
        }
        if step.body_lines.len() == bodies.len()
            && let Some(how) = apart("what she gets", &step.given_lines, &gets)
        {
            return Some(format!("{}: {how}", at()));
        }
        let count = bodies.len();
        met.slides += step.slides.len();
        if way.is_some() {
            met.over_the_day = met.over_the_day.max(count.saturating_sub(of_the_day));
        }
        let mut lines = vec![sum.to_string()];
        lines.extend(ours.iter().map(|line| format!("o {line}")));
        lines.extend(happened.iter().map(|line| format!("t {line}")));
        lines.append(&mut bodies);
        lines.extend(gets);
        sum = hash_text(&lines.join("\n"));
        if step.sum.is_some_and(|old| old != sum) {
            return Some(format!("{}: something differs since the last sum", at()));
        }
        if step.is_cut_after
            && let Some(way) = way
        {
            keeper.park_cars_in(&mut around!(), ShotWay::picture_round(way.to));
            keeper.place_the_walkers_anew(&mut around!());
        }
    }
    None
}

#[test]
fn a_walk_through_the_crowd_is_the_old_game_to_the_bit() {
    let folder = std::env::var("OLD_GAME_DAYS").unwrap_or_else(|_| SMALL.to_owned());
    let text = std::fs::read_to_string(PathBuf::from(folder).join("her.answers"))
        .expect("the old game's answers");
    let file = std::fs::read_to_string(PICTURES).expect("the table of the pictures' sizes");
    let file = base::Json::parse(&file).expect("the data file is JSON");
    let sizes = PictureSizes::read(&file).expect("the table of the pictures' sizes");
    let cases = cases(&text);
    assert!(
        cases.len() >= 5,
        "a walk, a car-free start, doors, a shot, figures"
    );
    let mut met = Met::default();
    let found: Vec<String> = cases
        .iter()
        .filter_map(|case| {
            assert_eq!(case.walked.len(), case.steps, "a whole case");
            asked(case, &sizes, &mut met)
        })
        .collect();
    println!("{met:?}");
    assert!(found.is_empty(), "{}", found.join("\n"));
    let each = [
        met.shoves,
        met.bumps,
        met.near_misses,
        met.strikes,
        met.warnings,
        met.slides,
        met.over_the_day,
        met.brought as usize,
    ];
    assert!(
        each.iter().all(|&count| count > 0),
        "a kind was not met: {met:?}"
    );
}
