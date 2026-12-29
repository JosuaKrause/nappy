//! What the comparisons with the old game share: the numbers as the old game writes them, and the lines of a list in the
//! order they are seen in.

use base::{Color, Rect, Vec2};
use paint::{Drawn, Layer, Pictures, Shape, Shine};
use std::collections::BTreeMap;

pub fn bytes<const N: usize>(word: &str) -> [u8; N] {
    let mut all = [0; N];
    for (at, byte) in all.iter_mut().enumerate() {
        *byte = u8::from_str_radix(&word[at * 2..at * 2 + 2], 16).expect("hex");
    }
    all
}

pub fn double(word: &str) -> f64 {
    f64::from_le_bytes(bytes(word))
}

pub fn single(word: &str) -> f32 {
    f32::from_le_bytes(bytes(word))
}

pub fn place(word: &str) -> Vec2 {
    let (x, y) = word.split_once(',').expect("a place");
    Vec2::new(f64::from(single(x)), f64::from(single(y)))
}

pub fn color(word: &str) -> Color {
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
pub fn fields(line: &str) -> BTreeMap<&str, &str> {
    line.split(' ')
        .filter_map(|word| word.split_once('='))
        .collect()
}

/// One thing laid, in the old game or the new. `layer` is `S` for a shadow, `G` on the road, `E` among the things of
/// the street, `O` there in its own color, `N` there with colors by number and `W` over them while a man warns.
#[derive(Clone, Debug)]
pub struct Laid {
    pub layer: char,
    pub feet: f32,
    pub what: String,
    pub numbers: Vec<f32>,
}

pub fn rgba(color: Color) -> [f32; 4] {
    [color.r, color.g, color.b, color.a]
}

pub fn boxed(on: Rect) -> [f32; 4] {
    [on.position.x, on.position.y, on.size.x, on.size.y]
}

pub fn flat(points: &[Vec2]) -> impl Iterator<Item = f32> {
    points.iter().flat_map(|point| [point.x, point.y])
}

/// The old game's line: `d <layer> <feet> <kind> ...`.
pub fn old_laid(line: &str) -> Laid {
    let mut words = line.split(' ').skip(1);
    let mut next = || words.next().expect("a word");
    let layer = next().chars().next().expect("a layer");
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
        "faded" => {
            what = format!("faded {}", next());
            numbers.extend((0..4).map(|_| single(next())));
            let corners = words.map(|word| {
                let (at, share) = word.split_once(':').expect("a corner and its share");
                let at = place(at);
                [at.x, at.y, single(share)]
            });
            numbers.extend(begun(corners.collect()));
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
        layer,
        feet,
        what,
        numbers,
    }
}

pub fn new_laid(drawn: &Drawn, pictures: &dyn Pictures) -> Laid {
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
        Shape::Faded {
            picture,
            whole,
            corners,
        } => {
            numbers.extend(boxed(*whole));
            let corners = corners.iter().map(|&(at, share)| [at.x, at.y, share]);
            numbers.extend(begun(corners.collect()));
            format!("faded {}", pictures.name(*picture))
        }
        other => panic!("no look here lays {other:?}"),
    };
    let layer = match (drawn.layer, drawn.shine) {
        (Layer::Shadows, _) => 'S',
        (Layer::Ground, _) => 'G',
        (Layer::Entities, Shine::InItsOwnColor) => 'O',
        (Layer::Entities, Shine::ByNumber(_)) => 'N',
        (Layer::Entities, Shine::Plain) => 'E',
        (Layer::Warning, Shine::Plain) => 'W',
        other => panic!("a layer no case reaches: {other:?}"),
    };
    Laid {
        layer,
        feet: drawn.feet as f32,
        what,
        numbers,
    }
}

/// The corners of an outline in their order: where it begins says which triangles it is cut into, which shows only
/// where the corners differ in their share; where they all have the same, it begins at the lowest of the westmost.
fn begun(mut corners: Vec<[f32; 3]>) -> Vec<f32> {
    if corners
        .iter()
        .all(|c| (c[2] - corners[0][2]).abs() < TOLERANCE)
    {
        let least = (0..corners.len()).min_by(|&a, &b| {
            let key = |at: usize| (corners[at][0].round() as i64, corners[at][1].round() as i64);
            key(a).cmp(&key(b))
        });
        corners.rotate_left(least.unwrap_or(0));
    }
    corners.concat()
}

/// In the order they are seen in: the shadows, whose order shows nowhere since all are one color, by what they are; then
/// what lies on the road; then everything that stands, by its feet and then as laid.
pub fn in_order(mut laid: Vec<Laid>) -> Vec<Laid> {
    let rank = |layer: char| match layer {
        'S' => 0,
        'G' => 1,
        'W' => 3,
        _ => 2,
    };
    laid.sort_by(|a, b| {
        rank(a.layer).cmp(&rank(b.layer)).then_with(|| {
            if a.layer == 'S' {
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
pub const TOLERANCE: f32 = 0.001;

/// A number of a drawn place: a corner, a size, a point or the feet. `OLD_GAME_BITS` holds these to the bit too.
pub fn near(a: f32, b: f32) -> bool {
    if std::env::var_os("OLD_GAME_BITS").is_some() {
        exact(a, b)
    } else {
        (a - b).abs() <= TOLERANCE
    }
}

/// Every other number: a tint, a turn, a width, a share of the smoke's strength.
pub fn exact(a: f32, b: f32) -> bool {
    a.to_bits() == b.to_bits() || a == b
}

/// Which of a line's numbers are places: all but the turn and the tint of a picture, the tint of a part and of an
/// outline, and the width and tint of a line. The strength at a corner of a faded picture is worked out from the
/// corner's place, so it is held as one.
pub fn is_a_place(what: &str, at: usize) -> bool {
    match what.split(' ').next() {
        Some("picture") => at < 4,
        Some("part") => at < 8,
        Some("faded") => true,
        Some("outline") => at >= 4,
        _ => at >= 5,
    }
}

/// The old game's circle is the new one's outline of many corners: its middle and radius.
pub fn is_the_circle(old: &Laid, new: &Laid) -> bool {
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

pub fn matches(old: &Laid, new: &Laid) -> bool {
    old.layer == new.layer
        && (matches!(old.layer, 'S' | 'G') || near(old.feet, new.feet))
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
