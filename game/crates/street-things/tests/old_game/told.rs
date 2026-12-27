//! One recorded day given to the new game, and what differs from the old one.

use crate::read::{Case, Moment, Recording, number, part, place, whole};
use base::{
    Cell, CellRect, CitySizes, Color, Json, OrderedMap, Rect, RunTrace, StreetLattice, Vec2,
    palette,
};
use facts::{
    CLOSURE_KINDS, CityMap, CityNow, CityState, DawnWishes, ParkFence, RoadClosure, Segment, Today,
    TrafficSignals,
};
use paint::{
    DrawList, Drawn, Look, PictureId, PictureNow, Pictures, Region, Shape, SheetId, Shine,
};
use ports::{FakeFronts, FrontNow, FrontParts, SolidOf, SolidShape, SolidThings};
use rows::PictureSizes;
use std::collections::BTreeMap;
use std::path::Path;
use street_things::{StreetThings, roads_dug_up};

/// What the city of an uneven seed asks of its sizes (`game/recordings/facts/city_file.gd`).
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

/// The baked pictures' sizes, the data file of `rows`.
fn sizes_file() -> Json {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../rows/data/picture_sizes.json");
    let text = std::fs::read_to_string(path).expect("the sizes' file is read");
    Json::parse(&text).expect("the sizes' file is JSON")
}

/// Every picture the bake has, at its own size. The pictures whose colors are numbers, and the row of colors of their
/// page, are the recording's: the sizes' file does not say them.
struct Table {
    names: Vec<String>,
    sizes: Vec<Vec2>,
    index: BTreeMap<String, u32>,
    by_number: Vec<bool>,
    rows: BTreeMap<String, f64>,
}

impl Table {
    fn new(by_number: &[String], rows: &BTreeMap<String, f64>) -> Self {
        let file = sizes_file();
        let pictures = file
            .get("pictures")
            .and_then(Json::as_record)
            .expect("it has the pictures");
        let mut table = Table {
            names: Vec::new(),
            sizes: Vec::new(),
            index: BTreeMap::new(),
            by_number: Vec::new(),
            rows: rows.clone(),
        };
        for (name, entry) in pictures.iter() {
            let list = entry.as_list().expect("six numbers");
            let side = |at: usize| list[at].as_f64().expect("a number");
            table.index.insert(name.clone(), table.names.len() as u32);
            table.names.push(name.clone());
            table.sizes.push(Vec2::new(side(0), side(1)));
            table.by_number.push(by_number.contains(name));
        }
        table
    }
}

impl Pictures for Table {
    fn find(&self, name: &str) -> Option<PictureId> {
        self.index.get(name).map(|&at| PictureId(at))
    }
    fn region(&self, picture: PictureId) -> Region {
        let at = picture.0 as usize;
        let size = self.sizes[at];
        let row = self.rows.get(&self.names[at]).copied().unwrap_or(0.0);
        Region {
            sheet: SheetId(0),
            rect: Rect::at(Vec2::new(0.0, row), size),
            at: Vec2::ZERO,
            size,
            is_by_number: self.by_number[at],
        }
    }
    fn name(&self, picture: PictureId) -> &str {
        &self.names[picture.0 as usize]
    }
    fn of_the_ground(&self, _source: i64, _which: u32) -> Option<PictureId> {
        None
    }
}

fn hex32(value: f32) -> String {
    format!("{:08x}", value.to_bits().swap_bytes())
}

fn hex64(value: f64) -> String {
    format!("{:016x}", value.to_bits().swap_bytes())
}

fn rect_words(rect: Rect) -> [String; 4] {
    [
        hex32(rect.position.x),
        hex32(rect.position.y),
        hex32(rect.size.x),
        hex32(rect.size.y),
    ]
}

fn color_word(color: Color) -> String {
    if color == Color::WHITE {
        "-".into()
    } else if color == palette::SHADOW {
        "s".into()
    } else {
        [color.r, color.g, color.b, color.a].map(hex32).concat()
    }
}

/// One thing of the new list, written as the old game's lines are.
fn line(one: &Drawn, table: &Table) -> String {
    let layer = match one.layer {
        paint::Layer::Ground => "G",
        paint::Layer::GroundLight => "L",
        paint::Layer::GroundMarks => "M",
        paint::Layer::Shadows => "S",
        paint::Layer::Entities => "E",
        _ => "?",
    };
    let feet = if layer == "E" {
        hex64(one.feet)
    } else {
        "-".into()
    };
    let tint = color_word(one.tint);
    let shine = match one.shine {
        Shine::Plain => "n".to_string(),
        Shine::InItsOwnColor => "c".into(),
        Shine::Light => "a".into(),
        Shine::ByNumber(row) => format!("r{row}"),
        other => format!("{other:?}"),
    };
    match &one.what {
        Shape::Picture { picture, on, turn } => {
            assert_eq!(turn.angle, 0.0, "nothing in a street is turned");
            format!(
                "i {layer} {feet} {} {} - {} {tint} {shine}",
                table.name(*picture),
                rect_words(*on).join(" "),
                u8::from(turn.is_mirrored)
            )
        }
        Shape::Part { picture, part, on } => format!(
            "i {layer} {feet} {} {} {} 0 {tint} {shine}",
            table.name(*picture),
            rect_words(*on).join(" "),
            rect_words(*part).join(",")
        ),
        Shape::Outline(corners) => {
            let corners: Vec<String> = corners
                .iter()
                .flat_map(|corner| [hex32(corner.x), hex32(corner.y)])
                .collect();
            format!("o {layer} {feet} {tint} {}", corners.join(" "))
        }
        other => format!("? {other:?}"),
    }
}

/// The old lines of a moment, the pictures' numbers put back to their names.
fn old_lines(recording: &Recording, drawn: &[usize]) -> Vec<String> {
    drawn
        .iter()
        .map(|&at| {
            let line = &recording.lines[at];
            if let Some(rest) = line.strip_prefix("i ") {
                let mut words: Vec<&str> = rest.split(' ').collect();
                words[2] = &recording.names[whole(words[2]) as usize];
                format!("i {}", words.join(" "))
            } else {
                line.clone()
            }
        })
        .collect()
}

/// What stands, in the order it is drawn in: by feet, keeping the order of what is level.
fn standing(lines: &[String]) -> Vec<String> {
    let mut found: Vec<(f64, String)> = lines
        .iter()
        .filter(|line| line.split(' ').nth(1) == Some("E"))
        .map(|line| {
            let feet = line.split(' ').nth(2).expect("its feet");
            (number(feet), line.clone())
        })
        .collect();
    found.sort_by(|a, b| a.0.total_cmp(&b.0));
    found.into_iter().map(|(_, line)| line).collect()
}

fn lying(lines: &[String]) -> Vec<String> {
    let mut found: Vec<String> = lines
        .iter()
        .filter(|line| line.split(' ').nth(1) != Some("E"))
        .cloned()
        .collect();
    found.sort();
    found
}

/// What is in `old` and not in `new`, and the other way round, each as often as it is.
fn difference(old: &[String], new: &[String]) -> (Vec<String>, Vec<String>) {
    let mut counts: BTreeMap<&str, i64> = BTreeMap::new();
    for line in old {
        *counts.entry(line).or_default() += 1;
    }
    for line in new {
        *counts.entry(line).or_default() -= 1;
    }
    let of = |sign: i64| {
        counts
            .iter()
            .filter(|(_, count)| **count * sign > 0)
            .flat_map(|(line, count)| {
                std::iter::repeat_n(line.to_string(), count.unsigned_abs() as usize)
            })
            .collect()
    };
    (of(1), of(-1))
}

fn city(folder: &Path, case: &Case) -> (CityMap, StreetLattice) {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| case.sizes == "uneven")
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let file = std::fs::read_to_string(folder.join(format!("city-{}.json", case.seed)))
        .expect("the city is read");
    let file = Json::parse(&file).expect("a city is JSON");
    let value = file.get("value").expect("a file holds a value");
    let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule()).expect("a city's file");
    (map, lattice)
}

fn closures(case: &Case, lattice: &StreetLattice) -> Vec<RoadClosure> {
    case.of("closure")
        .map(|words| {
            if words[0] == "park" {
                let cell =
                    |at: usize| Cell::new(whole(words[at]) as i32, whole(words[at + 1]) as i32);
                let cells = |at: usize| {
                    CellRect::new(
                        whole(words[at]) as i32,
                        whole(words[at + 1]) as i32,
                        whole(words[at + 2]) as i32,
                        whole(words[at + 3]) as i32,
                    )
                };
                RoadClosure::of_a_park(ParkFence {
                    anchor: cell(1),
                    area: cells(3),
                    strip: cells(7),
                    outward: cell(11),
                    from_along: number(words[13]),
                    to_along: number(words[14]),
                    joined_start: words[15] == "1",
                    joined_end: words[16] == "1",
                })
            } else {
                let kind = CLOSURE_KINDS
                    .iter()
                    .find(|row| row.name.replace(' ', "_") == words[1])
                    .unwrap_or_else(|| panic!("no closure is called {}", words[1]))
                    .kind;
                let from = Cell::new(whole(words[2]) as i32, whole(words[3]) as i32);
                RoadClosure::of_a_street(kind, Segment::new(lattice, from, words[4] == "1"))
            }
        })
        .collect()
}

/// The doors of the houses above the streets running across, as the fronts that stand over them.
fn fronts(case: &Case) -> FakeFronts {
    let mut fronts = FakeFronts::default();
    for words in case.of("doors") {
        let wall = number(words[0]);
        for door in words[2..].iter().filter(|door| !door.is_empty()) {
            let front = FrontNow {
                house: 0,
                side: Cell::ZERO,
                wall: Rect::default(),
                door: Vec2::new(number(door), wall),
                inward: Vec2::ZERO,
                floors: 1,
            };
            fronts.fronts.push((front, FrontParts::default()));
        }
    }
    fronts
}

/// The bodies, each written as the old game's lines are.
fn solids(things: &StreetThings) -> Vec<String> {
    let mut near = Vec::new();
    things.solid_within(Rect::new(-1.0e6, -1.0e6, 2.0e6, 2.0e6), &mut near);
    near.iter()
        .map(|solid| {
            let of = match solid.of {
                SolidOf::StreetThing => "s",
                SolidOf::Park => "p",
                _ => "?",
            };
            let shape = match &solid.shape {
                SolidShape::Disc(radius) => format!("disc {}", hex32(*radius as f32)),
                SolidShape::Rectangle(half) => {
                    format!("rect {} {}", hex32(half.x), hex32(half.y))
                }
                SolidShape::Outline(corners) => {
                    let corners: Vec<String> = corners
                        .iter()
                        .flat_map(|corner| [hex32(corner.x), hex32(corner.y)])
                        .collect();
                    format!("outline {}", corners.join(" "))
                }
                other => format!("{other:?}"),
            };
            format!("{of} {} {} {shape}", hex32(solid.at.x), hex32(solid.at.y))
        })
        .collect()
}

/// The same body but for the last digit of a sine or a cosine in the corners of a round foot, which is the machine's own
/// without `base/old-game-angles` (`base::angles`).
fn is_the_same_body(old: &str, new: &str) -> bool {
    let (old, new): (Vec<&str>, Vec<&str>) = (old.split(' ').collect(), new.split(' ').collect());
    old.len() == new.len()
        && old.iter().zip(&new).enumerate().all(|(at, (old, new))| {
            old == new || (at >= 4 && part(old).to_bits().abs_diff(part(new).to_bits()) <= 1)
        })
}

fn bodies_that_differ(old: &mut Vec<String>, mut new: Vec<String>) -> (Vec<String>, Vec<String>) {
    old.retain(|one| {
        let found = new.iter().position(|other| is_the_same_body(one, other));
        found.map(|at| new.swap_remove(at)).is_none()
    });
    (old.clone(), new)
}

fn draw(
    things: &StreetThings,
    signals: &TrafficSignals,
    table: &Table,
    moment: &Moment,
) -> Vec<String> {
    let mut signals = signals.clone();
    signals.advance(moment.seconds);
    signals.use_power(!moment.is_dark);
    let mut list = DrawList::default();
    list.begin(PictureNow {
        seconds: moment.clock,
        daylight: moment.daylight,
        lamps: moment.lamps,
        is_powered: !moment.is_dark,
        ..PictureNow::default()
    });
    things.draw(&signals, 1.0, table, &mut list);
    list.drawn().iter().map(|one| line(one, table)).collect()
}

/// Every difference between the recorded day and the same day of the new game, at most a few of each kind.
pub fn compare(folder: &Path, recording: &Recording, case: &Case) -> Vec<String> {
    let label = format!("city {} day {}", case.seed, case.day);
    let (map, lattice) = city(folder, case);
    let mut by_number = Vec::new();
    let mut rows = BTreeMap::new();
    for line in &recording.lines {
        let words: Vec<&str> = line.split(' ').collect();
        if !words.last().is_some_and(|shine| shine.starts_with('r')) {
            continue;
        }
        by_number.push(recording.names[whole(words[3]) as usize].clone());
    }
    for words in case.of("colors") {
        rows.insert(words[0].to_string(), whole(words[1]) as f64);
    }
    let table = Table::new(&by_number, &rows);
    let mut found = Vec::new();
    let mut say = |what: &str, old: &[String], new: &[String]| {
        if !old.is_empty() || !new.is_empty() {
            let few = |all: &[String]| {
                all.iter()
                    .take(4)
                    .cloned()
                    .collect::<Vec<_>>()
                    .join("\n    ")
            };
            found.push(format!(
                "{label}: {what}: {} only in the old, {} only in the new\n  old {}\n  new {}",
                old.len(),
                new.len(),
                few(old),
                few(new)
            ));
        }
    };

    let mut trace = RunTrace::new();
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), case.day, &mut trace);
    let act = base::tuning::act_for_day(case.day);
    let fenced = case.of("fenced").next().map(|words| {
        let block = Cell::new(whole(words[0]) as i32, whole(words[1]) as i32);
        (block, whole(words[2]))
    });
    let mut today = Today::new(&map);
    let wishes = DawnWishes {
        spent_calm: Vec::new(),
        fenced,
        act,
        day: case.day,
    };
    today.repaint(&map, &state, &wishes, &mut trace);
    let block = case.of("block").next().expect("the fenced block");
    let block = Cell::new(whole(block[0]) as i32, whole(block[1]) as i32);
    assert_eq!(
        today.fenced_park_block().unwrap_or(Cell::new(-1, -1)),
        block,
        "{label}: the park behind its fence"
    );

    let signals = TrafficSignals::new(&map);
    let sizes = PictureSizes::read(&sizes_file()).expect("the table of the sizes");
    let mut things = StreetThings::new(&map, &signals, &sizes, &table);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    things.dress(now, &state, &sizes, &table);

    let closures = closures(case, &lattice);
    let dug_up = roads_dug_up(&map, &closures, &fronts(case));
    let old_dug: Vec<String> = case.of("dug").map(|words| words.join(" ")).collect();
    let new_dug: Vec<String> = dug_up
        .iter()
        .map(|road| format!("{} {}", hex32(road.middle().x), hex32(road.middle().y)))
        .collect();
    if old_dug != new_dug {
        say("roads dug up", &old_dug, &new_dug);
    }
    today.close_streets(&map, &closures, &dug_up);
    let down: Vec<Vec2> = case.of("down").map(|w| place(w[0], w[1])).collect();
    things.close_streets(&map, &closures, &dug_up, &down, &table);
    let pits: Vec<Cell> = case
        .of("pit")
        .map(|w| Cell::new(whole(w[0]) as i32, whole(w[1]) as i32))
        .collect();
    today.set_closure_tree_pits(&pits);
    things.refresh_street_trees(&today);
    let mut laid: Vec<(String, Vec2)> = Vec::new();
    for word in ["litter", "sack"] {
        for words in case.of(word) {
            let name = recording.names[whole(words[0]) as usize].clone();
            laid.push((name, place(words[1], words[2])));
        }
    }
    let laid: Vec<(&str, Vec2)> = laid.iter().map(|(name, at)| (name.as_str(), *at)).collect();
    things.lay(&map, &laid, &table);
    let seats: Vec<Vec2> = case.of("seat").map(|w| place(w[0], w[1])).collect();
    things.seat(&seats);
    things.record_the_monuments(&mut today);

    let mut old_blocked: Vec<String> = case.of("blocked").map(|w| w.join(" ")).collect();
    let mut new_blocked: Vec<String> = today
        .blocked()
        .todays_body_tiles()
        .keys()
        .map(|tile| format!("{} {}", tile.x, tile.y))
        .collect();
    old_blocked.sort();
    new_blocked.sort();
    if old_blocked != new_blocked {
        let (old, new) = difference(&old_blocked, &new_blocked);
        say("tiles a chaser comes round", &old, &new);
    }
    let old_shut: Vec<String> = case.of("shut").map(|w| w.join(" ")).collect();
    let new_shut: Vec<String> = things
        .ground_shut_off()
        .iter()
        .map(|&rect| rect_words(rect).join(" "))
        .collect();
    if old_shut != new_shut {
        say("ground shut off", &old_shut, &new_shut);
    }
    let mut old_solids: Vec<String> = case.of("solid").map(|w| w.join(" ")).collect();
    let (old, new) = bodies_that_differ(&mut old_solids, solids(&things));
    say("bodies", &old, &new);

    for moment in &case.moments {
        let at = format!("second {} of the signals", moment.seconds);
        let lamps = paint::street_lamps_strength(moment.daylight, !moment.is_dark);
        assert_eq!(lamps, moment.lamps, "{label}: the strength of the lamps");
        let old = old_lines(recording, &moment.drawn);
        let new = draw(&things, &signals, &table, moment);
        let (only_old, only_new) = difference(&old, &new);
        say(&format!("{at}: things"), &only_old, &only_new);
        if only_old.is_empty() && only_new.is_empty() {
            assert_eq!(lying(&old), lying(&new));
            let (old, new) = (standing(&old), standing(&new));
            if let Some(first) = (0..old.len()).find(|&i| old[i] != new[i]) {
                let near = |all: &[String]| all[first..all.len().min(first + 4)].to_vec();
                say(&format!("{at}: order"), &near(&old), &near(&new));
            }
        }
    }
    let missing = things.missing_pictures();
    say("pictures the table does not have", &[], missing);
    found
}
