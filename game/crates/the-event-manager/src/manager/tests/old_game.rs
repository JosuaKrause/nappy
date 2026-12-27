//! What the old game answered where no recorded walk comes (`game/recordings/the-event-manager/ask.sh`): whether a plan may
//! set off, what comes again, how the escape and a scene's recipe begin, what the opening shot stands, which rider is the
//! pelican, which tiles a tag may stand on and which sheets hang after a morning.

use super::super::{AroundTheWalls, Pastes, PlannedBy, PosterWalls};
use super::{CameraAt, Street, dressed, routes_through_all};
use base::{Cell, Vec2};
use facts::{CityDraft, CityNow, EventPlan, PlanId, WorldMap};
use ports::{
    DaysPlans, EventPhase, EventWord, EventsAtHand, FakeCity, FakeDressing, LiveEvents, PastePlace,
    PasteWall, TagNow,
};
use std::fmt::Write as _;

const AT: Vec2 = Vec2::new(2000.0, 48.0);
const EAST: Vec2 = Vec2 { x: 1.0, y: 0.0 };

/// A number as the old game wrote it: the bytes of its bits, the lowest first.
fn number(hex: &str) -> f64 {
    let byte = |at: usize| u8::from_str_radix(&hex[2 * at..2 * at + 2], 16).expect("two digits");
    f64::from_le_bytes(std::array::from_fn(byte))
}

fn written(value: f64) -> String {
    value
        .to_le_bytes()
        .iter()
        .fold(String::new(), |mut hex, byte| {
            write!(hex, "{byte:02x}").expect("a text takes all");
            hex
        })
}

fn whole<T: std::str::FromStr>(word: &str) -> T {
    let read = word.parse();
    read.unwrap_or_else(|_| panic!("a whole number: {word}"))
}

#[test]
fn a_plan_may_set_off_where_the_old_game_said_it_might() {
    let mut street = Street::new(dressed::nothing);
    let row = street.row("finale_explosion");
    let plan = street.lay("finale_explosion", AT);
    let nowhere = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    let spent = street.lay("finale_explosion", AT + EAST * 200.0);
    street.plans.today_mut(spent).spend();
    let may =
        |street: &Street, plan| u8::from(street.manager.living().may_set_off(&street.plans, plan));
    let comes = |street: &mut Street| {
        street.with(|manager, around| manager.living_mut().set_off(&mut around.on(), plan))
    };
    let mut says = format!("laid {}\n", may(&street, plan));
    writeln!(says, "nowhere {}", may(&street, nowhere)).expect("a text takes all");
    writeln!(says, "spent {}", may(&street, spent)).expect("a text takes all");
    let id = comes(&mut street);
    writeln!(says, "comes {}", u8::from(id.is_some())).expect("a text takes all");
    writeln!(says, "in_the_world {}", may(&street, plan)).expect("a text takes all");
    street.tell(id.expect("it came"), EventWord::TakeAway);
    street.step(0.1);
    let gone = u8::from(street.manager.living().of_plan(plan).is_none());
    writeln!(says, "over {gone} {}", may(&street, plan)).expect("a text takes all");
    let again = u8::from(comes(&mut street).is_some());
    writeln!(says, "again {again}").expect("a text takes all");
    assert_eq!(says, include_str!("old_game/set_off"));
}

/// The plan of a `plan` line: its row, place, clock and age, and whether it comes where she stands.
fn repeating(street: &mut Street, words: &[&str]) -> PlanId {
    let outside = street.rows.explosion_outside().clone();
    let row = if words[0] == outside.id() {
        outside
    } else {
        street.row(words[0])
    };
    let at = Vec2::new(whole(words[1]), whole(words[2]));
    let mut plan = EventPlan::new(&row, at, &[]);
    plan.come_again_every(number(words[3]));
    plan.come_first_in(number(words[4]));
    plan.arrive_aged(number(words[5]));
    if words[6] == "1" {
        plan.come_where_she_stands();
    }
    street.plans.add(plan)
}

#[test]
fn what_comes_again_comes_in_the_steps_the_old_game_brought_it() {
    let mut street = Street::new(dressed::nothing);
    let mut plans = Vec::new();
    let mut steps = 0;
    for (line, text) in include_str!("old_game/repeats").lines().enumerate() {
        let words: Vec<&str> = text.split(' ').collect();
        match words[0] {
            "plan" => plans.push(repeating(&mut street, &words[1..])),
            "off" => {
                let corner = Vec2::new(whole(words[1]), whole(words[2]));
                let size = Vec2::new(whole(words[3]), whole(words[4]));
                let off = base::Rect::at(corner, size);
                let plan = street.plans.plan_mut(plans[1]);
                plan.stay_off(off, number(words[5]));
                street.with(|manager, around| {
                    manager.living_mut().find_what_repeats(&*around.plans);
                });
            }
            "step" => {
                steps += 1;
                let delta = number(words[1]);
                street.her_at(Vec2::new(whole(words[2]), 48.0));
                for (at, plan) in plans.iter().enumerate() {
                    if words[3 + at] == "1"
                        && let Some(id) = street.manager.living().of_plan(*plan)
                    {
                        street.tell(id, EventWord::TakeAway);
                    }
                }
                street.with(|manager, around| manager.living_mut().repeats(delta, around));
                let mut says = format!("step {}", words[1..5].join(" "));
                for plan in &plans {
                    let living = street.manager.living();
                    let now = living.of_plan(*plan).and_then(|id| living.now(id));
                    let live = now.filter(|now| now.phase != EventPhase::Gone);
                    let age = live.map_or_else(|| "-".to_owned(), |now| written(now.age));
                    let x = street.plans.plan(*plan).placed_at().x() as i64;
                    write!(says, " {} {age} {x}", u8::from(live.is_some()))
                        .expect("a text takes all");
                }
                assert_eq!(says, text, "line {line}");
            }
            other => panic!("a line of no kind: {other}"),
        }
    }
    assert_eq!((plans.len(), steps), (2, 90));
}

#[test]
fn a_walk_planned_whole_begins_as_the_old_game_began_it() {
    let mut says = String::new();
    for (records, planned) in [(0, PlannedBy::TheEscape), (1, PlannedBy::AScene)] {
        let mut street = Street::new(dressed::solid);
        let near = street.lay("market_stall", Vec2::new(1000.0, 48.0));
        let far = street.lay("market_stall", Vec2::new(2500.0, 48.0));
        let row = street.row("market_stall");
        let mut plan = EventPlan::as_it_stands(&row, Vec2::new(1100.0, 48.0), EAST);
        plan.come_again_every(9.0);
        plan.come_first_in(2.0);
        let later = street.plans.add(plan);
        street.her_at(Vec2::new(950.0, 48.0));
        let spec = rows::DaySpec::for_day(2, base::tuning::DAY_LENGTH_SECONDS);
        street.with(|manager, around| {
            let mut sender = ports::FakeSender::default();
            manager.begin_day(&spec, planned, &mut sender, around);
        });
        writeln!(says, "walk {records} 950").expect("a text takes all");
        for plan in [near, far, later] {
            let at = street.plans.plan(plan).placed_at();
            let tile = street.ground.grid().tile_at(at);
            writeln!(
                says,
                "plan {} {} {} {} {}",
                at.x() as i64,
                at.y() as i64,
                street.plans.plan(plan).comes_again_every() as i64,
                u8::from(street.manager.living().of_plan(plan).is_some()),
                u8::from(street.ground.obstructed_tiles().has(&tile)),
            )
            .expect("a text takes all");
        }
        for _ in 0..5 {
            street.with(|manager, around| manager.living_mut().repeats(0.5, around));
        }
        let came = u8::from(street.manager.living().of_plan(later).is_some());
        writeln!(says, "after {came}").expect("a text takes all");
    }
    assert_eq!(says, include_str!("old_game/starts"));
}

#[test]
fn the_opening_shot_stands_what_the_old_one_stood_step_by_step() {
    let mut street = Street::new(dressed::nothing);
    let mut lines = include_str!("old_game/shot").lines().enumerate();
    let (mut pace, mut delta, mut end) = (0.0, 0.0, 0.0);
    for (_, text) in lines.by_ref() {
        let words: Vec<&str> = text.split(' ').collect();
        if words[0] == "way" {
            (end, pace, delta) = (whole(words[1]), number(words[2]), number(words[3]));
            break;
        }
        let plan = street.lay(words[1], Vec2::new(whole(words[2]), 48.0));
        if words[3] == "1" {
            street
                .with(|manager, around| manager.living_mut().stream(&mut around.on(), plan, true));
        }
    }
    let way = [Vec2::new(0.0, 48.0), Vec2::new(end, 48.0)];
    let mut camera = CameraAt {
        from: way[0],
        pace,
        now: 0.0,
    };
    street.camera = Some(camera);
    street.with(|manager, around| {
        let sender = ports::FakeSender::default();
        manager.show_along(&way, &camera, &sender, around);
    });
    // Nobody walks: the shot plays behind the title.
    street.she_is_here = false;
    let figures = |street: &Street| {
        let living = street.manager.living();
        let shown = street.manager.figures_of_the_shot();
        shown.iter().fold("figures".to_owned(), |mut says, id| {
            let now = living.now(*id).expect("a figure stands");
            write!(says, " {}", now.place.x() as i64).expect("a text takes all");
            says
        })
    };
    let answers: Vec<(usize, &str)> = lines.collect();
    let (last, steps) = answers.split_last().expect("the shot was played");
    for (step, (line, text)) in steps.iter().enumerate() {
        if step > 0 {
            camera.now = step as f64 * delta;
            street.camera = Some(camera);
            street.step(delta);
        }
        assert_eq!(figures(&street), *text, "line {line}");
    }
    street.with(|manager, around| manager.show_no_more(&mut around.on()));
    assert_eq!(figures(&street), last.1);
    assert_eq!(steps.len(), 65);
}

#[test]
fn the_pelican_is_the_rider_the_old_game_drew_as_one() {
    let bags = include_str!("old_game/pelican");
    assert_eq!(bags.lines().count(), 6);
    for text in bags.lines() {
        let mut words = text.split(' ').skip(1);
        let mut next = || -> i64 { whole(words.next().expect("a word")) };
        let (seed, drawn, draws) = (next(), next(), next());
        let mut street = Street::new(dressed::nothing);
        let cyclist = street.row("cyclist");
        let mut says = format!("bag {seed} {drawn} {draws}");
        street.with(|manager, around| {
            let living = manager.living_mut();
            living.use_the_pelicans_bag(seed, drawn);
            for draw in 0..draws {
                if living.rolls_a_pelican(&mut around.on(), &cyclist) {
                    write!(says, " {draw}").expect("a text takes all");
                }
            }
        });
        assert_eq!(says, text);
    }
}

fn tile(word: &str) -> Cell {
    let (x, y) = word.split_once(',').expect("a tile");
    Cell::new(whole(x), whole(y))
}

/// The wall of a line of places, each the column, the tile, whether it takes a sign and whether it is glass.
fn wall(house: usize, is_burnt: bool, places: &[&str]) -> PasteWall {
    let place = |word: &&str| {
        let parts: Vec<&str> = word.split(',').collect();
        PastePlace {
            column: whole(parts[0]),
            tile: Cell::new(whole(parts[1]), whole(parts[2])),
            takes_a_sign: parts[3] == "1",
            is_glass: parts[4] == "1",
        }
    };
    PasteWall {
        house: u32::try_from(house).expect("a city's houses"),
        is_burnt,
        places: places.iter().map(place).collect(),
    }
}

/// One morning of a real city, as far as the walls read it.
#[derive(Default)]
struct Morning {
    seed: i64,
    day: i64,
    size: (usize, usize),
    alleys: Vec<Cell>,
    /// The walls as the city is put up, and those of the morning.
    setup: Vec<PasteWall>,
    walls: Vec<PasteWall>,
    cells: Vec<Cell>,
    on_routes: Vec<Cell>,
    places: Vec<Cell>,
    bare: Vec<Cell>,
    heaps: Vec<Cell>,
    sheets: String,
}

fn read(text: &str) -> Morning {
    let mut morning = Morning::default();
    for line in text.lines() {
        let words: Vec<&str> = line.split_whitespace().collect();
        let tiles = || words[1..].iter().map(|word| tile(word)).collect();
        match words[0] {
            "morning" => (morning.seed, morning.day) = (whole(words[1]), whole(words[2])),
            "size" => morning.size = (whole(words[1]), whole(words[2])),
            "alleys" => morning.alleys = tiles(),
            "setup" => {
                let house = morning.setup.len();
                morning.setup.push(wall(house, false, &words[1..]));
            }
            "cells" => morning.cells = tiles(),
            "wall" => {
                let house = morning.walls.len();
                let found = wall(house, words[1] == "1", &words[3..]);
                if words[2] == "1" {
                    morning.on_routes.push(found.places[0].tile);
                }
                morning.walls.push(found);
            }
            "places" => morning.places = tiles(),
            "bare" => morning.bare = tiles(),
            "heaps" => morning.heaps = tiles(),
            "sheet" => {
                morning.sheets.push_str(line);
                morning.sheets.push('\n');
            }
            other => panic!("a line of no kind: {other}"),
        }
    }
    morning
}

/// A street the size of the city, with its alleys and nothing else of it.
fn the_city_of(morning: &Morning) -> Street {
    let mut street = Street::new(dressed::nothing);
    let (across, down) = morning.size;
    let mut drawn = vec![vec![b'.'; across]; down];
    for alley in &morning.alleys {
        drawn[alley.y as usize][alley.x as usize] = b'a';
    }
    let drawn: Vec<&str> = drawn
        .iter()
        .map(|row| std::str::from_utf8(row).expect("letters"))
        .collect();
    let lattice = street.ground.map.lattice().clone();
    let map = CityDraft::drawn(&lattice, &drawn).expect("letters it knows");
    street.ground = FakeCity::new(map.finish());
    street.run.header_mut().use_seed(morning.seed);
    street
}

/// The sheets that hang, one a line as the old game wrote them, by their tiles.
fn sheets(street: &Street) -> String {
    let mut hung: Vec<_> = street.run.posters().cells().iter().collect();
    hung.sort_by_key(|(at, _)| (at.x, at.y));
    hung.iter().fold(String::new(), |mut says, (at, sheet)| {
        let (kind, tear, side) = (sheet.kind, sheet.tear, sheet.side);
        let (under, under_tear) = (sheet.under, sheet.under_tear);
        writeln!(
            says,
            "sheet {} {} {kind} {tear} {under} {under_tear} {side}",
            at.x, at.y
        )
        .expect("a text takes all");
        says
    })
}

#[test]
fn the_tags_tiles_and_a_mornings_sheets_are_the_old_games() {
    let mornings = [
        include_str!("old_game/walls-4242-12"),
        include_str!("old_game/walls-5-9"),
        include_str!("old_game/walls-31-13"),
        include_str!("old_game/walls-77-10"),
    ];
    for text in mornings {
        let morning = read(text);
        let seed = morning.seed;
        let mut street = the_city_of(&morning);
        street.fronts.walls = morning.setup.clone();
        let city = CityNow {
            map: &street.ground.map,
            today: &street.ground.today,
        };
        let cells = PosterWalls::cells_for_tags(city, &street.fronts);
        assert!(!morning.cells.is_empty());
        assert_eq!(cells, morning.cells, "seed {seed}: where a tag may stand");

        street.fronts.walls = morning.walls.clone();
        let routes = routes_through_all(&street, &morning.on_routes);
        // Only whether a place keeps bare and whether it is a tag's place at all reach a sheet, so a tag stands on
        // every place that keeps none bare: both are then answered.
        let tag = TagNow {
            sign: rows::city_kit::GraffitiSign::Sprout,
            picture: 0,
            shift: 0.0,
        };
        let others = morning
            .places
            .iter()
            .filter(|at| !morning.bare.contains(at));
        let dressing = FakeDressing {
            bare: morning.bare.clone(),
            tags: others.map(|at| (*at, tag)).collect(),
            ..FakeDressing::default()
        };
        let mut posters = PosterWalls::default();
        posters.leave_bare(&morning.heaps);
        let mut lent = AroundTheWalls {
            city: CityNow {
                map: &street.ground.map,
                today: &street.ground.today,
            },
            run: &mut street.run,
            fronts: &mut street.fronts,
            dressing: &dressing,
            told: &mut street.told,
            trace: &mut street.trace,
        };
        posters.begin_day(morning.day, Pastes::ThisMorning(Some(&routes)), &mut lent);

        let says = sheets(&street);
        for (line, (ours, theirs)) in says.lines().zip(morning.sheets.lines()).enumerate() {
            assert_eq!(ours, theirs, "seed {seed}: sheet {line}");
        }
        assert!(!says.is_empty());
        assert_eq!(says, morning.sheets, "seed {seed}");
    }
}
