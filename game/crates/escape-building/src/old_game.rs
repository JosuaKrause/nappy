//! The building held to the old game's, line by line: `tests/old_game/answers/building.txt`, which
//! `game/recordings/escape-building/ask.sh` asks for. The whole crate in one place, since the file asks the plan, the
//! ground, the walks, the plans of events and the pictures of the one building.

use crate::building::Building;
use crate::doors::Doors;
use crate::inside;
use crate::layout::Part;
use crate::rooms::Rooms;
use base::hash::hash_text;
use base::{
    Cell, CellRect, CitySizes, GroundRule, OrderedMap, OrderedSet, Rect, StreetLattice, Vec2,
    palette, tuning,
};
use facts::{Mover, WorldMap};
use paint::{DrawList, FakePictures, Layer, PictureId, Pictures as _, Shape, Shine};
use ports::{SolidShape, SolidThings as _, Told};
use rows::EventCatalogue;
use std::rc::Rc;

fn answers(file: &str) -> Vec<String> {
    let path = format!(
        "{}/tests/old_game/answers/{file}",
        env!("CARGO_MANIFEST_DIR")
    );
    let text = std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{path}: {why}"));
    text.lines().map(str::to_string).collect()
}

/// The old lines that begin with one of `kinds` are ours, in their order.
fn hold(kinds: &[&str], ours: &[String]) {
    let old: Vec<String> = answers("building.txt")
        .into_iter()
        .filter(|line| kinds.contains(&line.split(' ').next().unwrap_or_default()))
        .collect();
    assert!(!old.is_empty(), "nothing was asked of {kinds:?}");
    for (ours, old) in ours.iter().zip(&old) {
        assert_eq!(ours, old);
    }
    assert_eq!(ours.len(), old.len(), "{kinds:?}");
}

fn building() -> Building {
    Building::new(GroundRule::shipped())
}

fn c(at: Cell) -> String {
    format!("{},{}", at.x, at.y)
}
fn r(at: CellRect) -> String {
    format!("{},{}", c(at.position), c(at.size))
}
fn hex(bytes: impl IntoIterator<Item = u8>) -> String {
    bytes
        .into_iter()
        .map(|byte| format!("{byte:02x}"))
        .collect()
}
fn v(at: Vec2) -> String {
    hex([at.x, at.y].into_iter().flat_map(f32::to_le_bytes))
}
fn vs(line: &[Vec2]) -> String {
    format!("({})", line.iter().map(|at| v(*at)).collect::<String>())
}
fn q(at: Rect) -> String {
    v(at.position) + &v(at.size)
}
fn n(value: f64) -> String {
    hex(value.to_le_bytes())
}
fn tiles(walk: &[Cell]) -> String {
    walk.iter().map(|at| c(*at)).collect::<Vec<_>>().join(";")
}

#[test]
fn the_plan_is_the_old_games() {
    let here = building();
    let plan = &here.plan;
    let mut ours = Vec::new();
    for (tile, kind) in plan.floor.iter() {
        let walks = i32::from(here.is_walkable(*tile));
        ours.push(format!("floor {} {} {walks}", c(*tile), *kind as i32));
    }
    hold(&["floor"], &ours);
    // In any order: the old plan stands the wall first and puts what hangs on it in its place.
    let ours = plan
        .walls
        .iter()
        .map(|(tile, kind)| format!("wall {} {}", c(*tile), *kind as i32));
    hold(&["wall"], &ours.collect::<Vec<_>>());
    let ours = plan.doors.iter().map(|door| {
        let out = v(here.comes_out_at(door));
        format!("door {} {} {} {out}", door.id, c(door.tile), door.leads_to)
    });
    hold(&["door"], &ours.collect::<Vec<_>>());
    let words = Part::ALL.map(Part::name).into_iter();
    let ours = words
        .chain(["stairwell_right:landing_first", "nowhere"])
        .map(|word| {
            let tile = plan.place(word).unwrap_or(plan.start);
            format!("part {word} {}", v(here.tile_to_world(tile)))
        });
    hold(&["part"], &ours.collect::<Vec<_>>());
    let ours = format!(
        "start {} exit {} size {} rubble {} entrance {}",
        v(here.start()),
        c(plan.exit),
        c(here.size_in_tiles()),
        r(plan.rubble),
        c(plan.entrance)
    );
    hold(&["start"], &[ours]);
}

#[test]
fn its_walls_and_what_stops_a_line_are_the_old_games() {
    let here = building();
    let everywhere = here.camera_bounds();
    let mut walls = Vec::new();
    here.solid_within(everywhere, &mut walls);
    let steps = walls.pop().expect("the burning steps come last");
    // The edge that leads her past the fire, which the old game has not: there the lower lines on the stairs end at it.
    let before = walls.pop().expect("the ground before the fire");
    let ground = inside::before_the_fire(&here).expect("the fire has a tile");
    assert_eq!(before.at, ground.center());
    let ours: Vec<String> = walls
        .iter()
        .map(|wall| {
            let tile = c(here.world_to_tile(wall.at));
            match &wall.shape {
                SolidShape::Outline(points) => format!("cut {tile} {}", vs(points)),
                SolidShape::Rectangle(half) => {
                    assert_eq!(*half, Vec2::new(16.0, 16.0));
                    format!("whole {tile}")
                }
                other => panic!("{other:?}"),
            }
        })
        .collect();
    hold(&["cut", "whole"], &ours);
    let burning = inside::burning_steps(&here).expect("the fire has a tile");
    assert_eq!(steps.at, burning.center());
    assert_eq!(steps.shape, SolidShape::Rectangle(burning.size * 0.5));
    hold(&["burning"], &[format!("burning {}", q(burning))]);
    let mut at = Vec::new();
    let mut round = Vec::new();
    for tile in here.plan.floor.keys() {
        let part = Part::at(*tile).map_or("", Part::name);
        at.push(format!(
            "at {} {part} {}",
            c(*tile),
            r(here.alley_at(*tile))
        ));
        let middle = here.tile_to_world(*tile);
        let (mut slopes, mut lines) = (String::new(), String::new());
        for step in 0..16 {
            let there = middle
                + Vec2::new(
                    f64::from((step % 4) * 11 - 17),
                    f64::from((step / 4) * 11 - 16),
                );
            let far = there + (there - middle) * 2.0;
            slopes += &(here.slope_dir_at(there) + 1).to_string();
            let is_clear = here.step_is_clear(middle, there, Mover::lattice());
            let has_a_wall = here.wall_between(
                middle,
                far,
                tuning::WALL_SHIELD_DEPTH,
                tuning::THIN_WALL_SHIELD_DEPTH,
            );
            lines += &format!("{}{}", i32::from(is_clear), i32::from(has_a_wall));
        }
        round.push(format!("round {} {slopes} {lines}", c(*tile)));
    }
    hold(&["at"], &at);
    hold(&["round"], &round);
}

#[test]
fn its_walks_are_the_old_games() {
    let here = building();
    hold(
        &["basement"],
        &[format!("basement {}", tiles(&here.basement_walk()))],
    );
    hold(
        &["down"],
        &[format!("down {}", vs(&here.run_down_the_right_stairs()))],
    );
    let fire = here
        .plan
        .place("stairwell_left:landing_first")
        .expect("a landing")
        + Cell::DOWN;
    let mut ours = Vec::new();
    for tile in here.plan.floor.keys() {
        if !here.is_walkable(*tile) || (tile.x + tile.y) % 3 != 0 {
            continue;
        }
        for keeps_off_the_fire in [false, true] {
            let mut off = OrderedSet::new();
            if keeps_off_the_fire {
                off.insert(fire);
            }
            let legs = here.way_out(*tile, &off);
            let said: String = legs.iter().map(|leg| tiles(leg) + "/").collect();
            let said = if said.len() < 400 || *tile == here.plan.start {
                said
            } else {
                hash_text(&said).to_string()
            };
            ours.push(format!(
                "out {} {} {said}",
                c(*tile),
                i32::from(keeps_off_the_fire)
            ));
        }
    }
    hold(&["out"], &ours);
}

#[test]
fn who_is_inside_stands_and_comes_as_in_the_old_game() {
    let here = building();
    let door = here.plan.door("hallway_first:right").expect("a door").tile;
    let door = here.tile_to_world(door);
    let lattice = Rc::new(StreetLattice::new(
        &CitySizes::read(&OrderedMap::new()),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let begun_at = |word| here.start_in(word).expect("a part of the building");
    let ours: Vec<String> = inside::plans(&rows, &here)
        .iter()
        .map(|plan| {
            [
                "plan".to_string(),
                plan.row_id(),
                v(plan.placed_at()),
                vs(plan.walks()),
                n(plan.comes_again_every()),
                n(plan.first_comes_in()),
                plan.comes_where_she_stands().to_string(),
                n(plan.arrives_aged()),
                n(plan.comes_after_it()),
                plan.is_stepped_onto(Vec2::ZERO, door).to_string(),
                plan.stays_off(begun_at("stairwell:right")).to_string(),
                plan.stays_off(begun_at("lobby")).to_string(),
            ]
            .join(" ")
        })
        .collect();
    hold(&["plan"], &ours);
}

fn pictures() -> FakePictures {
    let line = |line: String| {
        let words: Vec<String> = line.split(' ').map(str::to_string).collect();
        let (wide, high) = words[2].split_once(',').expect("a size");
        let part = |word: &str| word.parse::<f64>().expect("a number");
        (words[1].clone(), Vec2::new(part(wide), part(high)))
    };
    let old = answers("building.txt")
        .into_iter()
        .filter(|line| line.starts_with("picture "));
    FakePictures(old.map(line).collect())
}

#[test]
fn every_picture_is_laid_where_the_old_game_lays_it() {
    let here = building();
    let pictures = pictures();
    let name = |id: PictureId| pictures.0[id.0 as usize].0.clone();
    let mut list = DrawList::default();
    Rooms::new(&here, &pictures).draw(false, &mut list);
    let mut ours = Vec::new();
    let mut ground = Vec::new();
    for drawn in list.drawn() {
        let Shape::Picture { picture, on, .. } = &drawn.what else {
            panic!("{drawn:?}");
        };
        let layer = match drawn.layer {
            Layer::Ground => {
                let tile = here.world_to_tile(on.center());
                assert_eq!(on.size, Vec2::new(32.0, 32.0));
                ground.push(format!(
                    "ground {} {}",
                    c(tile),
                    here.plan.kind_at(tile) as i32
                ));
                continue;
            }
            Layer::Buildings => "BUILDINGS",
            Layer::Doors => "DOORS",
            Layer::Entities => "ENTITIES",
            Layer::Overhead => "OVERHEAD",
            other => panic!("{other:?}"),
        };
        let scale = on.size.x() / pictures.region(*picture).size.x();
        ours.push(format!(
            "drawn {layer} {} {} {} {} {}",
            name(*picture),
            v(on.position),
            n(drawn.feet),
            n(scale),
            i32::from(drawn.shine == Shine::Light)
        ));
    }
    // The old scene is read layer by layer; within one the order is the one it is drawn in.
    ours.sort_by_key(|line| {
        ["BUILDINGS", "DOORS", "ENTITIES", "OVERHEAD"]
            .iter()
            .position(|layer| line.contains(&format!(" {layer} ")))
    });
    hold(&["drawn"], &ours);
    ground.sort();
    let mut old: Vec<String> = answers("building.txt")
        .into_iter()
        .filter(|line| line.starts_with("ground "))
        .collect();
    old.sort();
    assert_eq!(ground, old);
}

/// Within a hundredth of what an eye can tell: the last bits of a sine are the machine's.
#[test]
fn the_fires_light_on_her_is_the_old_games() {
    let mut rooms = Rooms::new(&building(), &pictures());
    let mut asked = 0;
    for line in answers("building.txt")
        .iter()
        .filter(|line| line.starts_with("light "))
    {
        rooms.picture(0.137);
        let words: Vec<&str> = line.split(' ').collect();
        let bytes: Vec<u8> = (0..8)
            .map(|at| u8::from_str_radix(&words[1][at * 2..at * 2 + 2], 16).expect("hex"))
            .collect();
        let part =
            |from: usize| f32::from_le_bytes(bytes[from..from + 4].try_into().expect("four"));
        let at = Vec2 {
            x: part(0),
            y: part(4),
        };
        let light = rooms.firelight_on(at, palette::ESCAPE_EMERGENCY_RED);
        for (ours, old) in [light.r, light.g, light.b].iter().zip(&words[2..]) {
            let old = (0..8)
                .map(|at| u8::from_str_radix(&old[at * 2..at * 2 + 2], 16).expect("hex"))
                .collect::<Vec<u8>>();
            let old = f64::from_le_bytes(old.try_into().expect("eight"));
            assert!((f64::from(*ours) - old).abs() < 1.0e-5, "{line}: {ours}");
        }
        asked += 1;
    }
    assert_eq!(asked, 40);
}

/// Every picture of the recorded walk over the doors, with her put where the old game had her: how black the screen is, to
/// the bit, which part is lit and what is said.
#[test]
fn the_doors_and_their_black_are_the_old_games_picture_by_picture() {
    let building = building();
    let mut doors = Doors::new(&building);
    let old = answers("doors.txt");
    assert!(!old.is_empty(), "nothing was asked of the doors");
    for (number, line) in old.iter().enumerate() {
        let words: Vec<&str> = line.split(' ').collect();
        let mut told = Vec::new();
        match words[0] {
            "picture" => {
                let her = Vec2 {
                    x: f32::from_bits(bits(words[3], 0, 4) as u32),
                    y: f32::from_bits(bits(words[3], 4, 4) as u32),
                };
                let is_chased = words[2] == "1";
                doors.picture(&building, her, is_chased, seconds(words[1]), &mut told);
            }
            "outside" => doors.picture_outside(seconds(words[1])),
            "clear" => doors.clear(),
            other => panic!("line {number}: {other}"),
        }
        let asked = match words[0] {
            "picture" => 4,
            "outside" => 2,
            _ => 1,
        };
        let said: Vec<String> = told
            .iter()
            .map(|told| match told {
                Told::CameThroughADoor { at, look, black } => {
                    format!("door:{}:{}:{}", v(*at), v(*look), n(*black))
                }
                Told::ReachedTheExit => "exit".to_string(),
                other => panic!("line {number}: a door says {other:?}"),
            })
            .collect();
        let or_none = |words: String| {
            if words.is_empty() {
                "-".to_string()
            } else {
                words
            }
        };
        let ours = format!(
            "{} {} {}",
            hex((doors.black() as f32).to_le_bytes()),
            or_none(doors.lit_for().map_or("", Part::name).to_string()),
            or_none(said.join(",")),
        );
        assert_eq!(ours, words[asked..].join(" "), "line {number}: {line}");
    }
}

/// The number whose bytes, least first, stand in `hex` from byte `from` for `count` bytes.
fn bits(hex: &str, from: usize, count: usize) -> u64 {
    (from..from + count).rev().fold(0, |sum, byte| {
        let digits = &hex[byte * 2..byte * 2 + 2];
        sum << 8 | u64::from(u8::from_str_radix(digits, 16).expect("two hex digits"))
    })
}

fn seconds(hex: &str) -> f64 {
    f64::from_bits(bits(hex, 0, 8))
}
