//! What this part finds, written in the forms the old game's side writes (`game/recordings/facts/routes_file.gd`), and laid
//! beside it field by field.

use base::{Cell, CellRect, Json, OrderedMap, StreetId};
use facts::{RouteTree, TutorialRoute};
use rows::tutorial_lessons::{From, Lesson, Sidewalk};

fn whole(number: i64) -> Json {
    Json::Number(number as f64)
}

fn text(said: &str) -> Json {
    Json::Text(said.to_string())
}

fn list<T>(of: impl IntoIterator<Item = T>, each: impl Fn(T) -> Json) -> Json {
    Json::List(of.into_iter().map(each).collect())
}

fn record(fields: impl IntoIterator<Item = (&'static str, Json)>) -> Json {
    let fields = fields.into_iter();
    Json::Record(
        fields
            .map(|(name, value)| (name.to_string(), value))
            .collect(),
    )
}

fn cell(at: Cell) -> Json {
    list([at.x, at.y], |part| whole(part.into()))
}

fn cells<'a>(of: impl IntoIterator<Item = &'a Cell>) -> Json {
    list(of, |at| cell(*at))
}

fn rect(of: CellRect) -> Json {
    list(
        [of.position.x, of.position.y, of.size.x, of.size.y],
        |part| whole(part.into()),
    )
}

fn street(key: StreetId) -> Json {
    let parts = [key.junction.x, key.junction.y, i32::from(key.runs_up)];
    list(parts, |part| whole(part.into()))
}

fn maybe<T>(of: Option<T>, each: impl Fn(T) -> Json) -> Json {
    of.map_or(Json::Null, each)
}

pub fn routes(tree: &RouteTree) -> Json {
    let (grown, found) = (tree.found(), tree.corridor().found());
    let hex: String = found
        .node_depth
        .iter()
        .map(|depth| format!("{depth:02x}"))
        .collect();
    record([
        (
            "branches",
            list(&grown.branches, |branch| {
                record([
                    ("area", cell(branch.area)),
                    ("routes", list(&branch.routes, cells)),
                ])
            }),
        ),
        (
            "parents",
            list(grown.parents.iter(), |(node, next)| {
                list([*node, *next], whole)
            }),
        ),
        (
            "branches_of_node",
            list(grown.branches_of_node.iter(), |(node, of)| {
                Json::List(vec![whole(*node), list(of, |of| whole(*of))])
            }),
        ),
        ("home_nodes", list(&grown.home_nodes, |node| whole(*node))),
        ("home_street", maybe(grown.home_street, street)),
        ("streets", list(&grown.streets, |key| street(*key))),
        ("adopted", list(&grown.adopted, cells)),
        ("end_tiles", cells(grown.end_tiles.iter())),
        (
            "corridor",
            record([
                ("node_depth", text(&hex)),
                (
                    "segment_depth",
                    list(found.segment_depth.iter(), |(key, depth)| {
                        Json::List(vec![street(*key), whole(*depth)])
                    }),
                ),
                ("gaps", list(found.gaps.iter(), |key| street(*key))),
                ("junctions", cells(&found.junctions)),
                ("home_street", maybe(found.home_street, street)),
            ]),
        ),
    ])
}

fn lesson(of: Lesson) -> Json {
    text(match of {
        Lesson::AShutSidewalk => "A_SHUT_SIDEWALK",
        Lesson::NoiseWithLessRoom => "NOISE_WITH_LESS_ROOM",
        Lesson::CrossingWithNoCars => "CROSSING_WITH_NO_CARS",
        Lesson::CrossingWithCars => "CROSSING_WITH_CARS",
        Lesson::TimingTheYeller => "TIMING_THE_YELLER",
        Lesson::APinchOnHerSidewalk => "A_PINCH_ON_HER_SIDEWALK",
        Lesson::CrossingInTraffic => "CROSSING_IN_TRAFFIC",
    })
}

pub fn walk(route: &TutorialRoute) -> Json {
    let laid = route.found();
    let rects = |of: &[CellRect]| list(of, |of| rect(*of));
    record([
        ("doorstep_street", street(laid.doorstep_street)),
        ("junctions", cells(&laid.junctions)),
        (
            "lesson_streets",
            list(&laid.lesson_streets, |key| street(*key)),
        ),
        (
            "lessons",
            list(laid.lessons.iter(), |(of, at)| {
                Json::List(vec![lesson(*of), whole(*at)])
            }),
        ),
        ("sides", list(&laid.sides, |side| whole(*side))),
        ("left_open", rects(&laid.left_open)),
        ("also_open", list(&laid.also_open, |key| street(*key))),
        ("park_block", cell(laid.park_block)),
        ("park_rect", rect(laid.park_rect)),
        ("park_street", maybe(laid.park_street, street)),
        ("remembered_park", rect(laid.remembered_park)),
        (
            "units",
            list(&laid.units, |unit| {
                record([
                    ("rect", rect(unit.rect)),
                    ("step", cell(unit.step)),
                    ("starts_after", whole(unit.starts_after)),
                    ("is_street", Json::Bool(unit.is_street)),
                ])
            }),
        ),
        (
            "slots",
            list(&laid.slots, |slot| {
                let sidewalk = match slot.sidewalk() {
                    Sidewalk::Line => "LINE",
                    Sidewalk::Far => "FAR",
                };
                let from = match slot.from() {
                    From::Middle => "MIDDLE",
                    From::ArrivalBox => "ARRIVAL_BOX",
                };
                record([
                    ("row_id", text(slot.row_id())),
                    ("street", whole(slot.street())),
                    ("sidewalk", text(sidewalk)),
                    ("from", text(from)),
                ])
            }),
        ),
        (
            "bend",
            maybe(laid.bend.as_ref(), |bend| {
                record([
                    ("came_by", cell(bend.came)),
                    ("way_on", cell(bend.way_on)),
                    ("corners", rects(&bend.corners)),
                    ("ahead", rects(&bend.ahead)),
                    ("ground", rects(&bend.ground)),
                    ("beyond", rects(&bend.beyond)),
                ])
            }),
        ),
        (
            "side_street_mouths",
            list(&laid.side_street_mouths, |mouth| {
                Json::List(vec![street(mouth.street), Json::Bool(mouth.opens_at_a)])
            }),
        ),
        (
            "alley_mouths",
            list(&laid.alley_mouths, |mouth| {
                Json::List(vec![rect(mouth.alley), Json::Bool(mouth.at_start)])
            }),
        ),
        (
            "named_mouths",
            list(laid.named_mouths.iter(), |((key, at_a), picture)| {
                Json::List(vec![street(*key), Json::Bool(*at_a), text(picture)])
            }),
        ),
        ("kept_ground", cells(laid.kept_ground.iter())),
    ])
}

/// Holds `found` to `old`: the same fields, each the same to the last digit. Says the first that differs.
pub fn hold(found: &Json, old: &Json, at: &str) {
    match (found, old) {
        (Json::Record(found), Json::Record(old)) => {
            let names = |of: &OrderedMap<String, Json>| {
                let mut names: Vec<String> = of.keys().cloned().collect();
                names.sort();
                names
            };
            assert_eq!(names(found), names(old), "{at}: the fields");
            for (name, value) in old.iter() {
                hold(
                    &found.get(name).expect("a field just seen").clone(),
                    value,
                    &format!("{at}.{name}"),
                );
            }
        }
        (Json::List(found), Json::List(old)) => {
            for (index, (found, old)) in found.iter().zip(old).enumerate() {
                hold(found, old, &format!("{at}[{index}]"));
            }
            assert_eq!(found.len(), old.len(), "{at}: how many");
        }
        _ => assert_eq!(found, old, "{at}"),
    }
}

/// `value` as the old game's script writes it: no spaces, whole numbers without a point, the fields in their order.
pub fn as_the_old_writes(value: &Json) -> String {
    whole_numbers(value).write("", false)
}

/// A tree holds whole numbers only, which the text of a parsed one has lost track of.
fn whole_numbers(value: &Json) -> Json {
    match value {
        Json::Number(number) => {
            assert_eq!(number.fract(), 0.0, "a tree holds whole numbers");
            Json::Whole(*number as i64)
        }
        Json::List(of) => Json::List(of.iter().map(whole_numbers).collect()),
        Json::Record(fields) => Json::Record(
            fields
                .iter()
                .map(|(name, value)| (name.clone(), whole_numbers(value)))
                .collect(),
        ),
        Json::Null | Json::Bool(_) | Json::Whole(_) | Json::Text(_) => value.clone(),
    }
}
