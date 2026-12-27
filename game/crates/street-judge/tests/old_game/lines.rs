//! Reads the lines `game/recordings/street-judge/dawns.gd` writes: one JSON list each, numbers with a fraction by their bits.

use base::{Cell, CellRect, GroundShape, Json, OrderedMap, Rect, StreetId, Vec2};
use facts::{DrawnBox, EventPlan, FoundCorridor};
use rows::body_spec::Span;
use rows::{Aftermath, BodySpec, EventCatalogue, EventDef, event_def::Pavement};
use std::rc::Rc;

pub fn of<'a>(value: &'a Json, name: &str) -> &'a Json {
    let found = value.get(name);
    found.unwrap_or_else(|| panic!("no {name:?} in the line"))
}

pub fn whole(value: &Json) -> i64 {
    value.as_i64().expect("a whole number")
}

pub fn yes(value: &Json) -> bool {
    value.as_bool().expect("yes or no")
}

pub fn text(value: &Json) -> &str {
    value.as_str().expect("a text")
}

pub fn list<T>(value: &Json, each: impl Fn(&Json) -> T) -> Vec<T> {
    value.as_list().expect("a list").iter().map(each).collect()
}

pub fn pairs<K, V>(
    value: &Json,
    key: impl Fn(&Json) -> K,
    each: impl Fn(&Json) -> V,
) -> Vec<(K, V)> {
    list(value, |pair| {
        let pair = pair.as_list().expect("a pair");
        (key(&pair[0]), each(&pair[1]))
    })
}

fn numbers<const N: usize>(value: &Json) -> [i32; N] {
    let all = list(value, |number| whole(number) as i32);
    all.try_into().expect("as many numbers as it takes")
}

pub fn cell(value: &Json) -> Cell {
    let [x, y] = numbers(value);
    Cell::new(x, y)
}

pub fn tiles(value: &Json) -> CellRect {
    let [x, y, wide, high] = numbers(value);
    CellRect::new(x, y, wide, high)
}

pub fn street(value: &Json) -> StreetId {
    let [x, y, up] = numbers(value);
    StreetId {
        junction: Cell::new(x, y),
        runs_up: up == 1,
    }
}

pub fn number(value: &Json) -> f64 {
    f64::from_bits(u64::from_str_radix(text(value), 16).expect("sixteen digits"))
}

/// A number of a place, which the old game kept in 32 bits and wrote in 64.
fn part(value: &Json) -> f32 {
    number(value) as f32
}

pub fn place(value: &Json) -> Vec2 {
    let all = list(value, part);
    Vec2 {
        x: all[0],
        y: all[1],
    }
}

pub fn area(value: &Json) -> Rect {
    let all = list(value, part);
    Rect::at(
        Vec2 {
            x: all[0],
            y: all[1],
        },
        Vec2 {
            x: all[2],
            y: all[3],
        },
    )
}

pub fn found_corridor(value: &Json) -> FoundCorridor {
    let hex = text(of(value, "node_depth"));
    let byte = |at: usize| u8::from_str_radix(&hex[at * 2..at * 2 + 2], 16).expect("a byte in hex");
    let home = of(value, "home_street");
    FoundCorridor {
        node_depth: (0..hex.len() / 2).map(byte).collect(),
        segment_depth: pairs(of(value, "segment_depth"), street, whole)
            .into_iter()
            .collect(),
        gaps: list(of(value, "gaps"), street).into_iter().collect(),
        junctions: list(of(value, "junctions"), cell),
        home_street: home.as_list().map(|_| street(home)),
    }
}

/// What the old game read of a plan's pictures.
#[derive(Clone, Debug)]
pub struct Boxes {
    pub vehicle: Option<DrawnBox>,
    pub reach: Rect,
    pub people: Vec<DrawnBox>,
}

pub fn boxes(value: &Json) -> Option<Boxes> {
    let drawn = |value: &Json| {
        let all = value.as_list().expect("a box");
        DrawnBox::new(area(&all[0]), number(&all[1]), number(&all[2]))
    };
    let all = value.as_list()?;
    Some(Boxes {
        vehicle: all[0].as_list().map(|_| drawn(&all[0])),
        reach: area(&all[1]),
        people: list(&all[2], drawn),
    })
}

/// A text the rows hold for as long as the program runs.
fn lasting(value: &Json) -> Option<&'static str> {
    value
        .as_str()
        .map(|said| &*Box::leak(said.to_owned().into_boxed_str()))
}

/// The row made again as `row_form.gd` says it: the catalogue's own at a heat and on a day, with what was changed in it.
pub fn row(rows: &EventCatalogue, day: i64, value: &Json) -> Rc<EventDef> {
    let id = text(of(value, "id"));
    // It shares its id with the van of a day, so it is written by a name of its own and nothing else.
    if id == "escape_van" {
        return Rc::clone(rows.escape_van());
    }
    let mut start = rows.by_id(id).unwrap_or_else(|| panic!("no row {id}"));
    let level = whole(of(value, "level"));
    if level > 0 {
        start = rows.heated(&start, level);
    }
    if yes(of(value, "notice_of_the_day")) {
        start = start.for_day(day);
    }
    let change = of(value, "body");
    let is_there = |name: &str| !matches!(of(change, name), Json::Null);
    let mut body = start.body().clone();
    let mut is_changed = false;
    if let Some(heap) = lasting(of(change, "heap")) {
        let lattice = start.lattice();
        body =
            BodySpec::filling_a_street(heap, lattice.across().width_px(), lattice.up().width_px())
                .walked_round()
                .parked();
        is_changed = true;
    }
    if is_there("point") {
        body = body.reshaped(GroundShape::point(number(of(change, "point"))));
        is_changed = true;
    }
    if is_there("as_wide_as") {
        body = body.as_wide_as(number(of(change, "as_wide_as")));
        is_changed = true;
    }
    if yes(of(change, "spans_the_road")) {
        body = body.spanning(Span::Road);
        is_changed = true;
    }
    if let Some(vehicle) = lasting(of(change, "vehicle")) {
        body = body.as_the_vehicle(vehicle);
        is_changed = true;
    }
    let lane = lane(text(of(value, "lane")));
    let leaves_nothing = yes(of(value, "leaves_nothing"));
    let sides = list(of(value, "guard_sides"), whole);
    let is_guarded_otherwise = start.look().guard_sides() != sides;
    if lane == start.sidewalk_lane() && !leaves_nothing && !is_guarded_otherwise && !is_changed {
        return start;
    }
    let mut draft = start.redraft();
    draft.pavement_side = lane;
    if leaves_nothing {
        draft.aftermath = Aftermath::none();
    }
    if is_guarded_otherwise {
        draft.look = start.look().guarded_on(&sides);
    }
    draft.body = body;
    draft.build()
}

fn lane(name: &str) -> Pavement {
    match name {
        "ANY" => Pavement::Any,
        "AT_THE_KERB" => Pavement::AtTheKerb,
        "AGAINST_THE_BUILDING" => Pavement::AgainstTheBuilding,
        "AT_THE_FRONT" => Pavement::AtTheFront,
        "PARKED" => Pavement::Parked,
        _ => panic!("no lane {name:?}"),
    }
}

type Mark = fn(&mut EventPlan);

/// The plan as it stood when it was written, with the role it had. A file written short leaves out a way, a role, a mark
/// and a mast's name where there is none.
pub fn plan(rows: &[Rc<EventDef>], value: &Json) -> EventPlan {
    let row = &rows[whole(of(of(value, "row"), "at")) as usize];
    let way = value
        .get("path")
        .map_or_else(Vec::new, |way| list(way, place));
    let mut plan = EventPlan::new(row, place(of(value, "position")), &way);
    plan.face(place(of(value, "facing")));
    let marks: [(&str, Mark); 4] = [
        ("is_door", EventPlan::stand_as_a_door),
        ("in_the_wall", EventPlan::stand_in_the_wall),
        ("is_a_seal", EventPlan::stand_as_a_seal),
        ("permanent", EventPlan::make_permanent),
    ];
    for (name, mark) in marks {
        if value.get(name).is_some_and(yes) {
            mark(&mut plan);
        }
    }
    let mast = value.get("mast_id").map_or("", text);
    if !mast.is_empty() {
        plan.stand_as_a_mast(mast);
    }
    plan.give_role(role(value.get("role").map_or("NONE", text)));
    assert_eq!(
        plan.body_at(),
        place(of(value, "body_at")),
        "the body of {}",
        plan.row_id()
    );
    plan
}

fn role(name: &str) -> base::BlockerRole {
    let names = ["NONE", "WALL", "FRICTION", "SET_PIECE"];
    role_of(names.iter().position(|one| *one == name).expect("a role") as i64)
}

/// The role by the old game's number.
pub fn role_of(number: i64) -> base::BlockerRole {
    use base::BlockerRole::{Friction, None, SetPiece, Wall};
    [None, Wall, Friction, SetPiece][number as usize]
}

pub fn sizes(said: &[(&str, &str)]) -> OrderedMap<String, String> {
    let owned = said
        .iter()
        .map(|(name, value)| (name.to_string(), value.to_string()));
    owned.collect()
}
