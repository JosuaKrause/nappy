//! A scene played: its own walk pressed tick by tick, what it asks for looked at on the ticks it names, and a verdict.
//! Replaces the playing half of `src/dev/scene_recipe_runtime.gd`.
//!
//! **A tick is a step of the game.** What is held on tick `n` is pressed before the step that makes it tick `n + 1`, and an
//! observation of tick `n` looks at the world as that tick has left it; tick 0 is the scene as it stands. The first
//! observation that is not met ends the play, as the old game's did.

mod stretch_watch;
mod task_names;

pub use stretch_watch::{SeenToJump, WaitsInTheVoid};

use crate::crowd_watch::{Counted, CrowdWatch};
use crate::stand::Placed;
use crate::value::{flag, list, number, object, text};
use crate::{BuiltWith, Recipe, SceneCity, SceneDay, WalkWords};
use base::screen::DESIGN_SIZE;
use base::{Cell, CellRect, Json, OrderedMap, Rect, Vec2, tuning};
use facts::{EventId, Today};
use ports::{Crowd as _, CrowdId, EventNow, EventPhase, LiveEvents as _, RouteBag};
use resistance::PinnedTask;
use rigs::script::{Plan, parse};
use rows::RunConfig;
use std::rc::Rc;
use stretch_watch::{PICTURE_REACH, StretchWatch};
use task_names::{Goes, Offered, TaskNames, Thing};
use the_game::{
    Actor, City, CrowdOfAScene, Made, OnAScene, Play, Plays, SceneDawn, Staged, StagedEvent,
    Stages, run_of,
};

/// How many steps the game takes in a second.
const TICKS_PER_SECOND: i64 = 30;
/// How many pictures the old game drew in a step where it checked its scenes: a held event was walked on by the picture.
const PICTURES_A_STEP: u32 = 2;
/// How far inside the picture's edge a thing has to be to count as in it, in px of the screen.
const INSIDE_THE_EDGE: f64 = 20.0;
/// How far a named thing has to go in a tick to have moved, in px.
const MOVED: f64 = 0.01;
/// How far to each side what is no event is taken to be drawn.
const HALF_A_TILE: f64 = 16.0;
/// How far a task's thing is drawn to each side of its place, in tiles.
const HALF_A_TASK: Vec2 = Vec2 {
    x: 3.0 * 32.0,
    y: 4.0 * 32.0,
};
/// Before the name of a row: the first live event of it, whoever brought it.
const ROW: &str = "row:";

/// The words of a walk as the part `rigs` reads them.
#[derive(Clone, Copy, Debug, Default)]
pub struct ScriptedWalks;

impl WalkWords for ScriptedWalks {
    fn reads(&self, script: &str) -> bool {
        parse(script).is_some()
    }
}

/// One observation, answered.
#[derive(Clone, Debug, PartialEq)]
pub struct Observed {
    pub tick: i64,
    pub subject: String,
    pub condition: String,
    pub is_met: bool,
    /// Where she was.
    pub her_at: Vec2,
    /// Where what was asked about was, `None` where it was nowhere.
    pub at: Option<Vec2>,
    /// What more there is to say: what the crowd did, or on which tick somebody was first seen.
    pub said: Option<String>,
}

/// How a play ended.
#[derive(Clone, Debug, PartialEq)]
pub struct Verdict {
    /// It came to its last tick with everything met.
    pub is_whole: bool,
    /// The tick it ended on.
    pub tick: i64,
    pub observed: Vec<Observed>,
    /// Why it stopped where nothing it asked for was missing.
    pub stopped_by: Option<String>,
    /// Who waited for her where the scene has no ground.
    pub in_the_void: Vec<WaitsInTheVoid>,
    /// Who of the crowd came or went where she could see it.
    pub seen_to_jump: Vec<SeenToJump>,
}

impl Verdict {
    /// What the program that played it ends with: 0 for a scene that came to its end, 1 for every other.
    pub fn exit_code(&self) -> i32 {
        i32::from(!self.is_whole)
    }

    /// Whether the scene is as it is meant to be: it came to its end, and nothing in it gave away that it is a piece of a
    /// city.
    pub fn passes(&self) -> bool {
        self.is_whole && self.in_the_void.is_empty() && self.seen_to_jump.is_empty()
    }
}

/// A recipe in its city, as the root asks it.
struct Stood<'a> {
    recipe: &'a Recipe,
    city: &'a SceneCity,
    with: BuiltWith<'a>,
}

/// The way a facing or a heading of a file names.
fn way(word: &str) -> Vec2 {
    match word {
        "north" => Vec2::UP,
        "east" => Vec2::RIGHT,
        "west" => Vec2::LEFT,
        _ => Vec2::DOWN,
    }
}

fn number_of(from: &Json, key: &str, otherwise: f64) -> f64 {
    from.get(key).and_then(number).unwrap_or(otherwise)
}

impl Stages for Stood<'_> {
    fn emptied_pits(&self) -> &[Cell] {
        self.city.emptied_pits()
    }

    fn roofs(&self) -> Vec<(CellRect, Vec<(String, Cell)>)> {
        let whole = |value: &Json, index: usize| crate::value::whole_at(Some(value), index) as i32;
        let cell =
            |value: &Json, from: usize| Cell::new(whole(value, from), whole(value, from + 1));
        let roofs = list(object(self.recipe.played(), "setup"), "roof_fixtures");
        let roofs = roofs.iter().map(|roof| {
            let lot = roof.get("lot").unwrap_or(&Json::Null);
            let fixtures = list(roof, "fixtures").iter();
            let fixtures = fixtures.map(|one| {
                let at = one.get("cell").unwrap_or(&Json::Null);
                (text(one, "kind").to_owned(), cell(at, 0))
            });
            (CellRect::at(cell(lot, 0), cell(lot, 2)), fixtures.collect())
        });
        roofs.collect()
    }

    fn stand(&self, today: &mut Today, dawn: SceneDawn<'_>) -> Result<Staged, Vec<String>> {
        let day = SceneDay {
            spec: dawn.spec,
            run: dawn.run,
            streets: dawn.streets,
            leave_alone: dawn.leave_alone,
            poster_walls: dawn.poster_walls,
        };
        let stood = self.recipe.stand(self.city, today, self.with, day)?;
        let setup = object(self.recipe.played(), "setup");
        let (player, background) = (object(setup, "player"), object(setup, "background"));
        let actors = self.actors(list(setup, "actors"))?;
        let facing = player.get("facing").and_then(Json::as_str);
        let events = stood.events.into_iter().map(|event| StagedEvent {
            name: event.name,
            at: event.at,
            is_held: event.is_held,
            charges: event.charges,
        });
        let posters = stood.posters.into_iter();
        let task = self.task()?;
        Ok(Staged {
            starts_at: stood.starts_at,
            facing: way(facing.unwrap_or("south")),
            region: stood.region,
            plans: stood.plans,
            events: events.collect(),
            posters: posters.map(|(tile, kind)| (tile, kind as i64)).collect(),
            column: stood.column,
            crowd: CrowdOfAScene {
                is_out: flag(background, "crowd"),
                is_the_citys: text(background, "crowd_scope") == "city",
                walkers_uniformly: flag(background, "uniform_walkers"),
                walkers_by: number_of(background, "walker_multiplier", 1.0),
            },
            actors,
            signal_time: number_of(setup, "signal_time", 0.0),
            is_dark: flag(object(setup, "progression"), "blackout"),
            route_bag: self.route_bag(),
            task,
            sleep: number_of(player, "sleep", 0.0),
            excitement: number_of(player, "excitement", 0.0),
        })
    }
}

impl Stood<'_> {
    /// The day's task as the file pins it, `None` where it asks for none.
    fn task(&self) -> Result<Option<PinnedTask>, Vec<String>> {
        let setup = object(self.recipe.played(), "setup");
        let Some(task) = setup.get("task") else {
            return Ok(None);
        };
        let places = Placed::of(self.city);
        let mut errors = Vec::new();
        let mut pinned = |what: &str| {
            let at = task.get(what)?;
            places.position(Some(at), &mut errors)
        };
        let task = PinnedTask {
            mark: pinned("mark"),
            neighbor: pinned("neighbor"),
        };
        if errors.is_empty() {
            Ok(Some(task))
        } else {
            Err(errors)
        }
    }

    /// What her route is owed, `None` where the file owes it nothing. Every row it names is one of the catalogue: the
    /// reading has refused the others.
    fn route_bag(&self) -> Option<RouteBag> {
        let bag = object(self.recipe.played(), "setup").get("route_bag")?;
        let rows = |of: &str| -> Vec<_> {
            let named = list(bag, of).iter().filter_map(Json::as_str);
            named.filter_map(|id| self.with.rows.by_id(id)).collect()
        };
        let (marbles, before) = (rows("marbles"), rows("pre_bag"));
        let all = (marbles.len() + before.len()) as f64;
        Some(RouteBag {
            owed: number_of(bag, "owed", all) as u32,
            first_after: bag.get("first_after").and_then(number),
            marbles,
            before,
        })
    }

    /// Whoever the file names on the street. One at a place that is none ends them, one off the scene is left out, and both
    /// are told.
    fn actors(&self, listed: &[Json]) -> Result<Vec<Actor>, Vec<String>> {
        let places = Placed::of(self.city);
        let (mut actors, mut errors) = (Vec::new(), Vec::new());
        for entry in listed {
            let name = text(entry, "name");
            let Some(at) = places.position(entry.get("at"), &mut errors) else {
                break;
            };
            if !places.holds(at) {
                errors.push(format!("actor {name} is outside authored bounds"));
                continue;
            }
            actors.push(Actor {
                name: name.to_owned(),
                is_a_car: text(entry, "kind") == "car",
                at,
                heading: way(text(entry, "direction")),
                speed: entry
                    .get("speed")
                    .and_then(number)
                    .filter(|speed| *speed >= 0.0),
                seed: base::hash::hash_text(&format!("actor:{name}")),
            });
        }
        if errors.is_empty() {
            Ok(actors)
        } else {
            Err(errors)
        }
    }
}

/// Whom an observation asks about.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Whom {
    Her,
    Event(EventId),
    Crowd(CrowdId),
    /// The chalk mark, or the task it names.
    Of(Thing),
}

/// A scene under way.
pub struct Playing<'a> {
    recipe: &'a Recipe,
    city: &'a SceneCity,
    play: Play,
    named: Vec<(String, OnAScene)>,
    /// `None` in a scene without a task.
    task: Option<TaskNames>,
    stretch: StretchWatch,
    held: Vec<EventId>,
    relentless: Vec<EventId>,
    plan: Plan,
    tick: i64,
    last_tick: i64,
    /// By the observation's place in the file.
    crowds: Vec<(usize, CrowdWatch)>,
    /// Where each of those named was on the tick before.
    were: OrderedMap<String, Vec2>,
    /// The first tick in which each one an `appeared` asks about was seen.
    appeared: OrderedMap<String, i64>,
    observed: Vec<Observed>,
    /// Where the fixed camera stands.
    fixed: Option<Vec2>,
    ended: Option<Verdict>,
}

impl<'a> Playing<'a> {
    /// Stands `recipe` in its `city` and looks at it once, before anything moves; or says why it does not stand.
    pub fn begin(
        recipe: &'a Recipe,
        city: &'a SceneCity,
        with: BuiltWith<'a>,
        config: &RunConfig,
        (made, plays): (Rc<Made>, Plays),
    ) -> Result<Self, Vec<String>> {
        let played = recipe.played();
        let (setup, playback) = (object(played, "setup"), object(played, "playback"));
        let config = config.with_recipe(Some(played));
        // The file's own seed: the city's may be a later one, of a city that was made anew until it held what is asked of it.
        let run = run_of(config.seed_override(), &config);
        let whole = City::on(city.map().clone(), &made).map_err(|why| vec![why])?;
        let stood = Stood { recipe, city, with };
        let steps = parse(text(playback, "walk")).unwrap_or_default();
        let ground = *config.ground_rule().travel();
        let begins = Play::of_a_scene(plays, config, made, run, whole, &stood)?;
        let events = list(setup, "events");
        let those_with = |word: &str| -> Vec<EventId> {
            let named = begins.named().iter();
            let asked = named.filter_map(|(name, who)| {
                let entry = events.iter().find(|entry| text(entry, "name") == name)?;
                match who {
                    OnAScene::Event(id) if flag(entry, word) => Some(*id),
                    OnAScene::Event(_) | OnAScene::Crowd(_) => None,
                }
            });
            asked.collect()
        };
        let (held, relentless) = (those_with("hold"), those_with("relentless"));
        let (play, named) = begins.into_parts();
        let watches = list(playback, "observations").iter().enumerate();
        let watches = watches.filter(|(_, asked)| text(asked, "condition") == "crowd");
        let count = |asked: &Json, of: &str| number_of(asked, of, 0.0) as i64;
        let seconds = number_of(playback, "duration", 5.0);
        let mut playing = Self {
            recipe,
            city,
            held,
            relentless,
            named,
            play,
            task: setup.get("task").map(|_| TaskNames::default()),
            stretch: StretchWatch::default(),
            plan: Plan::new(&steps, TICKS_PER_SECOND, flag(playback, "smooth"), ground),
            tick: 0,
            last_tick: (seconds * TICKS_PER_SECOND as f64).round() as i64,
            crowds: watches
                .map(|(at, asked)| {
                    (
                        at,
                        CrowdWatch::new(count(asked, "walkers"), count(asked, "cars")),
                    )
                })
                .collect(),
            were: OrderedMap::new(),
            appeared: OrderedMap::new(),
            observed: Vec::new(),
            fixed: None,
            ended: None,
        };
        if flag(playback, "settled_camera") {
            playing.play.settle_her_camera();
        }
        let camera = object(playback, "camera");
        if flag(camera, "fixed") {
            let offset = camera
                .get("fixed_offset")
                .map_or(Vec2::ZERO, crate::city::place);
            playing.fixed = Some(playing.play.day().her().camera().place() + offset);
        }
        playing.observe();
        Ok(playing)
    }

    pub fn play(&self) -> &Play {
        &self.play
    }

    pub fn tick(&self) -> i64 {
        self.tick
    }

    /// One tick more. `Some` once it has ended.
    pub fn step(&mut self) -> Option<&Verdict> {
        if self.ended.is_none() {
            let press = self.plan.press(self.plan.input_at(self.tick));
            let keys = press.keys(self.play.config().ground_rule().travel());
            let delta = 1.0 / TICKS_PER_SECOND as f64;
            self.play.see_what_lands();
            self.play.step(delta, keys);
            self.lead_those_in_hand(delta);
            if self.play.end().is_some() {
                let why = "gameplay paused before the authored action completed";
                self.end(false, Some(why.to_owned()));
            } else {
                self.tick += 1;
                self.observe();
                if self.ended.is_none() {
                    self.watch_the_stretch();
                    if self.tick >= self.last_tick {
                        self.end(true, None);
                    }
                }
            }
        }
        self.ended.as_ref()
    }

    /// Plays it to its end.
    pub fn to_the_end(mut self) -> Verdict {
        loop {
            if let Some(verdict) = self.step() {
                return verdict.clone();
            }
        }
    }

    /// Where the file's events are kept in the picture: one that is held is walked on once it leaves, and one that never
    /// gives up forgets how far she ran.
    fn lead_those_in_hand(&mut self, delta: f64) {
        for id in &self.relentless {
            if !self.play.is_leaving(*id) {
                self.play.keep_it_coming(*id);
            }
        }
        for id in &self.held {
            if self.play.is_leaving(*id) {
                self.play.hold_by_hand(*id);
                for _ in 0..PICTURES_A_STEP {
                    self.play.walk_on(*id, delta / f64::from(PICTURES_A_STEP));
                }
            }
        }
    }

    fn end(&mut self, is_whole: bool, stopped_by: Option<String>) {
        self.ended = Some(Verdict {
            is_whole,
            tick: self.tick,
            observed: self.observed.clone(),
            stopped_by,
            in_the_void: self.stretch.waits().to_vec(),
            seen_to_jump: self.stretch.jumps().to_vec(),
        });
    }

    /// Finds the mark and the task as this tick has left them, and ends the play where the mark she read leads nowhere.
    fn name_the_task(&mut self) {
        let Some(names) = &mut self.task else {
            return;
        };
        let tasks = self.play.events().tasks();
        let is_open = tasks.contact_stands_at().is_some();
        let offered = tasks.on_offer().map(|offer| Offered {
            at: offer.at,
            is_a_mark: offer.step.is_pickup,
            is_open,
            rider: offer.rider,
        });
        if names.name(tasks.read_mark(), offered) == Goes::Nowhere {
            let mut why = tasks.refusals().to_vec();
            why.push("setup.task: the mark's task has nowhere to go in this scene".to_owned());
            self.end(false, Some(why.join("; ")));
        }
    }

    /// What a stretch may not show, looked at on every tick of one.
    fn watch_the_stretch(&mut self) {
        let map = self.city.map();
        if !map.has_stretch() {
            return;
        }
        let living = self.play.events().living();
        for event in living.ids().iter().filter_map(|id| living.now(*id)) {
            let tile = map.grid().tile_at(event.place);
            self.stretch.see(self.tick, event, tile, map.is_void(tile));
        }
        let view = self.play.crowd_view();
        let her = self.play.day().her().now().place;
        let is_unseen = |at: Vec2| view.is_beyond(at, PICTURE_REACH, her);
        for body in self.play.people().crowd().bodies() {
            self.stretch
                .follow(self.tick, (body.id, body.place), is_unseen);
        }
    }

    /// How many px of the screen one of the city is.
    fn zoom(&self) -> f64 {
        let camera = object(object(self.recipe.played(), "playback"), "camera");
        DESIGN_SIZE.x() / (tuning::VIEW_HALF_EXTENT.x() * 2.0) * number_of(camera, "zoom", 1.0)
    }

    /// The ground the picture shows.
    fn picture(&self) -> Rect {
        let looks_at = self
            .fixed
            .unwrap_or_else(|| self.play.day().her().camera().place());
        let size = DESIGN_SIZE / self.zoom();
        Rect::at(looks_at - size * 0.5, size)
    }

    fn is_in_the_picture(&self, at: Vec2) -> bool {
        self.picture()
            .grow(-INSIDE_THE_EDGE / self.zoom())
            .has_point(at)
    }

    fn event(&self, id: EventId) -> Option<&EventNow> {
        self.play.events().living().now(id)
    }

    /// Whom `subject` names, while it is there.
    fn whom(&self, subject: &str) -> Option<Whom> {
        if subject == "player" {
            return Some(Whom::Her);
        }
        if let Some(row) = subject.strip_prefix(ROW) {
            let living = self.play.events().living();
            let first = living.ids().iter().find(|id| {
                let now = living.now(**id);
                now.is_some_and(|now| now.row.id() == row && now.phase != EventPhase::Gone)
            });
            return first.copied().map(Whom::Event);
        }
        if let Some(names) = &self.task {
            match subject {
                "mark" => return names.mark().map(Whom::Of),
                "task" => return names.task().map(Whom::Of),
                "rider" => {
                    let rider = names.rider().filter(|id| self.event(*id).is_some());
                    return rider.map(Whom::Event);
                }
                _ => {}
            }
        }
        let (_, who) = self.named.iter().find(|(name, _)| name == subject)?;
        match who {
            OnAScene::Event(id) => self.event(*id).map(|_| Whom::Event(*id)),
            OnAScene::Crowd(id) => Some(Whom::Crowd(*id)),
        }
    }

    fn place_of(&self, whom: Whom) -> Option<Vec2> {
        match whom {
            Whom::Her => Some(self.play.day().her().now().place),
            Whom::Of(thing) => Some(thing.at),
            Whom::Event(id) => self.event(id).map(|now| now.place),
            Whom::Crowd(id) => {
                let bodies = self.play.people().crowd().bodies();
                bodies
                    .iter()
                    .find(|body| body.id == id)
                    .map(|body| body.place)
            }
        }
    }

    /// Looks at everything this tick is asked about.
    fn observe(&mut self) {
        self.name_the_task();
        if self.ended.is_some() {
            return;
        }
        let asked = list(object(self.recipe.played(), "playback"), "observations");
        for check in asked {
            let subject = text(check, "subject").to_owned();
            if text(check, "condition") == "appeared"
                && !self.appeared.has(&subject)
                && self.whom(&subject).is_some_and(|whom| self.she_sees(whom))
            {
                self.appeared.insert(subject, self.tick);
            }
        }
        // The crowd has had no step on tick 0, so each body's velocity is its pace whether or not it will move.
        if self.tick > 0 {
            self.watch_the_crowd();
        }
        let mut misses = false;
        for (index, check) in asked.iter().enumerate() {
            let condition = text(check, "condition");
            let due = if condition == "crowd" {
                self.last_tick
            } else {
                number_of(check, "tick", 0.0) as i64
            };
            if due != self.tick {
                continue;
            }
            let observed = self.answer(index, check);
            misses |= !observed.is_met;
            self.observed.push(observed);
        }
        if misses {
            self.end(false, None);
        }
        self.note_where_they_are(asked);
    }

    fn note_where_they_are(&mut self, asked: &[Json]) {
        let names = self.named.iter().map(|(name, _)| name.clone());
        let rows = asked.iter().map(|check| text(check, "subject").to_owned());
        let names = names.chain(["player", "mark", "task", "rider"].map(str::to_owned));
        for name in names
            .chain(rows.filter(|name| name.starts_with(ROW)))
            .collect::<Vec<_>>()
        {
            if let Some(at) = self.whom(&name).and_then(|whom| self.place_of(whom)) {
                self.were.insert(name, at);
            }
        }
    }

    fn answer(&self, index: usize, check: &Json) -> Observed {
        let (subject, condition) = (text(check, "subject"), text(check, "condition"));
        let whom = self.whom(subject);
        let at = whom.and_then(|whom| self.place_of(whom));
        let first = self.appeared.get(&subject.to_owned());
        let watch = self.crowds.iter().find(|(place, _)| *place == index);
        let is_met = if condition == "appeared" {
            // Asked of the past: whoever crossed and left was seen all the same.
            first.is_some()
        } else {
            whom.zip(at).is_some_and(|(whom, at)| match condition {
                "crowd" => watch.is_some_and(|(_, watch)| watch.is_met()),
                condition => self.is_so(condition, check, (subject, whom, at)),
            })
        };
        let said = match condition {
            "crowd" => watch.map(|(_, watch)| watch.said()),
            "appeared" => first.map(|tick| format!("first in the picture on tick {tick}")),
            _ => None,
        };
        Observed {
            tick: self.tick,
            subject: subject.to_owned(),
            condition: condition.to_owned(),
            is_met,
            her_at: self.play.day().her().now().place,
            at,
            said,
        }
    }

    /// Whether what `condition` says is so of whom it asks about, who stands `at`.
    fn is_so(
        &self,
        condition: &str,
        check: &Json,
        (subject, whom, at): (&str, Whom, Vec2),
    ) -> bool {
        let her = self.play.day().her().now();
        let is_her = whom == Whom::Her;
        let distance = number_of(check, "distance", 0.0);
        let to_target = || {
            let target = Placed::of(self.city).position(check.get("at"), &mut Vec::new());
            target.map(|target| at.distance_to(target))
        };
        let is_asleep = || self.play.day().baby().now().state == base::BabyState::Asleep;
        match condition {
            "visible" => self.is_in_the_picture(at),
            "moving" => {
                let was = self.were.get(&subject.to_owned());
                was.is_some_and(|was| at.distance_to(*was) > MOVED)
            }
            "running" => is_her && her.run_excess > 0.0,
            "carrying" => is_her && her.is_carrying,
            "asleep" => is_her && is_asleep(),
            "awake" => is_her && !is_asleep(),
            "pursuing" => match whom {
                Whom::Event(id) => self
                    .event(id)
                    .is_some_and(|now| now.row.pursues() && now.is.past_its_warning),
                Whom::Her | Whom::Crowd(_) | Whom::Of(_) => false,
            },
            "near_player" => at.distance_to(her.place) <= distance,
            "near" => to_target().is_some_and(|there| there <= distance),
            "beyond" => to_target().is_some_and(|there| there >= distance),
            "off_screen" => !self.shows_a_corner_of(at, HALF_A_TASK),
            "clear_of_both_views" => {
                let half = check.get("half").map_or(Vec2::ZERO, crate::city::place);
                !self.picture().intersects(Rect::at(at - half, half * 2.0))
            }
            "offered" => matches!(whom, Whom::Of(thing) if thing.is_open),
            "done" => matches!(whom, Whom::Of(thing) if !thing.is_open),
            "arrowed" => {
                let arrow = self.play.events().arrow_points_at();
                arrow.is_some_and(|end| end.is_equal_approx(at))
            }
            "unarrowed" => self.play.events().arrow_points_at().is_none(),
            // The reading refuses every other word.
            _ => false,
        }
    }

    /// Whether the middle or a corner of the box `half` to each side of `at` is in the picture.
    fn shows_a_corner_of(&self, at: Vec2, half: Vec2) -> bool {
        let picture = self.picture();
        let across = Vec2::new(half.x(), -half.y());
        let corners = [at, at + half, at - half, at + across, at - across];
        corners.iter().any(|corner| picture.has_point(*corner))
    }

    /// Whether anything of what is drawn of `whom` is in the picture.
    fn she_sees(&self, whom: Whom) -> bool {
        let half = Vec2::new(HALF_A_TILE, HALF_A_TILE);
        let drawn = match whom {
            Whom::Event(id) => self.event(id).map(|now| now.drawn),
            Whom::Her | Whom::Crowd(_) | Whom::Of(_) => {
                let at = self.place_of(whom);
                at.map(|at| Rect::at(at - half, half * 2.0))
            }
        };
        drawn.is_some_and(|drawn| self.picture().intersection(drawn).area() > 0.0)
    }

    fn watch_the_crowd(&mut self) {
        if self.crowds.is_empty() {
            return;
        }
        let (mut walkers, mut cars) = (Counted::default(), Counted::default());
        for body in self.play.people().crowd().bodies() {
            let kind = match body.id {
                CrowdId::Walker(_) => &mut walkers,
                CrowdId::Car(_) => &mut cars,
            };
            kind.add(
                self.is_in_the_picture(body.place),
                !body.velocity.is_zero_approx(),
            );
        }
        for (_, watch) in &mut self.crowds {
            watch.see(self.tick, walkers, cars);
        }
    }
}
