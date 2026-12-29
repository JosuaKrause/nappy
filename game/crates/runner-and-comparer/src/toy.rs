//! A game for the tests of this crate: a few people and cars that walk to and fro, and she among them. It says every
//! group in every step, and a test changes what it says where it wants a difference.

use crate::fault::Fault;
use crate::groups::place_of;
use crate::head::{Head, MovedBy};
use crate::runner::{Game, Given, GivenHer};
use crate::writer::{StepBook, WalkWriter};
use crate::{GROUPS, Question, WalkReader, draws_between};
use base::{Random, Vec2};
use ports::fingerprint::Value::{self, F32, F64, I32, U8, U32, Word};
use ports::{HerKeys, StepPart};
use std::ops::RangeInclusive;

/// The words the toy has for things.
pub const WORDS: [&str; 6] = [
    "pigeon_flock",
    "cyclist",
    "crowd_bumped",
    "",
    "walker_1.png",
    "the crowd",
];

/// How many of each there are.
#[derive(Clone, Copy, Debug)]
pub struct Size {
    pub walkers: usize,
    pub cars: usize,
    pub events: usize,
    pub drawn: usize,
    pub answers: usize,
}

pub const SMALL: Size = Size {
    walkers: 4,
    cars: 2,
    events: 2,
    drawn: 5,
    answers: 3,
};

/// The most the old game has: 200 people and 34 cars (`Tuning.CROWD_PEDESTRIANS_PER_ACT` and `CROWD_CARS_PER_ACT`), and
/// more of the rest than was ever counted.
pub const LARGE: Size = Size {
    walkers: 200,
    cars: 34,
    events: 60,
    drawn: 600,
    answers: 600,
};

/// What the toy says of a step: the things of each group in the order of [`GROUPS`], and what the seams were asked.
#[derive(Clone, Debug)]
pub struct Said {
    groups: Vec<Vec<Vec<Value>>>,
    answers: Vec<Answer>,
    unsaid: Vec<&'static str>,
}

#[derive(Clone, Debug)]
pub struct Answer {
    pub asked_in: StepPart,
    pub asker: &'static str,
    pub which: u32,
    pub asked: &'static str,
    pub question: Vec<f64>,
    pub answer: Vec<f64>,
}

impl Answer {
    /// What a function of `answers.tsv` answers that the events ask, each number of the question an 8 but a yes, a count
    /// or the like, which is 1.
    pub fn of(asked: &'static str, answer: &[f64]) -> Self {
        let question = match asked {
            "sees" | "tiles_straight_from" => vec![8.0; 2],
            "loudest_at" => vec![8.0; 3],
            "bodies_on" | "share_seen" => vec![8.0; 4],
            "stands_at" | "seen_from" | "give_up_the_walker" => vec![8.0],
            "may_take" => vec![8.0, 1.0, 8.0, 8.0],
            "holding" => vec![8.0; 3],
            "is_open_way" => vec![8.0; 6],
            other => panic!("the tests ask no {other:?} yet"),
        };
        Self {
            asked_in: StepPart::Events,
            asker: "",
            which: 0,
            asked,
            question,
            answer: answer.to_vec(),
        }
    }
}

impl Said {
    pub fn of(&mut self, group: &str) -> &mut Vec<Vec<Value>> {
        &mut self.groups[place_of(group)]
    }

    pub fn does_not_say(&mut self, group: &'static str) {
        self.unsaid.push(group);
    }

    pub fn answers(&mut self) -> &mut Vec<Answer> {
        &mut self.answers
    }
}

type Change<'a> = Box<dyn Fn(u32, &mut Said) + 'a>;

pub struct Toy<'a> {
    size: Size,
    step: u32,
    ends_at: Option<u32>,
    /// The day ends before she takes the last step.
    ends_before_her: bool,
    chance: Random,
    seed: i64,
    her: Vec2,
    given: Given,
    people: Vec<(Vec2, Vec2)>,
    change: Change<'a>,
}

impl<'a> Toy<'a> {
    pub fn new(size: Size) -> Self {
        Self {
            size,
            step: 0,
            ends_at: None,
            ends_before_her: false,
            chance: Random::new(0),
            seed: 0,
            her: Vec2::new(100.0, 100.0),
            given: Given {
                keys: HerKeys::default(),
                her: None,
            },
            people: Vec::new(),
            change: Box::new(|_, _| {}),
        }
    }

    /// Changes what is said, which is asked at every step with its number.
    pub fn changed_by(mut self, change: impl Fn(u32, &mut Said) + 'a) -> Self {
        self.change = Box::new(change);
        self
    }

    pub fn ends_at(mut self, step: u32) -> Self {
        self.ends_at = Some(step);
        self
    }

    /// The same, in a part of the step before hers: nothing is given in it.
    pub fn ends_before_her_at(mut self, step: u32) -> Self {
        self.ends_before_her = true;
        self.ends_at(step)
    }

    /// Makes what it would say, to tell what the toy costs from what writing does.
    pub fn say_to_nobody(&self) {
        std::hint::black_box(self.said());
    }

    fn said(&self) -> Said {
        let mut said = Said {
            groups: vec![Vec::new(); GROUPS.len()],
            answers: Vec::new(),
            unsaid: Vec::new(),
        };
        let is_given = !(self.ends_before_her && self.ends_at == Some(self.step));
        let word = |at: usize| {
            Word(u32::try_from(base::hash::hash_text(WORDS[at])).expect("a hash has 32 bits"))
        };
        let step = f64::from(self.step);
        let (her, keys) = (self.her, self.given.keys);
        let HerKeys { way, runs } = keys;
        *said.of("given") = vec![vec![
            F32(way.x),
            F32(way.y),
            U8(u8::from(runs)),
            F32(her.x),
            F32(her.y),
            F32(way.x),
            F32(way.y),
            F32(way.x),
            F32(way.y),
            F64(0.0),
            F64(step / 7.0),
            F32(her.x),
            F32(her.y),
            F64(12.0),
        ]];
        if !is_given {
            said.of("given").clear();
        }
        *said.of("her") = vec![vec![
            F32(her.x),
            F32(her.y),
            F32(way.x),
            F32(way.y),
            F32(way.x),
            F32(way.y),
            F64(0.0),
            U8(0),
            U8(1),
            F64(step / 7.0),
        ]];
        *said.of("camera") = vec![vec![F32(her.x), F32(her.y), F64(12.0)]];
        *said.of("baby") = vec![vec![F64(step / 3.0), F64(1.5), F64(0.1), F64(0.2), U8(0)]];
        *said.of("day") = vec![vec![
            U8(if self.ends_at == Some(self.step) {
                2
            } else {
                1
            }),
            F64(900.0 - step / 30.0),
            I32(3),
            I32(0),
            U32(2),
        ]];
        *said.of("orders to her") = vec![vec![U8(0), F64(step), F64(-0.5), F64(0.0), F64(0.0)]];
        for (at, (place, pace)) in self.people.iter().enumerate() {
            let lane = i32::try_from(at).expect("few");
            if at < self.size.walkers {
                said.of("walkers").push(vec![
                    F32(place.x),
                    F32(place.y),
                    F32(pace.x),
                    F32(pace.y),
                    F64(pace.length()),
                    I32(lane),
                    U8(0),
                ]);
            } else {
                said.of("cars").push(vec![
                    F32(place.x),
                    F32(place.y),
                    F32(1.0),
                    F32(0.0),
                    F64(pace.length()),
                    I32(lane),
                    F64(-1.0),
                    I32(i32::MIN),
                    I32(i32::MIN),
                    U8(1),
                ]);
            }
        }
        for at in 0..self.size.events {
            said.of("events").push(vec![
                word(at % 2),
                F32(at as f32),
                F32(7.0),
                F32(0.0),
                F32(1.0),
                U8(2),
                F64(step / 30.0),
                F64(0.0),
                F64(0.5),
                F64(0.0),
                F32(0.0),
                F32(0.0),
            ]);
        }
        *said.of("warnings") = vec![vec![word(1), F32(4.0), F32(5.0), F64(2.0)]];
        *said.of("ground written") = vec![vec![I32(3), I32(-9), I32(1)]];
        *said.of("told") = vec![vec![word(2), word(3)]];
        for at in 0..self.size.drawn {
            said.of("drawn").push(vec![
                word(4),
                F32(0.0),
                F32(0.0),
                F32(0.0),
                F32(0.0),
                U8(3),
                F32(at as f32 + step as f32),
                F32(2.0),
                F32(16.0),
                F32(32.0),
                F32(0.0),
                U8(0),
                I32(-1),
                U32(u32::MAX),
            ]);
        }
        let drawn = draws_between(Random::new(self.seed).state(), self.chance.state());
        *said.of("draws") = vec![vec![word(5), U32(drawn)]];
        said.answers = (0..self.size.answers)
            .map(|at| {
                // The two seams at which every step asks, and the way-finder, where an event is live.
                let (asked, question) = match at % 3 {
                    0 => ("sees", vec![at as f64, step]),
                    1 => ("loudest_at", vec![0.0, at as f64, step]),
                    _ => ("tiles_straight_from", vec![at as f64, step]),
                };
                Answer {
                    asked_in: StepPart::Events,
                    asker: "event",
                    which: at as u32,
                    asked,
                    question,
                    answer: vec![1.0],
                }
            })
            .collect();
        (self.change)(self.step, &mut said);
        said
    }
}

impl Game for Toy<'_> {
    fn begin(&mut self, head: &Head) -> Result<(), String> {
        if head.settings != "-" {
            return Err(format!("it does not know {}", head.settings));
        }
        self.seed = head.seed;
        self.chance = Random::new(head.seed);
        for _ in 0..self.size.walkers + self.size.cars {
            let mut one = || self.chance.randf_range(-60.0, 60.0);
            let (place, pace) = (Vec2::new(one(), one()), Vec2::new(one(), one()));
            self.people.push((place, pace));
        }
        Ok(())
    }

    fn step(&mut self, given: &Given) -> bool {
        self.step += 1;
        if self.ends_before_her && self.ends_at == Some(self.step) {
            return false;
        }
        self.given = *given;
        self.her = match given.her {
            Some(GivenHer { place, .. }) => place,
            None => self.her + given.keys.way * 4.0,
        };
        for (place, pace) in &mut self.people {
            // One who comes near her turns back, so that her place decides what everybody does.
            if place.distance_to(self.her) < 60.0 || self.chance.randf() < 0.01 {
                *pace *= -1.0;
            }
            *place += *pace * (1.0 / 30.0);
        }
        self.ends_at != Some(self.step)
    }

    fn tell(&mut self, book: &mut StepBook) {
        for word in WORDS {
            book.word(word);
        }
        let said = self.said();
        for (group, things) in GROUPS.iter().zip(&said.groups) {
            if said.unsaid.contains(&group.name) {
                book.does_not_say(group.name);
                continue;
            }
            book.begin(group.name);
            for thing in things {
                book.thing(thing);
            }
        }
        // The answers are the last of the groups.
        for one in &said.answers {
            let question = Question {
                asked_in: one.asked_in,
                asker: one.asker,
                which: one.which,
                asked: one.asked,
                numbers: &one.question,
            };
            book.answer(&question, &one.answer);
        }
    }
}

/// The steps of a whole day, whose clock runs `Tuning.DAY_LENGTH_SECONDS`, at 30 a second.
pub const A_DAY: u32 = 210 * 30;

/// The head of a walk of so many steps.
pub fn head(steps: u32) -> Head {
    Head {
        walk: "day-06".to_string(),
        game: "old".to_string(),
        moved_by: MovedBy::Keys,
        seed: 4242,
        day: 6,
        steps_a_second: 30,
        steps,
        settings: "-".to_string(),
        run: "-".to_string(),
    }
}

/// The keys the walk of the tests is made with.
pub fn keys_at(step: u32) -> HerKeys {
    HerKeys {
        way: if step % 10 < 5 {
            Vec2::new(-0.6, 0.0)
        } else {
            Vec2::new(0.0, -0.8)
        },
        runs: step % 20 == 0,
    }
}

/// A walk of `steps` steps as the toy records it; one whose day ends sooner is shorter than its head says.
pub fn recorded(toy: Toy<'_>, steps: u32, whole: Vec<RangeInclusive<u32>>) -> Vec<u8> {
    recorded_as(&head(steps), toy, whole)
}

/// The same walk under a head of the test's own.
pub fn recorded_as(head: &Head, mut toy: Toy<'_>, whole: Vec<RangeInclusive<u32>>) -> Vec<u8> {
    toy.begin(head).expect("it knows no setting");
    let mut to = WalkWriter::new(Vec::new(), head, whole).expect("a head");
    for step in 1..=head.steps {
        let given = Given {
            keys: keys_at(step),
            her: None,
        };
        let goes_on = toy.step(&given);
        to.step(step, |book| toy.tell(book))
            .expect("a list takes all");
        if !goes_on {
            break;
        }
    }
    to.end().expect("a list takes all")
}

pub fn read<'a>(name: &str, bytes: &'a [u8]) -> Result<WalkReader<&'a [u8]>, Fault> {
    WalkReader::open(name, bytes)
}

/// The steps that are written whole, where they are one row.
pub fn steps(from: u32, to: u32) -> Vec<RangeInclusive<u32>> {
    std::iter::once(from..=to).collect()
}
