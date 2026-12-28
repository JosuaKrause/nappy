//! A row as a recording names it: the catalogue's of its id, at a heat and with the notice of a day, and what was changed
//! in the copy (`game/recordings/dawn/row_form.gd`).

use base::{GroundShape, Json, StreetLattice};
use rows::{
    Aftermath, BodySpec, DaySpec, EventCatalogue, EventDef, body_spec::Span, event_def::Pavement,
};
use std::rc::Rc;

pub fn at<'a>(value: &'a Json, name: &str) -> &'a Json {
    value.get(name).unwrap_or_else(|| panic!("no {name}"))
}

pub fn list(value: &Json) -> &[Json] {
    value.as_list().expect("a list")
}

pub fn whole(value: &Json) -> i64 {
    value.as_f64().expect("a whole number") as i64
}

fn bits(value: &Json) -> Option<f64> {
    let digits = value.as_str()?;
    Some(f64::from_bits(
        u64::from_str_radix(digits, 16).expect("a number's bits"),
    ))
}

/// The catalogue keeps its names for the whole program, and so does a test.
fn kept(name: &str) -> &'static str {
    String::from(name).leak()
}

pub fn row(rows: &EventCatalogue, lattice: &StreetLattice, day: i64, text: &str) -> Rc<EventDef> {
    let said = Json::parse(text).expect("a row");
    let id = at(&said, "id").as_str().expect("an id");
    let base = rows.by_id(id).unwrap_or_else(|| panic!("no row {id}"));
    let mut row = rows.heated(&base, whole(at(&said, "level")));
    if at(&said, "notice_of_the_day").as_bool() == Some(true) {
        row = row.for_day(day);
    }
    let change = at(&said, "body");
    let mut body = row.body().clone();
    if let Some(heap) = at(change, "heap").as_str() {
        let (across, up) = (lattice.across().width_px(), lattice.up().width_px());
        body = BodySpec::filling_a_street(kept(heap), across, up)
            .walked_round()
            .parked();
    }
    if let Some(radius) = bits(at(change, "point")) {
        body = body.reshaped(GroundShape::point(radius));
    }
    if let Some(px) = bits(at(change, "as_wide_as")) {
        body = body.as_wide_as(px);
    }
    if at(change, "spans_the_road").as_bool() == Some(true) {
        body = body.spanning(Span::Road);
    }
    if let Some(vehicle) = at(change, "vehicle").as_str() {
        body = body.as_the_vehicle(kept(vehicle));
    }
    let mut draft = row.redraft();
    draft.pavement_side = match at(&said, "lane").as_str().expect("a lane") {
        "ANY" => Pavement::Any,
        "AT_THE_KERB" => Pavement::AtTheKerb,
        "AGAINST_THE_BUILDING" => Pavement::AgainstTheBuilding,
        "AT_THE_FRONT" => Pavement::AtTheFront,
        "PARKED" => Pavement::Parked,
        other => panic!("no lane {other}"),
    };
    if at(&said, "leaves_nothing").as_bool() == Some(true) {
        draft.aftermath = Aftermath::none();
    }
    let sides: Vec<i64> = list(at(&said, "guard_sides")).iter().map(whole).collect();
    draft.look = row.look().guarded_on(&sides);
    draft.body = body;
    draft.build()
}

/// A row the catalogue makes on the side on a day, the men a vehicle lets out among them, told by how far it is heard and
/// how much ground it shuts.
pub fn made(rows: &EventCatalogue, day: i64, id: &str, heard: f64, shuts: f64) -> Rc<EventDef> {
    let on_the_side = [
        rows.mark_guard(),
        rows.door_guard(),
        Rc::clone(rows.task_guard()),
        Rc::clone(rows.task_guard_sent()),
        Rc::clone(rows.escape_van()),
        rows.neighbor_heading_home(),
    ];
    let mut all: Vec<Rc<EventDef>> = rows.all().to_vec();
    all.extend(rows.all().iter().map(|row| rows.lesson_of(row)));
    all.extend(on_the_side);
    let spec = DaySpec::for_day(day, 0.0);
    all.push(rows.on_foot_on(&spec));
    let vehicles = rows.all().iter();
    let vehicles =
        vehicles.filter(|row| row.investigates() || row.takes_a_passer_by_by().is_some());
    all.extend(
        vehicles
            .flat_map(|row| (0..=5).map(|level| rows.man_out_of(&rows.heated(row, level), &spec))),
    );
    all.iter()
        .filter(|row| row.id() == id)
        .flat_map(|row| (0..=5).map(|level| rows.heated(row, level)))
        .find(|row| row.heard_within() == heard && row.catch_shuts_within() == shuts)
        .unwrap_or_else(|| panic!("no row {id} heard within {heard} that shuts {shuts}"))
}
