//! Whole dawns of the old game, question by question.
//!
//! The city and what each question is asked among are made again from the lines. Of the pictures' boxes the judge is
//! answered what the old game read, and a box the old game did not read stops the test.

use crate::lines::{
    self, Boxes, cell, list, number, of, pairs, place, street, text, tiles, whole, yes,
};
use base::{BlockerRole, Cell, Json, Random, Rect, StreetLattice, Vec2, hash::hash_text};
use facts::{
    CityMap, CityNow, CityState, ClosureKind, Corridor, DawnWishes, DayWalk, DrawnBox, EscapeWalk,
    EventPlan, FireStreets, HeldFor, Mover, ReachabilityGrid, RoadClosure, RoadDugUp, Today,
    WorldMap,
};
use ports::{BuildAsk, BuildsPlans, DrawnBoxes, MakesTheRules, RoomOnTheStreet, RulesAsk};
use rows::{EventCatalogue, EventDef};
use std::cell::RefCell;
use std::collections::BTreeMap;
use std::path::PathBuf;
use std::rc::Rc;
use street_judge::{PlanBuilder, StreetRules};

/// Seeds played on sizes other than the game's.
const OTHER_SIZES: [(i64, &[(&str, &str)]); 1] = [(
    4247,
    &[
        ("block", "10x10"),
        ("streets-up", "80,128"),
        ("streets-across", "72,96"),
    ],
)];

/// How many differences of a dawn are told before it is given up.
const TOLD: usize = 12;

fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || {
            PathBuf::from(concat!(
                env!("CARGO_MANIFEST_DIR"),
                "/tests/old_game/answers"
            ))
        },
        PathBuf::from,
    )
}

fn read(name: &str) -> String {
    let path = folder().join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

fn city(seed: i64) -> CityMap {
    let other = OTHER_SIZES.iter().find(|(of, _)| *of == seed);
    let asked = lines::sizes(other.map_or(&[], |(_, said)| said));
    let lattice = StreetLattice::new(&base::CitySizes::read(&asked), None);
    let file = Json::parse(&read(&format!("city-{seed}.json"))).expect("a city's file");
    CityMap::of_a_file(of(&file, "value"), &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why))
}

type PlanWords = (usize, Vec<u32>);

fn words_of(plan: &EventPlan) -> PlanWords {
    let ends = [plan.placed_at(), plan.faces()];
    let places = ends.iter().chain(plan.walks());
    let words = places
        .flat_map(|at| [at.x.to_bits(), at.y.to_bits()])
        .collect();
    (Rc::as_ptr(plan.row()) as usize, words)
}

/// The boxes the old game read, by the plan they are of.
#[derive(Default)]
struct ReadBoxes(RefCell<BTreeMap<PlanWords, Boxes>>);

impl ReadBoxes {
    fn put(&self, plan: &EventPlan, boxes: Option<Boxes>) {
        if let Some(boxes) = boxes {
            self.0.borrow_mut().insert(words_of(plan), boxes);
        }
    }

    fn of(&self, plan: &EventPlan) -> Boxes {
        let read = self.0.borrow();
        let found = read.get(&words_of(plan));
        found
            .unwrap_or_else(|| panic!("the old game read no box of {}", plan.row_id()))
            .clone()
    }
}

impl DrawnBoxes for ReadBoxes {
    fn vehicle_of(&self, _world: &dyn WorldMap, plan: &EventPlan) -> Option<DrawnBox> {
        self.of(plan).vehicle
    }

    fn people_reach(&self, _world: &dyn WorldMap, plan: &EventPlan) -> Rect {
        self.of(plan).reach
    }

    fn people_of(&self, _world: &dyn WorldMap, plan: &EventPlan) -> Vec<DrawnBox> {
        self.of(plan).people
    }
}

/// The ground as the dawn's planner found it, and the grid the day's routes grew on.
fn ground(map: &CityMap, day: i64, said: &Json) -> (Today, Rc<ReachabilityGrid>) {
    let trace = &mut base::RunTrace::new();
    let mut arcs = CityState::new();
    arcs.restore(of(said, "arcs"));
    arcs.begin_day(map.plans_by_block(), day, trace);
    let fenced = cell(of(said, "fenced"));
    let wishes = DawnWishes {
        spent_calm: list(of(said, "spent"), cell),
        fenced: (fenced != Cell::new(-1, -1)).then(|| (fenced, whole(of(said, "fenced_act")))),
        act: whole(of(said, "act")),
        day,
    };
    let mut today = Today::new(map);
    // A city no day was ever painted over, the escape's on a run that played none, is as it was made.
    if wishes.act != 0 {
        today.repaint(map, &arcs, &wishes, trace);
    }
    let grid = ReachabilityGrid::build(CityNow { map, today: &today }, Some(Mover::ground()));
    today.set_closure_tree_pits(&list(of(said, "closure_pits"), cell));
    let closures = pairs(
        of(said, "closures"),
        |kind| closure_kind(text(kind)),
        street,
    );
    let closures: Vec<RoadClosure> = closures
        .into_iter()
        .map(|(kind, key)| {
            let segments = map.street_network().segments();
            let shut = segments
                .iter()
                .find(|segment| segment.key() == key)
                .expect("a street");
            RoadClosure::of_a_street(kind, *shut)
        })
        .collect();
    let pits = list(of(said, "dug_up"), cell);
    // Which filling lies in the road is not read by whoever closes it.
    let filling = rows::street_filling::roadworks(false);
    today.close_streets(
        map,
        &closures,
        &[RoadDugUp::new(filling, Vec2::ZERO, &pits)],
    );
    for (key, reasons) in pairs(of(said, "held"), street, whole) {
        let all = [
            HeldFor::Closure,
            HeldFor::Wall,
            HeldFor::Door,
            HeldFor::Home,
            HeldFor::Seal,
        ];
        for (bit, why) in all.into_iter().enumerate() {
            if reasons & (1 << bit) != 0 {
                today.hold_segment(key, why);
            }
        }
    }
    for tile in list(of(said, "soft"), cell) {
        today.seal_soft_tile(tile);
    }
    today.set_seal_tree_pits(&list(of(said, "seal_pits"), cell));
    let now = CityNow { map, today: &today };
    let hex: String = now
        .tile_types()
        .iter()
        .map(|kind| format!("{kind:02x}"))
        .collect();
    assert_eq!(
        hash_text(&hex),
        whole(of(said, "tiles")),
        "the ground of day {day}"
    );
    let mut closed: Vec<Cell> = today.closed_tile_set().iter().copied().collect();
    let mut told = list(of(said, "closed"), cell);
    closed.sort_unstable();
    told.sort_unstable();
    assert_eq!(closed, told, "the closed tiles of day {day}");
    (today, Rc::new(grid))
}

fn closure_kind(name: &str) -> ClosureKind {
    match name {
        "ROADWORKS" => ClosureKind::Roadworks,
        "FALLEN_TREE" => ClosureKind::FallenTree,
        "CRASH" => ClosureKind::Crash,
        "CORDON" => ClosureKind::Cordon,
        "RUBBLE" => ClosureKind::Rubble,
        "CRANE" => ClosureKind::Crane,
        _ => panic!("no closure {name:?}"),
    }
}

/// The escape's walk, as far as the judge reads it: its streets, where she starts and where it ends.
fn escape_walk(said: &Json) -> DayWalk {
    DayWalk::Escape(Box::new(EscapeWalk {
        streets: list(of(said, "streets"), street),
        tiles: Default::default(),
        street_tiles: Default::default(),
        end_tiles: Default::default(),
        starts_in: None,
        start: place(of(said, "start")),
        ends: list(of(said, "ends"), place),
        corridor: None,
    }))
}

fn a_dawn(seed: i64, day: i64, map: &CityMap, lines: &str) -> Vec<String> {
    let mut faults = Vec::new();
    let mut said = lines
        .lines()
        .map(|line| Json::parse(line).expect("a line of JSON"));
    let mut next = || {
        let line = said.next().expect("a line");
        let line = line.as_list().expect("a list");
        (text(&line[0]).to_owned(), line[1].clone())
    };
    let (kind, of_the_ground) = next();
    assert_eq!(kind, "ground");
    let (today, grid) = ground(map, day, &of_the_ground);
    // A day has the corridor of its routes; the escape grows none and keeps its walk open instead.
    let (kind, of_the_walk) = next();
    let (corridor, escape, from_her_door) = match kind.as_str() {
        "corridor" => {
            let found = lines::found_corridor(&of_the_walk);
            (Some(Corridor::new(found, grid, map)), None, true)
        }
        "walk" => (
            None,
            Some(escape_walk(&of_the_walk)),
            yes(of(&of_the_walk, "from_her_door")),
        ),
        other => panic!("no walk of the kind {other:?}"),
    };
    let city = CityNow { map, today: &today };
    let shared = Rc::new(map.lattice().clone());
    let catalogue = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &shared);
    let boxes = Rc::new(ReadBoxes::default());
    let rules = StreetRules::new(Rc::clone(&boxes) as Rc<dyn DrawnBoxes>);
    let ground = rules.ground(city, corridor.as_ref(), from_her_door);
    let mut standing: Vec<EventPlan> = Vec::new();
    let mut judges: Vec<Box<dyn RoomOnTheStreet>> = Vec::new();
    let mut rows: Vec<Rc<EventDef>> = Vec::new();
    let mut plans: Vec<EventPlan> = Vec::new();
    let mut among: Vec<usize> = Vec::new();
    let mut placed = 0;
    let mut came: BTreeMap<String, usize> = BTreeMap::new();
    for (at, line) in said.enumerate() {
        let line = line.as_list().expect("a list");
        let mut differs = |what: String| {
            faults.push(format!("{seed} day {day}, line {}: {what}", at + 3));
        };
        let candidate = |from: usize| {
            let row = &rows[whole(&line[from]) as usize];
            let way = list(&line[from + 2], place);
            let mut plan = EventPlan::new(row, place(&line[from + 1]), &way);
            plan.face(place(&line[from + 3]));
            plan
        };
        match text(&line[0]) {
            "row" => rows.push(lines::row(&catalogue, day, &line[1])),
            "plan" => {
                let plan = lines::plan(&rows, &line[1]);
                boxes.put(&plan, lines::boxes(&line[2]));
                plans.push(plan);
            }
            "standing" => {
                let at = list(&line[1], |at| whole(at) as usize);
                standing = at.iter().map(|at| plans[*at].clone()).collect();
            }
            "judge" => {
                let of = |name: &str| of(&line[1], name);
                let keeps_her_walk_open = list(of("rules"), |rule| text(rule) == "WalkOpenRule")
                    .contains(&true)
                    .then(|| (standing.as_slice(), escape.as_ref().expect("the walk")));
                let fires = FireStreets {
                    may_burn: list(of("may_burn"), street).into_iter().collect(),
                    kept_open: list(of("kept_open"), street).into_iter().collect(),
                };
                judges.push(rules.room(
                    city,
                    &RulesAsk {
                        corridor: corridor.as_ref(),
                        notices_one_at_a_time: yes(of("one_notice")),
                        keeps_her_walk_open,
                        leave_alone: &list(of("leave_alone"), lines::area),
                        doors: &list(of("doors"), place),
                        keeps_the_main_road_open: yes(of("main_open")),
                        fires: Some(&fires),
                        judges_what_is_drawn: yes(of("drawn")),
                    },
                ));
            }
            "quiet" => judges[whole(&line[1]) as usize].keep_quiet(&list(&line[2], lines::area)),
            "among" => {
                let (head, end) = (whole(&line[1]) as usize, whole(&line[2]) as usize);
                let between = list(&line[3], |at| whole(at) as usize);
                let kept_from = among.len() - end;
                among.splice(head..kept_from, between);
                placed = whole(&line[4]) as usize;
            }
            "build" => {
                let row = &rows[whole(&line[1]) as usize];
                let asked = BuildAsk {
                    row: Rc::clone(row),
                    tile: cell(&line[2]),
                    within: tiles(&line[3]),
                    passes_todays_bodies: yes(&line[4]),
                };
                let state = |at: usize| text(&line[at]).parse::<i64>().expect("a number");
                let mut draws = Random::new(state(5));
                for _ in 0..100_000 {
                    if draws.state() == state(6) || state(6) == 0 {
                        break;
                    }
                    draws.randi();
                }
                let undrawn = draws.state();
                let made = PlanBuilder.build(city, &asked, &mut draws);
                let told = line[8]
                    .as_list()
                    .map(|all| (place(&all[0]), list(&all[1], place), place(&all[2])));
                let made = made.map(|plan| (plan.placed_at(), plan.walks().to_vec(), plan.faces()));
                if made != told {
                    differs(format!(
                        "built {} at {:?}: {made:?}, was {told:?}",
                        row.id(),
                        asked.tile
                    ));
                }
                let told = if state(6) == 0 { undrawn } else { state(7) };
                if draws.state() != told {
                    differs(format!("{} at {:?} drew otherwise", row.id(), asked.tile));
                }
            }
            "room" => {
                let plan = candidate(2);
                boxes.put(&plan, lines::boxes(&line[12]));
                let role = lines::role_of(whole(&line[6]));
                let list: Vec<&EventPlan> = among.iter().map(|at| &plans[*at]).collect();
                let judge = &mut judges[whole(&line[1]) as usize];
                let tile = cell(&line[7]);
                let left = judge.room(city, &plan, role, tile, &list);
                let by = text(&line[10]);
                *came.entry(by.to_owned()).or_insert(0) += 1;
                let told = (number(&line[8]), yes(&line[9]));
                if (left.room.to_bits(), left.is_the_grounds) != (told.0.to_bits(), told.1) {
                    differs(format!(
                        "{} at {tile:?}: {left:?}, was {told:?} by {by:?} among {} ({placed} placed)",
                        plan.row_id(),
                        list.len()
                    ));
                }
                let takes: BlockerRole = judge.role_it_takes(city, &plan, role);
                if takes != lines::role_of(whole(&line[11])) {
                    differs(format!(
                        "{} at {tile:?} takes the role {takes:?}",
                        plan.row_id()
                    ));
                }
            }
            "lines" => {
                let mut plan = candidate(2);
                plan.give_role(lines::role_of(whole(&line[6])));
                let list: Vec<&EventPlan> = among.iter().map(|at| &plans[*at]).collect();
                let judge = &mut judges[whole(&line[1]) as usize];
                let kept = judge.keeps_her_lines(city, &plan, &list);
                *came.entry("her lines".to_owned()).or_insert(0) += 1;
                if kept != yes(&line[7]) {
                    differs(format!("{} keeps her lines: {kept}", plan.row_id()));
                }
            }
            "offers" => {
                let row = &rows[whole(&line[1]) as usize];
                if ground.is_a_wall_by_cost(row) != yes(&line[2]) {
                    differs(format!("{} is a wall by cost otherwise", row.id()));
                }
                let mut sums = vec![sum(ground.offers_for(row, None))];
                sums.extend(
                    (0..4).map(|role| sum(ground.offers_for_role(row, lines::role_of(role)))),
                );
                sums.push(sum(ground.fronts_for(row)));
                let short: Vec<(Cell, f64)> = ground
                    .fronts_short_of_road(row)
                    .iter()
                    .map(|tile| (*tile, 1.0))
                    .collect();
                sums.push(sum(&short));
                let told = list(&line[3], |two| list(two, whole));
                if sums.iter().map(|two| two.to_vec()).collect::<Vec<_>>() != told {
                    differs(format!(
                        "the ground of {}: {sums:?}, was {told:?}",
                        row.id()
                    ));
                }
            }
            other => panic!("no line of the kind {other:?}"),
        }
        if faults.len() >= TOLD {
            break;
        }
    }
    let words: Vec<String> = came
        .iter()
        .map(|(by, times)| format!("{by:?} {times}"))
        .collect();
    println!("{seed} day {day}: answered by {}", words.join(", "));
    faults
}

fn sum(offers: &[(Cell, f64)]) -> [i64; 2] {
    let total = offers.iter().fold(0, |sum: i64, (tile, times)| {
        (sum * 31 + i64::from(tile.x) * 7 + i64::from(tile.y) * 1009 + *times as i64 * 100_003)
            % 1_000_000_007
    });
    [offers.len() as i64, total]
}

#[test]
fn a_dawn_is_judged_as_the_old_game_judged_it() {
    let mut dawns: Vec<(i64, i64)> = std::fs::read_dir(folder())
        .expect("the answers' folder")
        .filter_map(|file| {
            let name = file
                .expect("a file")
                .file_name()
                .into_string()
                .expect("a name");
            let (seed, day) = name
                .strip_prefix("judge-")?
                .strip_suffix(".jsonl")?
                .split_once('-')?;
            Some((seed.parse().expect("a seed"), day.parse().expect("a day")))
        })
        .collect();
    dawns.sort_unstable();
    assert!(!dawns.is_empty(), "no dawn was asked about");
    let mut faults = Vec::new();
    for (seed, day) in dawns {
        faults.extend(a_dawn(
            seed,
            day,
            &city(seed),
            &read(&format!("judge-{seed}-{day}.jsonl")),
        ));
    }
    assert!(faults.is_empty(), "\n{}", faults.join("\n"));
}
