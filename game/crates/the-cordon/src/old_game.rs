//! The closing of day 12's park beside the old game's own answers, to the bit: the cases of
//! `game/recordings/the-cordon/closing.gd`, in whose form the lines below are. Every question the cordon asks of
//! another part (the way-finder, where a thing may start, the live events, the park's people) is answered from the
//! recording, looked up by step and by the question itself; after every step all it is, is written in the recorder's
//! lines and held to the old game's.

mod drawn;
mod fakes;
mod ground;

use crate::cordon::ParkCordon;
use crate::officer::{Job, Phase};
use crate::rig::{Lent, Step};
use base::{Cell, CitySizes, Color, OrderedMap, StreetLattice, Vec2};
use facts::{CityMap, CityNow, EventPlan, FireStreets, Gates, Moves, RunState, TrafficSignals};
use fakes::{RecordedEvents, RecordedPark, RecordedStarts, RecordedWays, Words, f, r, v, way};
use ports::{Cordon, DaysPlans, FakePlans, HerNow, SolidShape, SolidThings, Told};
use rows::EventCatalogue;
use std::collections::BTreeMap;
use std::rc::Rc;

/// The cases of the small set.
const CASES: [(i64, &str, &str); 3] = [
    (4242, "stays", "even"),
    (4245, "edge", "even"),
    (4247, "out", "uneven"),
];

/// Every line of what the cordon is now, by the thing it is of, as the recorder writes it.
fn lines_of(cordon: &ParkCordon) -> Vec<(String, String)> {
    let mut out = Vec::new();
    let mut is = |key: String, line: String| out.push((key, line.trim_end().to_string()));
    is(
        "T".to_string(),
        format!(
            "T {} {} {}",
            f(cordon.elapsed),
            f(cordon.deadline),
            f(cordon.closed_at.unwrap_or(-1.0))
        ),
    );
    let gap: Vec<String> = cordon.gap.iter().map(usize::to_string).collect();
    is("G".to_string(), format!("G {}", gap.join(" ")));
    is("lg".to_string(), format!("lg {}", v(cordon.last_gap)));
    is("ex".to_string(), format!("ex {}", way(&cordon.exit)));
    let mut taped = Vec::new();
    for (s, stretch) in cordon.line.stretches.iter().enumerate() {
        let tiles: Vec<String> = stretch
            .tiles
            .iter()
            .map(|t| format!("{},{}", t.x, t.y))
            .collect();
        is(
            format!("S {s}"),
            format!(
                "S {s} {} {} {},{} {} {}",
                v(stretch.a),
                v(stretch.b),
                stretch.outward.x,
                stretch.outward.y,
                u8::from(stretch.needed),
                tiles.join(" ")
            ),
        );
        if stretch.taped {
            taped.push(s.to_string());
        }
    }
    is("tp".to_string(), format!("tp {}", taped.join(" ")));
    for (n, pole) in cordon.poles.0.iter().enumerate() {
        let falling = pole.is_falling();
        is(
            format!("P {n}"),
            format!(
                "P {n} {} {} {}",
                v(pole.place),
                f(if falling { pole.falls_for } else { 0.0 }),
                f(if falling { pole.fallen } else { 0.0 })
            ),
        );
    }
    officer_lines(cordon, &mut is);
    for leaver in &cordon.people {
        let n = leaver.person;
        let (up, facing, covered) = match &leaver.up {
            Some(seen) if !leaver.gone => {
                (1, base::eight_direction::nearest(seen.facing), seen.clock)
            }
            _ => (0, -1, 0.0),
        };
        is(
            format!("h {n}"),
            format!(
                "h {n} {} {up} {} {facing} {}",
                v(leaver.at),
                u8::from(leaver.gone),
                f(covered)
            ),
        );
    }
    out
}

fn officer_lines(cordon: &ParkCordon, is: &mut impl FnMut(String, String)) {
    for (n, officer) in cordon.officers.iter().enumerate() {
        let job = match officer.job {
            Job::Tape => 0,
            Job::Escort => 1,
        };
        let phase = match officer.phase {
            Phase::Waiting => 0,
            Phase::Approach => 1,
            Phase::Taping => 2,
            Phase::Escorting => 3,
            Phase::Leaving => 4,
            Phase::Gone => 5,
        };
        is(
            format!("o {n}"),
            format!(
                "o {n} {job} {phase} {} {} {} {} {} {} {} {}",
                v(officer.at),
                v(officer.trail.stands_at()),
                v(officer.heading),
                officer.next,
                officer.taped_upto,
                u8::from(officer.holding),
                u8::from(officer.straight),
                f(officer.tape_speed)
            ),
        );
        if officer.phase == Phase::Gone {
            continue;
        }
        let figure = &officer.figure;
        let now = figure.motion.now();
        is(
            format!("f {n}"),
            format!(
                "f {n} {} {} {} {} {} {} {} {} {} {} {}",
                v(figure.stood_at),
                v(figure.stands_at),
                v(figure.heading),
                u8::from(figure.moving),
                figure.sector,
                f(figure.step.at_the_tick()),
                figure.arm.as_ref().map_or(-1, crate::strung::Arm::state),
                u8::from(now.breathes_out),
                now.weight as u8,
                now.looks as u8,
                u8::from(now.has_its_eyes_shut)
            ),
        );
        if officer.job != Job::Tape {
            continue;
        }
        for (which, ribbon) in [&officer.ribbons.loose, &officer.ribbons.pulled]
            .into_iter()
            .enumerate()
        {
            let shown = ribbon.is_shown();
            let from = match ribbon.from {
                Some(from) if shown => cordon.poles.0[from].place,
                _ => Vec2::ZERO,
            };
            is(
                format!("R {n} {which}"),
                format!(
                    "R {n} {which} {} {} {} {} {} {} {} {}",
                    u8::from(shown),
                    v(from),
                    f(ribbon.out),
                    f(ribbon.sunk),
                    u8::from(ribbon.lies),
                    u8::from(ribbon.crossed),
                    u8::from(ribbon.runs),
                    u8::from(ribbon.is_across)
                ),
            );
        }
    }
}

/// A recorded line of what the cordon is, as [`lines_of`] writes it: the pole without where it falls from and the
/// ribbon without where it ends, which are pictures and held by the drawing's comparison.
fn held_line(line: &str) -> (String, String) {
    let words: Vec<&str> = line.split_whitespace().collect();
    let key = match words[0] {
        "T" | "G" | "lg" | "ex" | "tp" => words[0].to_string(),
        "R" => format!("R {} {}", words[1], words[2]),
        tag => format!("{tag} {}", words[1]),
    };
    let kept: Vec<&str> = match words[0] {
        // place, falls for, fallen
        "P" => words[..6].to_vec(),
        // shown, from, (end), out, sunk, lies, crossed, runs, across
        "R" => {
            let mut kept = words[..6].to_vec();
            kept.extend_from_slice(&words[8..]);
            kept
        }
        _ => words.to_vec(),
    };
    (key, kept.join(" "))
}

/// One case as it is read, before its first step.
struct Case {
    map: CityMap,
    today: facts::Today,
    rows: Rc<EventCatalogue>,
    delta: f64,
    park: Cell,
    day_shut: Vec<Cell>,
    plans: FakePlans,
    folk: RecordedPark,
    /// The lines of each step, the one that begins it first.
    steps: Vec<Vec<String>>,
}

fn read(seed: i64, variant: &str, sizes: &str) -> Case {
    let day = ground::laid(seed, 12, sizes);
    let asked: OrderedMap<String, String> = [
        ("block", "10x10"),
        ("streets-up", "80,128"),
        ("streets-across", "72,96"),
    ]
    .iter()
    .filter(|_| sizes == "uneven")
    .map(|(name, said)| (name.to_string(), said.to_string()))
    .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let rows = Rc::new(EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice),
    ));

    let text = ground::text(&format!("{seed}-{variant}.answers"));
    let mut lines = text.lines();
    let mut words = Words::of(lines.next().expect("the case"));
    words.next();
    words.next();
    words.next();
    assert_eq!(words.next(), sizes, "{seed} {variant}");
    let delta = words.float();
    let park = Cell::new(words.whole() as i32, words.whole() as i32);
    let day_shut: Vec<Cell> = lines
        .next()
        .expect("the day")
        .split_whitespace()
        .skip(1)
        .map(|pair| {
            let (x, y) = pair.split_once(',').expect("a tile");
            Cell::new(x.parse().expect("x"), y.parse().expect("y"))
        })
        .collect();

    let mut plans = FakePlans::default();
    let mut folk = RecordedPark::default();
    let mut steps: Vec<Vec<String>> = Vec::new();
    for line in lines {
        let mut words = Words::of(line);
        match words.next() {
            "pl" => {
                let row = rows.by_id(words.next()).expect("a row");
                plans.add(EventPlan::new(&row, words.place(), &[]));
            }
            "pp" => {
                words.whole();
                let at = words.place();
                let who = words.next().to_string().leak();
                let is_a_child = words.whole() == 1;
                let coat = [(); 4].map(|()| words.single() as f32);
                folk.stand(
                    at,
                    who,
                    is_a_child,
                    Color {
                        r: coat[0],
                        g: coat[1],
                        b: coat[2],
                        a: coat[3],
                    },
                    words.next().to_string().leak(),
                );
            }
            "gu" => {
                let person = words.whole() as u32;
                let after = words.float();
                folk.sits_on(person, after, words.float());
            }
            "s" => steps.push(vec![line.to_string()]),
            _ => steps.last_mut().expect("a step").push(line.to_string()),
        }
    }
    Case {
        map: day.map,
        today: day.today,
        rows,
        delta,
        park,
        day_shut,
        plans,
        folk,
        steps,
    }
}

/// Holds the body of a stretch's tape to the old game's, `B` in its middle and size and `W` in what her own body touches
/// where the recorder stood her beside the stretch.
fn holds_the_body(cordon: &ParkCordon, line: &str, at: &str) {
    let mut words = Words::of(line);
    let is_a_body = words.next() == "B";
    let stretch = &cordon.line.stretches[words.whole() as usize];
    let near = |place: Vec2, reach: f64| {
        let half = Vec2::new(reach, reach);
        let mut found = ports::SolidNearHer::new();
        cordon.solid_within(base::Rect::at(place - half, half * 2.0), &mut found);
        let boxes = found.into_iter().map(|solid| match solid.shape {
            SolidShape::Rectangle(half) => (solid.at, half),
            other => panic!("{at}: {other:?}"),
        });
        boxes.collect::<Vec<_>>()
    };
    let middle = (stretch.a + stretch.b) * 0.5;
    if is_a_body {
        let (place, size) = (words.place(), words.place());
        assert!(
            near(middle, 1.0).contains(&(place, size * 0.5)),
            "{at}: {line}"
        );
        return;
    }
    // The places of the recorder's `_her_places()`.
    let touch = base::tuning::PLAYER_BODY_RADIUS + 4.0;
    let offs = [-touch - 0.5, -touch + 0.5, touch - 0.5, touch + 0.5];
    let mut places = vec![middle];
    places.extend(offs.map(|off| middle + stretch.outward.to_vec2() * off));
    places.extend((0..5).map(|part| stretch.a.lerp(stretch.b, f64::from(part) * 0.25)));
    for place in places {
        let radius = base::tuning::PLAYER_BODY_RADIUS;
        let touches = near(place, radius).iter().any(|&(at, half)| {
            let off = place - at;
            let beyond = Vec2::new(
                (off.x().abs() - half.x()).max(0.0),
                (off.y().abs() - half.y()).max(0.0),
            );
            beyond.length() < radius
        });
        assert_eq!(words.whole() == 1, touches, "{at}: {line}: {place:?}");
    }
}

/// Runs one case and holds every step to the old game's lines; answers with the number of steps.
fn holds(seed: i64, variant: &str, sizes: &str) -> usize {
    let label = format!("{seed} {variant}");
    let mut case = read(seed, variant, sizes);
    let mut events = RecordedEvents::new(case.rows.clone());
    let mut city = ports::FakeCity::new(case.map);
    city.today = case.today;
    let mut her = HerNow::standing(Vec2::ZERO, Vec2::new(0.0, 1.0));
    let mut lent = Lent::new(&city, case.rows.clone());
    let fires = FireStreets::default();
    let mut run = RunState::new();
    let lights = TrafficSignals::new(&city.map);
    let gates = Gates::default();
    let mut moves = Moves::default();

    let mut cordon = ParkCordon::new();
    cordon.go_up(
        CityNow {
            map: &city.map,
            today: &city.today,
        },
        case.park,
        &case.day_shut,
    );

    let mut drawing = drawn::Drawing::of(&case.steps);
    let mut old: BTreeMap<String, String> = BTreeMap::new();
    let mut new: BTreeMap<String, String> = BTreeMap::new();
    let steps = case.steps.len();
    for (step, block) in case.steps.into_iter().enumerate() {
        let at = format!("{label}, step {step}");
        let mut ways = RecordedWays::default();
        let mut starts = RecordedStarts::default();
        let mut said = Vec::new();
        let mut shut_in = Vec::new();
        let mut sent = Vec::new();
        let mut bodies = Vec::new();
        let mut listed = None;
        events.begin_step();
        for line in &block {
            let mut words = Words::of(line);
            match words.next() {
                "s" => her.place = words.place(),
                "pe" => {
                    let number = words.whole() as usize;
                    events.stands(number, &mut words);
                }
                "pa" => {
                    let number = words.whole() as usize;
                    events.will_become(number, words.rest());
                }
                "ns" | "nw" | "np" | "nt" => ways.take(line),
                "a" => starts.take(line),
                "lv" => sent.push(format!("{line} keep")),
                "rt" => sent.push(line.clone()),
                "N" => said.push(line[2..].to_string()),
                "X" => shut_in.push(line[2..].to_string()),
                "+" | "-" => drawing.take(line),
                "B" | "W" => bodies.push(line.as_str()),
                "C" => listed = Some((words.whole(), words.whole())),
                "I" => {}
                _ => {
                    let (key, line) = held_line(line);
                    old.insert(key, line);
                }
            }
        }
        let (told, notes) = lent.step(
            &mut cordon,
            case.delta,
            Step {
                her: &her,
                city: &mut city,
                ways: &ways,
                starts: &starts,
                plans: &mut case.plans,
                events: &mut events,
                folk: &mut case.folk,
                fires: &fires,
                run: &mut run,
                lights: &lights,
                gates: &gates,
                moves: &mut moves,
            },
        );
        assert_eq!(notes, said, "{at}: the run's log");
        let fails: Vec<String> = told
            .iter()
            .filter_map(|t| match t {
                Told::HardFail(reason) => Some(reason.clone()),
                _ => None,
            })
            .collect();
        assert_eq!(fails, shut_in, "{at}: shut in");
        // The ground the sent off keep off is the park's own, which the recorder writes no line of.
        let keep = format!(" {}", r(cordon.park));
        let sent_now: Vec<String> = events
            .told()
            .iter()
            .map(|line| match line.strip_prefix("lv ") {
                Some(_) => format!(
                    "{} keep",
                    line.strip_suffix(&keep).expect("the park's rect")
                ),
                None => line.clone(),
            })
            .collect();
        assert_eq!(sent_now, sent, "{at}: who is sent off, and by which way");
        for (key, line) in lines_of(&cordon) {
            new.insert(key, line);
        }
        for (key, line) in &old {
            assert_eq!(new.get(key), Some(line), "{at}: {key}");
        }
        for key in new.keys() {
            assert!(old.contains_key(key), "{at}: {key} is not of the old game");
        }
        drawing.holds(cordon.seen(), &at);
        for line in bodies {
            holds_the_body(&cordon, line, &at);
        }
        if let Some((before, after)) = listed {
            assert_eq!(moves.proposed.size(), before, "{at}: moves");
            cordon.come_down(&mut city.today, &mut moves);
            assert_eq!(moves.proposed.size(), after, "{at}: moves once down");
        }
    }
    steps
}

/// Every case of the folder `OLD_GAME_ANSWERS` names, by the names of its files, the sizes read off each one's head.
fn cases_of(folder: &std::ffi::OsStr) -> Vec<(i64, String, String)> {
    let mut cases: Vec<(i64, String, String)> = std::fs::read_dir(folder)
        .expect("the folder of answers")
        .map(|entry| entry.expect("a file").file_name())
        .filter_map(|name| {
            let name = name.to_str()?.strip_suffix(".answers")?.to_string();
            let (seed, variant) = name.split_once('-')?;
            let text = ground::text(&format!("{name}.answers"));
            let sizes = text.lines().next()?.split_whitespace().nth(3)?.to_string();
            Some((seed.parse().ok()?, variant.to_string(), sizes))
        })
        .collect();
    cases.sort();
    cases
}

#[test]
fn every_step_of_every_case_is_the_old_games() {
    let cases = match std::env::var_os("OLD_GAME_ANSWERS") {
        Some(folder) => cases_of(&folder),
        None => CASES
            .map(|(seed, variant, sizes)| (seed, variant.to_string(), sizes.to_string()))
            .to_vec(),
    };
    assert!(!cases.is_empty(), "no case in the folder");
    for (seed, variant, sizes) in cases {
        let steps = holds(seed, &variant, &sizes);
        assert!(steps > 40, "{seed} {variant}: {steps} steps");
    }
}
