//! The old game's logs, line by line. `game/recordings/the-run-log/ask.sh` has the old game play a few cases and write
//! down what its observer reads in each step and every line its log writes; here the same is handed to the book, the
//! session and the observer through fakes, and the lines they write are held to the old ones, sign for sign. The city is
//! the one the old game wrote down for `facts`. `RUN_LOG_ANSWERS` names a folder of other answers and
//! `RUN_LOG_CASES` their cases.
//!
//! **What is compared is this part's lines alone** ([`is_ours`]): the headers, the three `plan` lines of a day and what
//! the observer writes. The lines other parts leave on the trace are left out.

use base::{
    BabyState, Cell, CitySizes, DayPhase, DayResult, Json, OrderedMap, RunTrace, StreetLattice,
    Vec2,
};
use facts::{
    CityMap, CityNow, CityState, ClosureKind, DawnWishes, DayStreets, DayWalk, EscapeWalk, EventId,
    EventPlan, FireStreets, RegionPlan, RoadClosure, Today,
};
use ports::{
    Alert, BabyNow, DayNow, DaysPlans, EventNow, EventPhase, FakeEvents, FakePage, FakePlans,
    FakeSources, HerNow, SourceId, Told,
};
use rows::EventCatalogue;
use std::path::PathBuf;
use std::rc::Rc;
use the_run_log::{BadgeSeen, Book, Observer, Strands, Walk, session};

fn folder() -> PathBuf {
    std::env::var_os("RUN_LOG_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

/// The city of `seed` as `facts` has it written down, on the game's own sizes, which the dev flags make it on: of its
/// recorded cities those of 4242 and 4245 are such.
fn city(seed: i64) -> (StreetLattice, CityMap) {
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join(format!("../facts/tests/old_game/answers/city-{seed}.json"));
    let file = std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{seed}: {why}"));
    let file = Json::parse(&file).expect("a file of JSON");
    let lattice = StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None);
    let value = file.get("value").expect("a file holds a value");
    let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
    (lattice, map)
}

fn number(word: &str) -> f64 {
    f64::from_bits(
        u64::from_str_radix(word, 16)
            .expect("a number's bits")
            .swap_bytes(),
    )
}

fn numbers(words: &str) -> Vec<f64> {
    words.split_whitespace().map(number).collect()
}

fn whole(word: &str) -> i64 {
    word.parse().expect("a whole number")
}

/// The day's routes as the old game answered for the tile she stood on.
#[derive(Default)]
struct Answered {
    on: bool,
    branches: Vec<i64>,
}

impl Strands for Answered {
    fn is_on_the_corridor(&self, _tile: Cell) -> bool {
        self.on
    }
    fn branches_on(&self, _tile: Cell) -> Vec<i64> {
        self.branches.clone()
    }
}

/// All that stands as the last lines said it.
struct State {
    day: DayNow,
    her: HerNow,
    baby: BabyNow,
    events: FakeEvents,
    /// The old game's number of each event, and ours.
    ids: OrderedMap<String, EventId>,
    lines_of_events: OrderedMap<String, (String, bool)>,
    /// The old game's numbers of those that are live, in its order.
    live: Vec<String>,
    from_events: FakeSources,
    from_crowd: FakeSources,
    badges: Vec<BadgeSeen>,
    contact: Option<Vec2>,
    routes: Option<Answered>,
}

impl State {
    fn new() -> Self {
        let zero = Vec2::new(0.0, 0.0);
        Self {
            day: DayNow {
                day: 1,
                phase: DayPhase::Walking,
                is_running: false,
                seconds_left: 0.0,
                seconds_total: 0.0,
                exit_taken: None,
            },
            her: HerNow::standing(zero, zero),
            baby: BabyNow {
                excitement: 0.0,
                sleepiness: 0.0,
                state: BabyState::Awake,
                is_asleep: false,
                incoming: 0.0,
                decay: 0.0,
                decay_rate: 0.0,
                sensitivity: 1.0,
                from_herself: 0.0,
                incoming_from_herself: 0.0,
                decay_lately: 0.0,
                stall: "",
            },
            events: FakeEvents::default(),
            ids: OrderedMap::new(),
            lines_of_events: OrderedMap::new(),
            live: Vec::new(),
            from_events: FakeSources::default(),
            from_crowd: FakeSources::default(),
            badges: Vec::new(),
            contact: None,
            routes: None,
        }
    }

    fn hear(&mut self, kind: &str, rest: &str) {
        match kind {
            "D" => {
                let (running, times) = rest.split_once(' ').expect("running and times");
                let times = numbers(times);
                self.day.is_running = running == "1";
                (self.day.seconds_total, self.day.seconds_left) = (times[0], times[1]);
            }
            "P" => {
                let v = numbers(rest);
                self.her.place = Vec2::new(v[0], v[1]);
                self.her.facing = Vec2::new(v[2], v[3]);
                self.her.velocity = Vec2::new(v[4], v[5]);
                self.her.steering = Vec2::new(v[6], v[7]);
                self.her.run_excess = v[8];
                self.her.alert = [Alert::None, Alert::Soon, Alert::Now][v[9] as usize];
                self.her.hold.detained_for = v[10];
            }
            "B" => {
                let v = numbers(rest);
                (self.baby.excitement, self.baby.sleepiness) = (v[0], v[1]);
                (self.baby.is_asleep, self.baby.incoming) = (v[2] != 0.0, v[3]);
            }
            "E" => {
                let id = rest.split(' ').next().expect("a number").to_owned();
                self.lines_of_events.insert(id, (rest.to_owned(), false));
            }
            "O" => self.order(rest),
            "X" => {
                let v = numbers(rest);
                let one = SourceId::Bump(0);
                self.from_events = FakeSources(vec![(one, v[0], 0.0, false)]);
                self.from_crowd = FakeSources(vec![(one, v[1], 0.0, false)]);
            }
            "G" => {
                self.badges = rest
                    .split('|')
                    .filter(|badge| !badge.is_empty())
                    .map(|badge| {
                        let mut words = badge.split(' ');
                        let logged_name = words.next().expect("a name").to_owned();
                        let distance = number(words.next().expect("a distance"));
                        let approach = number(words.next().expect("a pace"));
                        BadgeSeen {
                            logged_name,
                            distance,
                            approach,
                        }
                    })
                    .collect();
            }
            "K" => {
                let v = numbers(rest);
                self.contact = v[0].is_finite().then(|| Vec2::new(v[0], v[1]));
            }
            "Q" => {
                let mut words = rest.split_whitespace();
                let on = words.next() == Some("1");
                let branches = words.map(whole).collect();
                self.routes = Some(Answered { on, branches });
            }
            _ => panic!("no such line: {kind}"),
        }
    }

    /// The live events of this step, in the old game's order.
    fn order(&mut self, rest: &str) {
        let live: Vec<String> = rest.split_whitespace().map(str::to_owned).collect();
        let gone: Vec<String> = self
            .ids
            .keys()
            .filter(|id| !live.contains(id))
            .cloned()
            .collect();
        for id in gone {
            if let Some(ours) = self.ids.erase(&id) {
                self.events.live.take(ours);
            }
        }
        self.live = live;
    }

    /// Puts what was last said of each live event into the fake, a new one at the end.
    fn bring_the_events(&mut self, rows: &EventCatalogue) {
        for old in self.live.clone() {
            let (line, is_heard) = self.lines_of_events.get(&old).expect("said before").clone();
            if is_heard {
                continue;
            }
            let mut words = line.split(' ').skip(1);
            let row = words.next().expect("a row");
            let row = rows
                .all()
                .iter()
                .find(|def| def.id() == row)
                .unwrap_or_else(|| panic!("no row {row}"));
            let logged_name = words.next().expect("a name").to_owned();
            let flags: Vec<bool> = words
                .next()
                .expect("flags")
                .chars()
                .map(|c| c == '1')
                .collect();
            let x = number(words.next().expect("x"));
            let y = number(words.next().expect("y"));
            let ours = *self.ids.get_or_insert_with(old.clone(), || {
                self.events.stand(EventNow::standing(row, Vec2::new(x, y)))
            });
            let event = self.events.live.get_mut(ours).expect("it stands");
            event.logged_name = logged_name;
            event.place = Vec2::new(x, y);
            event.phase = match (flags[0], flags[9]) {
                (true, _) => EventPhase::Gone,
                (false, true) => EventPhase::Leaving,
                (false, false) => EventPhase::Running,
            };
            event.is.ending_the_day = flags[1];
            event.is.pursuing = flags[2];
            event.is.after_a_passer_by = flags[3];
            event.is.waiting = flags[4];
            event.is.warning_by_radius = flags[5];
            event.is.telegraphing = flags[6];
            event.is.given_up = flags[7];
            event.is.stopping_her = flags[8];
            // The fake answers `closes_on` by this, and `field_reaches` by the reach.
            event.is.driving = flags[10];
            event.reach.heard = if flags[11] { f64::INFINITY } else { -1.0 };
            self.lines_of_events.insert(old, (line, true));
        }
    }
}

/// Whether a line of the old log is one this part writes.
fn is_ours(line: &str) -> bool {
    if line.is_empty() || line.starts_with("day ") || line.starts_with("nappy ") {
        return true;
    }
    if line.starts_with("settings") {
        return true;
    }
    let kind = line.get(8..16).unwrap_or_default().trim_end();
    let text = line.get(17..).unwrap_or_default();
    match kind {
        "plan" => ["closed: ", "calm: ", "events: "]
            .iter()
            .any(|head| text.starts_with(head)),
        "contact" => text.starts_with("walked within"),
        // The other `cue` lines are the hints'.
        "cue" => text.starts_with("the mark over") || text.starts_with("edge badge"),
        "start" | "path" | "cross" | "road" | "calm" | "left" | "freeze" | "thaw" | "run"
        | "idle" | "blocked" | "turn" | "crowd" | "near" | "chase" | "closure" | "home"
        | "lost" | "woke" | "asleep" | "quiet" => true,
        _ => false,
    }
}

/// A bump's, a horn's and a car's loss line without what each owner of sources gives her: the old game reads both at the moment of
/// the signal, in the middle of the crowd's step, and the observer at the end of it, when walkers have gone on. Every
/// other line stands whole.
fn without_the_sources(line: &str) -> String {
    let is_heard = line.contains("walked into somebody")
        || line.contains("sounded its horn")
        || line.contains(" to car ");
    match (line.split_once(" (crowd "), is_heard) {
        (Some((before, rest)), true) => {
            let after = rest.split_once(')').map_or("", |(_, after)| after);
            format!("{before}{after}")
        }
        _ => line.to_owned(),
    }
}

/// What heads the walk that is being told.
#[derive(Default)]
struct Walked {
    /// The rows of the day's plan, in its order.
    plans: FakePlans,
}

struct Replay {
    state: State,
    book: Book,
    observer: Observer,
    page: FakePage,
    rows: EventCatalogue,
    map: Option<CityMap>,
    today: Option<Today>,
    streets: Option<DayStreets>,
    walked: Walked,
    arcs: CityState,
    /// How many steps and lines were held to the old ones.
    steps: usize,
    lines: usize,
}

impl Replay {
    fn walk<'a>(
        state: &'a State,
        walked: &'a Walked,
        now: &'a CityNow<'a>,
        streets: Option<&'a DayStreets>,
        arcs: &'a CityState,
    ) -> Walk<'a> {
        Walk {
            day: state.day,
            her: &state.her,
            baby: &state.baby,
            world: now,
            city: Some(*now),
            streets,
            routes: state.routes.as_ref().map(|routes| routes as &dyn Strands),
            events: Some((&state.events, &state.from_events)),
            crowd: Some(&state.from_crowd),
            plans: Some(&walked.plans as &dyn DaysPlans),
            arcs,
            contact: state.contact,
            badges: &state.badges,
            section: "",
        }
    }

    fn a_walk_is_planned(&mut self, head: &str, rows: &str, closures: &[String]) {
        let v: Vec<&str> = head.split(' ').collect();
        let (day, act, run_seed, city_seed) = (whole(v[0]), whole(v[1]), whole(v[2]), whole(v[3]));
        let (length, closes) = (number(v[4]), v[5] == "1");
        let (_, map) = city(city_seed);
        let mut today = Today::new(&map);
        let wishes = DawnWishes {
            day,
            act,
            ..DawnWishes::default()
        };
        // The blocks as far as the calendar alone has brought them by this day: these cases sleep in none that
        // moves a block by itself.
        for so_far in 1..=day {
            self.arcs
                .begin_day(map.plans_by_block(), so_far, &mut RunTrace::default());
        }
        today.repaint(&map, &self.arcs, &wishes, &mut RunTrace::default());
        let mut plans = FakePlans::default();
        let nowhere = Vec2::INF;
        for row in rows.split_whitespace() {
            let def = self.rows.all().iter().find(|def| def.id() == row);
            plans.add(EventPlan::new(def.expect("a row"), nowhere, &[]));
        }
        let segments = map.street_network().segments().to_vec();
        let closures: Vec<RoadClosure> = closures
            .iter()
            .map(|line| {
                let v: Vec<i64> = line.split(' ').map(whole).collect();
                let kind = [
                    ClosureKind::Roadworks,
                    ClosureKind::FallenTree,
                    ClosureKind::Crash,
                    ClosureKind::Cordon,
                    ClosureKind::Rubble,
                    ClosureKind::Park,
                    ClosureKind::Crane,
                ][v[0] as usize];
                let street = segments.iter().find(|segment| {
                    let key = segment.key();
                    let at = key.junction;
                    (i64::from(at.x), i64::from(at.y), i64::from(key.runs_up)) == (v[1], v[2], v[3])
                });
                RoadClosure::of_a_street(kind, *street.expect("a street of this city"))
            })
            .collect();
        let way = EscapeWalk {
            streets: Vec::new(),
            tiles: Default::default(),
            street_tiles: Default::default(),
            end_tiles: Default::default(),
            starts_in: None,
            start: Vec2::new(0.0, 0.0),
            ends: Vec::new(),
            corridor: None,
        };
        let streets = DayStreets::new(
            CityNow {
                map: &map,
                today: &today,
            },
            DayWalk::Escape(Box::new(way)),
            None,
            RegionPlan::new(),
            closures,
            FireStreets::default(),
        );
        self.walked = Walked { plans };
        let heading = session::Heading::Day {
            day,
            act,
            run_seed,
            city_seed,
            length,
        };
        session::world_stands(&mut self.book, heading, false);
        self.state.bring_the_events(&self.rows);
        let now = CityNow {
            map: &map,
            today: &today,
        };
        let walk = Self::walk(&self.state, &self.walked, &now, Some(&streets), &self.arcs);
        session::day_planned(&mut self.book, &mut self.observer, &walk, closes, false);
        (self.map, self.today, self.streets) = (Some(map), Some(today), Some(streets));
    }

    fn step(&mut self, delta: f64, told: &[Told], ended: Option<(DayResult, String, String)>) {
        let (Some(map), Some(today)) = (&self.map, &self.today) else {
            return;
        };
        self.state.bring_the_events(&self.rows);
        let now = CityNow { map, today };
        let walk = Self::walk(
            &self.state,
            &self.walked,
            &now,
            self.streets.as_ref(),
            &self.arcs,
        );
        self.observer
            .step(&mut self.book, &walk, told, delta, &mut self.page);
        if let Some((result, cause, reason)) = ended {
            let how = (result, cause.as_str(), reason.as_str());
            session::day_ended(
                &mut self.book,
                &mut self.observer,
                &walk,
                how,
                &mut self.page,
            );
        }
    }

    /// What was told between two steps, with no step of the watches: a run whose day does not go on only hears. A
    /// waking is heard only while it does, and has a step of no length.
    fn hear(&mut self, told: &[Told], ended: Option<(DayResult, String, String)>) {
        let is_running = self.state.day.is_running;
        self.state.day.is_running = told.contains(&Told::BabyStateChanged(BabyState::Awake));
        self.step(0.0, told, ended);
        self.state.day.is_running = is_running;
    }

    /// Holds what has been written since the last time to what the old log has, or says where they part.
    fn hold(&mut self, old: &mut Vec<String>, at: &str) {
        let mut ours = self.book.take_lines();
        ours.retain(|line| is_ours(line));
        let heard = |lines: &[String]| lines.iter().map(|line| without_the_sources(line)).collect();
        let (ours_held, old_held): (Vec<String>, Vec<String>) = (heard(&ours), heard(old));
        assert_eq!(ours_held, old_held, "{at}");
        self.lines += ours.len();
        old.clear();
    }
}

fn replay(name: &str) -> (usize, usize) {
    let path = folder().join(format!("{name}.answers"));
    let file = std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{name}: {why}"));
    let lattice = StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None);
    let chargers = EventCatalogue::shipped_charger_timing();
    let mut replay = Replay {
        state: State::new(),
        book: Book::default(),
        observer: Observer::new(),
        page: FakePage::default(),
        rows: EventCatalogue::new(&chargers, &Rc::new(lattice)),
        map: None,
        today: None,
        streets: None,
        walked: Walked::default(),
        arcs: CityState::default(),
        steps: 0,
        lines: 0,
    };
    replay.book.open(false, "STAMP", "VERSION", &[]);
    let mut old = Vec::new();
    let (mut delta, mut told, mut ended) = (0.0, Vec::new(), None);
    let mut in_a_step = false;
    // What an act of the old script had the game tell between two steps: heard with all as it then stood.
    let mut in_between = false;
    let mut head: Option<(String, String, Vec<String>)> = None;
    for (at, line) in file.lines().enumerate() {
        let (kind, rest) = line.split_once(' ').unwrap_or((line, ""));
        let ends_the_step = matches!(kind, "S" | "N" | "H") && in_a_step;
        if ends_the_step {
            replay.step(delta, &told, ended.take());
            replay.steps += 1;
            replay.hold(
                &mut old,
                &format!("{name}: the step before line {}", at + 1),
            );
            told.clear();
            in_a_step = false;
        }
        if matches!(kind, "S" | "N" | "H") && in_between {
            replay.hear(&told, ended.take());
            replay.hold(&mut old, &format!("{name}: an act before line {}", at + 1));
            told.clear();
            in_between = false;
        }
        // The lines of a walk's beginning end where the next step or walk does.
        if matches!(kind, "S" | "N")
            && let Some((said, rows, closures)) = head.take()
        {
            replay.a_walk_is_planned(&said, &rows, &closures);
            replay.hold(
                &mut old,
                &format!("{name}: the walk before line {}", at + 1),
            );
        }
        match kind {
            "S" => (delta, in_a_step) = (number(rest), true),
            "N" => {}
            "H" => in_between = true,
            "W" => head = Some((rest.to_owned(), String::new(), Vec::new())),
            "R" => head.as_mut().expect("a walk").1 = rest.to_owned(),
            // The plan's words are in the log's own lines.
            "M" => {}
            "C" => head.as_mut().expect("a walk").2.push(rest.to_owned()),
            "L" => {
                if is_ours(rest) {
                    old.push(rest.to_owned());
                }
            }
            "T" => {
                let (what, rest) = rest.split_once(' ').unwrap_or((rest, ""));
                let place = |rest: &str| {
                    let v = numbers(rest);
                    Vec2::new(v[0], v[1])
                };
                match what {
                    "asleep" => told.push(Told::ReturnBegan),
                    "baby" => told.push(Told::BabyStateChanged(
                        [BabyState::Awake, BabyState::Asleep, BabyState::Crying]
                            [whole(rest) as usize],
                    )),
                    "quiet" => told.push(Told::CityWentQuiet),
                    "bumped" => told.push(Told::CrowdBumped(place(rest))),
                    "horn" => told.push(Told::CarNearMiss(place(rest))),
                    "ended" => {
                        let v: Vec<&str> = rest.splitn(3, '|').collect();
                        let result = [
                            DayResult::Won,
                            DayResult::LostCrying,
                            DayResult::LostTimeout,
                            DayResult::LostHardFail,
                        ][whole(v[0]) as usize];
                        ended = Some((result, v[1].to_owned(), v[2].to_owned()));
                    }
                    _ => panic!("nothing told: {what}"),
                }
            }
            _ => replay.state.hear(kind, rest),
        }
    }
    if in_between {
        replay.hear(&told, ended.take());
    }
    if in_a_step {
        replay.step(delta, &told, ended.take());
        replay.steps += 1;
    }
    replay.hold(&mut old, &format!("{name}: the end"));
    (replay.steps, replay.lines)
}

#[test]
fn old_game_the_log_of_each_case_is_written_line_for_line() {
    let names = std::env::var("RUN_LOG_CASES").unwrap_or_else(|_| "days walk-5".to_owned());
    for name in names.split_whitespace() {
        let (steps, lines) = replay(name);
        assert!(
            steps > 100 && lines > 10,
            "{name}: {steps} steps, {lines} lines"
        );
        println!("{name}: {steps} steps, {lines} lines the same");
    }
}
