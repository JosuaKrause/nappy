//! What the old game wrote down of her walks, read back. `recordings/her/ask.sh` writes it.

use base::{Rect, Vec2};
use ports::{GroundForTheBaby, HerKeys, HerOrder, Solid, SolidOf, SolidShape};
use std::path::PathBuf;

#[derive(Clone)]
pub struct Walk {
    pub name: String,
    pub from: Vec2,
    pub solid: Vec<Solid>,
    pub steps: Vec<Step>,
}

/// What was held in a step and done to her before it, and what stood after it.
#[derive(Clone)]
pub struct Step {
    pub orders: Vec<HerOrder>,
    pub keys: HerKeys,
    pub place: Vec2,
    pub velocity: Vec2,
    pub facing: Vec2,
    pub camera: Vec2,
    pub margin: f64,
    /// Only of a walk through a city.
    pub meters: Option<Meters>,
}

#[derive(Clone)]
pub struct Meters {
    pub excitement: f64,
    pub sleepiness: f64,
    pub ground: GroundForTheBaby,
    pub stride: f64,
}

/// Every walk of the small set, or of the folder `OLD_GAME_ANSWERS` names.
pub fn walks() -> Vec<Walk> {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/her_walks/answers"),
        PathBuf::from,
    );
    let listed = std::fs::read_dir(&folder).unwrap_or_else(|why| panic!("{folder:?}: {why}"));
    let mut files: Vec<PathBuf> = listed.map(|file| file.expect("a file").path()).collect();
    files.sort();
    files.iter().flat_map(walks_of).collect()
}

fn walks_of(file: &PathBuf) -> Vec<Walk> {
    let text = std::fs::read_to_string(file).unwrap_or_else(|why| panic!("{file:?}: {why}"));
    let mut walks: Vec<Walk> = Vec::new();
    let mut orders = Vec::new();
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "walk" {
            walks.push(Walk {
                name: words[1].to_owned(),
                from: place(words[2]),
                solid: Vec::new(),
                steps: Vec::new(),
            });
            continue;
        }
        let walk = walks.last_mut().expect("a walk");
        match words[0] {
            "solid" => walk.solid.push(solid(&words)),
            "order" => orders.push(order(&words)),
            "step" => walk.steps.push(step(&words, std::mem::take(&mut orders))),
            other => panic!("a line of another kind: {other}"),
        }
    }
    walks
}

fn bytes<const N: usize>(hex: &str) -> [u8; N] {
    std::array::from_fn(|at| u8::from_str_radix(&hex[at * 2..at * 2 + 2], 16).expect("hex"))
}
fn number(hex: &str) -> f64 {
    f64::from_le_bytes(bytes(hex))
}
fn place(hex: &str) -> Vec2 {
    Vec2 {
        x: f32::from_le_bytes(bytes(&hex[..8])),
        y: f32::from_le_bytes(bytes(&hex[8..])),
    }
}

fn solid(words: &[&str]) -> Solid {
    let (axis, shape) = match words[1] {
        "box" => (place(words[3]), SolidShape::Rectangle(place(words[4]))),
        "disc" => (Vec2::new(1.0, 0.0), SolidShape::Disc(number(words[3]))),
        "pole" => (
            place(words[3]),
            SolidShape::Capsule(number(words[4]), number(words[5])),
        ),
        "outline" => (
            place(words[3]),
            SolidShape::Outline(words[4..].iter().map(|at| place(at)).collect()),
        ),
        other => panic!("a shape of another kind: {other}"),
    };
    Solid {
        at: place(words[2]),
        axis,
        shape,
        of: SolidOf::City,
    }
}

fn order(words: &[&str]) -> HerOrder {
    match words[1] {
        "shove" => HerOrder::Shove(place(words[2])),
        "detain" => HerOrder::Detain(number(words[2])),
        "lead" => HerOrder::Lead(place(words[2]), number(words[3])),
        "release" => HerOrder::Release,
        "teleport" => HerOrder::TeleportTo(place(words[2])),
        "reset" => HerOrder::ResetAt(place(words[2]), place(words[3])),
        "behind" => HerOrder::ComeFromBehind {
            doorway: Rect::at(place(words[2]), place(words[3])),
            inside: place(words[4]),
        },
        "hide" => HerOrder::HideForInspection,
        "show" => HerOrder::ShowAfterInspection,
        other => panic!("an order of another kind: {other}"),
    }
}

fn step(words: &[&str], orders: Vec<HerOrder>) -> Step {
    Step {
        orders,
        keys: HerKeys {
            way: place(words[1]),
            runs: words[2] == "1",
        },
        place: place(words[3]),
        velocity: place(words[4]),
        facing: place(words[5]),
        camera: place(words[6]),
        margin: number(words[7]),
        meters: (words.len() > 8).then(|| Meters {
            excitement: number(words[8]),
            sleepiness: number(words[9]),
            ground: GroundForTheBaby {
                quiets: number(words[10]),
                lulls: number(words[11]),
                is_an_alley: words[13] == "1",
            },
            stride: number(words[12]),
        }),
    }
}
