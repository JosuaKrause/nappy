//! What the day's plan asks of the city's map, and plans of rows changed as seals, walls and a later day change them,
//! held to what the old game answered on cities it made, to the bit.
//!
//! `game/recordings/facts/plan_rules.gd` asked it and wrote `rules.answers`; `ask_plan_rules.sh` beside it says how a
//! larger set is asked. `PLAN_RULES` names the folder of a larger set, its cities with it. The small set is asked of the
//! one city that stands beside the other tests of the map.

use std::path::{Path, PathBuf};
use std::rc::Rc;

use base::{
    Cell, CellRect, CitySizes, Json, OrderedMap, OrderedSet, RunTrace, StreetId, StreetLattice,
    Vec2,
};
use facts::*;
use rows::aftermath::Aftermath;
use rows::body_spec::Span;
use rows::event_def::Pavement;
use rows::resistance_steps::narrow_target_on;
use rows::{EventCatalogue, EventDef, PlacementView};

use super::{
    Said, a_plan, a_row, area, as_said, bits, ground, read_place, say_round_it, say_the_plan,
    say_the_stance, yes,
};

/// The sizes of the cities whose streets have tiles of another size than their blocks: `UNEVEN` of `plan_rules.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

struct City {
    map: CityMap,
    rows: EventCatalogue,
}

impl City {
    fn read(file: &Path, uneven: bool) -> Self {
        let asked: OrderedMap<String, String> = UNEVEN
            .iter()
            .filter(|_| uneven)
            .map(|(name, said)| (name.to_string(), said.to_string()))
            .collect();
        let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
        let text =
            std::fs::read_to_string(file).unwrap_or_else(|why| panic!("{}: {why}", file.display()));
        let value = Json::parse(&text).expect("a file of a city is JSON");
        let value = value.get("value").expect("a file holds a value");
        let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule())
            .unwrap_or_else(|why| panic!("{}: {} {}", file.display(), why.at, why.why));
        let shared = Rc::new(StreetLattice::new(&CitySizes::read(&asked), None));
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &shared);
        Self { map, rows }
    }
}

/// A day of a city as the lines before its questions leave it.
struct Day {
    day: i64,
    today: Today,
    region: RegionPlan,
    plans: Vec<EventPlan>,
}

fn number<T: std::str::FromStr>(word: &str) -> T {
    word.parse()
        .unwrap_or_else(|_| panic!("{word:?} is not a number"))
}

fn numbers(word: &str) -> Vec<i32> {
    word.split(',').map(number).collect()
}

/// The entries of a list: a letter that says it is one, then each with a `;` after or between them.
fn entries(word: &str) -> impl Iterator<Item = &str> {
    word[1..].split(';').filter(|entry| !entry.is_empty())
}

fn cell(word: &str) -> Cell {
    let n = numbers(word);
    Cell::new(n[0], n[1])
}

fn cells_of(word: &str) -> Vec<Cell> {
    entries(word).map(cell).collect()
}

fn set_of(word: &str) -> OrderedSet<Cell> {
    cells_of(word).into_iter().collect()
}

fn cells<'a>(tiles: impl IntoIterator<Item = &'a Cell>) -> String {
    let each = tiles
        .into_iter()
        .map(|tile| format!("{},{};", tile.x, tile.y));
    format!("c{}", each.collect::<String>())
}

fn cell_rect(rect: CellRect) -> String {
    format!(
        "{},{},{},{}",
        rect.position.x, rect.position.y, rect.size.x, rect.size.y
    )
}

fn places(word: &str) -> Vec<Vec2> {
    (0..(word.len() - 1) / 16)
        .map(|at| read_place(&word[1 + at * 16..]))
        .collect()
}

fn street(map: &CityMap, word: &str) -> Segment {
    let n = numbers(word);
    let key = StreetId {
        junction: Cell::new(n[0], n[1]),
        runs_up: n[2] == 1,
    };
    *map.street_network()
        .by_key(key)
        .expect("a street of the city")
}

/// A ground in the old one's words, as this side writes a ground.
fn old_ground(word: &str) -> String {
    let said = as_said(&format!("covers={word}"));
    said["covers=".len()..].to_string()
}

fn held_for(word: &str) -> HeldFor {
    match word {
        "1" => HeldFor::Closure,
        "2" => HeldFor::Wall,
        "4" => HeldFor::Door,
        "8" => HeldFor::Home,
        "16" => HeldFor::Seal,
        "32" => HeldFor::Noise,
        other => panic!("{other} holds no street"),
    }
}

/// `row` as `variant` changes it: `_changed()` of `plan_rules.gd`.
fn changed(row: Rc<EventDef>, variant: &str) -> Rc<EventDef> {
    let (kind, value) = variant.split_once(':').unwrap_or((variant, ""));
    let sealed = |row: &EventDef, suppress_recenter: bool| {
        let mut draft = row.redraft();
        draft.aftermath = Aftermath::none();
        if suppress_recenter && matches!(row.sidewalk_lane(), Pavement::Any | Pavement::Parked) {
            draft.pavement_side = Pavement::AtTheKerb;
        }
        draft.build()
    };
    match kind {
        "1" => sealed(&row, false),
        "2" => sealed(&row, true),
        "3" => {
            let sealed = sealed(&row, false);
            let mut draft = sealed.redraft();
            draft.look = sealed.look().guarded_on(&[]);
            draft.body = sealed.body().spanning(Span::Road);
            draft.build()
        }
        "4" => {
            let mut draft = row.redraft();
            draft.body = row.body().as_wide_as(number(value));
            draft.build()
        }
        "5" => row.for_day(number(value)),
        _ => row,
    }
}

/// Repaints the city for the day, with the calm areas she used shut and a park fenced as the line says.
fn begin(city: &City, day: &mut Day, spent: &str, fenced: &str, fenced_in: &str, act: &str) {
    let map = &city.map;
    let mut trace = RunTrace::new();
    let mut state = CityState::new();
    for each in 1..=day.day {
        state.begin_day(map.plans_by_block(), each, &mut trace);
    }
    let fenced = cell(fenced);
    let wishes = DawnWishes {
        spent_calm: cells_of(spent),
        fenced: (fenced.x >= 0).then(|| (fenced, number(fenced_in))),
        act: number(act),
        day: day.day,
    };
    day.today.repaint(map, &state, &wishes, &mut trace);
}

fn say_a_plan(city: &City, day: &mut Day, words: &[&str]) -> Vec<String> {
    let now = CityNow {
        map: &city.map,
        today: &day.today,
    };
    let row = changed(a_row(&city.rows, words[1], words[2]), words[3]);
    let plan = a_plan(&row, &words[4..9]);
    let mut said = Said(Vec::new());
    say_the_plan(&mut said, &plan);
    for round in words.iter().filter(|word| word.starts_with("round=")) {
        say_round_it(&mut said, &plan, round);
    }
    say_the_stance(&mut said, &now, &plan);
    let corners = ends_at_its_corners(&city.map, plan.row().body(), plan.placed_at());
    said.say("corners", yes(corners));
    for other in day.plans.iter().rev().take(4) {
        said.say("gap", bits(plan.gap_to(other)));
        said.say("shares", yes(plan.shares_ground_with(other)));
    }
    let near = &day.plans[day.plans.len().saturating_sub(8)..];
    said.say("room", bits(room_around(&plan, near)));
    day.plans.push(plan);
    said.0
}

fn say_the_calm(now: CityNow<'_>, asked: &[&str]) -> Vec<String> {
    let (on, used, target) = (number(asked[0]), cells_of(asked[1]), cells_of(asked[2]));
    let areas = CalmAreas::of(now, &used, on, &target);
    let one = |block: Cell| {
        format!(
            "{}/{}",
            cell_rect(areas.rect_of(block)),
            area(areas.ground_of(block))
        )
    };
    let mut said = vec![cells(&areas.blocks())];
    said.extend(areas.blocks().into_iter().map(one));
    said.push(one(Cell::new(-7, -7)));
    said.push(cells(&areas.used()));
    let unused: Vec<String> = areas.unused_ground().into_iter().map(area).collect();
    said.push(format!("u{}", unused.join(";")));
    said.push(format!("{},{}", areas.besides().x, areas.besides().y));
    said
}

fn say_the_targets(now: CityNow<'_>, region: &RegionPlan, asked: &[&str]) -> Vec<String> {
    let on = number(asked[0]);
    let given = (asked[1] == "1").then_some(region);
    let pool =
        narrow_target_on(on).map_or_else(Vec::new, |step| narrow_target_tiles(&step, now, given));
    let found = places_to_reach_today(now, on, given);
    let found: Vec<String> = found.iter().map(cells).collect();
    vec![
        cells(&pool),
        cells(&target_ground(now, on, given)),
        format!("p{}", found.join("/")),
    ]
}

fn say_the_events(city: &City, now: CityNow<'_>, day: &Day, asked: &[&str]) -> Vec<String> {
    let (on, used) = (number(asked[0]), cells_of(asked[1]));
    let target = target_ground(now, on, Some(&day.region));
    let calm = CalmAreas::of(now, &used, on, &target);
    let blocks = calm.blocks();
    let mut events = DayEvents::over(calm, Vec::new());
    for entry in entries(asked[2]) {
        let (id, at) = entry.split_once(':').expect("a row and its place");
        let row = city.rows.by_id(id).expect("a row of the catalogue");
        events.add(EventPlan::new(&row, read_place(at), &[]));
    }
    let mut said = vec![
        events.size().to_string(),
        yes(events.has_a_pursuit()).to_string(),
    ];
    for block in blocks {
        let spoilers = events.spoilers_of(block);
        let spoilers: Vec<String> = spoilers.iter().map(|plan| plan.0.to_string()).collect();
        said.push(format!(
            "{}:{}",
            yes(events.is_spoiled(block)),
            spoilers.join(",")
        ));
    }
    said
}

/// What this side answers to a question, word for word as the old side writes it.
fn answer(city: &City, day: &Day, kind: &str, asked: &[&str]) -> Vec<String> {
    let map = &city.map;
    let now = CityNow {
        map,
        today: &day.today,
    };
    let one = |value: bool| vec![yes(value).to_string()];
    match kind {
        "calmblocks" => vec![cells(day.today.calm_blocks_now())],
        "calm" => say_the_calm(now, asked),
        "target" => say_the_targets(now, &day.region, asked),
        "events" => say_the_events(city, now, day, asked),
        "legal" => {
            let walled = if asked[2] == "1" {
                day.region.walled_alleys()
            } else {
                &[]
            };
            one(is_legal_ground(
                now,
                cell(asked[0]),
                walled,
                asked[1] == "1",
            ))
        }
        "mainroad" => {
            let segment = street(map, asked[0]);
            let section = Location::new(
                Some(segment),
                1,
                segment.tile_rect(),
                Vec2::ZERO,
                PlacementView::OnTheRoute,
                true,
                LocationKind::Section,
                CellRect::default(),
            );
            one(is_on_the_main_road(map, &section))
        }
        "through" => {
            let along = Some(number::<i64>(asked[1])).filter(|&along| along >= 0);
            let open = set_of(asked[2]);
            one(runs_through(
                &street(map, asked[0]),
                map.route_cells(),
                &open,
                along,
            ))
        }
        "corners" => {
            let row = city.rows.by_id(asked[0]).expect("a row of the catalogue");
            let row = changed(row, asked[1]);
            one(ends_at_its_corners(map, row.body(), read_place(asked[2])))
        }
        "mast" => {
            let mast = city.rows.mast().expect("the catalogue has a mast");
            let at = read_place(asked[0]);
            one(a_mast_may_stand(&mast, at, now, &places(asked[1])))
        }
        "touch" => {
            let plan = &day.plans[number::<usize>(asked[0])];
            vec![cells(&tiles_touching(map, plan))]
        }
        "groundof" => {
            let plan = &day.plans[number::<usize>(asked[0])];
            let radius = f64::from_bits(u64::from_str_radix(asked[2], 16).expect("bits"));
            vec![ground(&ground_of(&now, plan, read_place(asked[1]), radius))]
        }
        "blocked" => {
            let blockers: Vec<EventPlan> = entries(asked[0])
                .map(|at| day.plans[number::<usize>(at)].clone())
                .collect();
            vec![cells(blocked_by(now, &blockers).iter())]
        }
        other => panic!("no question is called {other}"),
    }
}

#[test]
fn a_city_is_asked_what_the_plan_asks_as_the_old_game_answered() {
    let folder = std::env::var_os("PLAN_RULES").map(PathBuf::from);
    let beside = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests");
    let answers = match &folder {
        Some(folder) => std::fs::read_to_string(folder.join("rules.answers"))
            .expect("the folder holds rules.answers"),
        None => include_str!("rules.answers").to_string(),
    };
    let mut city: Option<City> = None;
    let mut day: Option<Day> = None;
    let mut asked_of: OrderedMap<String, i64> = OrderedMap::new();
    let mut differ: Vec<String> = Vec::new();
    for (number_of_line, line) in answers.lines().enumerate() {
        let words: Vec<&str> = line.split(' ').collect();
        let kind = words[0];
        let (old, new): (Vec<String>, Vec<String>) = match kind {
            "city" => {
                let file = format!("city-{}.json", words[1]);
                let file = folder.as_ref().map_or_else(
                    || beside.join("old_game/answers").join(&file),
                    |folder| folder.join(&file),
                );
                city = Some(City::read(&file, words[2] == "uneven"));
                day = None;
                continue;
            }
            "day" => {
                let city = city.as_ref().expect("a city comes first");
                day = Some(Day {
                    day: number(words[1]),
                    today: Today::new(&city.map),
                    region: RegionPlan::new(),
                    plans: Vec::new(),
                });
                continue;
            }
            _ => {
                let city = city.as_ref().expect("a city comes first");
                let day = day.as_mut().expect("a day comes first");
                match kind {
                    "wishes" => {
                        begin(city, day, words[1], words[2], words[3], words[4]);
                        continue;
                    }
                    "hold" => {
                        let key = street(&city.map, words[1]).key();
                        day.today.hold_segment(key, held_for(words[2]));
                        continue;
                    }
                    "soft" => {
                        for tile in cells_of(words[1]) {
                            day.today.seal_soft_tile(tile);
                        }
                        continue;
                    }
                    "close" => {
                        let closures: Vec<RoadClosure> = entries(words[1])
                            .map(|key| {
                                let street = street(&city.map, key);
                                RoadClosure::of_a_street(ClosureKind::Roadworks, street)
                            })
                            .collect();
                        day.today.close_streets(&city.map, &closures, &[]);
                        continue;
                    }
                    "region" => {
                        for key in entries(words[1]) {
                            day.region.add_door(street(&city.map, key));
                        }
                        for rect in entries(words[2]) {
                            let n = numbers(rect);
                            day.region
                                .add_walled_alley(CellRect::new(n[0], n[1], n[2], n[3]));
                        }
                        continue;
                    }
                    "plan" => {
                        let old: Vec<String> = words[9..].iter().map(|w| as_said(w)).collect();
                        (old, say_a_plan(city, day, &words))
                    }
                    _ => {
                        let bar = words.iter().position(|&word| word == "|").expect("a `|`");
                        let asked = &words[1..bar];
                        let mut old: Vec<String> =
                            words[bar + 1..].iter().map(|w| w.to_string()).collect();
                        if kind == "groundof" {
                            old = vec![old_ground(&old[0])];
                        }
                        (old, answer(city, day, kind, asked))
                    }
                }
            }
        };
        *asked_of.get_or_insert_with(kind.to_string(), || 0) += 1;
        if old.len() != new.len() {
            differ.push(format!(
                "line {} {kind}: {} answers there, {} here",
                number_of_line + 1,
                old.len(),
                new.len()
            ));
        }
        for (old, new) in old.iter().zip(&new) {
            if old != new {
                differ.push(format!(
                    "line {} {kind} {}: the old game {old}, here {new}",
                    number_of_line + 1,
                    words[1],
                ));
            }
        }
    }
    const KINDS: [&str; 12] = [
        "calmblocks",
        "plan",
        "calm",
        "target",
        "legal",
        "mainroad",
        "through",
        "corners",
        "mast",
        "touch",
        "groundof",
        "blocked",
    ];
    for kind in KINDS.iter().chain(&["events"]) {
        assert!(
            asked_of.get(&kind.to_string()).is_some(),
            "no {kind} was asked"
        );
    }
    assert!(
        differ.is_empty(),
        "{} answers differ of {asked_of:?}, the first:\n{}",
        differ.len(),
        differ[..differ.len().min(40)].join("\n")
    );
}
