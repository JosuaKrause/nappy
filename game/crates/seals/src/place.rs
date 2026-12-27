//! Where the bodies of a picture stand on a street: a hard seal's row of them across it, a soft seal's one on each
//! sidewalk, and the heap of a fallen front.

use crate::ground::cross_section;
use crate::pictures::{Candidate, Strength};
use base::Vec2;
use facts::map::street_network::Segment;
use facts::plan::barriers::{sealed_draft, sealed_variant};
use facts::plan::placing::park_along;
use facts::ways::dug_up::StreetSpread;
use facts::{CityNow, EventPlan, WorldMap};
use rows::{BodySpec, EventCatalogue, EventDef, WallFall};

/// The bodies of `candidate` on `segment`, at its middle or at the tile `along` it.
pub(crate) fn place(
    rows: &EventCatalogue,
    city: CityNow<'_>,
    segment: &Segment,
    candidate: &Candidate,
    along: Option<i32>,
) -> Vec<EventPlan> {
    match candidate.strength {
        Strength::Hard => place_hard(rows, city, segment, candidate.def_ids[0], along),
        Strength::Soft => place_soft(rows, city, segment, candidate.rows_on(segment), along),
    }
}

/// A hard seal's bodies: as many as cross the whole street, a tile deep at `along`.
fn place_hard(
    rows: &EventCatalogue,
    city: CityNow<'_>,
    segment: &Segment,
    id: &str,
    along: Option<i32>,
) -> Vec<EventPlan> {
    let row = sealed_variant(&rows.by_id(id).expect("a picture's rows are rows"), true);
    let mut rect = segment.tile_rect();
    if let Some(along) = along {
        if segment.is_horizontal() {
            rect.position.x = along;
            rect.size.x = 1;
        } else {
            rect.position.y = along;
            rect.size.y = 1;
        }
    }
    let positions = StreetSpread::of_a_row(
        city.tile_rect_to_world(rect),
        segment.is_horizontal(),
        row.body(),
    );
    positions
        .iter()
        .zip(0i64..)
        .map(|(&at, place)| EventPlan::new(&row.in_a_row_from(positions[0], place), at, &[]))
        .collect()
}

/// A soft seal's bodies: one against the curb of each sidewalk.
fn place_soft(
    rows: &EventCatalogue,
    city: CityNow<'_>,
    segment: &Segment,
    ids: &[&str],
    along: Option<i32>,
) -> Vec<EventPlan> {
    let middle = city.tile_to_world(cross_section(segment, along)[0]);
    ids.iter()
        .enumerate()
        .map(|(side, id)| {
            let along_px = if segment.is_horizontal() {
                middle.x()
            } else {
                middle.y()
            };
            soft_body(rows, city, segment, id, side, along_px)
        })
        .collect()
}

/// The place against the curb of the sidewalk `side` (0 the near one, 1 the far one) at `along_px`.
pub(crate) fn soft_place(city: CityNow<'_>, segment: &Segment, side: usize, along_px: f64) -> Vec2 {
    let curb = segment.section(city.map.lattice()).curb_lanes()[side];
    let lane = city.tile_to_world(cross_section(segment, None)[curb as usize]);
    if segment.is_horizontal() {
        Vec2::new(along_px, lane.y())
    } else {
        Vec2::new(lane.x(), along_px)
    }
}

pub(crate) fn soft_body(
    rows: &EventCatalogue,
    city: CityNow<'_>,
    segment: &Segment,
    id: &str,
    side: usize,
    along_px: f64,
) -> EventPlan {
    let row = sealed_variant(&rows.by_id(id).expect("a picture's rows are rows"), false);
    let mut body = EventPlan::new(&row, soft_place(city, segment, side, along_px), &[]);
    park_along(&city, &mut body);
    body
}

/// The body of a front that fell: a heap that fills the street under the wall.
pub(crate) fn heap_of(row: &EventDef, fall: &WallFall) -> EventPlan {
    let mut draft = sealed_draft(row, true);
    let lattice = row.lattice();
    draft.body = BodySpec::filling_a_street(
        fall.heap(),
        lattice.across().width_px(),
        lattice.up().width_px(),
    )
    .walked_round()
    .parked();
    EventPlan::new(&draft.build(), fall.middle(), &[])
}
