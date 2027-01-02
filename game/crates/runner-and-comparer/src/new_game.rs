//! The new game as the comparer plays it: the root's own [`Play`], a whole day with its events, and what it says of each
//! step under the names of `ports::fingerprint`.
//!
//! **Three groups are not said yet**, and a comparison leaves them out by name: `ground written`, `draws` and `answers`,
//! which each need an ear at a seam the root does not have.

use crate::drawn::tell_what_is_drawn;
use crate::head::Head;
use crate::runner::{Game, Given};
use crate::writer::StepBook;
use base::{Cell, Color, Rect, RunTrace, Vec2, tuning};
use day_flow::Mode;
use facts::{RunState, WorldMap as _};
use ports::fingerprint::{NO_CELL, Value};
use ports::{
    Alert, AlertSource, CrowdBody, CrowdId, EventPhase, HerKeys, HerOrder, HerPlaced, LiveEvents,
};
use rows::RunConfig;
use rows::day_spec::Section;
use saves_and_counts::Walk;
use std::rc::Rc;
use the_game::{
    City, Made, Opens, Placed, Play, Plays, RunLog, STEPS_BEFORE_THE_FIRST_DAY, Shown, StandsStill,
    run_config, run_of,
};

use Value::{F32, F64, I32, U8, U32};

const UNSAID: [&str; 3] = ["ground written", "draws", "answers"];

/// How far past the picture what is drawn is said: a tile.
const PAST_THE_PICTURE: f64 = 32.0;

/// The dev flags of a recorded walk that the new game reads, each as the old one does.
const READ: [&str; 22] = [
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
    "start-escape",
];

/// Those that change nothing here: who walked, since the walk itself holds what was pressed, and what is shown or kept.
const CHANGES_NOTHING: [&str; 14] = [
    "route",
    "walk",
    "smooth-walk",
    "flee",
    "press",
    "tap",
    "screenshot",
    "after",
    "steady-camera",
    "no-title",
    "no-focus-pause",
    "no-save",
    "no-telemetry",
    "player-view",
];

/// How long her door may take to open and to let her out.
const MOST_STEPS_AT_HER_DOOR: u32 = 600;

/// The game, with no day before [`Game::begin`].
#[derive(Default)]
pub struct NewGame {
    play: Option<Play>,
    /// The meters and the button over it.
    shown: Option<Shown>,
    delta: f64,
    /// Whether the key to run is held in this step.
    runs: bool,
    /// She was led out of the city already as this step began.
    was_led_out: bool,
    /// The building's exit was reached in the picture after this step: the city stands behind the black, and was gone on into.
    is_out_of_the_building: bool,
    steps: u32,
    planned: Vec<String>,
    /// The section, and whether it was over, as the plans were written last; nothing where a walk is to come.
    planned_for: Option<(i64, bool)>,
}

/// Every event the day has planned by now, then the ground of the city, in the form of `say_plans()` of
/// `game/recordings/steps/state.gd`.
fn all_that_is_planned(play: &Play) -> Vec<String> {
    let hex = |bytes: &[u8]| bytes.iter().map(|byte| format!("{byte:02x}")).collect();
    let line_of = |plan: &facts::EventPlan| {
        let places = [plan.placed_at(), plan.faces()];
        let places = places.iter().chain(plan.walks());
        let places = places.flat_map(|at| [at.x.to_le_bytes(), at.y.to_le_bytes()]);
        let times = [
            plan.first_comes_in(),
            plan.comes_again_every(),
            plan.arrives_aged(),
        ];
        let places: String = hex(&places.flatten().collect::<Vec<u8>>());
        let times: String = hex(&times.map(f64::to_le_bytes).concat());
        let (row, role, mast) = (plan.row_id(), plan.role() as i64, plan.mast_id());
        format!("{row}\t{role}\t{mast}\t{places}\t{times}")
    };
    let plans = play.events().plans().plans().iter();
    let mut said: Vec<String> = plans.map(line_of).collect();
    if play.day().flow().spec().section_kind() == Section::Building {
        return said;
    }
    let city = play.city().now();
    let size = city.size_in_tiles();
    let is_open = |x, y| city.is_open(Cell::new(x, y));
    let row = |y| (0..size.x).map(move |x| if is_open(x, y) { '.' } else { '#' });
    said.extend((0..size.y).map(|y| row(y).collect::<String>()));
    said
}

/// Presses the continue of each screen that stands before the next walk of the escape: a section's loss, and its brief.
fn go_on_past_the_screens(play: &mut Play) {
    while matches!(play.flow().mode(), Mode::SectionLost | Mode::Brief) {
        play.go_on_from(play.flow().mode().number());
    }
}

/// Won at the tunnel or the bridge, she is led on until the last screen comes.
fn is_led_out(play: &Play) -> bool {
    play.flow().mode() == Mode::Epilogue && !play.is_the_evening_due()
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

/// The day of a head as it begins: at once hers on a fresh run, behind her door on one that goes on.
fn play_of(
    head: &Head,
    (config, query): (&RunConfig, &str),
    made: &Rc<Made>,
) -> Result<Play, String> {
    let mut trace = RunTrace::new();
    let (run, opens) = if head.run == "-" {
        let mut run = run_of(head.seed, config);
        run.header_mut().set_day(i64::from(head.day));
        let opens = if config.starts_in_the_escape() {
            Opens::AtItsBrief
        } else {
            Opens::OnHerWalk
        };
        (run, opens)
    } else {
        let mut run = RunState::new();
        saves_and_counts::read(&mut run, &head.run).ok_or("no save says the run it begins on")?;
        let is_in_the_escape = run.facts().escape_section() != 0;
        let opens = if is_in_the_escape {
            Opens::AtItsBrief
        } else {
            Opens::AtHerDoor
        };
        (run, opens)
    };
    let city = City::of_a_seed(head.seed, config, made, &mut trace)?;
    let mut log = RunLog::default();
    log.open(false, "-", "-", config);
    let plays = Plays {
        opens,
        clock: Rc::new(StandsStill),
        steps_before: STEPS_BEFORE_THE_FIRST_DAY,
        log,
    };
    let (config, made) = (config.clone(), Rc::clone(made));
    let mut play = Play::begin(plays, config, made, run, city, query);
    go_on_past_the_screens(&mut play);
    Ok(play)
}

impl Game for NewGame {
    fn begin(&mut self, head: &Head) -> Result<(), String> {
        let (config, query) = settings_of(&head.settings)?;
        // The robber of a mark stands nearer to it than when the walks were recorded; all else of them is held.
        let made = Made::of(&the_game::table_of_the_checkout())?;
        let made = Rc::new(made.with_the_old_games_mark_guards());
        let mut shown = Shown::new(&config, &made);
        self.delta = 1.0 / f64::from(head.steps_a_second);
        let begun = || play_of(head, (&config, &query), &made);
        let mut play = begun()?;
        // A run that goes on begins behind her door. The step in which she is out is the walk's first, which nobody knows
        // before it is taken: so it is counted once and the same morning made anew.
        let mut steps = 0;
        while !play.is_she_walked() {
            if steps == MOST_STEPS_AT_HER_DOOR {
                return Err("she never comes out of her door".to_owned());
            }
            play.step(self.delta, HerKeys::default());
            steps += 1;
        }
        if steps > 0 {
            play = begun()?;
            for _ in 1..steps {
                play.step(self.delta, HerKeys::default());
                shown.follow(self.delta, &mut play);
            }
        }
        (self.play, self.shown) = (Some(play), Some(shown));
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
        self.was_led_out = is_led_out(play);
        play.step_to(self.delta, given.keys, at.as_ref());
        self.steps += 1;
        let section = play.day().flow().spec().section_kind() as i64;
        let now = Some((section, play.end().is_some()));
        if std::mem::replace(&mut self.planned_for, now) != now {
            self.planned.push(format!("== step {}", self.steps));
            self.planned.extend(all_that_is_planned(play));
        }
        play.end().is_none() || is_led_out(play)
    }

    fn goes_on(&mut self) -> bool {
        let (Some(play), Some(shown)) = (&mut self.play, &mut self.shown) else {
            return false;
        };
        if play.flow().mode() != Mode::SectionLost {
            return false;
        }
        go_on_past_the_screens(play);
        shown.goes_on();
        self.planned_for = None;
        true
    }

    fn log(&mut self) -> Vec<String> {
        self.play.as_mut().map_or_else(Vec::new, Play::take_lines)
    }

    fn plans(&self) -> Vec<String> {
        self.planned.clone()
    }

    fn run_left(&self) -> String {
        saves_and_counts::file_text(self.play().run(), Walk::Nothing, "-")
    }

    fn tell(&mut self, book: &mut StepBook) {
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
        self.take_the_picture();
        self.tell_what_is_drawn(book);
    }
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

    /// The picture after the step, which the old game takes once for each step of a recorded walk. The doors of the building
    /// go by pictures too, so whoever stood in one is behind it from here on.
    fn take_the_picture(&mut self) {
        let (Some(play), Some(shown)) = (&mut self.play, &mut self.shown) else {
            return;
        };
        self.is_out_of_the_building = play.go_through_the_doors(self.delta);
        if self.is_out_of_the_building {
            go_on_past_the_screens(play);
            shown.goes_on();
        }
        shown.follow(self.delta, play);
    }

    /// Everything where the step took it, and nothing in a walk's last step or behind the black of the building's exit, whose
    /// pictures nobody sees.
    fn tell_what_is_drawn(&self, book: &mut StepBook) {
        let play = self.play();
        let is_led_on = self.was_led_out && is_led_out(play);
        if play.end().is_some() && !is_led_on || self.is_out_of_the_building {
            book.begin("drawn");
            return;
        }
        let half = tuning::VIEW_HALF_EXTENT;
        let view = Rect::at(play.day().her().camera().place() - half, half * 2.0);
        let view = view.grow(PAST_THE_PICTURE);
        let list = play.last_drawn();
        let light = if play.day().flow().spec().section_kind() == Section::Building {
            list.now().light
        } else {
            Color::WHITE
        };
        tell_what_is_drawn((list, light), play.pictures(), view, book);
    }

    fn tell_of_the_events(&self, book: &mut StepBook) {
        let play = self.play();
        let events = play.events();
        let (living, her) = (events.living(), play.day().her().now().place);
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
                F64(play.read_her_ground(|ground| living.gives_alone(*id, ground, her))),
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
