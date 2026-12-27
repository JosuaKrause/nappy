//! The part held to what the old game did, as `game/recordings/frame-figures/ask.sh` wrote it down: the record, the
//! graph, the run log's lines, the trace, the bursts and the shots for times the script drew, and the debug view's
//! lines and the readout's text in three recorded moments. A test may name several modules of the crate, since what is
//! held is the old game's answers and they are asked in one place. `OLD_GAME_ANSWERS` names another folder of answers.
//!
//! With the feature `old-game-angles` (and `base/old-game-angles`), on the machine the answers were made on, every
//! point is held to the bit; without it a point may lie a last digit off.

use crate::ledger::BUCKETS;
use crate::view::{bodies, event_ways, fields, route_points, routes, shadows};
use crate::{
    Abroad, Bursts, Costs, Counter, FrameWatch, Graph, Ground, Ledger, Pictured, READOUT_TEXT,
    Readout, ReadoutNow, Sample, Shots, Timed, Trace, Window,
};
use base::{
    Bucket, Cell, Color, DayPhase, DrawKind, FrameTiming, GroundShape, Json, Rect, RunTrace,
    TileType, Vec2, tuning,
};
use facts::WorldMap;
use paint::{DrawList, Drawn, FakePictures, Layer, PictureId, PictureNow, Pictures, Shape};
use ports::{
    BirdSeen, Burst, CarId, CrowdId, EventNow, EventSeen, FakeEvents, HerNow, LaneBodyNow,
    LiveEvents, Solid, SolidOf, SolidShape, WalkerId,
};
use rows::{EventCatalogue, EventDef, RunConfig};
use std::collections::BTreeSet;
use std::ops::Range;
use std::rc::Rc;

/// A line of an answer file: its words.
type Words = Vec<String>;

fn answers(name: &str) -> Vec<Words> {
    let folder = std::env::var("OLD_GAME_ANSWERS").unwrap_or_else(|_| {
        concat!(env!("CARGO_MANIFEST_DIR"), "/tests/old_game/answers").to_owned()
    });
    let path = format!("{folder}/{name}.txt");
    let text = std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{path}: {why}"));
    let lines: Vec<Words> = text
        .lines()
        .map(|line| line.split(' ').map(str::to_owned).collect())
        .collect();
    let last = lines.last().map(|line| line[0].as_str());
    assert_eq!(last, Some("done"), "{path}");
    lines
}

/// The lines of one kind.
fn all<'a>(lines: &'a [Words], kind: &'a str) -> impl Iterator<Item = &'a Words> {
    lines.iter().filter(move |words| words[0] == kind)
}

fn one<'a>(lines: &'a [Words], kind: &'a str) -> &'a Words {
    all(lines, kind)
        .next()
        .unwrap_or_else(|| panic!("no {kind}"))
}

fn int(word: &str) -> i64 {
    word.parse().unwrap_or_else(|_| panic!("a number: {word}"))
}

fn yes(word: &str) -> bool {
    int(word) != 0
}

fn bytes(word: &str) -> Vec<u8> {
    (0..word.len() / 2)
        .map(|at| u8::from_str_radix(&word[at * 2..at * 2 + 2], 16).expect("hex"))
        .collect()
}

fn d(word: &str) -> f64 {
    f64::from_le_bytes(bytes(word).try_into().expect("8 bytes"))
}

fn f(word: &str) -> f32 {
    f32::from_le_bytes(bytes(word).try_into().expect("4 bytes"))
}

fn v(word: &str) -> Vec2 {
    Vec2::new(f64::from(f(&word[..8])), f64::from(f(&word[8..16])))
}

fn points(word: &str) -> Vec<Vec2> {
    if word == "-" {
        return Vec::new();
    }
    (0..word.len() / 16)
        .map(|at| v(&word[at * 16..]))
        .collect()
}

fn color(word: &str) -> Color {
    let part = |at: usize| f64::from(f(&word[at * 8..at * 8 + 8]));
    Color::with_alpha(part(0), part(1), part(2), part(3))
}

fn text(word: &str) -> String {
    if word == "-" {
        return String::new();
    }
    String::from_utf8(bytes(word)).expect("UTF-8")
}

/// Whether two lines of points are the same: to the bit with the old machine's angles, else within a last digit.
fn same_points(ours: &[Vec2], theirs: &[Vec2]) -> bool {
    ours.len() == theirs.len()
        && ours.iter().zip(theirs).all(|(a, b)| {
            if cfg!(feature = "old-game-angles") {
                a.x.to_bits() == b.x.to_bits() && a.y.to_bits() == b.y.to_bits()
            } else {
                a.distance_to(*b) < 0.002
            }
        })
}

/// Within what the old engine's own drawing leaves open: its circles are reckoned in 32 bits.
fn near(ours: &[Vec2], theirs: &[Vec2]) -> bool {
    ours.len() == theirs.len() && ours.iter().zip(theirs).all(|(a, b)| a.distance_to(*b) < 0.01)
}

// ------------------------------------------------------------------------------------------------------ the record ---

/// The clock a [`Timed`] reads, in milliseconds, for a time given in microseconds.
fn at(us: i64) -> impl Fn() -> f64 {
    move || us as f64 / 1000.0
}

/// The counters and draw kinds of an `end` line, in its order.
fn count_the_picture(ledger: &mut Ledger, words: &Words) {
    let set = [
        Counter::CrowdAgents,
        Counter::LiveEvents,
        Counter::PlayerX,
        Counter::PlayerY,
        Counter::Day,
        Counter::Picture,
        Counter::OpeningShot,
        Counter::WaterPictures,
        Counter::DrawCalls,
    ];
    for (counter, word) in set.into_iter().zip(&words[6..15]) {
        ledger.set(counter, int(word));
    }
    let kinds = [
        DrawKind::Crowd,
        DrawKind::Events,
        DrawKind::Halos,
        DrawKind::Scenery,
        DrawKind::Badges,
        DrawKind::Player,
        DrawKind::Other,
    ];
    for (kind, word) in kinds.into_iter().zip(&words[15..22]) {
        ledger.drew_many(kind, int(word) as usize);
    }
    ledger.add(Counter::SceneryJobs, int(&words[3]));
}

/// The kept pictures, their causes, the summary and the totals against the old record's.
fn assert_the_record(ledger: &Ledger, rows: &[Words], summary: &str, kept: &Words) {
    let ours: Vec<_> = ledger.rows().collect();
    assert_eq!(ours.len(), rows.len());
    for (ours, theirs) in ours.iter().zip(rows) {
        let head = [ours.start, ours.length, i64::from(ours.slow)];
        let all = head.into_iter().chain(ours.spent).chain(ours.counters);
        let old: Vec<i64> = theirs[1..theirs.len() - 1].iter().map(|w| int(w)).collect();
        assert_eq!(all.collect::<Vec<_>>(), old);
        assert_eq!(ledger.slow_cause(ours), theirs[theirs.len() - 1]);
    }
    let report = ledger.report(&[]);
    let summary = format!("\"summary\":{summary}");
    assert!(report.contains(&summary), "{summary}\n{report}");
    let names = ["capacity", "retained", "overwritten", "slow_frames_ever"];
    for (name, word) in names.iter().zip(&kept[1..]) {
        let said = format!("\"{name}\":{word},");
        assert!(report.contains(&said), "{said}");
    }
}

/// The lines of one part of the file: from the first line of one kind to the first of another.
fn part<'a>(lines: &'a [Words], first: &str, after: &str) -> &'a [Words] {
    let find = |kind: &str| lines.iter().position(|w| w[0] == kind).expect("in the file");
    &lines[find(first)..find(after)]
}

#[test]
fn the_record_is_the_old_ones() {
    let lines = answers("numbers");
    let mut ledger = Ledger::new(1, 1);
    let (mut fits, mut open, mut cases) = (0, false, 0);
    let (mut rows, mut summary) = (Vec::new(), String::new());
    for words in part(&lines, "ledger", "graph") {
        let now = || int(&words[1]);
        match words[0].as_str() {
            "ledger" => {
                ledger = Ledger::new(int(&words[1]) as usize, int(&words[2]));
                fits = int(&words[3]) as usize;
                (open, rows, cases) = (false, Vec::new(), cases + 1);
            }
            "readout" => {
                let line = ledger.readout_line(&|line| line.chars().count() <= fits);
                assert_eq!(line, text(&words[1]), "case {cases}");
            }
            "step" | "process" => {
                if !open {
                    ledger.begin_picture(now());
                    open = true;
                }
                if words[0] == "step" {
                    ledger.physics_step(now());
                } else {
                    ledger.steps_done(now());
                }
            }
            "next" => {
                ledger.begin_picture(now());
                ledger.steps_done(now());
            }
            "tail" => {
                ledger.switch_to(Bucket::PhysicsTail, now());
            }
            "enter" => {
                let (from, to) = (at(int(&words[2])), at(int(&words[3])));
                let mut timed = Timed {
                    ledger: &mut ledger,
                    clock: &from,
                };
                let outer = timed.enter(BUCKETS[int(&words[1]) as usize]);
                Timed {
                    ledger: &mut ledger,
                    clock: &to,
                }
                .leave(outer);
            }
            "end" => {
                ledger.keep_this_picture(yes(&words[2]));
                count_the_picture(&mut ledger, words);
                ledger.draw(now());
                if int(&words[4]) > 0 {
                    ledger.render(int(&words[4]));
                    ledger.drawn(int(&words[5]));
                }
            }
            "row" => rows.push(words.clone()),
            "summary" => summary = text(&words[1]),
            "kept" => assert_the_record(&ledger, &rows, &summary, words),
            _ => {}
        }
    }
    assert_eq!(cases, 3);
}

// ------------------------------------------------------------------------------------------------------- the graph ---

#[test]
fn the_graph_draws_the_old_bars_and_lines() {
    let lines = answers("numbers");
    let mut graph = Graph::default();
    let mut old: Vec<&Words> = Vec::new();
    let mut drawings = 0;
    for words in part(&lines, "graph", "watch") {
        match words[0].as_str() {
            "push" => graph.push(d(&words[1])),
            "clear" => graph.clear(),
            "classes" => {
                let classes: String = graph
                    .classes()
                    .map(|class| (class as u8).to_string())
                    .collect();
                let said = if classes.is_empty() {
                    "-"
                } else {
                    classes.as_str()
                };
                assert_eq!(said, words[1]);
                assert_eq!(graph.mean(), d(&words[2]));
            }
            "box" | "segment" | "string" | "other" => old.push(words),
            "drawn" => {
                let mut list = DrawList::default();
                graph.draw(Vec2::ZERO, READOUT_TEXT, &mut list);
                assert_eq!(list.drawn().len(), old.len());
                for (ours, theirs) in list.drawn().iter().zip(&old) {
                    assert_the_graphs_line(ours, theirs);
                }
                old.clear();
                drawings += 1;
            }
            _ => {}
        }
    }
    assert_eq!(drawings, 8);
}

fn assert_the_graphs_line(ours: &Drawn, theirs: &Words) {
    assert_eq!(ours.layer, Layer::Screen);
    match (theirs[0].as_str(), &ours.what) {
        ("box", Shape::Filled(on)) => {
            let old = Rect::at(v(&theirs[1]), v(&theirs[2]));
            assert_eq!((*on, ours.tint), (old, color(&theirs[3])));
        }
        ("segment", Shape::Filled(on)) => {
            let (from, to) = (v(&theirs[1]), v(&theirs[2]));
            let width = f64::from(f(&theirs[4]));
            assert_eq!(on.position.x(), from.x());
            assert!((on.position.y() + width / 2.0 - from.y()).abs() < 1e-4);
            assert_eq!(on.size, Vec2::new(to.x() - from.x(), width));
            assert_eq!(ours.tint, color(&theirs[3]));
        }
        (
            "string",
            Shape::Text {
                words, at, size, ..
            },
        ) => {
            let old = (v(&theirs[1]), text(&theirs[2]), int(&theirs[3]) as f64);
            assert_eq!((*at, words.clone(), *size), old);
            assert_eq!(ours.tint, color(&theirs[4]));
        }
        _ => panic!("{theirs:?} against {ours:?}"),
    }
}

// ------------------------------------------------------------------------------------------- the run log's lines ---

fn notes(trace: &mut RunTrace) -> impl Iterator<Item = (String, String)> {
    let notes = trace.take().into_iter();
    notes.map(|note| (note.kind.to_owned(), note.text))
}

#[test]
fn the_run_log_gets_the_old_frame_and_spike_lines() {
    let lines = answers("numbers");
    let mut watch = FrameWatch::default();
    let mut spikes = false;
    let (mut said, mut old) = (Vec::new(), Vec::new());
    let mut kinds = BTreeSet::new();
    for words in part(&lines, "watch", "trace") {
        match words[0].as_str() {
            "watch" => (watch, spikes) = (FrameWatch::default(), yes(&words[1])),
            "restart" => watch.restart(),
            "picture" => {
                assert_eq!(said, old);
                (said, old) = (Vec::new(), Vec::new());
                let tile = Cell::new(int(&words[2]) as i32, int(&words[3]) as i32);
                let events = int(&words[4]) as usize;
                let scene = move || (tile, events);
                let picture = Pictured {
                    seconds: d(&words[1]),
                    steps_ms: d(&words[5]),
                    work_ms: d(&words[6]),
                    draws: int(&words[7]),
                    objects: int(&words[8]),
                    primitives: int(&words[9]),
                };
                let mut trace = RunTrace::new();
                let scene: Option<&dyn Fn() -> (Cell, usize)> =
                    if spikes { Some(&scene) } else { None };
                watch.picture(picture, scene, &mut trace);
                said.extend(notes(&mut trace));
            }
            "note" => {
                kinds.insert(words[1].clone());
                old.push((words[1].clone(), text(&words[2])));
            }
            _ => {}
        }
    }
    assert_eq!(said, old);
    assert_eq!(kinds.len(), 2);
}

// ------------------------------------------------------------------------------------------------------- the trace ---

#[test]
fn the_trace_keeps_the_old_intervals_and_summary() {
    let lines = answers("numbers");
    let (mut trace, mut refresh) = (Trace::new(1), 0.0);
    let (mut samples, mut summary) = (Vec::new(), String::new());
    let mut cases = 0;
    for words in part(&lines, "trace", "shots") {
        let n = |at: usize| int(&words[at]);
        match words[0].as_str() {
            "trace" => {
                trace = Trace::new(n(1) as usize);
                (refresh, samples) = (d(&words[2]), Vec::new());
                cases += 1;
            }
            "presented" => {
                let sample = Sample {
                    picture: n(3),
                    steps: n(4),
                    draw_calls: n(5),
                    live_events: n(6),
                    crowd_agents: n(7),
                    player_x_millipx: n(8),
                    player_y_millipx: n(9),
                    day: n(10),
                    readout_on: n(11),
                    graph_on: n(12),
                    telemetry_on: n(13),
                };
                trace.presented(n(1), !yes(&words[2]), sample);
            }
            "sample" => {
                // A file that is read back holds every number as one with a point.
                let row = words[1..]
                    .iter()
                    .map(|w| Json::Number(int(w) as f64))
                    .collect();
                samples.push(Json::List(row));
            }
            "summary" => summary = format!("\"summary\":{}", text(&words[1])),
            "kept" => {
                let report = trace.report(refresh, &[]);
                let file = Json::parse(&report).expect("the trace's file");
                let ours = file.get("samples").expect("the samples");
                assert_eq!(*ours, Json::List(samples.clone()));
                assert!(report.contains(&summary), "{summary}\n{report}");
                let names = ["capacity", "retained", "dropped_after_capacity"];
                for (name, word) in names.iter().zip(&words[1..]) {
                    assert!(report.contains(&format!("\"{name}\":{word},")), "{name}");
                }
            }
            _ => {}
        }
    }
    assert_eq!(cases, 2);
}

// ----------------------------------------------------------------------------------------------- bursts and shots ---

/// What the bursts of one of the script's plans said and made.
#[derive(Default)]
struct Plan {
    said: Vec<(String, String)>,
    old: Vec<(String, String)>,
    names: Vec<String>,
    made: Vec<crate::Manifest>,
    old_made: Vec<(String, String, String)>,
}

impl Plan {
    fn assert(&self) {
        assert_eq!(self.said, self.old);
        assert_eq!(self.made.len(), self.old_made.len());
        for (manifest, (name, body, frames)) in self.made.iter().zip(&self.old_made) {
            assert_eq!(manifest.name, *name);
            assert_eq!(manifest.text, *body);
            let folder = name.trim_end_matches("burst.json");
            let ours: Vec<&str> = self
                .names
                .iter()
                .filter_map(|frame| frame.strip_prefix(folder))
                .collect();
            assert_eq!(ours.join(","), *frames);
        }
    }
}

#[test]
fn a_bursts_names_and_manifest_are_the_old_ones() {
    let lines = answers("numbers");
    let mut bursts = Bursts::default();
    let (mut plan, mut plans) = (Plan::default(), 0);
    for words in part(&lines, "start", "shots") {
        let mut trace = RunTrace::new();
        match words[0].as_str() {
            "start" => {
                let context = text(&words[3]);
                let started = bursts.start(int(&words[1]), yes(&words[2]), &context, &mut trace);
                assert_eq!(started, yes(&words[4]));
            }
            "picture" => {
                let (name, manifest) = bursts.picture(int(&words[1]), &mut trace);
                plan.names.extend(name);
                plan.made.extend(manifest);
            }
            "cancel" => {
                let cut = bursts.cancel(int(&words[1]), &text(&words[2]), &mut trace);
                plan.made.extend(cut);
            }
            "note" => plan.old.push((words[1].clone(), text(&words[2]))),
            "manifest" => {
                let made = (text(&words[1]), text(&words[2]), text(&words[3]));
                plan.old_made.push(made);
            }
            "ran" => {
                plan.assert();
                plan = Plan::default();
                plans += 1;
            }
            _ => {}
        }
        plan.said.extend(notes(&mut trace));
    }
    assert_eq!(plans, 7);
}

#[test]
fn the_shots_are_allowed_and_named_as_the_old_ones() {
    let lines = answers("numbers");
    let mut shots = Shots::default();
    let mut asked = 0;
    for words in part(&lines, "shots", "done") {
        match words[0].as_str() {
            "restart_schedule" => shots.restart_schedule(),
            "restart_names" => shots.restart_names(),
            "allows" => assert_eq!(shots.allows(d(&words[1])), yes(&words[2])),
            "take" => {
                shots.take(d(&words[1]));
                assert_eq!(shots.next_name("lost", ""), text(&words[2]));
            }
            "asked" => {
                let said = text(&words[1]);
                let suffix = &said[3..said.len() - "-asked.png".len()];
                shots.take_asked();
                assert_eq!(shots.next_name("asked", suffix), said);
                asked += 1;
            }
            _ => {}
        }
    }
    assert!(asked > 0);
}

// ----------------------------------------------------------------------------------------------------- the moments ---

const MOMENTS: [&str; 3] = ["moment-4242-5", "moment-17-9", "moment-90-14"];

struct Rows(Vec<Rc<EventDef>>);

fn catalogue() -> (base::CitySizes, Rc<base::StreetLattice>, EventCatalogue) {
    let sizes = base::CitySizes::of_the_game();
    let lattice = Rc::new(base::StreetLattice::new(&sizes, None));
    let chargers = EventCatalogue::shipped_charger_timing();
    let catalogue = EventCatalogue::new(&chargers, &lattice);
    (sizes, lattice, catalogue)
}

impl Rows {
    fn of_the_game() -> Self {
        Self(catalogue().2.all().iter().map(Rc::clone).collect())
    }

    fn row(&self, id: &str) -> Rc<EventDef> {
        let found = self.0.iter().find(|row| row.id() == id);
        Rc::clone(found.unwrap_or_else(|| panic!("no row {id}")))
    }
}

fn shape_of(word: &str) -> Option<GroundShape> {
    if word == "-" {
        return None;
    }
    let parts: Vec<&str> = word.split(',').collect();
    Some(match parts[0] {
        "point" => GroundShape::point(d(parts[1])),
        "segment" => GroundShape::segment(d(parts[2]), d(parts[1])),
        _ => GroundShape::rect(v(parts[3])),
    })
}

/// The row as the old instance held it: a piece laid across a street has a shape of its own there.
fn shaped(row: Rc<EventDef>, word: &str) -> Rc<EventDef> {
    let Some(shape) = shape_of(word).filter(|shape| row.datum() != Some(*shape)) else {
        return row;
    };
    let mut draft = row.redraft();
    draft.body = draft.body.reshaped(shape);
    draft.build()
}

/// The live events of a recorded moment, in the old order. A thing that is gone has no number any more.
fn events_of(lines: &[Words], rows: &Rows) -> FakeEvents {
    let mut events = FakeEvents::default();
    for words in all(lines, "event").filter(|w| !yes(&w[2])) {
        let row = shaped(rows.row(&words[1]), &words[17]);
        // What the old row answers and ours does: a row changed by the day would show here.
        assert_eq!(row.ends_the_day(), yes(&words[12]), "{}", words[1]);
        assert_eq!(row.passes_walls(), yes(&words[13]), "{}", words[1]);
        assert_eq!(row.core_within(), d(&words[14]), "{}", words[1]);
        assert_eq!(row.heard_within(), d(&words[15]), "{}", words[1]);
        assert_eq!(row.telegraphs_for(), d(&words[11]), "{}", words[1]);
        assert_eq!(row.datum(), shape_of(&words[17]), "{}", words[1]);
        let mut now = EventNow::standing(&row, v(&words[3]));
        now.velocity = v(&words[5]);
        now.ways = points(&words[6]);
        now.age = d(&words[8]);
        now.is.telegraphing = yes(&words[9]);
        let id = events.stand(now);
        let now = events.now(id).expect("it stands");
        let mut seen = EventSeen::of(now);
        seen.axis = v(&words[4]);
        let most = row.peak();
        seen.intensity = if most > 0.0 {
            d(&words[10]) / most
        } else {
            1.0
        };
        if words[7] != "-" {
            seen.flock = (0..words[7].len() / 32)
                .map(|at| BirdSeen {
                    place: v(&words[7][at * 32..]),
                    velocity: v(&words[7][at * 32 + 16..]),
                    ..BirdSeen::default()
                })
                .collect();
        }
        events.seen.push(seen);
    }
    events
}

/// The crowd of a moment, each with the burst it gives out.
fn crowd_of(lines: &[Words]) -> Vec<(LaneBodyNow, Option<Burst>)> {
    all(lines, "agent")
        .zip(0_u32..)
        .map(|(words, number)| {
            let id = if words[1] == "car" {
                CrowdId::Car(CarId(number))
            } else {
                CrowdId::Walker(WalkerId(number))
            };
            let mut body = LaneBodyNow::standing(id, v(&words[2]), v(&words[3]));
            body.velocity = v(&words[4]);
            body.speed = d(&words[5]);
            let burst = (words[6] != "-").then(|| Burst {
                intensity: 0.0,
                seconds: 0.0,
                inner: d(&words[6][..16]),
                outer: d(&words[6][16..]),
            });
            (body, burst)
        })
        .collect()
}

/// A map whose walls are those the old view found between two points, and none else.
struct Walls {
    ground: facts::OpenGround,
    shut: BTreeSet<[u32; 4]>,
}

fn pair(from: Vec2, to: Vec2) -> [u32; 4] {
    [from.x, from.y, to.x, to.y].map(f32::to_bits)
}

impl WorldMap for Walls {
    fn blocked(&self) -> &facts::BlockedLayer {
        self.ground.blocked()
    }
    fn fixtures(&self) -> &facts::CityFixtures {
        self.ground.fixtures()
    }
    fn grid(&self) -> &base::TileGrid {
        self.ground.grid()
    }
    fn ground_rule(&self) -> &base::GroundRule {
        self.ground.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        self.ground.size_in_tiles()
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.ground.is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        self.ground.walk_tiles()
    }
    fn walkable_lut(&self) -> &[u8] {
        self.ground.walkable_lut()
    }
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.ground.ground_lets(tile, layers)
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.ground.is_open_to_sight(x, y)
    }
    fn wall_between(&self, from: Vec2, to: Vec2, depth: f64, thin: f64) -> bool {
        let old = (tuning::WALL_SHIELD_DEPTH, tuning::THIN_WALL_SHIELD_DEPTH);
        assert_eq!((depth, thin), old);
        self.shut.contains(&pair(from, to))
    }
}

fn seeing(lines: &[Words]) -> DrawList {
    let view = one(lines, "view");
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::at(v(&view[1]), v(&view[2])),
        ..PictureNow::default()
    });
    list
}

/// Lines, each with its color.
type Lines = Vec<(Vec<Vec2>, Color)>;

/// The lines on the debug layer, from the list's `from`th thing on.
fn lines_of(list: &DrawList, from: usize) -> Lines {
    list.drawn()[from..]
        .iter()
        .map(|drawn| {
            assert_eq!(drawn.layer, Layer::Debug);
            match &drawn.what {
                Shape::Line(points, width) => {
                    assert_eq!(*width, 1.5);
                    (points.clone(), drawn.tint)
                }
                Shape::Outline(points) => (points.clone(), drawn.tint),
                other => panic!("{other:?}"),
            }
        })
        .collect()
}

fn assert_lines(ours: &[(Vec<Vec2>, Color)], theirs: &[(Vec<Vec2>, Color)], what: &str) {
    assert_eq!(ours.len(), theirs.len(), "{what}");
    for (at, ((a, color_a), (b, color_b))) in ours.iter().zip(theirs).enumerate() {
        assert_eq!(color_a, color_b, "{what} {at}");
        assert!(same_points(a, b), "{what} {at}:\n{a:?}\n{b:?}");
    }
}

/// The lines of a kind whose words are a color and points.
fn recorded(lines: &[Words], kind: &str) -> Lines {
    all(lines, kind)
        .map(|w| (points(&w[2]), color(&w[1])))
        .collect()
}

#[test]
fn the_fields_are_the_old_outlines_cut_where_the_old_ones_were() {
    let rows = Rows::of_the_game();
    let (mut cut, mut bursts) = (0, 0);
    for moment in MOMENTS {
        let lines = answers(moment);
        let events = events_of(&lines, &rows);
        let crowd = crowd_of(&lines);
        let crowd: Vec<(&LaneBodyNow, Option<Burst>)> =
            crowd.iter().map(|(body, burst)| (body, *burst)).collect();
        bursts += crowd.iter().filter(|(_, burst)| burst.is_some()).count();
        let walls = Walls {
            ground: facts::OpenGround::new(base::GroundRule::shipped()),
            shut: all(&lines, "wall")
                .map(|w| pair(v(&w[1]), v(&w[2])))
                .collect(),
        };
        cut += walls.shut.len();
        let mut list = seeing(&lines);
        fields(&mut list, &events, &crowd, &walls);
        assert_lines(&lines_of(&list, 0), &recorded(&lines, "field"), moment);
    }
    assert!(cut > 0 && bursts > 0);
}

#[test]
fn the_ways_events_walk_are_the_old_ones() {
    let rows = Rows::of_the_game();
    let mut ways = 0;
    for moment in MOMENTS {
        let lines = answers(moment);
        let mut list = DrawList::default();
        event_ways(&mut list, &events_of(&lines, &rows));
        let ours = lines_of(&list, 0);
        let old: Vec<&Words> = lines
            .iter()
            .filter(|w| ["way", "dot", "end"].contains(&w[0].as_str()))
            .collect();
        assert_eq!(ours.len(), old.len(), "{moment}");
        for ((drawn, tint), words) in ours.iter().zip(old) {
            assert_eq!(*tint, color(&words[1]));
            match words[0].as_str() {
                "way" => {
                    assert!(same_points(drawn, &points(&words[2])));
                    ways += 1;
                }
                "dot" => {
                    let (at, radius) = (v(&words[2]), d(&words[3]));
                    assert_eq!(drawn.len(), 64);
                    let round = |p: &Vec2| (p.distance_to(at) - radius).abs() < 0.01;
                    assert!(drawn.iter().all(round));
                }
                _ => {
                    let (from, size) = (v(&words[2]), v(&words[3]));
                    let corners = [
                        from,
                        from + Vec2::new(size.x(), 0.0),
                        from + size,
                        from + Vec2::new(0.0, size.y()),
                    ];
                    assert!(near(drawn, &corners), "{drawn:?} {corners:?}");
                }
            }
        }
    }
    assert!(ways > 0);
}

/// One solid of a moment, from its line.
fn solid(words: &Words) -> Solid {
    let shape = match words[1].as_str() {
        "disc" => SolidShape::Disc(d(&words[4])),
        "rectangle" => SolidShape::Rectangle(v(&words[4])),
        "capsule" => SolidShape::Capsule(d(&words[4]), d(&words[5])),
        _ => SolidShape::Outline(points(&words[4])),
    };
    Solid {
        at: v(&words[2]),
        axis: v(&words[3]),
        shape,
        of: SolidOf::City,
    }
}

/// The points of the old engine's arc, from the words of a `ring`.
fn ring(words: &Words) -> Vec<Vec2> {
    let (at, radius) = (v(&words[2]), d(&words[3]));
    let (from, to, count) = (d(&words[4]), d(&words[5]), int(&words[6]));
    (0..count)
        .map(|i| {
            let angle = from + (to - from) * i as f64 / (count - 1) as f64;
            at + Vec2::new(base::angles::cos(angle), base::angles::sin(angle)) * radius
        })
        .collect()
}

#[test]
fn the_bodies_and_the_strike_boxes_are_the_old_ones() {
    let (mut shapes, mut strikes) = (BTreeSet::new(), 0);
    for moment in MOMENTS {
        let lines = answers(moment);
        let solids: Vec<Solid> = all(&lines, "solid").map(solid).collect();
        shapes.extend(all(&lines, "solid").map(|w| w[1].clone()));
        let her = v(&one(&lines, "her")[1]);
        let circles: Vec<Vec2> = all(&lines, "circle").map(|w| v(&w[1])).collect();
        let stroller = circles.get(1).map(|at| *at - her);
        let crowd = crowd_of(&lines);
        let crowd: Vec<&LaneBodyNow> = crowd.iter().map(|(body, _)| body).collect();
        let mut list = DrawList::default();
        bodies(&mut list, &solids, her, stroller, &crowd);
        let ours = lines_of(&list, 0);
        // The solids' and her lines in their order, a line or an arc of the old engine each.
        let old: Vec<&Words> = lines
            .iter()
            .filter(|w| w[0] == "body" || w[0] == "ring")
            .collect();
        let struck = recorded(&lines, "strike");
        assert_eq!(ours.len(), old.len() + struck.len(), "{moment}");
        for ((drawn, tint), words) in ours.iter().zip(&old) {
            assert_eq!(*tint, color(&words[1]));
            let theirs = if words[0] == "body" {
                points(&words[2])
            } else {
                ring(words)
            };
            assert!(near(drawn, &theirs), "{drawn:?}\n{words:?}");
        }
        strikes += struck.len();
        assert_lines(&ours[old.len()..], &struck, moment);
    }
    assert!(shapes.len() >= 2 && strikes > 0, "{shapes:?} {strikes}");
}

/// The pictures of the shadows: the oval first, and one to each size a rendered one has.
fn shadow_pictures(lines: &[Words]) -> FakePictures {
    let mut pictures = vec![(paint::SHADOW_OVAL_PICTURE.to_owned(), Vec2::new(1.0, 1.0))];
    for words in all(lines, "cast").filter(|w| w[2] == "picture") {
        pictures.push((format!("shadow {}", pictures.len()), v(&words[4])));
    }
    FakePictures(pictures)
}

/// Puts on the list what the old game drew of shadow for the things of `group`, and answers where it stands on it.
fn cast_on(list: &mut DrawList, lines: &[Words], group: &str, oval: PictureId) -> Range<usize> {
    let from = list.drawn().len();
    for words in all(lines, "cast").filter(|w| w[1] == group) {
        let on = || Rect::at(v(&words[3]), v(&words[4]));
        let what = match words[2].as_str() {
            // Which rendered picture it is makes no difference to the trace, only that it is not the oval.
            "picture" => Shape::picture(PictureId(oval.0 + 1), on()),
            "oval" => Shape::picture(oval, on()),
            "polygon" => Shape::Outline(points(&words[3])),
            other => panic!("a shadow drawn as {other}"),
        };
        list.add(Drawn::new(Layer::Shadows, 0.0, what));
    }
    from..list.drawn().len()
}

#[test]
fn the_shadows_traced_and_handed_are_the_old_outlines() {
    let (mut kinds, mut handed) = (BTreeSet::new(), 0);
    for moment in MOMENTS {
        let lines = answers(moment);
        kinds.extend(all(&lines, "cast").map(|w| w[2].clone()));
        let pictures = shadow_pictures(&lines);
        let oval = pictures
            .find(paint::SHADOW_OVAL_PICTURE)
            .expect("the oval");
        let mut list = seeing(&lines);
        let ranges: Vec<Range<usize>> = ["event", "agent"]
            .into_iter()
            .map(|group| cast_on(&mut list, &lines, group, oval))
            .collect();
        // A prop casts a rendered picture and a flock's birds cast their own ovals: the old view outlined the
        // ground shape of the one and of the other, which is handed in.
        let shapes: Vec<Vec<Vec2>> = all(&lines, "shade")
            .filter(|w| w[1] == "prop" || w[1] == "flock")
            .map(|w| {
                let mut outline = points(&w[2]);
                outline.pop();
                outline
            })
            .collect();
        handed += shapes.len();
        let words = one(&lines, "her");
        let her = HerNow {
            body: shape_of(&words[3]).expect("her shape"),
            stroller: shape_of(&words[4]),
            is_carrying: yes(&words[2]),
            ..HerNow::standing(v(&words[1]), Vec2::DOWN)
        };
        let drawn = list.drawn().len();
        shadows(&mut list, &ranges, &shapes, &pictures, &her, v(&words[5]));
        let mut ours = lines_of(&list, drawn);
        let color = ours.first().expect("a shadow").1;
        let mut theirs: Lines = all(&lines, "shade")
            .map(|w| (points(&w[2]), color))
            .collect();
        // All one color, so the order of two lines is not seen.
        for set in [&mut ours, &mut theirs] {
            set.sort_by_key(|(points_, _)| pair(points_[0], points_[1]));
        }
        assert_lines(&ours, &theirs, moment);
    }
    assert!(
        kinds.contains("picture") && handed > 0,
        "{kinds:?} {handed}"
    );
}

fn cells_of(word: &str) -> Vec<Cell> {
    word.split(';')
        .map(|cell| {
            let (x, y) = cell.split_once(',').expect("a cell");
            Cell::new(int(x) as i32, int(y) as i32)
        })
        .collect()
}

#[test]
fn the_days_routes_are_the_old_lines() {
    for moment in MOMENTS {
        let lines = answers(moment);
        let old = recorded(&lines, "routeline");
        let mut ours = Lines::new();
        for words in all(&lines, "route") {
            let cells = cells_of(&words[2]);
            let centers = points(&words[3]);
            let inside = (words[4] != "-").then(|| v(&words[4]));
            let at = |cell: Cell| centers[cells.iter().position(|c| *c == cell).expect("a cell")];
            let found = route_points(&cells, at, |_| inside);
            if found.len() >= 2 {
                ours.push((found, old[0].1));
            }
        }
        assert!(!ours.is_empty());
        assert_lines(&ours, &old, moment);
    }
}

/// The city of seed 4242 as the contract `facts` keeps it, read for its calm ground and its grid.
fn the_city() -> facts::CityMap {
    let path = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../facts/tests/old_game/answers/city-4242.json"
    );
    let file = std::fs::read_to_string(path).expect("the recorded city");
    let file = Json::parse(&file).expect("a city's file");
    let value = file.get("value").expect("a file holds a value");
    let (_, lattice, _) = catalogue();
    facts::CityMap::of_a_file(value, &lattice, &lattice.ground_rule()).expect("the city")
}

#[test]
fn a_days_tree_over_the_real_city_is_drawn_as_the_old_one() {
    let lines = answers("moment-4242-5");
    let map = the_city();
    let today = facts::Today::new(&map);
    let now = facts::CityNow {
        map: &map,
        today: &today,
    };
    // The routes as the old day grew them, each area's one branch.
    let mut branches: Vec<facts::RouteBranch> = Vec::new();
    for words in all(&lines, "route") {
        let area = cells_of(&words[1])[0];
        if branches.last().is_none_or(|branch| branch.area != area) {
            branches.push(facts::RouteBranch {
                area,
                routes: Vec::new(),
            });
        }
        let branch = branches.last_mut().expect("just put on");
        branch.routes.push(cells_of(&words[2]));
    }
    let grown = facts::GrownRoutes {
        branches,
        parents: base::OrderedMap::new(),
        branches_of_node: base::OrderedMap::new(),
        home_nodes: Vec::new(),
        home_street: None,
        streets: Vec::new(),
        adopted: Vec::new(),
        end_tiles: base::OrderedSet::default(),
    };
    let ground = Some(facts::Mover::ground());
    let grid = Rc::new(facts::ReachabilityGrid::build(now, ground));
    let found = facts::FoundCorridor::default();
    let corridor = facts::Corridor::new(found, Rc::clone(&grid), &map);
    let tree = facts::RouteTree::grown(grown, grid, corridor, &map);
    let mut list = DrawList::default();
    routes(&mut list, &tree, &map);
    assert_lines(&lines_of(&list, 0), &recorded(&lines, "routeline"), "routes");
}

/// What the column is handed at a recorded moment, from its `readout` line.
fn readout_of<'a>(words: &Words, title: &'a str, events: &'a FakeEvents) -> ReadoutNow<'a> {
    let n = |at: usize| int(&words[at]);
    let tiles = [
        TileType::Building,
        TileType::Sidewalk,
        TileType::Road,
        TileType::Crossing,
        TileType::Park,
        TileType::Square,
        TileType::Alley,
        TileType::Playground,
        TileType::Home,
        TileType::Forest,
        TileType::QuietSquare,
        TileType::Courtyard,
        TileType::Spoiled,
    ];
    let ratio = d(&words[20]);
    ReadoutNow {
        seed: n(1),
        day: n(2),
        title,
        phase: [DayPhase::Walking, DayPhase::Returning, DayPhase::Over][n(4) as usize],
        seconds_left: d(&words[5]),
        ground: Ground::City {
            tile: Cell::new(n(7) as i32, n(8) as i32),
            kind: tiles[n(9) as usize],
            calm: yes(&words[10]),
            alley: yes(&words[11]),
        },
        her_place: v(&words[6]),
        speed: d(&words[12]),
        run_excess: d(&words[13]),
        abroad: Abroad::City {
            live: n(14) as usize,
            planned: n(15) as usize,
            owed: n(16),
            crowd: n(17) as usize,
        },
        events,
        // What the script put in place of the engine's counters.
        costs: Costs {
            fps: 57,
            draws: 123,
            objects: 456,
            primitives: 78_910,
            process_ms: 12.3,
            physics_ms: 4.5,
        },
        window: (ratio > 0.0).then_some(Window {
            width: n(18),
            height: n(19),
            ratio,
        }),
        drawn: (n(21), n(22)),
        record: None,
        incoming: d(&words[23]),
        decay: d(&words[24]),
    }
}

#[test]
fn the_readouts_text_is_the_old_one() {
    let rows = Rows::of_the_game();
    for moment in MOMENTS {
        let lines = answers(moment);
        let words = one(&lines, "readout");
        let events = events_of(&lines, &rows);
        let config = RunConfig::parse(&[], "", true, false, None, true);
        let readout = Readout::new(&config, &text(&words[25]));
        let title = text(&words[3]);
        let now = readout_of(words, &title, &events);
        assert_eq!(readout.text(&now), text(&words[26]), "{moment}");
    }
}
