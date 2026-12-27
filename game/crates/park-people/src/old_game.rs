//! The park's people held to the old game, by `game/recordings/park-people/`: the cases of the days, every picture a
//! person can be drawn with, the clocks asked alone, and a child walking out. It reaches into the crate, so it stands here
//! and not in `tests/`.

use crate::clock::{self, Clock};
use crate::look::{FigureLook, Finder, Now, OnFoot, Walking};
use crate::swing;
use crate::{ParkPeople, reach};
use base::{
    Cell, CellRect, CitySizes, Color, Json, OrderedMap, Rect, RunTrace, StreetLattice, Vec2,
    eight_direction,
};
use facts::{CityMap, CityNow, CityState, DawnWishes, Today};
use paint::{DrawList, Drawn, FakePictures, Layer, Look, PictureNow, Pictures, Shape};
use ports::{ParkFolk, ParkPersonSeen};
use rows::park_person_clock::Pose;
use std::path::{Path, PathBuf};

const KINDS: [Pose; 5] = [
    Pose::Sitting,
    Pose::Standing,
    Pose::Child,
    Pose::ChildSwinging,
    Pose::ChildPushing,
];
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

/// The small set beside the tests, or the folder `OLD_GAME_ANSWERS` names.
fn answers() -> PathBuf {
    std::env::var("OLD_GAME_ANSWERS").map_or_else(
        |_| PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

fn read(path: &Path) -> String {
    std::fs::read_to_string(path).unwrap_or_else(|error| panic!("{}: {error}", path.display()))
}

fn files(start: &str) -> Vec<PathBuf> {
    let mut found: Vec<PathBuf> = std::fs::read_dir(answers())
        .expect("the answers")
        .map(|entry| entry.expect("an entry").path())
        .filter(|path| {
            let name = path.file_name().and_then(|name| name.to_str());
            name.is_some_and(|name| name.starts_with(start) && name.ends_with(".answers"))
        })
        .collect();
    found.sort();
    assert!(!found.is_empty(), "no answers of {start}");
    found
}

fn single(word: &str) -> f64 {
    f64::from(f32::from_bits(u32::from_str_radix(word, 16).expect("bits")))
}

fn double(word: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(word, 16).expect("bits"))
}

fn hex64(value: f64) -> String {
    format!("{:016x}", value.to_bits())
}

fn whole(word: &str) -> i64 {
    word.parse().unwrap_or_else(|_| panic!("a number: {word}"))
}

fn cell(x: &str, y: &str) -> Cell {
    Cell::new(whole(x) as i32, whole(y) as i32)
}

fn place(x: &str, y: &str) -> Vec2 {
    Vec2::new(single(x), single(y))
}

fn rect(words: &[&str]) -> Rect {
    Rect::at(place(words[0], words[1]), place(words[2], words[3]))
}

/// A word of the answers as a word that lasts.
fn lasting(word: &str) -> &'static str {
    Box::leak(word.to_owned().into_boxed_str())
}

/// The pictures and drawn lines a file has named so far.
#[derive(Default)]
struct Named {
    pictures: FakePictures,
    lines: Vec<(usize, Vec2, char)>,
}

impl Named {
    /// Whether `words` named a picture or a line.
    fn takes(&mut self, words: &[&str]) -> bool {
        match words[0] {
            "N" => {
                let size = Vec2::new(whole(words[2]) as f64, whole(words[3]) as f64);
                self.pictures.0.push((words[1].to_owned(), size));
            }
            "L" => {
                let tint = words[4].chars().next().expect("a tint");
                let at = place(words[2], words[3]);
                self.lines.push((whole(words[1]) as usize, at, tint));
            }
            _ => return false,
        }
        true
    }

    /// The lines numbered by `numbers` as they are drawn of somebody at `at` in `coat`.
    fn drawn(&self, numbers: &[&str], at: Vec2, coat: Color) -> Vec<Drawn> {
        numbers
            .iter()
            .map(|number| {
                let (picture, off, tint) = self.lines[whole(number) as usize];
                let (name, size) = &self.pictures.0[picture];
                let on = Rect::at(at + off, *size);
                let id = self.pictures.find(name).expect("a named picture");
                let layer = if tint == 's' {
                    Layer::Shadows
                } else {
                    Layer::Entities
                };
                let tint = match tint {
                    's' => base::palette::SHADOW,
                    'c' => coat,
                    _ => Color::WHITE,
                };
                Drawn::new(layer, at.y(), Shape::picture(id, on)).tinted(tint)
            })
            .collect()
    }

    fn told(&self, drawn: &[Drawn]) -> Vec<String> {
        drawn
            .iter()
            .map(|line| {
                let Shape::Picture { picture, on, .. } = &line.what else {
                    panic!("a person is drawn with pictures");
                };
                format!(
                    "{} {:?} {on:?} {:?} {}",
                    self.pictures.name(*picture),
                    line.layer,
                    line.tint,
                    line.feet
                )
            })
            .collect()
    }
}

fn city(seed: &str, sizes: &str) -> CityMap {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| sizes == "uneven")
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let name = format!("city-{seed}.json");
    let mut path = answers().join(&name);
    if !path.exists() {
        path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("../facts/tests/old_game/answers")
            .join(&name);
    }
    let file = Json::parse(&read(&path)).expect("a city is JSON");
    let value = file.get("value").expect("a file holds a value");
    CityMap::of_a_file(value, &lattice, &lattice.ground_rule()).expect("a city's file")
}

/// One day of one city as it is replayed.
struct Case {
    label: String,
    day: i64,
    map: CityMap,
    state: CityState,
    today: Today,
    fenced: Option<(Cell, i64)>,
    spoiled: Vec<CellRect>,
    kept: Vec<Rect>,
    people: Option<ParkPeople>,
    /// How many `p` lines have been read.
    written: usize,
    seats: Vec<Vec2>,
    /// What each person last was in the old game, its state and its lines.
    was: Vec<(String, Vec<String>)>,
}

impl Case {
    fn new(words: &[&str]) -> Self {
        let map = city(words[1], words[3]);
        let day = whole(words[2]);
        let mut state = CityState::new();
        state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
        let today = Today::new(&map);
        Self {
            label: format!("city {} day {day}", words[1]),
            day,
            map,
            state,
            today,
            fenced: None,
            spoiled: Vec::new(),
            kept: Vec::new(),
            people: None,
            written: 0,
            seats: Vec::new(),
            was: Vec::new(),
        }
    }

    fn people(&mut self, pictures: &dyn Pictures) -> &mut ParkPeople {
        if self.people.is_none() {
            let wishes = DawnWishes {
                spent_calm: Vec::new(),
                fenced: self.fenced,
                act: base::tuning::act_for_day(self.day),
                day: self.day,
            };
            self.today
                .repaint(&self.map, &self.state, &wishes, &mut RunTrace::new());
            let mut people = ParkPeople::new(pictures);
            let now = CityNow {
                map: &self.map,
                today: &self.today,
            };
            people.dress(now, &self.state, &self.spoiled, &self.kept, pictures);
            self.was = vec![Default::default(); people.figures.len()];
            self.people = Some(people);
        }
        self.people.as_mut().expect("dressed above")
    }

    fn done(&mut self, pictures: &dyn Pictures) {
        self.people(pictures);
        let people = self.people.as_ref().expect("dressed above");
        assert_eq!(
            people.figures.len(),
            self.written,
            "{}: how many",
            self.label
        );
        let taken: Vec<String> = people
            .seats_taken()
            .iter()
            .map(|at| format!("{at:?}"))
            .collect();
        let old: Vec<String> = self.seats.iter().map(|at| format!("{at:?}")).collect();
        assert_eq!(taken, old, "{}: the seats", self.label);
    }

    /// The pictures of who is in `view`, and every person's state, against what the old game last wrote of them.
    fn moment(&mut self, view: Rect, named: &Named) {
        // A day with no park of its own has no line before its first moment.
        self.people(&named.pictures);
        let people = self.people.as_ref().expect("dressed above");
        let mut old = Vec::new();
        for (number, figure) in people.figures.iter().enumerate() {
            let clock = &figure.clock;
            let state = format!(
                "{} {} {} {} {}",
                clock.pose(),
                clock.look(),
                u8::from(clock.breathes_in()),
                u8::from(figure.has_left),
                hex64(clock.next_change())
            );
            assert_eq!(state, self.was[number].0, "{}: person {number}", self.label);
            if view.intersects(reach(figure.placed.at)) {
                let lines: Vec<&str> = self.was[number].1.iter().map(String::as_str).collect();
                old.extend(named.drawn(&lines, figure.placed.at, figure.placed.coat));
            }
        }
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view,
            ..PictureNow::default()
        });
        Look::<()>::draw(people, &(), 1.0, &named.pictures, &mut list);
        let (old, new) = (named.told(&old), named.told(list.drawn()));
        assert_eq!(new, old, "{}: the picture", self.label);
    }
}

#[test]
fn the_people_of_every_day_are_the_old_games_and_do_what_they_did() {
    let (mut persons, mut moments, mut taken) = (0, 0, 0);
    for file in files("days-") {
        let mut named = Named::default();
        let mut case: Option<Case> = None;
        let text = read(&file);
        let mut asked = Vec::new();
        // Every picture is in the table before anybody is dressed, wherever the file names it first.
        for line in text.lines() {
            let words: Vec<&str> = line.split(' ').collect();
            if !named.takes(&words) {
                asked.push(words);
            }
        }
        for words in asked {
            if words[0] == "case" {
                if let Some(case) = &mut case {
                    case.done(&named.pictures);
                }
                case = Some(Case::new(&words));
                continue;
            }
            let case = case.as_mut().expect("a case begins the file's lines");
            let label = case.label.clone();
            match words[0] {
                "fenced" => case.fenced = Some((cell(words[1], words[2]), whole(words[3]))),
                "block" => {}
                "spoiled" => case.spoiled.push(CellRect::new(
                    whole(words[1]) as i32,
                    whole(words[2]) as i32,
                    whole(words[3]) as i32,
                    whole(words[4]) as i32,
                )),
                "kept" => case.kept.push(rect(&words[1..])),
                "p" => {
                    let number = case.written;
                    case.written += 1;
                    persons += 1;
                    let people = case.people(&named.pictures);
                    let figure = &people.figures[number];
                    let placed = figure.placed;
                    assert_eq!(placed.at, place(words[1], words[2]), "{label}: {number}");
                    let coat = [placed.coat.r, placed.coat.g, placed.coat.b, placed.coat.a];
                    let coat = coat.map(|part| format!("{:08x}", part.to_bits()));
                    assert_eq!(coat[..], words[3..7], "{label}: coat of {number}");
                    let kind = KINDS[whole(words[7]) as usize];
                    assert_eq!(
                        (placed.pose, placed.who, placed.way),
                        (kind, words[8], words[9]),
                        "{label}: who is {number}"
                    );
                    if kind == Pose::Child {
                        assert_eq!(placed.play, words[10], "{label}: play of {number}");
                    }
                    assert_eq!(
                        (placed.roll, placed.together),
                        (whole(words[11]), whole(words[12])),
                        "{label}: clock of {number}"
                    );
                }
                "seat" => case.seats.push(place(words[1], words[2])),
                "on" => {
                    let ground = CellRect::new(
                        whole(words[1]) as i32,
                        whole(words[2]) as i32,
                        whole(words[3]) as i32,
                        whole(words[4]) as i32,
                    );
                    let found: Vec<i64> = case
                        .people(&named.pictures)
                        .people_on(ground)
                        .iter()
                        .map(|&(person, _)| i64::from(person))
                        .collect();
                    let old: Vec<i64> = words[6..]
                        .iter()
                        .filter(|word| !word.is_empty())
                        .map(|word| whole(word))
                        .collect();
                    assert_eq!(found, old, "{label}: who is on {ground:?}");
                }
                "t" => case
                    .people(&named.pictures)
                    .step(double(words[1]), Some(rect(&words[2..]))),
                "s" => {
                    let number = whole(words[1]) as usize;
                    let lines = words[8..].iter().filter(|word| !word.is_empty());
                    case.was[number] = (
                        words[2..7].join(" "),
                        lines.map(|word| (*word).to_owned()).collect(),
                    );
                }
                "m" => {
                    case.moment(rect(&words[1..]), &named);
                    moments += 1;
                }
                "w" => {
                    let people = case.people(&named.pictures);
                    let new = people.gets_up_in(whole(words[1]) as u32, double(words[2]));
                    assert_eq!(hex64(new), words[3], "{label}: when {} gets up", words[1]);
                }
                "take" => {
                    let people = case.people(&named.pictures);
                    let number = whole(words[1]) as u32;
                    let seen = people.take(number).expect("somebody to take");
                    assert_eq!(
                        (seen.doing, seen.figure, seen.is_a_child),
                        (words[2], words[3], words[4] == "1"),
                        "{label}: who gets up"
                    );
                    assert!(people.take(number).is_none(), "{label}: taken once");
                    taken += 1;
                }
                other => panic!("no line begins with {other}"),
            }
        }
        case.expect("a file has a case").done(&named.pictures);
    }
    assert!(persons > 200 && moments > 100 && taken > 20);
}

#[test]
fn every_picture_of_a_person_is_the_old_games() {
    let file = files("looks").remove(0);
    let text = read(&file);
    let mut named = Named::default();
    let mut asked = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if !named.takes(&words) {
            asked.push(words);
        }
    }
    let at = Vec2::new(401.0, 307.0);
    let coat = Color {
        r: 0.25,
        g: 0.5,
        b: 0.75,
        a: 1.0,
    };
    let mut missing = Vec::new();
    let mut finder = Finder {
        pictures: &named.pictures,
        missing: &mut missing,
    };
    let on_foot = OnFoot::new(&mut finder);
    assert!(missing.is_empty(), "on foot: {missing:?}");
    let (mut at_rest, mut walking) = (0, 0);
    for words in asked {
        let line = words.join(" ");
        let mut list = DrawList::default();
        let numbers = words.iter().skip_while(|word| **word != ":").skip(1);
        let numbers: Vec<&str> = numbers.filter(|word| !word.is_empty()).copied().collect();
        if words[0] == "d" {
            let kind = KINDS[whole(words[1]) as usize];
            let mut missing = Vec::new();
            let mut finder = Finder {
                pictures: &named.pictures,
                missing: &mut missing,
            };
            let look = FigureLook::new(kind, words[2], words[3], words[4], &mut finder);
            assert!(missing.is_empty(), "{line}: {missing:?}");
            let seen = Now {
                place: at,
                coat,
                pose: lasting(words[5]),
                look: lasting(words[6]),
                breathes_in: words[7] == "1",
                has_left: words[8] == "1",
            };
            look.draw(&seen, &named.pictures, &mut list);
            at_rest += 1;
        } else {
            let child = Walking {
                who: words[1],
                place: at,
                facing: place(words[2], words[3]),
                walked: (words[4] != "-").then(|| double(words[4])),
                coat,
            };
            on_foot.draw(child, &named.pictures, &mut list);
            walking += 1;
        }
        let old = named.drawn(&numbers, at, coat);
        assert_eq!(named.told(list.drawn()), named.told(&old), "{line}");
    }
    assert!(at_rest > 1500 && walking > 200);
}

#[test]
fn the_clocks_run_as_the_old_games() {
    let text = read(&files("clocks").remove(0));
    let mut clock: Option<Clock> = None;
    let mut label = String::new();
    let held = |round: &[swing::Held]| -> Vec<String> {
        let told = round
            .iter()
            .map(|held| format!("{} {}", held.pose, hex64(held.seconds)));
        told.collect()
    };
    let (mut moments, mut rounds) = (0, 0);
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "c" => {
                label = line.to_owned();
                let play = clock::PLAYS[usize::from(words[3] == clock::PLAYS[1])];
                let kind = KINDS[whole(words[1]) as usize];
                clock = Some(Clock::new(kind, whole(words[2]), play, whole(words[4])));
            }
            "a" => {
                let clock = clock.as_mut().expect("a clock");
                let changed = clock.run_to(double(words[1]));
                let new = format!(
                    "{} {} {} {} {}",
                    u8::from(changed),
                    clock.pose(),
                    clock.look(),
                    u8::from(clock.breathes_in()),
                    hex64(clock.next_change())
                );
                assert_eq!(new, words[2..].join(" "), "{label}: {line}");
                moments += 1;
            }
            "g" => {
                let clock = clock.as_ref().expect("a clock");
                let new = clock.gets_up_at(double(words[1]));
                assert_eq!(hex64(new), words[2], "{label}: {line}");
            }
            "u" => clock.as_mut().expect("a clock").get_up(),
            "o" => {
                let old: Vec<String> = words[3..].chunks(2).map(|pair| pair.join(" ")).collect();
                assert_eq!(held(&swing::swinging_out(words[1])), old, "{line}");
                rounds += 1;
            }
            "r" => {
                let old: Vec<String> = words[4..].chunks(2).map(|pair| pair.join(" ")).collect();
                let pace = double(words[2]);
                let new = if words[1] == "swings" {
                    swing::swinging(pace)
                } else {
                    swing::pushing(pace)
                };
                assert_eq!(held(&new), old, "{line}");
                rounds += 1;
            }
            other => panic!("no line begins with {other}"),
        }
    }
    assert!(moments > 2000 && rounds > 30);
}

/// A step of who walks out as `ports::ParkPersonSeen` says its mover keeps it.
fn walk_on(seen: &mut ParkPersonSeen, to: Vec2) {
    seen.place_before = seen.place;
    seen.place = to;
    let covered = seen.place_before.distance_to(to);
    if covered > 0.01 {
        let went = (to - seen.place_before).normalized();
        let shown = eight_direction::nearest(seen.facing);
        seen.facing = eight_direction::way(eight_direction::update(shown, went, 0.0));
        seen.clock += covered;
        seen.doing = "walks";
    } else {
        seen.doing = "stands";
    }
}

#[test]
fn a_child_walking_out_is_drawn_after_every_step_as_the_old_leaver_was() {
    let file = files("leavers").remove(0);
    let text = read(&file);
    let mut named = Named::default();
    let mut asked = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if !named.takes(&words) {
            asked.push(words);
        }
    }
    let people = ParkPeople::new(&named.pictures);
    let mut walker: Option<ParkPersonSeen> = None;
    let mut lines: Vec<&str> = Vec::new();
    let (mut walkers, mut ticks) = (0, 0);
    for (number, words) in asked.iter().enumerate() {
        if words[0] == "v" {
            let at = place(words[2], words[3]);
            let coat: Vec<f32> = words[4..8].iter().map(|word| single(word) as f32).collect();
            walker = Some(ParkPersonSeen {
                place_before: at,
                place: at,
                facing: Vec2::DOWN,
                figure: lasting(words[1]),
                is_a_child: true,
                coat: Color {
                    r: coat[0],
                    g: coat[1],
                    b: coat[2],
                    a: coat[3],
                },
                doing: "swings_0",
                clock: 0.0,
            });
            walkers += 1;
            continue;
        }
        assert_eq!(words[0], "k", "line {number}");
        let seen = walker.as_mut().expect("somebody gets up first");
        walk_on(seen, place(words[1], words[2]));
        if words.len() > 3 {
            lines = words[4..].to_vec();
        }
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view: reach(seen.place),
            ..PictureNow::default()
        });
        Look::<ParkPersonSeen>::draw(&people, seen, 1.0, &named.pictures, &mut list);
        let old = named.drawn(&lines, seen.place, seen.coat);
        assert_eq!(
            named.told(list.drawn()),
            named.told(&old),
            "walker {walkers}, line {number}: {seen:?}"
        );
        ticks += 1;
    }
    assert!(walkers >= 2 && ticks >= 3600, "{walkers} {ticks}");
}
