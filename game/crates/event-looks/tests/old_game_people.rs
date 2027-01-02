//! The looks of people and animals held to what the old game draws: `game/recordings/event-looks/people.gd` asks the old
//! looks, each in its states, the ways of eight and at several moments, and writes down what each was handed and what it
//! laid; here the new look is handed the same and its list is compared line by line. It also walks the old looks' memory
//! through steps and holds [`ports::Carried`] to it, since what these looks draw goes on there.
//!
//! `OLD_GAME_ANSWERS` points at another folder, the large set, whose answers need the feature `base/old-game-angles`.
//! **A drawn place is held to a thousandth of a px**, since nothing reads it but the eye and a sine of another library
//! may differ in a last digit; which picture, on which layer, in which order, turned which way and under which tint are
//! held exactly. `OLD_GAME_BITS` holds the places to the bit too.

use base::{CitySizes, Color, Rect, StreetLattice, Vec2};
use event_looks::{
    ChargingDogLook, DogWalkerLook, FigureLook, FlockLook, LeafBlowerLook, LooseDogLook, PartLayer,
    PursuerLook, RankLook, RatLook, SpreadLook, SteamLook, steam_puffs,
};
use paint::{DrawList, Drawn, FakePictures, Layer, Look, PictureNow, Pictures, Shape};
use ports::{BirdSeen, Caret, Carried, EventNow, EventPhase, EventSeen, FigurePose, GuardNow};
use rows::{EventCatalogue, EventDef};
use std::cell::Cell;
use std::collections::BTreeMap;
use std::path::PathBuf;
use std::rc::Rc;

const POSES: [FigurePose; 15] = [
    FigurePose::Standing,
    FigurePose::Alert,
    FigurePose::Lunging,
    FigurePose::Walking,
    FigurePose::Running,
    FigurePose::Holding,
    FigurePose::Creeping,
    FigurePose::Fleeing,
    FigurePose::Jogging,
    FigurePose::Sitting,
    FigurePose::Rising,
    FigurePose::WalkingBarking,
    FigurePose::RunningBarking,
    FigurePose::AlertBarking,
    FigurePose::Ranting,
];

thread_local! {
    /// The pose the old game chose for the man of the case under way: the rule is `picture-tables`', handed in by the root.
    static POSE: Cell<usize> = const { Cell::new(0) };
}

fn answers() -> String {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    std::fs::read_to_string(folder.join("people.txt")).expect("the old game's answers")
}

fn bytes<const N: usize>(word: &str) -> [u8; N] {
    let mut all = [0; N];
    for (at, byte) in all.iter_mut().enumerate() {
        *byte = u8::from_str_radix(&word[at * 2..at * 2 + 2], 16).expect("hex");
    }
    all
}

fn double(word: &str) -> f64 {
    f64::from_le_bytes(bytes(word))
}

fn single(word: &str) -> f32 {
    f32::from_le_bytes(bytes(word))
}

fn place(word: &str) -> Vec2 {
    let (x, y) = word.split_once(',').expect("a place");
    Vec2::new(f64::from(single(x)), f64::from(single(y)))
}

fn color(word: &str) -> Color {
    let mut parts = word.split(',').map(single);
    let mut next = || parts.next().expect("a part of a color");
    Color {
        r: next(),
        g: next(),
        b: next(),
        a: next(),
    }
}

/// The words of a line that have a name, by their names.
fn fields(line: &str) -> BTreeMap<&str, &str> {
    line.split(' ')
        .filter_map(|word| word.split_once('='))
        .collect()
}

/// One thing laid, in the old game or the new.
#[derive(Clone, Debug)]
struct Laid {
    is_shadow: bool,
    feet: f32,
    what: String,
    numbers: Vec<f32>,
}

fn rgba(color: Color) -> [f32; 4] {
    [color.r, color.g, color.b, color.a]
}

fn boxed(on: Rect) -> [f32; 4] {
    [on.position.x, on.position.y, on.size.x, on.size.y]
}

fn flat(points: &[Vec2]) -> impl Iterator<Item = f32> {
    points.iter().flat_map(|point| [point.x, point.y])
}

/// The old game's line: `d <E|S> <feet> <kind> ...`.
fn old_laid(line: &str) -> Laid {
    let mut words = line.split(' ').skip(1);
    let mut next = || words.next().expect("a word");
    let is_shadow = next() == "S";
    let feet = single(next());
    let kind = next();
    let mut what = kind.to_owned();
    let mut numbers = Vec::new();
    match kind {
        "picture" => {
            what = format!("picture {}", next());
            numbers.extend((0..4).map(|_| single(next())));
            numbers.push(f32::from(u8::from(next() == "1")));
            numbers.extend(rgba(color(next())));
        }
        "part" => {
            what = format!("part {}", next());
            numbers.extend((0..8).map(|_| single(next())));
            numbers.extend(rgba(color(next())));
        }
        "outline" => {
            numbers.extend(rgba(color(next())));
            numbers.extend(words.flat_map(|word| flat(&[place(word)]).collect::<Vec<_>>()));
        }
        _ => {
            numbers.push(single(next()));
            numbers.extend(rgba(color(next())));
            numbers.extend(words.flat_map(|word| flat(&[place(word)]).collect::<Vec<_>>()));
        }
    }
    Laid {
        is_shadow,
        feet,
        what,
        numbers,
    }
}

fn new_laid(drawn: &Drawn, pictures: &FakePictures) -> Laid {
    let mut numbers = Vec::new();
    let what = match &drawn.what {
        Shape::Picture { picture, on, turn } => {
            numbers.extend(boxed(*on));
            numbers.push(f32::from(u8::from(turn.is_mirrored)));
            numbers.extend(rgba(drawn.tint));
            format!("picture {}", pictures.name(*picture))
        }
        Shape::Part { picture, part, on } => {
            numbers.extend(boxed(*part));
            numbers.extend(boxed(*on));
            numbers.extend(rgba(drawn.tint));
            format!("part {}", pictures.name(*picture))
        }
        Shape::Outline(points) => {
            numbers.extend(rgba(drawn.tint));
            numbers.extend(flat(points));
            "outline".to_owned()
        }
        Shape::Line(points, width) => {
            numbers.push(*width as f32);
            numbers.extend(rgba(drawn.tint));
            numbers.extend(flat(points));
            "line".to_owned()
        }
        other => panic!("no look here lays {other:?}"),
    };
    assert!(
        matches!(drawn.layer, Layer::Shadows | Layer::Entities),
        "a layer no case reaches: {:?}",
        drawn.layer
    );
    Laid {
        is_shadow: drawn.layer == Layer::Shadows,
        feet: drawn.feet as f32,
        what,
        numbers,
    }
}

/// In the order they are seen in: the shadows, whose order shows nowhere since all are one color, by what they are; then
/// everything that stands, by its feet and then as laid.
fn in_order(mut laid: Vec<Laid>) -> Vec<Laid> {
    laid.sort_by(|a, b| {
        b.is_shadow.cmp(&a.is_shadow).then_with(|| {
            if a.is_shadow {
                let key = |l: &Laid| (l.what.clone(), l.numbers.first().map(|n| n.round() as i64));
                key(a).cmp(&key(b)).then_with(|| {
                    a.numbers
                        .get(1)
                        .partial_cmp(&b.numbers.get(1))
                        .expect("numbers")
                })
            } else {
                a.feet.partial_cmp(&b.feet).expect("feet")
            }
        })
    });
    laid
}

/// How far a drawn place may lie from the old game's, in px: nothing reads it but the eye.
const TOLERANCE: f32 = 0.001;

/// A number of a drawn place: a corner, a size, a point or the feet.
fn near(a: f32, b: f32) -> bool {
    if std::env::var_os("OLD_GAME_BITS").is_some() {
        exact(a, b)
    } else {
        (a - b).abs() <= TOLERANCE
    }
}

/// Every other number: a tint, a turn, a width.
fn exact(a: f32, b: f32) -> bool {
    a.to_bits() == b.to_bits() || a == b
}

/// Which of a line's numbers are places: all but the turn and the tint of a picture, the tint of a part and of an
/// outline, and the width and tint of a line.
fn is_a_place(what: &str, at: usize) -> bool {
    match what.split(' ').next() {
        Some("picture") => at < 4,
        Some("part") => at < 8,
        Some("outline") => at >= 4,
        _ => at >= 5,
    }
}

/// The old game's circle is the new one's outline of many corners: its middle and radius.
fn is_the_circle(old: &Laid, new: &Laid) -> bool {
    if old.what != "circle" || new.what != "outline" || new.numbers.len() < 12 {
        return false;
    }
    let (radius, middle) = (old.numbers[0], &old.numbers[5..7]);
    let corners: Vec<_> = new.numbers[4..].chunks(2).collect();
    let count = corners.len() as f32;
    let x = corners.iter().map(|c| c[0]).sum::<f32>() / count;
    let y = corners.iter().map(|c| c[1]).sum::<f32>() / count;
    old.numbers[1..5] == new.numbers[..4]
        && (x - middle[0]).abs() < 0.001
        && (y - middle[1]).abs() < 0.001
        && ((corners[0][0] - x) - radius).abs() < 0.001
}

fn matches(old: &Laid, new: &Laid) -> bool {
    old.is_shadow == new.is_shadow
        && (old.is_shadow || near(old.feet, new.feet))
        && (is_the_circle(old, new)
            || (old.what == new.what
                && old.numbers.len() == new.numbers.len()
                && old
                    .numbers
                    .iter()
                    .zip(&new.numbers)
                    .enumerate()
                    .all(|(at, (a, b))| {
                        if is_a_place(&old.what, at) {
                            near(*a, *b)
                        } else {
                            exact(*a, *b)
                        }
                    })))
}

struct Old {
    rows: EventCatalogue,
    pictures: FakePictures,
    layers: BTreeMap<String, Vec<PartLayer>>,
}

impl Old {
    fn read(text: &str) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let mut sizes = Vec::new();
        let mut layers: BTreeMap<String, Vec<PartLayer>> = BTreeMap::new();
        for line in text.lines() {
            let words: Vec<&str> = line.split(' ').collect();
            match words.first() {
                Some(&"size") => {
                    let size = Vec2::new(f64::from(single(words[2])), f64::from(single(words[3])));
                    sizes.push((words[1].to_owned(), size));
                }
                Some(&"parts") => {
                    let [x, y, w, h] = [4, 5, 6, 7].map(|at| f64::from(single(words[at])));
                    layers
                        .entry(words[1].to_owned())
                        .or_default()
                        .push(PartLayer {
                            picture: words[2].to_owned(),
                            picture_b: (words[3] != "-").then(|| words[3].to_owned()),
                            rect: Rect::new(x, y, w, h),
                        });
                }
                _ => {}
            }
        }
        Self {
            rows,
            pictures: FakePictures(sizes),
            layers,
        }
    }

    fn row(&self, id: &str) -> Rc<EventDef> {
        if id == "building_rat" {
            Rc::clone(self.rows.building_rat())
        } else {
            self.rows.by_id(id).expect("a row")
        }
    }

    /// The look of the root for `row`, by what its picture is.
    fn look(&self, row: &EventDef) -> Box<dyn Look<EventSeen>> {
        use rows::event_def::Look as Picture;
        match row.look().picture() {
            Picture::DogWalker => Box::new(DogWalkerLook),
            Picture::LooseDog => Box::new(LooseDogLook),
            Picture::ChargingDog => Box::new(ChargingDogLook),
            Picture::LeafBlower => Box::new(LeafBlowerLook),
            Picture::Robber
            | Picture::RobberGivingChase
            | Picture::MaskedPursuer
            | Picture::DoorGuard
            | Picture::VanGuardGivingChase
            | Picture::GuardsmanGivingChase
            | Picture::PolicemanGivingChase => Box::new(PursuerLook::new(|_, _| POSES[POSE.get()])),
            Picture::Protest | Picture::Firefight => Box::new(RankLook),
            Picture::Birds | Picture::Squirrels => Box::new(FlockLook),
            Picture::Barricade | Picture::FallenTree => Box::new(SpreadLook),
            Picture::Steam => Box::new(SteamLook),
            Picture::Rat => Box::new(RatLook),
            _ => Box::new(FigureLook::new(&|picture| {
                self.layers.get(picture).cloned().unwrap_or_default()
            })),
        }
    }

    fn seen(&self, words: &BTreeMap<&str, &str>) -> EventSeen {
        let row = self.row(words["row"]);
        let mut seen = EventSeen::of(&EventNow::standing(&row, Vec2::ZERO));
        let is = |name: &str| words.get(name) == Some(&"1");
        let number = |name: &str| words.get(name).map_or(0.0, |word| double(word));
        let whole = |name: &str| {
            words
                .get(name)
                .map_or(0_u8, |word| word.parse().expect("a number"))
        };
        seen.facing = place(words["facing"]);
        seen.axis = place(words["axis"]);
        seen.way = whole("way");
        seen.phase = if is("leaves") {
            EventPhase::Leaving
        } else {
            EventPhase::Running
        };
        seen.is_telegraphing = is("tele");
        seen.is_waiting = is("waits");
        seen.is_standing_for_its_notice = is("notice");
        seen.has_a_way = is("has_way");
        seen.covered_last_step = number("covered");
        seen.is_walking = seen.covered_last_step > 0.0;
        seen.travelled = number("travelled");
        seen.age = number("age");
        seen.clock = number("clock");
        seen.intensity = number("intensity");
        seen.is_silenced = is("silenced");
        seen.is_the_pelican = is("pelican");
        seen.caret = (whole("caret") > 0).then(|| Caret {
            is_lethal: whole("caret") == 2,
            is_hollow: seen.is_telegraphing,
            strength: seen.intensity,
        });
        seen.guard = is("chats").then_some(GuardNow {
            is_chatting: true,
            is_a_boom: false,
            is_raised: false,
            moved_at: 0.0,
            detains_her: false,
            detains_again: false,
            inspects_her: false,
            has_chatted: false,
            is_warning: false,
            is_gone: false,
            detain_distance: 0.0,
            detains_for: 0.0,
            feet: Vec2::ZERO,
        });
        if let Some(word) = words.get("trail") {
            seen.trail = word.split(';').map(place).collect();
            seen.trail_covered = number("trail_covered");
        }
        if let Some(word) = words.get("holds") {
            let (stood, coat) = word.split_once(';').expect("a place and a coat");
            seen.holds = Some((place(stood), color(coat)));
        }
        if let Some(word) = words.get("flock") {
            for bird in word.split(';') {
                let part: Vec<&str> = bird.split(',').collect();
                let at = |x: usize| {
                    Vec2::new(f64::from(single(part[x])), f64::from(single(part[x + 1])))
                };
                seen.flock.push(BirdSeen {
                    place: at(0),
                    lift: double(part[2]),
                    heading: at(3),
                    wingbeat: double(part[5]),
                    ..BirdSeen::default()
                });
            }
        }
        seen.placards_point_at = words.get("placards").map(|word| place(word));
        if let Some(word) = words.get("footprint") {
            let part: Vec<f64> = word.split(',').map(|w| f64::from(single(w))).collect();
            seen.footprint = Rect::new(part[0], part[1], part[2], part[3]);
        }
        let carried = &mut seen.carried;
        carried.idle_offset = number("idle");
        carried.gait_phase = number("gait");
        carried.ground = number("ground");
        carried.dog_at = words.get("dog_at").map_or(Vec2::ZERO, |word| place(word));
        carried.dog_way = whole("dog_way");
        carried.dog_ground = number("dog_ground");
        carried.is_ranting = is("ranting");
        carried.rant_ground = number("rant_ground");
        carried.charge_pose = words
            .get("charge_pose")
            .map(|_| POSES[usize::from(whole("charge_pose"))]);
        carried.charge_way = whole("charge_way");
        carried.charge_into = number("charge_into");
        carried.held_at = words.get("held_at").map_or(Vec2::ZERO, |word| place(word));
        if let Some(word) = words.get("bird_ways") {
            carried.bird_ways = word.split(',').filter_map(|w| w.parse().ok()).collect();
        }
        seen
    }
}

fn list() -> DrawList {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-2000.0, -2000.0, 4000.0, 4000.0),
        ..PictureNow::default()
    });
    list
}

#[test]
fn the_old_games_looks_of_people_and_animals_draw_the_same_lists() {
    let text = answers();
    let old = Old::read(&text);
    let mut lines = text.lines().peekable();
    let (mut cases, mut wrong) = (0, 0);
    let mut told: BTreeMap<String, Vec<String>> = BTreeMap::new();
    while let Some(line) = lines.next() {
        if !line.starts_with("case ") {
            continue;
        }
        cases += 1;
        let words = fields(line);
        let seen = old.seen(&words);
        POSE.set(words.get("pose").map_or(0, |w| w.parse().expect("a pose")));
        let mut drawn = list();
        old.look(&seen.row)
            .draw(&seen, 1.0, &old.pictures, &mut drawn);
        let mut expected = Vec::new();
        while let Some(next) = lines.next_if(|next| next.starts_with("d ")) {
            expected.push(old_laid(next));
        }
        let expected = in_order(expected);
        let got = in_order(
            drawn
                .drawn()
                .iter()
                .map(|d| new_laid(d, &old.pictures))
                .collect(),
        );
        let is_right =
            expected.len() == got.len() && expected.iter().zip(&got).all(|(a, b)| matches(a, b));
        if !is_right {
            wrong += 1;
            let first = expected
                .iter()
                .zip(&got)
                .position(|(a, b)| !matches(a, b))
                .unwrap_or_else(|| expected.len().min(got.len()));
            let of = told.entry(words["row"].to_owned()).or_default();
            of.push(format!(
                "{} way {} ({} lines against {}), line {first}:\n  old {:?}\n  new {:?}",
                words["state"],
                words["way"],
                expected.len(),
                got.len(),
                expected.get(first),
                got.get(first),
            ));
        }
    }
    assert!(cases > 100, "{cases} cases");
    let report: Vec<String> = told
        .iter()
        .map(|(row, all)| format!("{row}: {} wrong\n {}", all.len(), all[0]))
        .collect();
    assert!(
        wrong == 0,
        "{wrong} of {cases} differ\n{}",
        report.join("\n")
    );
}

#[test]
fn the_old_games_last_puffs_of_a_vent_are_the_same() {
    let text = answers();
    let names = (0..15).map(|n| {
        (
            format!("illustrated/escape-basement/steam_end_{n}"),
            Vec2::new(48.0, 84.0),
        )
    });
    let pictures = FakePictures(names.collect());
    for line in text.lines().filter(|l| l.starts_with("puffs ")) {
        let words: Vec<&str> = line.split(' ').collect();
        let (seconds, rest) = (double(words[1]), double(words[2]));
        let picture: i64 = words[3].parse().expect("a picture");
        let mut drawn = list();
        steam_puffs(seconds, rest, Vec2::ZERO, &pictures, &mut drawn);
        let got = drawn.drawn().first().map_or(-1, |d| match d.what {
            Shape::Picture { picture, .. } => pictures
                .name(picture)
                .rsplit('_')
                .next()
                .and_then(|n| n.parse().ok())
                .expect("a number"),
            _ => panic!("a picture"),
        });
        assert_eq!(got, picture, "{seconds} of {rest}");
    }
}

#[test]
fn what_is_carried_from_step_to_step_is_what_the_old_looks_kept() {
    let text = answers();
    let old = Old::read(&text);
    let (mut row, mut kind, mut run) = (None, "", "");
    let mut carried = Carried::default();
    let mut trail = Vec::new();
    let mut wrong: BTreeMap<String, String> = BTreeMap::new();
    let mut steps = 0;
    for line in text.lines() {
        let words = fields(line);
        if line.starts_with("sequence ") {
            row = Some(old.row(words["row"]));
            (kind, run) = (words["kind"], words["run"]);
            carried = Carried::default();
            carried.idle_offset = 0.0;
            trail.clear();
            continue;
        }
        if !line.starts_with("step ") {
            continue;
        }
        steps += 1;
        let row = row.as_ref().expect("a sequence");
        let mut seen = EventSeen::of(&EventNow::standing(row, Vec2::ZERO));
        let is = |name: &str| words.get(name) == Some(&"1");
        seen.way = words["way"].parse().expect("a way");
        seen.clock = double(words["clock"]);
        seen.age = double(words["age"]);
        seen.covered_last_step = double(words["covered"]);
        seen.travelled = double(words["travelled"]);
        seen.place = place(words["place"]);
        seen.facing = place(words["facing"]);
        seen.is_waiting = is("waits");
        seen.is_standing_for_its_notice = is("notice");
        seen.phase = if is("leaves") {
            EventPhase::Leaving
        } else {
            EventPhase::Running
        };
        if let Some(word) = words.get("trail") {
            trail.push(place(word));
            seen.trail = trail.clone();
            seen.trail_covered = double(words["trail_covered"]);
        }
        if let Some(word) = words.get("holds")
            && *word != "-"
        {
            // The recording holds where they stood **from the man's feet**, which is what the old look was asked; an
            // event here hands in their place in the city.
            seen.holds = Some((seen.place + place(word), Color::WHITE));
        }
        if let Some(word) = words.get("birds") {
            seen.flock = word
                .split(';')
                .map(|heading| BirdSeen {
                    heading: place(heading),
                    ..BirdSeen::default()
                })
                .collect();
        }
        carried.go_on(&seen, is("shut"));
        let close = |a: f64, b: f64| (a - b).abs() <= 0.001;
        let near = |a: Vec2, b: Vec2| a.distance_to(b) <= 0.001;
        let number = |name: &str| double(words[name]);
        let whole = |name: &str| words[name].parse::<u8>().expect("a number");
        let got = match kind {
            "dog" => (!(close(carried.ground, number("is_ground"))
                && near(carried.dog_at, place(words["is_dog_at"]))
                && carried.dog_way == whole("is_dog_way")
                && close(carried.dog_ground, number("is_dog_ground"))))
            .then(|| {
                format!(
                    "ground {} dog {:?} {} {} against {line}",
                    carried.ground, carried.dog_at, carried.dog_way, carried.dog_ground
                )
            }),
            "loose" => (!close(carried.ground, number("is_ground")))
                .then(|| format!("ground {} against {line}", carried.ground)),
            "charge" => {
                let pose = POSES[usize::from(whole("is_pose"))];
                (!(carried.charge_pose == Some(pose)
                    && carried.charge_way == whole("is_charge_way")
                    && close(carried.charge_into, number("is_into"))))
                .then(|| {
                    format!(
                        "{:?} {} {} against {line}",
                        carried.charge_pose, carried.charge_way, carried.charge_into
                    )
                })
            }
            "rant" => (!(carried.is_ranting == is("is_ranting")
                && close(carried.rant_ground, number("is_rant_ground"))))
            .then(|| {
                format!(
                    "{} {} against {line}",
                    carried.is_ranting, carried.rant_ground
                )
            }),
            "held" => {
                let held = seen
                    .holds
                    .map_or(Vec2::ZERO, |_| place(words["is_held_at"]));
                (!near(carried.held_at, held))
                    .then(|| format!("{:?} against {line}", carried.held_at))
            }
            _ => {
                let ways: Vec<u8> = words["is_bird_ways"]
                    .split(',')
                    .map(|w| w.parse().expect("a way"))
                    .collect();
                (carried.bird_ways != ways)
                    .then(|| format!("{:?} against {line}", carried.bird_ways))
            }
        };
        if let Some(got) = got {
            wrong
                .entry(kind.to_owned())
                .or_insert_with(|| format!("run {run}: {got}"));
        }
    }
    assert!(steps > 100, "{steps} steps");
    assert!(wrong.is_empty(), "{wrong:#?}");
}
