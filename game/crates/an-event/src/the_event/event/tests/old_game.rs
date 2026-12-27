//! Held to what the old game's events were on open ground, as `game/recordings/an-event/ask.sh` wrote it down.
//!
//! What the abilities of the other two modules made of the event is given from the recording, turn by turn. **A car is in
//! none of it**: how it drives is not the core's. The large set is asked with `OLD_GAME_ANSWERS` naming its file.

use super::*;
use base::Json;
use base::floats::roundi;
use ports::{AllThatLands, BirdSeen, VehicleDoor};
use rows::event_def::Look;
use std::collections::BTreeMap;

/// What an event was at the end of a turn: its place, its heading, the way it covered, its phase and its birds.
#[derive(Clone)]
struct Made {
    step: i64,
    place: Vec2,
    heading: Vec2,
    travelled: f64,
    phase: EventPhase,
    birds: Vec<BirdSeen>,
}

/// An ability whose turns are read out of the recording.
struct Recorded {
    kind: AbilityKind,
    leaves_at: f64,
    bird_reach: f64,
    made: Vec<Made>,
    next: usize,
    /// The way it turned as it set off where its own clock ended it, after every turn.
    turned: Option<Vec2>,
}

impl Recorded {
    fn take_its_turn(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) {
        let step = roundi(core.age() / STEP);
        while self
            .made
            .get(self.next)
            .is_some_and(|made| made.step <= step)
        {
            let made = self.made[self.next].clone();
            self.next += 1;
            if made.phase != core.phase() {
                match made.phase {
                    EventPhase::Telegraphing => core.notice_her(),
                    EventPhase::Stopped => core.stopped_her(&mut around.on),
                    EventPhase::Leaving | EventPhase::Parked => core.be_done(true, &mut around.on),
                    EventPhase::Gone
                    | EventPhase::Waiting
                    | EventPhase::Running
                    | EventPhase::BarrierAlone => core.go_to(made.phase),
                }
            }
            core.arrive_at(made.place);
            core.turn_to(made.heading);
            let covered = core.travelled();
            if covered != made.travelled {
                core.walk_anew(core.walks().to_vec());
                core.cover(made.travelled);
            }
        }
    }
}

impl Ability for Recorded {
    fn kind(&self) -> AbilityKind {
        self.kind
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        self.take_its_turn(core, around);
    }
    fn step_leaving(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
        self.take_its_turn(core, around);
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        let sets_off = matches!(what, Begin::Leaving { .. });
        if let Some(turned) = self.turned.filter(|_| sets_off) {
            core.turn_to(turned);
        }
        sets_off
    }
    fn leaves_at(&self) -> Option<f64> {
        (self.kind == AbilityKind::Departure).then_some(self.leaves_at)
    }
    fn bird_reach(&self) -> Option<f64> {
        (self.kind == AbilityKind::Flock).then_some(self.bird_reach)
    }
    fn shows(&self, _now: &mut EventNow, seen: &mut EventSeen) {
        if self.kind == AbilityKind::Flock
            && let Some(made) = self.made.get(self.next.saturating_sub(1))
        {
            seen.flock.clone_from(&made.birds);
        }
    }
}

/// One life of the recording: the row, what she does, and its lines.
struct Life<'a> {
    row: &'a str,
    she: &'a str,
    here: Vec2,
    leaves_at: f64,
    bird_reach: f64,
    made: BTreeMap<&'a str, Vec<Made>>,
    /// The step and what everybody was asked then.
    said: BTreeMap<i64, Vec<&'a str>>,
    pushes: Vec<&'a str>,
}

impl MakesTheOthers for Life<'_> {
    fn make(&self, kind: AbilityKind, _row: &Rc<EventDef>) -> Box<dyn Ability> {
        let whose = format!("Event{kind:?}");
        Box::new(Recorded {
            kind,
            leaves_at: self.leaves_at,
            bird_reach: self.bird_reach,
            made: self.made.get(whose.as_str()).cloned().unwrap_or_default(),
            next: 0,
            turned: self
                .made
                .get("EventBegun")
                .filter(|_| kind == AbilityKind::Departure)
                .map(|begun| begun[0].heading),
        })
    }
}

fn number(word: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(word, 16).expect("a float by its bits"))
}
fn place(word: &str) -> Vec2 {
    let part = |bits| f32::from_bits(u32::from_str_radix(bits, 16).expect("a part by its bits"));
    Vec2 {
        x: part(&word[..8]),
        y: part(&word[8..]),
    }
}
fn phase(word: &str) -> EventPhase {
    ALL_PHASES[word.parse::<usize>().expect("a phase")]
}

/// In the old game's order.
const ALL_PHASES: [EventPhase; 8] = [
    EventPhase::Waiting,
    EventPhase::Telegraphing,
    EventPhase::Running,
    EventPhase::Stopped,
    EventPhase::Leaving,
    EventPhase::Parked,
    EventPhase::BarrierAlone,
    EventPhase::Gone,
];

fn lives(text: &str) -> Vec<Life<'_>> {
    let mut lives: Vec<Life<'_>> = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "event" {
            lives.push(Life {
                row: words[1],
                she: words[2],
                here: place(words[3]),
                leaves_at: number(words[4]),
                bird_reach: number(words[5]),
                made: BTreeMap::new(),
                said: BTreeMap::new(),
                pushes: Vec::new(),
            });
            continue;
        }
        let Some(life) = lives.last_mut().filter(|_| words[0] != "door") else {
            continue;
        };
        match words[0] {
            "o" => life.made.entry(words[2]).or_default().push(Made {
                step: words[1].parse().expect("a step"),
                place: place(words[3]),
                heading: place(words[4]),
                travelled: number(words[5]),
                phase: phase(words[6]),
                birds: words[7..]
                    .chunks(2)
                    .map(|bird| BirdSeen {
                        place: place(bird[0]),
                        velocity: place(bird[1]),
                        ..BirdSeen::default()
                    })
                    .collect(),
            }),
            "s" => {
                life.said
                    .insert(words[1].parse().expect("a step"), words[2..].to_vec());
            }
            _ => life.pushes.push(words[1]),
        }
    }
    lives
}

const NAMES: [&str; 23] = [
    "place",
    "heading",
    "phase",
    "yes or no",
    "age",
    "travelled",
    "stride",
    "covered",
    "velocity",
    "velocity ahead",
    "axis",
    "solid box",
    "solid size",
    "drawn box",
    "drawn size",
    "loudness",
    "gives",
    "loudest",
    "impact",
    "variant",
    "",
    "",
    "",
];

fn bits(number: f64) -> String {
    format!("{:016x}", number.to_bits())
}
fn bits_of(at: Vec2) -> String {
    format!("{:08x}{:08x}", at.x.to_bits(), at.y.to_bits())
}

fn said(event: &Event, street: &Street, lands: &AllThatLands) -> Vec<String> {
    let (now, seen, her) = (event.now(), event.seen(), &street.her);
    let world: &dyn WorldMap = &street.ground;
    let solid = now.solid_box.unwrap_or_default();
    let is = [
        now.is.waiting,
        now.is.telegraphing,
        now.is.past_its_warning,
        now.is.standing_for_its_notice,
        now.solid_box.is_some(),
        event.ends_her_day_at(world, &street.ways, her),
        event.will_strike(world, her),
        event.field_reaches(her.place),
        now.guard.is_some_and(|guard| guard.is_chatting),
    ];
    vec![
        bits_of(now.place),
        bits_of(now.facing),
        ALL_PHASES
            .iter()
            .position(|one| *one == now.phase)
            .expect("all of them")
            .to_string(),
        is.iter().map(|yes| if *yes { '1' } else { '0' }).collect(),
        bits(now.age),
        bits(seen.travelled),
        bits(event.core.stride),
        bits(seen.covered_last_step),
        bits_of(now.velocity),
        bits_of(event.goes_at()),
        bits_of(seen.axis),
        bits_of(solid.position),
        bits_of(solid.size),
        bits_of(now.drawn.position),
        bits_of(now.drawn.size),
        bits(noise::loudness_now(&event.reading())),
        bits(event.gives_at(world, her.place, 0.0)),
        bits(event.loudest_at(her.place)),
        bits(expected_impact(event, her.place, Some(lands), world)),
        seen.variant.to_string(),
    ]
}

/// To the last bit with the old machine's angles; without them a number may be off by a part in a thousand million, which
/// is what the sine of another library changes in a beat.
fn is_the_same(new: &str, old: &str) -> bool {
    if new == old {
        return true;
    }
    let is_a_float = new.len() == 16 && old.len() == 16;
    if cfg!(feature = "old-game-angles") || !is_a_float {
        return false;
    }
    let (new, old) = (number(new), number(old));
    (new - old).abs() <= 1e-9 * old.abs().max(1.0)
}

/// Lives it again and says what first came out otherwise.
fn differs(life: &Life<'_>, sizes: &Rc<PictureSizes>) -> Option<String> {
    let mut street = Street::new();
    street.sizes = Rc::clone(sizes);
    let row = street.row(|row| row.id() == life.row);
    let here = life.here;
    let mut asked = asked(&row);
    asked.at = here;
    if row.moves() {
        asked.route = vec![here, here + Vec2::new(900.0, 0.0)];
    }
    let (from, pace) = match life.she {
        "stands" => (Vec2::new(70.0, 20.0), 0.0),
        "passes" => (Vec2::new(-250.0, 45.0), tuning::WALK_SPEED),
        _ => (Vec2::new(-200.0, 3.0), tuning::WALK_SPEED),
    };
    let going = Vec2::RIGHT * pace;
    street.put_her(here + from);
    street.her.velocity = going;
    let mut event = street.make_with(&asked, life);
    let mut pushes = life.pushes.iter();
    let last = life.said.keys().last().copied().unwrap_or(0);
    for step in 0..=last {
        street.her.place += going * STEP;
        street.her.ground = HerNow::standing(street.her.place, street.her.facing).ground;
        street.view = SeenGround::around(street.her.place);
        event.mind_her(&street.her);
        let lands = AllThatLands {
            her: street.her.ground,
            her_velocity: going,
            decay_rate: 0.0,
            sensitivity: 1.0,
            total: 1.0,
            decay_taken: 0.0,
        };
        street.lands = Some(lands);
        street.around(|around| event.step(around, STEP));
        if step == 30 && row.detains_her() {
            street.tell(&mut event, &EventWord::StartTheChat);
        }
        if life.she == "touches" {
            let push = street.around(|around| event.meet_her(around));
            if push != Vec2::ZERO && pushes.next() != Some(&bits_of(push).as_str()) {
                return Some(format!("step {step}: pushes her otherwise"));
            }
        }
        if let Some(old) = life.said.get(&step) {
            for (at, (new, old)) in said(&event, &street, &lands).iter().zip(old).enumerate() {
                if !is_the_same(new, old) {
                    return Some(format!("step {step}: {} is {new}, was {old}", NAMES[at]));
                }
            }
        }
    }
    pushes.next().map(|_| "a push fewer".to_owned())
}

fn answers() -> String {
    let file = std::env::var("OLD_GAME_ANSWERS").unwrap_or_else(|_| {
        concat!(env!("CARGO_MANIFEST_DIR"), "/tests/old_game/small.txt").to_owned()
    });
    std::fs::read_to_string(&file).expect("the old game's answers")
}

#[test]
fn every_event_lives_as_the_old_games_did() {
    let text = answers();
    let lives = lives(&text);
    let table = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let table = Json::parse(&std::fs::read_to_string(table).expect("the sizes")).expect("JSON");
    let sizes = Rc::new(PictureSizes::read(&table).expect("a whole table"));
    assert!(
        lives.len() >= 30,
        "there were lives to compare: {}",
        lives.len()
    );
    let differ: Vec<String> = lives
        .iter()
        .filter_map(|life| {
            Some(format!(
                "{} {}: {}",
                life.row,
                life.she,
                differs(life, &sizes)?
            ))
        })
        .collect();
    assert!(
        differ.is_empty(),
        "{} of {} differ\n{}",
        differ.len(),
        lives.len(),
        differ.join("\n")
    );
}

#[test]
fn whoever_gets_out_stands_where_the_old_games_men_did() {
    let looks = [
        Look::FireEngine,
        Look::PoliceCar,
        Look::RiotVan,
        Look::UnmarkedVan,
    ];
    let text = answers();
    let mut asked = 0;
    for line in text.lines().filter(|line| line.starts_with("door ")) {
        let words: Vec<&str> = line.split(' ').collect();
        let look = looks[asked / 18];
        let door = VehicleDoor::of(look, place(words[2])).expect("a door");
        let whole = |word: &str| word.parse::<i64>().expect("a number");
        assert_eq!(
            door.stands_at(9.0, whole(words[3]), whole(words[4])),
            place(words[5]),
            "{line}"
        );
        assert_eq!(door.stands_proud(), number(words[6]), "{line}");
        asked += 1;
    }
    assert_eq!(asked, 72);
}
