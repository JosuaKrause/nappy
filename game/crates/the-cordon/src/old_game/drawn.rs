//! What the look draws after a step, written in the recorder's lines: every picture with where it lies and by which feet
//! it is sorted, and who walks out as the two looks handed in are told of them.

use super::fakes::{Words, f, v};
use crate::look::{CordonHands, CordonLook};
use base::{Color, Json, Rect, Vec2};
use paint::{DrawList, Drawn, FakePictures, Layer, Look, PictureNow, Pictures, Shape};
use ports::{CordonSeen, CrowdSeen, ParkPersonSeen};
use std::collections::BTreeMap;

fn single(x: f32) -> String {
    format!("{:08x}", x.to_bits())
}

fn color(coat: Color) -> String {
    [coat.r, coat.g, coat.b, coat.a].map(single).join(" ")
}

fn rect(on: Rect) -> String {
    format!("{} {}", v(on.position), v(on.size))
}

/// A line written as a text on the list, so that it is read back with what the cordon's own look draws.
fn line(list: &mut DrawList, words: String) {
    let what = Shape::Text {
        words,
        at: Vec2::ZERO,
        size: 0.0,
        outline: None,
    };
    list.add(Drawn::new(Layer::Entities, 0.0, what));
}

struct GrownUps;

impl Look<CrowdSeen> for GrownUps {
    fn draw(&self, seen: &CrowdSeen, _: f64, _: &dyn Pictures, list: &mut DrawList) {
        line(
            list,
            format!(
                "da {} {} {} {} {} {}",
                v(seen.place),
                seen.way,
                f(seen.travelled),
                color(seen.coat),
                seen.dress,
                u8::from(seen.is_standing)
            ),
        );
    }
}

struct Children;

impl Look<ParkPersonSeen> for Children {
    fn draw(&self, seen: &ParkPersonSeen, _: f64, _: &dyn Pictures, list: &mut DrawList) {
        line(
            list,
            format!(
                "dc {} {} {} {} {} {}",
                v(seen.place),
                base::eight_direction::nearest(seen.facing),
                f(seen.clock),
                color(seen.coat),
                seen.figure,
                u8::from(seen.doing == "walks")
            ),
        );
    }
}

/// The hands of the officers, as the game's own table has them.
fn hands() -> CordonHands {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../../assets/cordon_hands.json"
    );
    let text = std::fs::read_to_string(file).expect("the table of hands");
    let json = Json::parse(&text).expect("JSON");
    CordonHands::read(&json).expect("the officers' hands")
}

/// The look beside a case's pictures, and what the old game drew as of the last step.
pub struct Drawing {
    pictures: FakePictures,
    look: CordonLook,
    old: BTreeMap<String, i64>,
}

impl Drawing {
    /// With the pictures the case names (`I <name> <wide> <high>`), in their order.
    pub fn of(steps: &[Vec<String>]) -> Self {
        let named = steps.iter().flatten().filter_map(|line| {
            let mut words = Words::of(line);
            (words.next() == "I").then(|| {
                let name = words.next().to_string();
                let (wide, high) = (words.whole() as f64, words.whole() as f64);
                (name, Vec2::new(wide, high))
            })
        });
        let pictures = FakePictures(named.collect());
        let look = CordonLook::new(
            Box::new(hands()),
            Box::new(GrownUps),
            Box::new(Children),
            &pictures,
        );
        Self {
            pictures,
            look,
            old: BTreeMap::new(),
        }
    }

    /// A line of the recording that says what has come to be drawn, or is drawn no longer.
    pub fn take(&mut self, line: &str) {
        let (sign, drawn) = line.split_at(2);
        let count = self.old.entry(drawn.to_string()).or_insert(0);
        *count += if sign == "+ " { 1 } else { -1 };
        if *count == 0 {
            self.old.remove(drawn);
        }
    }

    /// Draws what is seen and holds it to what the old game draws now.
    pub fn holds(&self, seen: &CordonSeen, at: &str) {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view: Rect::new(-1.0e6, -1.0e6, 2.0e6, 2.0e6),
            ..PictureNow::default()
        });
        self.look.draw(seen, 1.0, &self.pictures, &mut list);
        let mut new: BTreeMap<String, i64> = BTreeMap::new();
        for drawn in list.drawn() {
            *new.entry(self.written(drawn)).or_insert(0) += 1;
        }
        let only = |one: &BTreeMap<String, i64>, other: &BTreeMap<String, i64>| -> Vec<String> {
            one.iter()
                .filter(|(line, count)| other.get(*line) != Some(count))
                .map(|(line, count)| format!("{count} x {}", self.named(line)))
                .take(6)
                .collect()
        };
        assert!(
            new == self.old,
            "{at}: drawn otherwise\n old: {:#?}\n new: {:#?}",
            only(&self.old, &new),
            only(&new, &self.old)
        );
    }

    /// The line with its pictures' names, for a failure that can be read.
    fn named(&self, line: &str) -> String {
        let mut words = line.split(' ');
        let kind = words.next().unwrap_or_default();
        let number = match kind {
            "p" => words.nth(1),
            "q" => words.next(),
            _ => None,
        };
        let name = number
            .and_then(|n| n.parse::<u32>().ok())
            .map(|n| self.pictures.name(paint::PictureId(n)).to_string());
        name.map_or_else(|| line.to_string(), |name| format!("{line} ({name})"))
    }

    fn written(&self, drawn: &Drawn) -> String {
        let layer = match drawn.layer {
            Layer::Shadows => "s",
            Layer::Entities => "e",
            other => panic!("the cordon draws nothing on {other:?}"),
        };
        match &drawn.what {
            Shape::Picture { picture, on, turn } => format!(
                "p {layer} {} {} {} {}",
                picture.0,
                rect(*on),
                u8::from(turn.is_mirrored),
                f(drawn.feet)
            ),
            Shape::Slanted {
                picture,
                part,
                at,
                right,
                down,
            } => format!(
                "q {} {} {} {} {} {}",
                picture.0,
                rect(*part),
                v(*at),
                v(*right),
                v(*down),
                f(drawn.feet)
            ),
            Shape::Text { words, .. } => words.clone(),
            other => panic!("the cordon draws no {other:?}"),
        }
    }
}
