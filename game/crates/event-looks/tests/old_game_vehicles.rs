//! The looks of vehicles, barriers, wreckage, what fills a street and fire held to what the old game draws:
//! `game/recordings/event-looks/vehicles.gd` asks the old looks, each in its states, the ways of eight and at several
//! moments, and writes down what each was handed and what it laid; here the new look is handed the same and its list is
//! compared line by line. What the old looks were handed by others, a roadblock's pieces and its man's pose, is handed
//! in from the recording too.
//!
//! `OLD_GAME_ANSWERS` points at another folder, the large set, whose answers need the feature `base/old-game-angles`.
//! A drawn place is held to a thousandth of a px, and to the bit where `OLD_GAME_BITS` is set; everything else exactly.

use base::{CitySizes, Color, Rect, StreetLattice, Vec2};
use event_looks::{
    BoomLook, CheckpointLook, CrashLook, FireLook, PieceLaid, RoadblockLook, SidewalkFillingLook,
    StreetLoopLook, VehicleLook,
};
use facts::BodyStance;
use paint::{DrawList, FakePictures, Look, PictureId, PictureNow, Pictures, Region};
use ports::{
    Caret, EventIs, EventNow, EventPhase, EventSeen, FarGuardSeen, FigurePose, FrontParts,
    GuardNow, LooksTo, ModelledFigure, PostsSeen, StandsNow, StandsOn,
};
use rows::barrier_kit::{Force, Piece};
use rows::city_kit::Entrance;
use rows::event_def::{HEAT_HUNTS_LEVEL, Look as Picture};
use rows::{EventCatalogue, EventDef};
use std::cell::{Cell as Kept, RefCell};
use std::collections::{BTreeMap, BTreeSet};
use std::path::PathBuf;
use std::rc::Rc;

mod old_game;
use old_game::{double, fields, in_order, matches, new_laid, old_laid, place, single};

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
    /// What the root hands a roadblock in the case under way: its pieces (the dawn's rule) and its man's pose (the
    /// tables' rule).
    static PIECES: RefCell<Vec<PieceLaid>> = const { RefCell::new(Vec::new()) };
    static POSE: Kept<usize> = const { Kept::new(0) };
}

fn answers() -> String {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    std::fs::read_to_string(folder.join("vehicles.txt")).expect("the old game's answers")
}

/// The pictures the old game named, with those whose colors are numbers told apart; a name it did not is noted.
struct Table {
    all: FakePictures,
    by_number: BTreeSet<String>,
    missed: RefCell<BTreeSet<String>>,
}

impl Pictures for Table {
    fn find(&self, name: &str) -> Option<PictureId> {
        let found = self.all.find(name);
        if found.is_none() {
            self.missed.borrow_mut().insert(name.to_owned());
        }
        found
    }
    fn region(&self, picture: PictureId) -> Region {
        Region {
            is_by_number: self.by_number.contains(self.all.name(picture)),
            ..self.all.region(picture)
        }
    }
    fn name(&self, picture: PictureId) -> &str {
        self.all.name(picture)
    }
    fn of_the_ground(&self, source: i64, which: u32) -> Option<PictureId> {
        self.all.of_the_ground(source, which)
    }
}

/// The page of colors of a picture of numbers: its folder and name without its number.
fn colors_of(name: &str) -> String {
    let mut path = name.rsplit('/');
    let file = path.next().unwrap_or_default();
    let folder = path.next().unwrap_or_default().replace('-', "_");
    let kind = file.rsplit_once('_').map_or(file, |(kind, _)| kind);
    format!("{folder}_{kind}_colors")
}

struct Old {
    rows: EventCatalogue,
    pictures: Table,
}

fn cell(word: &str) -> base::Cell {
    let (x, y) = word.split_once(',').expect("a cell");
    base::Cell::new(x.parse().expect("a column"), y.parse().expect("a floor"))
}

fn listed(word: &str) -> impl Iterator<Item = &str> {
    word.split(';').filter(|one| !one.is_empty())
}

fn window(word: &str) -> (base::Cell, &str) {
    let mut parts = word.splitn(3, ':');
    let x = parts.next().expect("a column");
    let y = parts.next().expect("a floor");
    let cell = base::Cell::new(x.parse().expect("a column"), y.parse().expect("a floor"));
    (cell, parts.next().unwrap_or_default())
}

fn front(words: &BTreeMap<&str, &str>) -> Option<FrontParts> {
    words.get("front")?;
    let pair = |word: &str| {
        let at = place(word);
        (at.x(), at.y())
    };
    let cells = |name: &str| listed(words[name]).map(|w| window(w).0).collect();
    Some(FrontParts {
        foot: place(words["front_foot"]),
        head: double(words["head"]),
        roof_rows: words["roof_rows"].parse().expect("rows"),
        windows: listed(words["windows"])
            .map(|w| {
                let (cell, at) = window(w);
                (cell, place(at))
            })
            .collect(),
        tall: cells("tall"),
        kept_from_fire: cells("kept"),
        in_stone: cells("in_stone"),
        open_wall: listed(words["open"]).map(pair).collect(),
        standing_out: listed(words["standing"])
            .map(|w| {
                let mut parts = w.split(':');
                let name: &'static str = Box::leak(parts.next().expect("a name").into());
                let corner = place(parts.next().expect("a corner"));
                let size = place(parts.next().expect("a size"));
                (name, Rect::at(corner, size))
            })
            .collect(),
        entrance: words.get("entrance").map(|w| place(w)),
        portico: words.get("portico").map(|w| place(w)),
        stone_entrance: words.get("stone").map(|w| {
            let (which, at) = w.split_once(';').expect("which and where");
            let which = match which {
                "0" => Entrance::WithAVase,
                "1" => Entrance::FramingTheWindow,
                _ => Entrance::UnderAFace,
            };
            (which, place(at))
        }),
        shops: listed(words["shops"]).map(place).collect(),
        roof_units: listed(words["units"])
            .map(|w| {
                let (row, at) = w.split_once(':').expect("a row and where");
                (row.parse().expect("a row"), double(at))
            })
            .collect(),
    })
}

/// How somebody stands, or as nobody has been told of him.
fn stands(word: &str) -> StandsNow {
    let parts: Vec<&str> = word.split(',').collect();
    let [breathes, weight, looks, shut] = parts[..] else {
        return StandsNow::default();
    };
    StandsNow {
        breathes_out: breathes == "1",
        weight: [StandsOn::Both, StandsOn::Left, StandsOn::Right]
            [weight.parse::<usize>().expect("a leg")],
        looks: [LooksTo::Ahead, LooksTo::Left, LooksTo::Right]
            [looks.parse::<usize>().expect("a side")],
        has_its_eyes_shut: shut == "1",
    }
}

impl Old {
    fn read(text: &str) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let mut sizes: Vec<(String, Vec2)> = Vec::new();
        let mut by_number = BTreeSet::new();
        for line in text.lines() {
            let words: Vec<&str> = line.split(' ').collect();
            match words.first() {
                Some(&"size") => {
                    let size = Vec2::new(f64::from(single(words[2])), f64::from(single(words[3])));
                    sizes.push((words[1].to_owned(), size));
                }
                Some(&"d") if words[1] == "N" => {
                    by_number.insert(words[4].to_owned());
                }
                _ => {}
            }
        }
        let colors: BTreeSet<String> = by_number.iter().map(|name| colors_of(name)).collect();
        sizes.extend(colors.into_iter().map(|name| (name, Vec2::ZERO)));
        Self {
            rows,
            pictures: Table {
                all: FakePictures(sizes),
                by_number,
                missed: RefCell::default(),
            },
        }
    }

    fn row(&self, id: &str, is_the_stairs: bool) -> Rc<EventDef> {
        if is_the_stairs {
            Rc::clone(self.rows.building_fire())
        } else {
            self.rows.by_id(id).expect("a row")
        }
    }

    /// The look of the root for the row, by what its picture is.
    fn look(&self, words: &BTreeMap<&str, &str>, row: &EventDef) -> Box<dyn Look<EventSeen>> {
        match row.look().picture() {
            Picture::CarAccident => Box::new(CrashLook),
            Picture::Cafe
            | Picture::Skip
            | Picture::Scaffolding
            | Picture::Roadworks
            | Picture::Stall => Box::new(SidewalkFillingLook),
            Picture::BurstMain | Picture::WorksFence | Picture::CollapsedFrontage => {
                Box::new(StreetLoopLook)
            }
            Picture::Roadblock | Picture::ClosingRoadblock => {
                let force = if words.get("force") == Some(&"1") {
                    Force::Army
                } else {
                    Force::Police
                };
                let man = if words.get("guards_walk") == Some(&"1") {
                    ModelledFigure::Guard
                } else {
                    ModelledFigure::Policeman
                };
                Box::new(RoadblockLook::new(
                    force,
                    man,
                    |_| PIECES.with_borrow(Clone::clone),
                    |_, _| POSES[POSE.get()],
                ))
            }
            Picture::BurningBuilding => Box::new(FireLook),
            Picture::CheckpointHut => Box::new(CheckpointLook),
            Picture::CheckpointGate => Box::new(BoomLook),
            _ => Box::new(VehicleLook),
        }
    }

    fn seen(&self, words: &BTreeMap<&str, &str>) -> EventSeen {
        let mut row = self.row(words["row"], words.get("stairs") == Some(&"1"));
        // The row as the streets hunt with it, where alone a roadblock's man comes after her.
        if words.get("hunting") == Some(&"1") {
            row = self.rows.heated(&row, HEAT_HUNTS_LEVEL);
        }
        let mut seen = EventSeen::of(&EventNow::standing(&row, Vec2::ZERO));
        let is = |name: &str| words.get(name) == Some(&"1");
        let number = |name: &str| words.get(name).map_or(0.0, |word| double(word));
        seen.facing = place(words["facing"]);
        seen.axis = place(words["axis"]);
        seen.way = words["way"].parse().expect("a way");
        seen.phase = if is("barrier_alone") {
            EventPhase::BarrierAlone
        } else if is("leaves") {
            EventPhase::Leaving
        } else {
            EventPhase::Running
        };
        seen.is = EventIs::default();
        seen.is_telegraphing = is("tele");
        seen.is_standing_for_its_notice = is("notice");
        seen.has_a_way = is("has_way");
        seen.covered_last_step = number("covered");
        seen.is_walking = seen.covered_last_step > 0.0;
        seen.travelled = number("travelled");
        seen.age = number("age");
        seen.clock = number("clock");
        seen.intensity = number("intensity");
        seen.is_on_a_call = is("on_a_call");
        seen.variant = words["variant"].parse().expect("a variant");
        let caret: u8 = words["caret"].parse().expect("a caret");
        seen.caret = (caret > 0).then_some(Caret {
            is_lethal: caret == 2,
            is_hollow: seen.is_telegraphing,
            strength: seen.intensity,
        });
        seen.stance = Some(Rc::new(BodyStance::by_the_lattice(
            &row,
            place(words["at"]),
            seen.facing,
        )));
        seen.has_power = words.get("power").is_none_or(|word| *word == "1");
        seen.doorway = words.get("doorway").map_or(base::Cell::ZERO, |w| cell(w));
        seen.is_its_door_open = is("door_open");
        let guard = |is_raised, moved_at, inside, warning, feet| GuardNow {
            is_a_boom: row.is_a_boom(),
            is_raised,
            moved_at,
            detains_her: row.detains_her(),
            detains_again: row.detains_again(),
            inspects_her: row.detains_again(),
            is_chatting: inside,
            has_chatted: false,
            is_warning: warning,
            is_gone: false,
            detain_distance: row.detain_distance(),
            detains_for: row.detains_for(),
            feet,
        };
        if words.contains_key("feet") {
            let feet = place(words["feet"]);
            seen.guard = Some(guard(false, 0.0, is("inside"), is("warning"), feet));
        }
        if words.contains_key("moved_at") {
            let raised = is("raised");
            seen.guard = Some(guard(raised, number("moved_at"), false, false, Vec2::ZERO));
        }
        if let Some(word) = words.get("posted") {
            seen.posts = Some(PostsSeen {
                chaser_side: words["chaser"].parse().expect("a side"),
                posted: word.split(',').filter_map(|w| w.parse().ok()).collect(),
                far_guard: words.get("far").map(|word| {
                    let part: Vec<&str> = word.split(';').collect();
                    FarGuardSeen {
                        place: place(part[0]),
                        place_before: place(part[0]),
                        heading: place(part[1]),
                        travelled: double(part[2]),
                        way: part[3].parse().expect("a way"),
                    }
                }),
            });
        }
        seen.stands = words
            .get("stands")
            .map_or_else(Vec::new, |word| listed(word).map(stands).collect());
        seen.front = front(words).map(Rc::new);
        seen.carried.idle_offset = number("idle");
        seen.carried.gait_phase = number("gait");
        let mut carried = seen.carried.clone();
        carried.go_on(&seen, false);
        seen.carried = carried;
        seen
    }
}

fn list() -> DrawList {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-6000.0, -6000.0, 12000.0, 12000.0),
        light: Color::WHITE,
        ..PictureNow::default()
    });
    list
}

#[test]
fn the_old_games_looks_of_vehicles_and_barriers_draw_the_same_lists() {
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
        PIECES.set(
            words
                .get("pieces")
                .map_or_else(Vec::new, |word| listed(word).map(piece).collect()),
        );
        POSE.set(words.get("pose").map_or(0, |w| w.parse().expect("a pose")));
        let mut drawn = list();
        old.look(&words, &seen.row)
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
                "{} way {} variant {} ({} lines against {}), line {first}:\n  old {:?}\n  new {:?}",
                words["state"],
                words["way"],
                words["variant"],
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
        "{wrong} of {cases} differ\n{}\nasked for and not named by the old game: {:?}",
        report.join("\n"),
        old.pictures.missed.borrow()
    );
}

fn piece(word: &str) -> PieceLaid {
    let part: Vec<&str> = word.split(':').collect();
    let kinds = [
        Piece::Sidewalk,
        Piece::SidewalkBeyond,
        Piece::Road,
        Piece::Alley,
        Piece::RoadOpen,
    ];
    PieceLaid {
        piece: kinds[part[0].parse::<usize>().expect("a piece")],
        along: double(part[1]),
        length: double(part[2]),
    }
}
