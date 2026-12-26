//! The crowd with her in it beside the old game's own answers, to the bit and step by step: where she walked is given,
//! and what is held is what the crowd told her and said had happened, every body, the booms and the huts' lines, and
//! what she gets from each body. What asked the old game is `game/recordings/crowd/her.gd`.
//!
//! A mismatch names the first step that differs. To find the body, ask the old game again with `HER_FULL` naming that
//! step, which writes every line of it.

use super::{PICTURES, SMALL, all_bits, bits, city, from_bits, number, written};
use base::hash::hash_text;
use base::{
    Cell, CellRect, HerGround, OrderedMap, OrderedSet, Random, StreetId, Vec2, her_numbers, tuning,
};
use crowd::{Arcs, Curbs, DayOfTheCrowd, Huts, Keeper, Kit};
use facts::{
    CityMap, CityNow, DrivenWay, GateId, GateState, Gates, LaidLessonWalk, Moves, Today,
    TrafficSignals, TutorialRoute,
};
use ports::{
    Alert, AlertSource, AroundTheCrowd, BerthAsk, Brakes, Crowd, CrowdId, CrowdView,
    ExcitementSources, FakeWays, HerCrossing, HerNow, HerOnTheStreet, HerOrder, HutLines, PastHer,
    PastHerAnswer, SourceId, Told,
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
    route: Option<[i32; 6]>,
    huts: Vec<Vec2>,
    gates: Vec<(Vec2, bool)>,
    walked: Vec<Step>,
}

/// What a car was told of her, as the old game's car holds it.
#[derive(Clone, Copy)]
struct CarTold {
    answer: PastHerAnswer,
    over: f64,
    /// How far off its line its turn ends, and where it lands.
    off: f64,
    lands: Vec2,
}

/// The old game's answers about the way past her, which `finding-the-way` will give. A car is found by where it stands,
/// since a question names none: the keeper's cars are written down before each step.
#[derive(Default)]
struct Replayed {
    cars: RefCell<Vec<(Vec2, CarTold)>>,
}

impl Replayed {
    fn near(&self, at: Vec2) -> Option<CarTold> {
        let cars = self.cars.borrow();
        let near = cars.iter().min_by(|one, two| {
            let (one, two) = (one.0.distance_to(at), two.0.distance_to(at));
            one.total_cmp(&two)
        });
        near.filter(|car| car.0.distance_to(at) < 14.0)
            .map(|car| car.1)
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
        if let Some(car) = self.near(asked.at) {
            return car.over;
        }
        let cars = self.cars.borrow();
        let landing = cars
            .iter()
            .find(|car| car.1.lands.distance_to(asked.at) < 1.0);
        // The old car keeps where its turn ends, which is this answer times the way of the curb.
        landing.map_or(0.0, |car| -asked.lane.curb_side() * car.1.off)
    }
}

#[derive(Default)]
struct Step {
    place: Vec2,
    velocity: Vec2,
    facing: Vec2,
    bodies: i64,
    given: i64,
    orders: Vec<String>,
    told: Vec<String>,
    body_lines: Vec<String>,
    given_lines: Vec<String>,
    /// What cars hold of her from this step on, by the car's number.
    answers: Vec<(u32, CarTold)>,
}

fn place(x: &str, y: &str) -> Vec2 {
    Vec2::new(from_bits(x), from_bits(y))
}

fn cases(text: &str) -> Vec<Case> {
    let mut found: Vec<Case> = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "case" {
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
            "route" => case.route = Some(std::array::from_fn(|which| number(words[which + 1]))),
            "hut" => case.huts.push(place(words[1], words[2])),
            "gate" => case
                .gates
                .push((place(words[1], words[2]), words[3] == "1")),
            "s" => case.walked.push(Step {
                place: place(words[2], words[3]),
                velocity: place(words[4], words[5]),
                facing: place(words[6], words[7]),
                bodies: number(words[8]),
                given: number(words[9]),
                ..Step::default()
            }),
            what => {
                let step = case.walked.last_mut().expect("a step first");
                let rest = line[2..].to_owned();
                match what {
                    "o" => step.orders.push(rest),
                    "t" => step.told.push(rest),
                    "b" => step.body_lines.push(rest),
                    "x" => step.given_lines.push(rest),
                    "a" => step
                        .answers
                        .push((number(words[1]), answer_of(&words[2..]))),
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

fn answer_of(words: &[&str]) -> CarTold {
    let flags: u8 = number(words[2]);
    CarTold {
        answer: PastHerAnswer {
            pace: long_bits(words[0]),
            room: long_bits(words[1]),
            is_worked_out: flags & 1 != 0,
            holds_before_the_junction: flags & 2 != 0,
            may_set_off: flags & 4 != 0,
        },
        over: long_bits(words[3]),
        off: long_bits(words[4]),
        lands: place(words[5], words[6]),
    }
}

/// The route `her.gd` lays: her front step's street, one more, and that one's first sidewalk past the lesson's
/// crossing.
fn route(words: [i32; 6], map: &CityMap) -> TutorialRoute {
    let street = |at: usize| StreetId {
        junction: Cell::new(words[at], words[at + 1]),
        runs_up: words[at + 2] == 1,
    };
    let mut lessons = OrderedMap::new();
    lessons.insert(Lesson::CrossingWithNoCars, 0);
    let laid = LaidLessonWalk {
        doorstep_street: street(0),
        junctions: vec![street(3).junction],
        lesson_streets: vec![street(3)],
        lessons,
        sides: vec![0],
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
        Told::CrowdBumped(at) => format!("bumped {} {}", bits(at.x()), bits(at.y())),
        Told::CarNearMiss(at) => format!("nearmiss {} {}", bits(at.x()), bits(at.y())),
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
}

/// The first difference of a case, `None` where it is the same to the last step.
fn asked(case: &Case, sizes: &PictureSizes, met: &mut Met) -> Option<String> {
    let (lattice, map) = city(case.seed);
    let today = Today::new(&map);
    let shared = Rc::new(lattice.clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &shared);
    let boom = rows.by_id("checkpoint_gate").expect("the gate's row");
    let kit = Kit::new(&map, sizes);
    let mut keeper = Keeper::new(&map, boom, Curbs::new(&map, kit.curb_grounds()));
    let mut lights = TrafficSignals::new(&map);
    let mut gates = Gates::default();
    let mut moves = Moves::default();
    let mut huts = Huts::new(&lattice);
    let ways = FakeWays::default();
    let turns = Arcs::new(&lattice);
    let past_her = Replayed::default();
    let mut told_of_her: OrderedMap<u32, CarTold> = OrderedMap::new();
    let view = CrowdView::default();
    let mut focus = case.start;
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
                shot: None,
                lands: None,
                makes: &kit,
            }
        };
    }
    if let Some(words) = case.route {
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
    let (mut orders, mut told) = (Vec::new(), Vec::new());
    for (before, step) in case.walked.iter().enumerate() {
        let number_of = before + 1;
        let her = her_of(step);
        focus = her.place;
        orders.clear();
        told.clear();
        for &(car, answer) in &step.answers {
            told_of_her.insert(car, answer);
        }
        *past_her.cars.borrow_mut() = keeper
            .bodies()
            .iter()
            .filter_map(|body| match body.id {
                CrowdId::Car(car) => told_of_her.get(&car.0).map(|told| (body.place, *told)),
                CrowdId::Walker(_) => None,
            })
            .collect();
        keeper.step(
            &mut around!(),
            Some(&her),
            1.0 / 60.0,
            &mut orders,
            &mut told,
        );
        let at = || {
            let (seed, day, kind) = (case.seed, case.day, &case.kind);
            format!("city {seed} day {day} {kind} step {number_of}")
        };
        let ours: Vec<String> = orders.iter().map(order_line).collect();
        if let Some(how) = apart("what she is told", &step.orders, &ours) {
            return Some(format!("{}: {how}", at()));
        }
        let happened: Vec<String> = told.iter().map(told_line).collect();
        if let Some(how) = apart("what happened", &step.told, &happened) {
            return Some(format!("{}: {how}", at()));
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
        if !step.body_lines.is_empty()
            && let Some(how) = apart("the bodies", &step.body_lines, &bodies)
                .or_else(|| apart("what she gets", &step.given_lines, &gets))
        {
            return Some(format!("{}: {how}", at()));
        }
        if hash_text(&bodies.join("\n")) != step.bodies {
            let count = bodies.len();
            return Some(format!("{}: the bodies differ ({count} of them)", at()));
        }
        if hash_text(&gets.join("\n")) != step.given {
            return Some(format!("{}: what she gets differs: {gets:?}", at()));
        }
    }
    None
}

#[test]
#[ignore = "her walk is not yet the old game's to the last step, and its answers are not checked in"]
fn a_walk_through_the_crowd_is_the_old_game_to_the_bit() {
    let folder = std::env::var("OLD_GAME_DAYS").unwrap_or_else(|_| SMALL.to_owned());
    let text = std::fs::read_to_string(PathBuf::from(folder).join("her.answers"))
        .expect("the old game's answers");
    let file = std::fs::read_to_string(PICTURES).expect("the table of the pictures' sizes");
    let file = base::Json::parse(&file).expect("the data file is JSON");
    let sizes = PictureSizes::read(&file).expect("the table of the pictures' sizes");
    let cases = cases(&text);
    assert!(cases.len() >= 3, "a walk, a car-free start, a day of doors");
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
    ];
    assert!(
        each.iter().all(|&count| count > 0),
        "a kind was not met: {met:?}"
    );
}
