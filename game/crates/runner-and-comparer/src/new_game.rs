//! The new game as the comparer plays it: the root's own [`Play`], a whole day with its events, and what it says of each
//! step under the names of `ports::fingerprint`.
//!
//! **Three groups are not said yet**, and a comparison leaves them out by name: `ground written`, `draws` and `answers`,
//! which each need an ear at a seam the root does not have.

use crate::drawn::tell_what_is_drawn;
use crate::head::Head;
use crate::runner::{Game, Given};
use crate::writer::StepBook;
use base::{Json, Rect, RunTrace, Vec2, tuning};
use facts::RunState;
use ports::fingerprint::{NO_CELL, Value};
use ports::{Alert, AlertSource, CrowdBody, CrowdId, EventPhase, HerOrder, HerPlaced, LiveEvents};
use rows::RunConfig;
use std::rc::Rc;
use the_game::{
    City, Made, Opens, Placed, Play, Plays, Sent, Shown, StandsStill, run_config, run_of,
};

use Value::{F32, F64, I32, U8, U32};

const UNSAID: [&str; 3] = ["ground written", "draws", "answers"];

/// How far past the picture what is drawn is said: a tile.
const PAST_THE_PICTURE: f64 = 32.0;

/// The old game's city takes two steps before a day begun by its dev flags is put down in it. The crowd counts them.
const OLD_STEPS_BEFORE_A_DAY: u32 = 2;

/// The dev flags of a recorded walk that the new game reads, each as the old one does.
const READ: [&str; 21] = [
    "seed",
    "day",
    "parent",
    "hard",
    "nerves",
    "tasks",
    "meters",
    "blackout",
    "invincible",
    "day-length",
    "daylight",
    "step-rate",
    "lead-grows",
    "block",
    "tile",
    "streets-up",
    "streets-across",
    "house-rows",
    "archways",
    "roof-reach",
    "up-the-screen",
];

/// Those that change nothing here: who walked, since the walk itself holds what was pressed, and what is shown or kept.
const CHANGES_NOTHING: [&str; 12] = [
    "route",
    "walk",
    "smooth-walk",
    "flee",
    "press",
    "tap",
    "steady-camera",
    "no-title",
    "no-focus-pause",
    "no-save",
    "no-telemetry",
    "player-view",
];

/// The game, with no day before [`Game::begin`].
#[derive(Default)]
pub struct NewGame {
    play: Option<Play>,
    /// The meters and the button over it.
    shown: Option<Shown>,
    delta: f64,
    /// Whether the key to run is held in this step.
    runs: bool,
    /// What the resistance sent, its tasks and the rest.
    sent: Vec<(u32, Sent)>,
}

/// The lines of what was sent: the step, what was done, a word, and places by their bits, with tabs between.
fn sent_of(text: &str) -> Option<Vec<(u32, Sent)>> {
    let place = |bits: &str| {
        let part = |from: usize| {
            let part = u32::from_str_radix(bits.get(from..from + 8)?, 16).ok()?;
            Some(f32::from_bits(part.swap_bytes()))
        };
        Some(Vec2 {
            x: part(0)?,
            y: part(8)?,
        })
    };
    let line = |line: &str| {
        let [step, what, word, places] = line.split('\t').collect::<Vec<_>>()[..] else {
            return None;
        };
        let starts = (0..places.len()).step_by(16);
        let places: Option<Vec<Vec2>> = starts.map(|from| place(places.get(from..)?)).collect();
        let sent = match (what, &places?[..]) {
            ("draws", &[at]) => Sent::Draws {
                at,
                reach: word.parse().ok()?,
            },
            ("spawns", &[at, facing, ref way @ ..]) => Sent::Spawns {
                row: word.to_owned(),
                at,
                facing,
                way: way.to_vec(),
            },
            ("goes in", []) => Sent::GoesIn(word.parse().ok()?),
            ("retires", []) => Sent::Retires(word.parse().ok()?),
            _ => return None,
        };
        Some((step.parse().ok()?, sent))
    };
    text.lines().map(line).collect()
}

/// What of `sent` stands in for the tasks: all but the neighbor who leaves for work on the mornings before he waits at one,
/// whom the new game sends itself. He is the first who comes on such a day, up to the word that he goes in at a door.
fn of_the_tasks(sent: Vec<(u32, Sent)>, day: i64) -> Vec<(u32, Sent)> {
    if day >= rows::resistance_steps::NEIGHBOR_DAY {
        return sent;
    }
    let goes_in = |(step, sent): &(u32, Sent)| *step == 0 && *sent == Sent::GoesIn(0);
    let Some(his) = sent.iter().position(goes_in) else {
        return sent;
    };
    let behind_him = sent.into_iter().skip(his + 1);
    let numbered = behind_him.map(|(step, sent)| {
        let sent = match sent {
            Sent::GoesIn(who) => Sent::GoesIn(who - 1),
            Sent::Retires(who) => Sent::Retires(who - 1),
            Sent::Draws { .. } | Sent::Spawns { .. } => sent,
        };
        (step, sent)
    });
    numbered.collect()
}

impl NewGame {
    fn play(&self) -> &Play {
        self.play.as_ref().expect("a day is begun before its steps")
    }
}

/// The settings of the root by the dev flags of a head, with the words of a page's address it was made of. **A flag nobody
/// reads is refused by its name**, and so is one whose value says nothing: let pass, it would play another day.
fn settings_of(flags: &str) -> Result<(RunConfig, String), String> {
    let query = query_of(flags);
    let names = query.split('&').filter(|word| !word.is_empty());
    let names = names.map(|word| word.split_once('=').map_or(word, |(name, _)| name));
    let is_known = |name: &str| READ.contains(&name) || CHANGES_NOTHING.contains(&name);
    let unread: Vec<String> = names
        .filter(|name| !is_known(name))
        .map(|name| format!("--{name}"))
        .collect();
    if !unread.is_empty() {
        let unread = unread.join(", ");
        return Err(format!("the new game does not read {unread} yet"));
    }
    // A recording is made with no window, where the old game's camera is the steady one.
    let query = query_of(&format!("{flags} --steady-camera"));
    let config = run_config(&query);
    let mut refused = config.refused_flags().to_vec();
    if !config.settings_refusal().is_empty() {
        refused.push(config.settings_refusal().to_owned());
    }
    if refused.is_empty() {
        Ok((config, query))
    } else {
        Err(format!(
            "a flag of the walk is refused: {}",
            refused.join(", ")
        ))
    }
}

/// The dev flags of a head as the words of a page's address, which the root reads its settings from.
fn query_of(settings: &str) -> String {
    let flags = settings.split("--").map(str::trim);
    let flags = flags.filter(|flag| !matches!(*flag, "" | "-"));
    let as_a_word = |flag: &str| {
        let mut words = flag.split(' ');
        let name = words.next().unwrap_or_default();
        let values: Vec<&str> = words.collect();
        if values.is_empty() {
            name.to_owned()
        } else {
            format!("{name}={}", values.join(","))
        }
    };
    flags.map(as_a_word).collect::<Vec<_>>().join("&")
}

impl Game for NewGame {
    fn takes_what_was_sent(&mut self, text: &str) -> Result<(), String> {
        self.sent = sent_of(text).ok_or("a line in it is not one of what was sent")?;
        Ok(())
    }

    fn begin(&mut self, head: &Head) -> Result<(), String> {
        let (config, query) = settings_of(&head.settings)?;
        let made = Rc::new(Made::of(&the_game::table_of_the_checkout())?);
        let mut trace = RunTrace::new();
        let run = if head.run == "-" {
            let mut run = run_of(head.seed, &config);
            run.header_mut().set_day(i64::from(head.day));
            run
        } else {
            let saved = Json::parse(&head.run).map_err(|_| "the run is no JSON")?;
            run_of_a_save(&saved)?
        };
        let city = City::of_a_seed(head.seed, &config, &made, &mut trace)?;
        let plays = Plays {
            opens: Opens::OnHerWalk,
            clock: Rc::new(StandsStill),
            steps_before: OLD_STEPS_BEFORE_A_DAY,
        };
        self.shown = Some(Shown::new(&config, &made));
        let mut play = Play::begin(plays, config, made, run, city, &query);
        let sent = std::mem::take(&mut self.sent);
        play.stand_in_for_the_tasks(of_the_tasks(sent, i64::from(head.day)));
        self.play = Some(play);
        self.delta = 1.0 / f64::from(head.steps_a_second);
        Ok(())
    }

    fn step(&mut self, given: &Given) -> bool {
        let at = given.her.map(|her| Placed {
            her: HerPlaced {
                place: her.place,
                facing: her.facing,
                velocity: her.velocity,
                run_excess: her.run_excess,
                stride: her.stride,
            },
            camera: her.camera,
            camera_margin: her.camera_margin,
        });
        self.runs = given.keys.runs;
        let play = self.play.as_mut().expect("a day is begun before its steps");
        play.step_to(self.delta, given.keys, at.as_ref());
        // The old game looks once a picture, and a recorded walk has a picture for each step.
        let shown = self.shown.as_mut();
        let shown = shown.expect("made with the day");
        shown.follow(self.delta, play);
        play.end().is_none()
    }

    fn tell(&self, book: &mut StepBook) {
        let play = self.play();
        self.tell_of_her(book);
        let baby = play.day().baby().now();
        book.begin("baby");
        book.thing(&[
            F64(baby.excitement),
            F64(baby.sleepiness),
            F64(baby.incoming),
            F64(baby.decay),
            U8(baby.state as u8),
        ]);
        let (day, run) = (play.day(), play.run());
        book.begin("day");
        book.thing(&[
            U8(day.phase() as u8),
            F64(day.seconds_left()),
            I32(run.header().nerves() as i32),
            I32(run.resistance().progress() as i32),
            U32(play.events().owed()),
        ]);
        book.begin("orders to her");
        for order in play.carried_out() {
            book.thing(&an_order(order));
        }
        self.tell_of_the_crowd(book);
        self.tell_of_the_events(book);
        self.tell_what_is_drawn(book);
        book.begin("told");
        for told in play.told() {
            if !told.signal().is_empty() {
                let said = [told.signal().to_owned(), told.about()];
                let said = said.map(|word| book.word(&word));
                book.thing(&said);
            }
        }
        for group in UNSAID {
            book.does_not_say(group);
        }
    }
}

/// The run a save holds.
fn run_of_a_save(_: &Json) -> Result<RunState, String> {
    Err("a walk that begins on a saved run is not played yet: only a fresh run".to_owned())
}

fn alert(level: Alert) -> u8 {
    match level {
        Alert::None => 0,
        Alert::Soon => 1,
        Alert::Now => 2,
    }
}

/// The line of an order in [`HerOrder`], and its numbers in the order they stand there.
fn an_order(order: &HerOrder) -> [Value; 5] {
    let by = |source: AlertSource| match source {
        AlertSource::Crowd => 0.0,
        AlertSource::Events => 1.0,
    };
    let (which, numbers): (u8, [f64; 4]) = match *order {
        HerOrder::Shove(push) => (0, [push.x(), push.y(), 0.0, 0.0]),
        HerOrder::Detain(seconds) => (1, [seconds, 0.0, 0.0, 0.0]),
        HerOrder::Lead(to, seconds) => (2, [to.x(), to.y(), seconds, 0.0]),
        HerOrder::Release => (3, [0.0; 4]),
        HerOrder::TeleportTo(at) => (4, [at.x(), at.y(), 0.0, 0.0]),
        HerOrder::ResetAt(at, facing) => (5, [at.x(), at.y(), facing.x(), facing.y()]),
        HerOrder::ComeFromBehind { inside, .. } => (6, [inside.x(), inside.y(), 0.0, 0.0]),
        HerOrder::HideForInspection => (7, [0.0; 4]),
        HerOrder::ShowAfterInspection => (8, [0.0; 4]),
        HerOrder::FocusCameraOn(at) => (9, [at.x(), at.y(), 0.0, 0.0]),
        HerOrder::ReleaseCameraFocus => (10, [0.0; 4]),
        HerOrder::ShakeTheView(share) => (11, [share, 0.0, 0.0, 0.0]),
        HerOrder::Warn(level, seconds, source) => {
            (12, [f64::from(alert(level)), seconds, by(source), 0.0])
        }
        HerOrder::StandDown(source) => (13, [by(source), 0.0, 0.0, 0.0]),
        HerOrder::MuteAlert(is_muted) => (14, [f64::from(u8::from(is_muted)), 0.0, 0.0, 0.0]),
        HerOrder::GoIntoTheDark(seconds) => (15, [seconds, 0.0, 0.0, 0.0]),
    };
    let [first, second, third, fourth] = numbers;
    [U8(which), F64(first), F64(second), F64(third), F64(fourth)]
}

fn bits(said: &[bool]) -> Value {
    let each = said.iter().zip(0_u8..);
    U8(each.fold(0, |all, (is_so, at)| all | u8::from(*is_so) << at))
}

/// A phase's line in [`EventPhase`].
fn phase(phase: EventPhase) -> u8 {
    match phase {
        EventPhase::Waiting => 0,
        EventPhase::Telegraphing => 1,
        EventPhase::Running => 2,
        EventPhase::Stopped => 3,
        EventPhase::Parked => 4,
        EventPhase::BarrierAlone => 5,
        EventPhase::Leaving => 6,
        EventPhase::Gone => 7,
    }
}

impl NewGame {
    fn tell_of_her(&self, book: &mut StepBook) {
        let her = self.play().day().her();
        let (now, camera) = (her.now(), her.camera());
        let given = |at: Vec2| [F32(at.x), F32(at.y)];
        let [place, facing, velocity] = [now.place, now.facing, now.velocity].map(given);
        let [at_x, at_y] = given(camera.place());
        let (stride, margin) = (her.seen().stride, camera.margin());
        book.begin("given");
        book.thing(&[
            F32(now.keys.x),
            F32(now.keys.y),
            U8(u8::from(self.runs)),
            place[0],
            place[1],
            facing[0],
            facing[1],
            velocity[0],
            velocity[1],
            F64(now.run_excess),
            F64(stride),
            at_x,
            at_y,
            F64(margin),
        ]);
        let hold = &now.hold;
        book.begin("her");
        book.thing(&[
            place[0],
            place[1],
            facing[0],
            facing[1],
            velocity[0],
            velocity[1],
            F64(now.run_excess),
            bits(&[hold.detained_for > 0.0, hold.led.is_some(), hold.is_hidden]),
            U8(alert(now.alert)),
            F64(stride),
        ]);
        book.begin("camera");
        book.thing(&[at_x, at_y, F64(margin)]);
    }

    fn tell_of_the_crowd(&self, book: &mut StepBook) {
        let play = self.play();
        let is_a_car = |body: &&dyn CrowdBody| matches!(body.now().id, CrowdId::Car(_));
        let bodies = || play.people().crowd().everybody();
        book.begin("walkers");
        for walker in bodies().filter(|body| !is_a_car(body)) {
            let (body, kept) = (walker.now(), walker.is_kept());
            let on = play.city().now().tile_type_at_world(body.place);
            book.thing(&[
                F32(body.place.x),
                F32(body.place.y),
                F32(body.velocity.x),
                F32(body.velocity.y),
                F64(body.speed),
                I32(body.lane.0),
                bits(&[
                    body.is_held_back,
                    kept.at_a_hut,
                    kept.inside_a_hut,
                    kept.at_a_curb,
                    facts::Tile::is_road(on),
                ]),
            ]);
        }
        book.begin("cars");
        for car in bodies().filter(is_a_car) {
            let body = car.now();
            let turn = body.turn.as_ref().map(|turn| turn.covered);
            let held = body.box_held.map(|(at, _)| at);
            book.thing(&[
                F32(body.place.x),
                F32(body.place.y),
                F32(body.heading.x),
                F32(body.heading.y),
                F64(body.speed),
                I32(body.lane.0),
                F64(turn.unwrap_or(-1.0)),
                I32(held.map_or(NO_CELL, |at| at.x)),
                I32(held.map_or(NO_CELL, |at| at.y)),
                bits(&[
                    body.is_held_back,
                    car.is_startled(),
                    body.waits_for_people,
                    car.is_kept().for_her,
                ]),
            ]);
        }
    }

    /// Everything where the step took it, and nothing in a day's last step, whose picture nobody sees.
    fn tell_what_is_drawn(&self, book: &mut StepBook) {
        let play = self.play();
        if play.end().is_some() {
            book.begin("drawn");
            return;
        }
        let half = tuning::VIEW_HALF_EXTENT;
        let view = Rect::at(play.day().her().camera().place() - half, half * 2.0);
        let view = view.grow(PAST_THE_PICTURE);
        tell_what_is_drawn(play.last_drawn(), play.pictures(), view, book);
    }

    fn tell_of_the_events(&self, book: &mut StepBook) {
        let play = self.play();
        let events = play.events();
        let (living, her) = (events.living(), play.day().her().now().place);
        let city = play.city().now();
        book.begin("events");
        for id in living.ids() {
            let Some(seen) = LiveEvents::seen(living, *id) else {
                continue;
            };
            let row = book.word(seen.row.id());
            let birds = seen.flock.iter();
            let flock = birds.fold(Vec2::ZERO, |sum, bird| sum + (seen.place + bird.place));
            book.thing(&[
                row,
                F32(seen.place.x),
                F32(seen.place.y),
                F32(seen.facing.x),
                F32(seen.facing.y),
                U8(phase(seen.phase)),
                F64(seen.age),
                F64(seen.travelled),
                F64(seen.intensity),
                F64(living.gives_alone(*id, &city, her)),
                F32(flock.x),
                F32(flock.y),
            ]);
        }
        book.begin("warnings");
        for badge in events.manager().warnings().badges() {
            let row = book.word(badge.row.id());
            book.thing(&[
                row,
                F32(badge.points_at.x),
                F32(badge.points_at.y),
                F64(badge.seconds_left),
            ]);
        }
    }
}

#[cfg(test)]
mod tests;
