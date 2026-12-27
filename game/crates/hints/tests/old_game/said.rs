//! A recorded walk played again: the new watch is lent what the old one was, and says each step what it says.

use crate::{
    ground,
    live::{self, Recorded, Replayed},
};
use base::{Cell, Color, Rect, RunTrace, Vec2};
use facts::{BodyStance, CityMap, EventId, Today, ways::tutorial_route::TutorialRoute};
use hints::{Around, HintWatch, Says};
use paint::FakePictures;
use ports::{Alert, EventNow, EventPhase, EventSeen, HerNow, SeenGround, Told};
use rows::{EventCatalogue, PictureSizes, barrier_kit, picture_sizes::PictureSize};
use std::{collections::BTreeMap, path::Path, rc::Rc};

fn bits(text: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(text, 16).expect("a number's bits"))
}

fn num(value: f64) -> String {
    format!("{:016x}", value.to_bits())
}

/// The numbers of a field that holds several, in order.
struct Numbers<'a>(std::str::SplitWhitespace<'a>);

impl<'a> Numbers<'a> {
    fn of(field: &'a str) -> Self {
        Self(field.split_whitespace())
    }
    fn next(&mut self) -> f64 {
        bits(self.0.next().expect("one more number"))
    }
    fn flag(&mut self) -> bool {
        self.0.next() == Some("1")
    }
    fn place(&mut self) -> Vec2 {
        let x = self.next() as f32;
        let y = self.next() as f32;
        Vec2 { x, y }
    }
    fn rect(&mut self) -> Rect {
        let position = self.place();
        Rect::at(position, self.place())
    }
}

fn place(field: &str) -> Vec2 {
    Numbers::of(field).place()
}

fn said_place(at: Vec2) -> String {
    format!("{} {}", num(at.x()), num(at.y()))
}

fn said_rect(rect: Rect) -> String {
    format!("{} {}", said_place(rect.position), said_place(rect.size))
}

fn abgr(color: Color) -> u32 {
    let part = |share: f32| (share * 255.0).round() as u32;
    part(color.a) << 24 | part(color.b) << 16 | part(color.g) << 8 | part(color.r)
}

fn id_of(text: &str) -> EventId {
    EventId {
        seat: text.parse().expect("an event's number"),
        filling: 1,
    }
}

/// The bubble as the recorder writes the old one.
fn said_bubble(watch: &HintWatch) -> String {
    let Some(bubble) = watch.bubble() else {
        return "bubble\t-".to_owned();
    };
    let sign = bubble.sign.as_ref().map_or_else(
        || "-".to_owned(),
        |sign| {
            format!(
                "{} {} {} {}",
                sign.picture,
                sign.quarter_turns,
                u8::from(sign.sits_left),
                u8::from(sign.is_on_the_picture)
            )
        },
    );
    let layers: Vec<String> = bubble
        .layers
        .iter()
        .map(|(name, at, tint)| format!("{name} {} {}", said_rect(*at), abgr(*tint)))
        .collect();
    format!(
        "bubble\t{}\t{}\t{sign}\t{}",
        // The old bubble keeps its strength in a color, so in 32 bits.
        num(f64::from(bubble.strength as f32)),
        said_place(bubble.size),
        layers.join(";")
    )
}

fn said_told(told: &Told) -> String {
    let or_dash = |text: &str| {
        if text.is_empty() {
            "-".to_owned()
        } else {
            text.to_owned()
        }
    };
    match told {
        Told::ThoughtPutUp(thought) => format!(
            "told\tup\t{}\t{}\t{}\t{}\t{}\t{}",
            thought.hint,
            thought.arrow.x,
            thought.arrow.y,
            or_dash(thought.about),
            thought.thing.map_or(0, |id| id.seat),
            or_dash(thought.called)
        ),
        Told::ThoughtTakenDown => "told\tdown".to_owned(),
        Told::ThoughtLeaving { seconds } => format!("told\tleaving\t{}", num(*seconds)),
        other => format!("told\t{other:?}"),
    }
}

/// One step as the recording has it.
#[derive(Default)]
struct Step {
    head: Vec<String>,
    /// Those that came or changed, and the ids of all that stand, in their order.
    events: Vec<Vec<String>>,
    ids: Vec<String>,
    asked: Vec<Vec<String>>,
    said: Vec<String>,
}

struct Walk {
    seed: i64,
    day: i64,
    today: String,
    lesson: Option<String>,
    pictures: Vec<(String, Vec2, Vec2)>,
    /// What the old watch said as the walk began.
    begun: Vec<String>,
    steps: Vec<Step>,
    bodies: BTreeMap<usize, Vec<Cell>>,
}

fn read(text: &str) -> Walk {
    let mut walk = Walk {
        seed: 0,
        day: 0,
        today: String::new(),
        lesson: None,
        pictures: Vec::new(),
        begun: Vec::new(),
        steps: Vec::new(),
        bodies: BTreeMap::new(),
    };
    for line in text.lines() {
        let fields: Vec<String> = line.split('\t').map(str::to_owned).collect();
        let rest = fields[1..].to_vec();
        match fields[0].as_str() {
            "walk" => {
                walk.seed = rest[0].parse().expect("a seed");
                walk.day = rest[1].parse().expect("a day");
            }
            "today" => walk.today.clone_from(&rest[0]),
            "lesson" => walk.lesson = Some(rest[0].clone()),
            "picture" => walk
                .pictures
                .push((rest[0].clone(), place(&rest[1]), place(&rest[2]))),
            "step" => walk.steps.push(Step {
                head: rest,
                ..Step::default()
            }),
            "bodies" => {
                let numbers: Vec<i32> = rest[0]
                    .split_whitespace()
                    .map(|part| part.parse().expect("a tile's number"))
                    .collect();
                let tiles = numbers
                    .chunks(2)
                    .map(|pair| Cell::new(pair[0], pair[1]))
                    .collect();
                walk.bodies.insert(walk.steps.len(), tiles);
            }
            "event" => walk.steps.last_mut().expect("a step").events.push(rest),
            "ids" => {
                walk.steps.last_mut().expect("a step").ids =
                    rest[0].split_whitespace().map(str::to_owned).collect();
            }
            "asked" => walk.steps.last_mut().expect("a step").asked.push(rest),
            _ => match walk.steps.last_mut() {
                Some(step) => step.said.push(line.to_owned()),
                None => walk.begun.push(line.to_owned()),
            },
        }
    }
    walk
}

/// One event of a step, made as the old one stood.
fn event(fields: &[String], rows: &EventCatalogue, map: &CityMap) -> Recorded {
    // A day's row may be a hotter one of the same id, which is told apart by how far it is heard.
    let heard = bits(&fields[13]);
    let row = rows
        .all()
        .iter()
        .filter(|row| row.id() == fields[1])
        .flat_map(|row| (0..=4).map(|level| rows.heated(row, level)))
        .find(|row| row.heard_within() == heard)
        .unwrap_or_else(|| panic!("no row {} heard within {heard}", fields[1]));
    let id = id_of(&fields[0]);
    let mut now = EventNow::standing(&row, place(&fields[3]));
    now.id = id;
    now.phase = match fields[2].as_str() {
        "6" => EventPhase::Gone,
        "5" => EventPhase::Leaving,
        _ => EventPhase::Running,
    };
    now.body_place = place(&fields[4]);
    now.facing = place(&fields[5]);
    now.drawn = Numbers::of(&fields[6]).rect();
    now.solid_box = (fields[7] != "-").then(|| Numbers::of(&fields[7]).rect());
    now.solid = (fields[8] != "-").then(|| {
        let mut n = Numbers::of(&fields[8]);
        let is_rect = n.flag();
        let (half_length, radius) = (n.next(), n.next());
        (
            live::shape(is_rect, half_length, radius, n.place()),
            Vec2::ZERO,
        )
    });
    now.is.inside = fields[9] == "1";
    now.guard = Some(live::guard(fields[10] == "1", fields[14] == "1"));
    assert_eq!(
        fields[14] == "1",
        row.detains_again(),
        "whether {} takes her in",
        row.id()
    );
    let mut seen = EventSeen::of(&now);
    seen.axis = place(&fields[11]);
    let stance = (fields[16] != "-").then(|| {
        let mut n = Numbers::of(&fields[16]);
        let center = n.place();
        let (vertical, side_on) = (n.flag(), n.flag());
        BodyStance::new(
            &row,
            center,
            vertical,
            side_on,
            n.place(),
            Some(map.grid()),
            Some(map.lattice()),
        )
    });
    Recorded {
        now,
        seen,
        stance,
        mean_over_its_beat: bits(&fields[12]),
    }
}

fn differs(what: &str, step: usize, old: &[String], new: &[String]) -> Result<(), String> {
    if old == new {
        return Ok(());
    }
    Err(format!(
        "step {step}, {what}:\n  old {}\n  new {}",
        old.join(" | "),
        new.join(" | ")
    ))
}

fn of_kind(lines: &[String], kind: &str) -> Vec<String> {
    lines
        .iter()
        .filter(|line| line.split('\t').next() == Some(kind))
        .cloned()
        .collect()
}

fn traced(trace: &mut RunTrace) -> Vec<String> {
    trace
        .take()
        .iter()
        .map(|note| format!("trace\t{}\t{}", note.kind, note.text))
        .collect()
}

/// Plays the walk in `text` again; says what it saw, or the first step that differs and in what.
pub fn replay(folder: &Path, text: &str) -> Result<String, String> {
    let walk = read(text);
    let map = ground::city(folder, walk.seed);
    let mut today: Today = ground::today(&map, &walk.today);
    let route: Option<TutorialRoute> = walk.lesson.as_ref().map(|file| ground::route(&map, file));
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(map.lattice().clone()),
    );
    let pictures = FakePictures(
        walk.pictures
            .iter()
            .map(|(name, size, _)| (name.clone(), *size))
            .collect(),
    );
    let sizes = PictureSizes::default().with_pictures(
        walk.pictures
            .iter()
            .map(|(name, _, native)| {
                let native = Cell::new(native.x as i32, native.y as i32);
                let drawn = base::CellRect::new(0, 0, native.x, native.y);
                (name.clone(), PictureSize { native, drawn })
            })
            .collect(),
    );
    let force = barrier_kit::force_on(walk.day);
    let mut watch = HintWatch::new();
    // The run of a walk is fresh, and so is its count of shows.
    let mut run = facts::RunState::new();
    let mut trace = RunTrace::new();
    let mut told = Vec::new();
    let mut shown = 0;
    let mut hints_shown: Vec<String> = Vec::new();
    let mut known: BTreeMap<String, Recorded> = BTreeMap::new();
    let mut live = Replayed::default();
    for (at, step) in walk.steps.iter().enumerate() {
        if let Some(tiles) = walk.bodies.get(&(at + 1)) {
            today.clear_day_obstructions();
            today.obstruct_tiles(facts::BodyOwner::Garbage(0), tiles, false);
        }
        for fields in &step.events {
            known.insert(fields[0].clone(), event(fields, &rows, &map));
        }
        live.events = step.ids.iter().map(|id| known[id].clone()).collect();
        live.ids = live.events.iter().map(|event| event.now.id).collect();
        for asked in &step.asked {
            let point = place(&asked[1]);
            live.loudest.insert(
                (id_of(&asked[0]).seat, point.x.to_bits(), point.y.to_bits()),
                bits(&asked[2]),
            );
        }
        let head = &step.head;
        let delta = bits(&head[1]);
        let mut her = HerNow::standing(place(&head[2]), place(&head[3]));
        her.steering = if head[4] == "1" {
            Vec2::RIGHT
        } else {
            Vec2::ZERO
        };
        her.hold.led = (head[5] == "1").then_some((Vec2::ZERO, 0.0));
        her.baby_is_awake = head[6] == "1";
        her.alert = if head[7] == "1" {
            Alert::Soon
        } else {
            Alert::None
        };
        let mark = (head[8] != "-").then(|| place(&head[8]));
        let mut n = Numbers::of(&head[9]);
        let view = SeenGround {
            picture: n.rect(),
            margin: 0.0,
            covered: None,
        };
        assert_eq!(head[10], "0", "a walk with the joystick up");
        let around = Around {
            city: live::city_now(&map, &today),
            events: &live,
            view: &view,
            pictures: &pictures,
            sizes: &sizes,
            route: route.as_ref(),
            mark,
            force,
        };
        let mut says = Says {
            ledger: run.hints_mut(),
            trace: &mut trace,
            told: &mut told,
        };
        if at == 0 {
            watch.begin_walk(&around, &mut says);
            watch.get_ready(&around);
            differs(
                "as the walk begins",
                0,
                &of_kind(&walk.begun, "trace"),
                &traced(says.trace),
            )?;
        }
        watch.step(&around, &her, delta, &mut says);
        if let Some(question) = live.unasked.borrow().clone() {
            return Err(format!("step {}: the new watch asks {question}", at + 1));
        }
        let now_told: Vec<String> = told.drain(..).map(|one| said_told(&one)).collect();
        for line in &now_told {
            if let Some(rest) = line.strip_prefix("told\tup\t") {
                shown += 1;
                let hint = rest.split('\t').next().unwrap_or_default().to_owned();
                if !hints_shown.contains(&hint) {
                    hints_shown.push(hint);
                }
            }
        }
        differs(
            "what was told",
            at + 1,
            &of_kind(&step.said, "told"),
            &now_told,
        )?;
        differs(
            "the run log",
            at + 1,
            &of_kind(&step.said, "trace"),
            &traced(&mut trace),
        )?;
        differs(
            "the bubble",
            at + 1,
            &of_kind(&step.said, "bubble"),
            &[said_bubble(&watch)],
        )?;
    }
    Ok(format!(
        "{} steps the same, {shown} clouds reported: {}",
        walk.steps.len(),
        hints_shown.join(" ")
    ))
}
