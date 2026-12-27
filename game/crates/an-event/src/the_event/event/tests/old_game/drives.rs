//! Held to how the old game's vehicles drove on drawn streets, as `game/recordings/an-event/ask.sh drives` wrote it down.
//!
//! The driving, the walk and the departure are the crate's own; what the investigation made of it, what she means to its
//! way, the legs and the ways out are given from the recording. The large set is asked with `OLD_GAME_DRIVES`.

use super::*;
use base::OrderedMap;
use base::hash::hash_text;
use facts::{CarOnTheRoad, DrivenWay};
use ports::{
    AbilityAsk, BerthAsk, Brakes, GoesOnBy, HerCrossing, HerOnTheStreet, LaysLegs, LegAsk, MayGoOn,
    PastHer, PastHerAnswer, WhatStands,
};
use std::cell::RefCell;

/// The street up the map that has the lights, as the recorder lays it.
pub(super) const MAIN: i64 = 5;

/// What the recording answers in the step under way, and what was asked in it.
#[derive(Default)]
struct Answered {
    past_her: Cell<Option<PastHerAnswer>>,
    berth: Cell<Option<(usize, f64)>>,
    asked: RefCell<Vec<String>>,
    stretches: Cell<usize>,
    legs: RefCell<Vec<Vec<Vec2>>>,
}

fn words_of(way: &DrivenWay) -> String {
    let mut words = vec![bits(way.length()), bits(way.turns_after())];
    for piece in way.pieces() {
        words.push(bits_of(piece.place(0.0)));
        words.push(bits_of(piece.heading()));
        words.push(bits(piece.length()));
    }
    words.join(" ")
}

impl PastHer for Answered {
    fn of(
        &self,
        way: &DrivenWay,
        _brakes: Brakes,
        _her: &HerOnTheStreet,
        _near: &[HerCrossing],
    ) -> PastHerAnswer {
        self.asked.borrow_mut().push(words_of(way));
        let mut answer = self.past_her.get().unwrap_or(PastHerAnswer::NOTHING);
        answer.may_set_off = true;
        answer
    }
    fn may_set_off(&self, way: &DrivenWay, _her: &HerOnTheStreet, road: f64) -> bool {
        self.asked
            .borrow_mut()
            .push(format!("{}{}", words_of(way), bits(road)));
        self.past_her.get().is_none_or(|answer| answer.may_set_off)
    }
    fn berth_beside(&self, _asked: &BerthAsk) -> f64 {
        let at = self.stretches.replace(self.stretches.get() + 1);
        match self.berth.get() {
            Some((before, by)) if before == at => by,
            _ => 0.0,
        }
    }
}

impl LaysLegs for Answered {
    fn next_leg(&self, _on: WhatStands<'_>, _may: &dyn MayGoOn, ask: &LegAsk) -> Vec<Vec2> {
        let mut legs = self.legs.borrow_mut();
        let known = legs
            .iter()
            .position(|leg| leg[0] == ask.at && leg[1] == ask.heading);
        let Some(known) = known else {
            panic!(
                "no leg from {:?} along {:?} in {legs:?}",
                ask.at, ask.heading
            );
        };
        let leg = legs.remove(known);
        leg[2..].to_vec()
    }
    fn leg_out_by(
        &self,
        _on: WhatStands<'_>,
        _may: &dyn MayGoOn,
        _ask: &LegAsk,
        _out: Vec2,
    ) -> Vec<Vec2> {
        Vec::new()
    }
    fn driven(&self, _on: WhatStands<'_>, _row: &Rc<EventDef>, _path: &[Vec2]) -> Vec<Vec2> {
        Vec::new()
    }
}

/// As [`is_the_same`], but where the angles are another library's: the way a long one faces is worked out by them and kept
/// in 32 bits, so what is heard of it may be off by a part in a million.
fn is_as_near(new: &str, old: &str) -> bool {
    is_the_same(new, old)
        || (!cfg!(feature = "old-game-angles")
            && new.len() == 16
            && old.len() == 16
            && (number(new) - number(old)).abs() <= 1e-6 * number(old).abs().max(1.0))
}

/// The recording's lines of one sort by their step.
type Lines<'a> = BTreeMap<i64, Vec<&'a str>>;

struct Drive<'a> {
    name: String,
    row: &'a str,
    late: f64,
    by_legs: bool,
    route: Vec<Vec2>,
    lines: BTreeMap<&'a str, Lines<'a>>,
    legs: BTreeMap<i64, Vec<Vec<Vec2>>>,
    now: Rc<Cell<i64>>,
}

impl<'a> Drive<'a> {
    fn at(&self, sort: &str, step: i64) -> Option<&Vec<&'a str>> {
        self.lines.get(sort).and_then(|lines| lines.get(&step))
    }
    /// What was last said of this sort by this step.
    fn by(&self, sort: &str, step: i64) -> Option<&Vec<&'a str>> {
        let lines = self.lines.get(sort)?;
        lines.range(..=step).next_back().map(|(_, words)| words)
    }
}

pub(super) fn places(words: &[&str]) -> Vec<Vec2> {
    words.iter().map(|word| place(word)).collect()
}

fn drives(text: &str) -> Vec<Drive<'_>> {
    let mut drives: Vec<Drive<'_>> = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "map" | "leg" | "turn" => {}
            "drive" => drives.push(Drive {
                name: format!("{} {}", words[1], words[2]),
                row: words[1],
                late: number(words[3]),
                by_legs: words[4] == "1",
                route: places(&words[5..]),
                lines: BTreeMap::new(),
                legs: BTreeMap::new(),
                now: Rc::default(),
            }),
            sort => {
                let Some(drive) = drives.last_mut() else {
                    continue;
                };
                let step = words[1].parse().expect("a step");
                if sort == "l" {
                    let leg = places(&words[2..]);
                    drive.legs.entry(step).or_default().push(leg);
                } else {
                    let lines = drive.lines.entry(sort).or_default();
                    lines.insert(step, words[2..].to_vec());
                }
            }
        }
    }
    drives
}

/// The investigation as the recording has it: it says whether the car runs its route, and tells it to stand for her.
struct Investigates {
    before: BTreeMap<i64, [bool; 2]>,
    after: BTreeMap<i64, [bool; 3]>,
    back: BTreeMap<i64, f64>,
    now: Rc<Cell<i64>>,
    has_stepped: Option<i64>,
}

impl Ability for Investigates {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Investigation
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        let now = self.now.get();
        self.has_stepped = Some(now);
        let has_noticed = self.after.range(..=now).next_back();
        if core.is_waiting() && has_noticed.is_some_and(|(_, said)| said[2]) {
            core.notice_her();
        }
        if let Some(&within) = self.back.get(&now) {
            core.begin(Begin::StandingForHer(within), &mut around.on);
        }
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        let now = self.now.get();
        let [runs, stands] = if self.has_stepped == Some(now) {
            let said = self.after.range(..=now).next_back();
            said.map_or([true, false], |(_, said)| [said[0], said[1]])
        } else {
            let said = self.before.range(..=now).next_back();
            said.map_or([true, false], |(_, said)| *said)
        };
        match ask {
            AbilityAsk::RunsItsRoute => runs,
            AbilityAsk::StandsForHer => stands,
            _ => false,
        }
    }
}

impl MakesTheOthers for Drive<'_> {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        if let Some(real) = crate::that_drive_or_leave::make_one_that_drives_or_leaves(kind, row) {
            return real;
        }
        if kind == AbilityKind::Investigation {
            let said = |sort| self.lines.get(sort).into_iter().flatten();
            return Box::new(Investigates {
                before: said("i")
                    .map(|(&step, words)| (step, [words[0] == "1", words[1] == "1"]))
                    .collect(),
                after: said("j")
                    .map(|(&step, words)| (step, [0, 1, 2].map(|at| words[at] == "1")))
                    .collect(),
                back: said("f")
                    .map(|(&step, words)| (step, number(words[0])))
                    .collect(),
                now: Rc::clone(&self.now),
                has_stepped: None,
            });
        }
        Box::new(crate::the_event::testing::Answers {
            kind: Some(kind),
            ..Default::default()
        })
    }
}

fn tell_the_cars(street: &mut Street, words: &[&str]) {
    let mut cars = Vec::new();
    let mut held: OrderedMap<base::Cell, i64> = OrderedMap::default();
    let mut words = words.iter().copied().filter(|word| !word.is_empty());
    while let Some(word) = words.next() {
        if word.contains(',') {
            let parts: Vec<i64> = word
                .split(',')
                .map(|part| part.parse().expect("a whole number"))
                .collect();
            held.insert(base::Cell::new(parts[0] as i32, parts[1] as i32), parts[2]);
        } else {
            let mut next = || place(words.next().expect("a car's way and half"));
            let (way, half) = (next(), next());
            cars.push(CarOnTheRoad::new(place(word), way, half));
        }
    }
    street.moves.road.tell(&cars, &held);
}

fn differs(drive: &Drive<'_>, sizes: &Rc<PictureSizes>, map: &[&str]) -> Option<String> {
    let mut street = Street::drawn_and(map, |draft| draft.lay_main_road(MAIN));
    street.sizes = Rc::clone(sizes);
    street.lights.advance(drive.late);
    let answered = Rc::new(Answered::default());
    street.looks = Some(Rc::clone(&answered) as Rc<dyn PastHer>);
    street.lays = Some(Rc::clone(&answered) as Rc<dyn LaysLegs>);
    let row = street.row(|row| row.id() == drive.row);
    let mut asked = asked(&row);
    asked.at = drive.route[0];
    asked.facing = Vec2::RIGHT;
    asked.route.clone_from(&drive.route);
    let first = drive.at("h", 0).expect("she is somewhere");
    street.put_her(place(first[0]));
    let mut event = street.make_with(&asked, drive);
    if drive.by_legs {
        street.tell(&mut event, &EventWord::GoOnBy(GoesOnBy::AnyWay));
    }
    let mut sum = 0;
    let last = drive.lines["s"].keys().last().copied().unwrap_or(0);
    for step in 0..=last {
        drive.now.set(step);
        if let Some(held) = drive.at("k", step) {
            let saved = event.save();
            if [bits(saved.age()), bits(saved.travelled())] != held[..] {
                return Some(format!("step {step}: saves otherwise"));
            }
            event = street.make_with(&asked, drive);
            street.ways.ends_at = drive.at("m", step).map(|words| place(words[0]));
            street.around(|around| event.restore(&saved, &mut around.on));
            street.ways.ends_at = None;
        }
        if let Some(way) = drive.at("w", step) {
            let leave = EventWord::LeaveAlong {
                way: places(way),
                speed: None,
                keep_off: base::CellRect::default(),
            };
            street.tell(&mut event, &leave);
        }
        let hers = drive.by("h", step).expect("she is somewhere");
        street.her.place = place(hers[0]);
        street.her.velocity = place(hers[1]);
        street.her.ground = HerNow::standing(street.her.place, street.her.facing).ground;
        street.on_the_street.ground = street.her.ground;
        street.on_the_street.going = street.her.velocity;
        street.view = SeenGround::around(street.her.place);
        let cars = drive.by("c", step).cloned().unwrap_or_default();
        tell_the_cars(&mut street, &cars);
        let said_past = drive.by("a", step).filter(|words| words.len() == 4);
        answered.past_her.set(said_past.map(|words| PastHerAnswer {
            pace: number(words[0]),
            room: number(words[1]),
            holds_before_the_junction: words[2] == "1",
            may_set_off: words[3] == "1",
            ..PastHerAnswer::NOTHING
        }));
        let berth = drive.by("b", step).filter(|words| words.len() == 2);
        let berth = berth.map(|words| (words[0].parse().expect("a count"), number(words[1])));
        answered.berth.set(berth);
        answered.asked.borrow_mut().clear();
        answered.stretches.set(0);
        *answered.legs.borrow_mut() = drive.legs.get(&step).cloned().unwrap_or_default();
        street.ways.out = drive.at("x", step).map(|words| places(words));
        event.mind_her(&street.her);
        let lands = AllThatLands {
            her: street.her.ground,
            her_velocity: street.her.velocity,
            decay_rate: 0.0,
            sensitivity: 1.0,
            total: 1.0,
            decay_taken: 0.0,
        };
        street.lands = Some(lands);
        street.lights.advance(STEP);
        street.around(|around| event.step(around, STEP));
        let mut state = said(&event, &street, &lands);
        state.push(u8::from(event.closes_on(&street.ground, &street.her)).to_string());
        state.push(hash_text(&answered.asked.borrow().join("|")).to_string());
        let taken: Vec<String> = (street.moves.road.boxes_taken().iter())
            .map(|at| format!("({},{})", at.x, at.y))
            .collect();
        state.push(format!("[{}]", taken.join(",")));
        let cleared: Vec<String> = (street.moves.road.boxes_cleared().iter())
            .map(|(at, way)| format!("{},{}:{}", at.x, at.y, bits_of(*way)))
            .collect();
        state.push(format!("[{}]", cleared.join(";")));
        sum = hash_text(&format!("{sum}{}", state.join(" ")));
        if !answered.legs.borrow().is_empty() {
            return Some(format!("step {step}: a leg not asked for"));
        }
        if let Some(old) = drive.at("s", step) {
            for (at, (new, old)) in state.iter().zip(&old[1..]).enumerate() {
                let is_a_sum = at == 21;
                if !is_as_near(new, old) && (cfg!(feature = "old-game-angles") || !is_a_sum) {
                    let name = [
                        "closes on her",
                        "ways asked",
                        "boxes taken",
                        "boxes cleared",
                    ];
                    let name = if at < 20 { NAMES[at] } else { name[at - 20] };
                    return Some(format!("step {step}: {name} is {new}, was {old}"));
                }
            }
            if cfg!(feature = "old-game-angles") && sum.to_string() != old[0] {
                return Some(format!("between the step before and step {step}"));
            }
        }
    }
    None
}

pub(super) fn recorded() -> String {
    let file = std::env::var("OLD_GAME_DRIVES").unwrap_or_else(|_| {
        concat!(env!("CARGO_MANIFEST_DIR"), "/tests/old_game/drives.txt").to_owned()
    });
    std::fs::read_to_string(&file).expect("the old game's answers")
}

#[test]
fn every_vehicle_drives_as_the_old_games_did() {
    let text = recorded();
    let map = streets(&text);
    let table = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let table = Json::parse(&std::fs::read_to_string(table).expect("the sizes")).expect("JSON");
    let sizes = Rc::new(PictureSizes::read(&table).expect("a whole table"));
    let drives = drives(&text);
    assert!(drives.len() >= 40, "there were {} drives", drives.len());
    let differ: Vec<String> = (drives.iter())
        .filter_map(|drive| Some(format!("{}: {}", drive.name, differs(drive, &sizes, &map)?)))
        .collect();
    let (count, of) = (differ.len(), drives.len());
    assert!(
        differ.is_empty(),
        "{count} of {of} differ\n{}",
        differ.join("\n")
    );
}
