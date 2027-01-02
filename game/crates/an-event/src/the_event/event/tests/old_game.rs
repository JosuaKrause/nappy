//! Held to what the old game's events were on open ground, as `game/recordings/an-event/ask.sh` wrote it down.
//!
//! What the chasing abilities made of the event is given from the recording, turn by turn; the walk and the departure are
//! the crate's own. **A car is in none of it**: `drives` beside this holds those. The large set is asked with `OLD_GAME_ANSWERS` naming its file.

mod drives;
mod legs;
mod walks;

use super::*;
use base::Json;
use base::floats::roundi;
use ports::{AllThatLands, BirdSeen, VehicleDoor};
use rows::event_def::Look;
use std::cell::Cell;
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
    /// Where its way had brought it when it left the world, for one that was saved and comes back.
    stood: Option<Made>,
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
    fn stand_on_its_route(&mut self, core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        if let Some(stood) = &self.stood {
            core.arrive_at(stood.place);
            core.turn_to(stood.heading);
        }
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
    fn leaves_at(&self, _core: &dyn EventState) -> Option<f64> {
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
    /// For one that lives on the drawn streets: where she is from which step on, how fast she goes and whether the old
    /// game saw a clear line to her.
    on_a_street: bool,
    hers: BTreeMap<i64, Vec<&'a str>>,
    /// When it was saved, and what the save held.
    saved: Option<(i64, Vec<&'a str>)>,
    /// The step from which the others' turns are still to come: after the save, for the one made anew.
    since: Cell<i64>,
}

impl MakesTheOthers for Life<'_> {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        if let Some(real) = crate::that_drive_or_leave::make_one_that_drives_or_leaves(kind, row) {
            return real;
        }
        let whose = format!("Event{kind:?}");
        let mut made = self.made.get(whose.as_str()).cloned().unwrap_or_default();
        let gone_by = made
            .iter()
            .filter(|one| one.step <= self.since.get())
            .count();
        let stood = made.drain(..gone_by).next_back();
        Box::new(Recorded {
            kind,
            leaves_at: self.leaves_at,
            bird_reach: self.bird_reach,
            made,
            next: 0,
            stood,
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

/// The drawn streets the lives on a street are lived on.
fn streets(text: &str) -> Vec<&str> {
    text.lines()
        .filter_map(|line| line.strip_prefix("map "))
        .collect()
}

fn lives(text: &str) -> Vec<Life<'_>> {
    let mut lives: Vec<Life<'_>> = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "event" || words[0] == "street" {
            lives.push(Life {
                row: words[1],
                she: words[2],
                here: place(words[3]),
                leaves_at: number(words[4]),
                bird_reach: number(words[5]),
                made: BTreeMap::new(),
                said: BTreeMap::new(),
                pushes: Vec::new(),
                on_a_street: words[0] == "street",
                hers: BTreeMap::new(),
                saved: None,
                since: Cell::new(-1),
            });
            continue;
        }
        let Some(life) = lives.last_mut().filter(|_| words[0] != "door") else {
            continue;
        };
        match words[0] {
            "map" => {}
            "h" => {
                life.hers
                    .insert(words[1].parse().expect("a step"), words[2..].to_vec());
            }
            "k" => life.saved = Some((words[1].parse().expect("a step"), words[2..].to_vec())),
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
fn differs(life: &Life<'_>, sizes: &Rc<PictureSizes>, drawn: &[&str]) -> Option<String> {
    let mut street = if life.on_a_street {
        Street::drawn(drawn)
    } else {
        Street::new()
    };
    street.sizes = Rc::clone(sizes);
    let row = street.row(|row| row.id() == life.row);
    let here = life.here;
    let mut asked = asked(&row);
    asked.at = here;
    asked.facing = Vec2::RIGHT;
    if row.moves() {
        asked.route = vec![here, here + Vec2::new(900.0, 0.0)];
    }
    let (from, pace) = match life.she {
        "stands" => (Vec2::new(70.0, 20.0), 0.0),
        "passes" => (Vec2::new(-250.0, 45.0), tuning::WALK_SPEED),
        _ => (Vec2::new(-200.0, 3.0), tuning::WALK_SPEED),
    };
    let mut going = Vec2::RIGHT * pace;
    street.put_her(here + from);
    street.her.velocity = going;
    let mut event = street.make_with(&asked, life);
    let mut pushes = life.pushes.iter();
    let last = life.said.keys().last().copied().unwrap_or(0);
    for step in 0..=last {
        if let Some((_, held)) = life.saved.as_ref().filter(|(at, _)| *at == step) {
            let saved = event.save();
            let hold = saved.state_of("EventHold").expect("she was held");
            let new = [
                bits(saved.age()),
                bits(saved.travelled()),
                bits(saved.noticed_at()),
                u8::from(hold.get("has_chatted").and_then(Json::as_bool) == Some(true)).to_string(),
                bits(
                    hold.get("seconds_left")
                        .and_then(Json::as_f64)
                        .unwrap_or(-1.0),
                ),
            ];
            if new
                .iter()
                .zip(held)
                .any(|(new, old)| !is_the_same(new, old))
            {
                return Some(format!("step {step}: saves {new:?}, was {held:?}"));
            }
            life.since.set(step);
            event = street.make_with(&asked, life);
            street.around(|around| event.restore(&saved, &mut around.on));
        }
        if let Some(hers) = life.hers.get(&step) {
            let at = place(hers[0]);
            going = place(hers[1]);
            street.ways.shut = match hers[2] {
                "0" => vec![base::Cell::new(
                    base::floats::floori(at.x() / street.ways.tile) as i32,
                    base::floats::floori(at.y() / street.ways.tile) as i32,
                )],
                _ => Vec::new(),
            };
            street.her.place = at;
        }
        street.her.velocity = going;
        if !life.on_a_street {
            street.her.place += going * STEP;
        }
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
        if life.she == "touches" || life.on_a_street {
            let push = street.around(|around| event.meet_her(around));
            if push != Vec2::ZERO && pushes.next() != Some(&bits_of(push).as_str()) {
                return Some(format!("step {step}: pushes her otherwise"));
            }
        }
        // A mouse waits at the wall its dash begins at. The old game's stood in the middle of its alley, on open ground 32 px
        // away, and was put at the wall in the step it set off, from which on it is the same.
        if life.row == "alley_mouse" && event.save().travelled() == 0.0 {
            assert_eq!(event.now().place, event.now().ways[0]);
            if step == last {
                return Some("it never sets off".to_owned());
            }
            continue;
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
    let drawn = streets(&text);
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
    // Where she comes walking, she is near its wall at another moment than near the middle of its alley, so it sets off at
    // another: held to the old game's is the mouse she stands beside.
    let sets_off_otherwise = |life: &&Life<'_>| life.row == "alley_mouse" && life.she != "stands";
    assert_eq!(lives.iter().filter(sets_off_otherwise).count(), 2);
    let differ: Vec<String> = lives
        .iter()
        .filter(|life| !sets_off_otherwise(life))
        .filter_map(|life| {
            Some(format!(
                "{} {}: {}",
                life.row,
                life.she,
                differs(life, &sizes, &drawn)?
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
