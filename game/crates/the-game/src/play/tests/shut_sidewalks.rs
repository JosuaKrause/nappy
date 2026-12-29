//! **What shuts a sidewalk shuts it on every line of its width**: her body with the pram before it is walked at the
//! live event's own body, along each line she fits on between the houses and the curb. `seals` and `facts` ask for the
//! widest strip the bodies leave; this asks whether she gets past, which the root alone can, since the body is the
//! event's and the slide is hers. Carried from the walk of `tests/test_sidewalk_is_shut.gd`.

use super::whole_days::among;
use super::*;
use base::{TileType, tuning};
use facts::{BodyStance, EventPlan, WorldMap};
use ports::{Slide, Solid, SolidNearHer, SolidOf, SolidShape, SolidThings, Spawn};
use rows::EventDef;
use rows::event_def::Pavement;
use slide::BodySlide;

/// How far before a body she sets off, past what any of them reaches along its street, and how far past it she has to
/// come.
const RUN_UP: f64 = 150.0;
/// Her step, and how far apart the lines are that she is walked along.
const STRIDE: f64 = 4.0;

/// One sidewalk of a street: where its middle of the block is, the way along it and across it, and its two edges as
/// px from the street's low edge.
struct Sidewalk {
    corner: Vec2,
    along: Vec2,
    across: Vec2,
    edges: (f64, f64),
}

/// The street of the city nearest the middle of its list that runs this way, with the tile `row` is put on in each of
/// its two sidewalks and that sidewalk.
fn placed(
    play: &Play,
    row: &Rc<EventDef>,
    runs_up: bool,
    high: bool,
    shift: i32,
) -> (EventPlan, Sidewalk) {
    let now = play.city().now();
    let map = now.map;
    let segments = map.street_network().segments();
    let segment = segments
        .iter()
        .skip(segments.len() / 2)
        .find(|segment| segment.is_horizontal() != runs_up)
        .expect("streets of both kinds");
    let lattice = map.lattice();
    let section = if segment.is_horizontal() {
        lattice.across()
    } else {
        lattice.up()
    };
    let mut lane = section.curb_lanes()[usize::from(high)] as i32;
    if row.sidewalk_lane() == Pavement::AgainstTheBuilding {
        lane = if high { section.width() as i32 - 1 } else { 0 };
    }
    let rect = segment.tile_rect();
    let tile = rect.position
        + if segment.is_horizontal() {
            base::Cell::new(rect.size.x / 2 + shift, lane)
        } else {
            base::Cell::new(lane, rect.size.y / 2 + shift)
        };
    let mut plan = EventPlan::new(row, map.grid().middle_of(tile), &[]);
    facts::park_along(&now, &mut plan);
    let low = if high {
        section.px_of(section.road_end())
    } else {
        0.0
    };
    let (along, across) = if segment.is_horizontal() {
        (Vec2::RIGHT, Vec2::DOWN)
    } else {
        (Vec2::DOWN, Vec2::RIGHT)
    };
    let sidewalk = Sidewalk {
        corner: map.grid().rect_of(rect).position,
        along,
        across,
        edges: (low, low + section.sidewalk_px()),
    };
    (plan, sidewalk)
}

/// The body the live event of `plan` stands with.
fn body_of(play: &mut Play, plan: &EventPlan) -> SolidNearHer {
    let asked = Spawn {
        was_warned: true,
        ..Spawn::of_plan(plan)
    };
    let id = among(play, |events, among| events.spawn(&asked, among));
    let mut near = SolidNearHer::new();
    let around = Rect::at(plan.placed_at(), Vec2::ZERO).grow(RUN_UP * 2.0);
    play.events().living().solid_within(around, &mut near);
    near.retain(|solid| solid.of == SolidOf::Event(id));
    near
}

/// The first line across the street she gets past the body along, `None` where no line takes her past.
fn line_past(play: &Play, at: Vec2, walk: &Sidewalk, body: &SolidNearHer) -> Option<f64> {
    let Sidewalk {
        corner,
        along,
        across,
        edges: (low, high),
    } = *walk;
    let middle = corner + along * (at - corner).dot(along);
    let mut solid = body.clone();
    // The houses' line and the curb are walls to her.
    for (edge, outward) in [(low, -1.0), (high, 1.0)] {
        let half = along * (RUN_UP + 60.0) + across * 10.0;
        solid.push(Solid {
            at: middle + across * (edge + outward * 10.0),
            axis: Vec2::RIGHT,
            shape: SolidShape::Rectangle(Vec2::new(half.x(), half.y())),
            of: SolidOf::City,
        });
    }
    let pram = Some(along * tuning::PLAYER_BODY_RADIUS);
    let slides_from = play.city().now().goes_along_a_wall_from();
    let last = high - tuning::PLAYER_BODY_RADIUS;
    let mut line = low + tuning::PLAYER_BODY_RADIUS;
    loop {
        let mut her = middle + across * line - along * RUN_UP;
        for _ in 0..(2.5 * RUN_UP / STRIDE) as u32 {
            her = BodySlide
                .slide(her, pram, along * STRIDE, &solid, slides_from)
                .to;
        }
        if (her - middle).dot(along) > RUN_UP - 2.0 * tuning::PLAYER_BODY_RADIUS {
            return Some(line);
        }
        if line >= last {
            return None;
        }
        line = base::floats::minf(line + STRIDE, last);
    }
}

#[test]
fn every_body_that_stands_on_a_sidewalk_and_leaves_no_lane_stops_her_on_every_line_of_it() {
    let mut play = play("");
    let rows: Vec<Rc<EventDef>> = play
        .city()
        .rows
        .all()
        .iter()
        .filter(|row| row.has_a_body() && !row.moves() && row.stands_on(TileType::Sidewalk))
        .cloned()
        .collect();
    let (mut shut, mut open, mut wrong) = (0, 0, Vec::new());
    for row in &rows {
        for runs_up in [true, false] {
            for high in [false, true] {
                // Each vehicle the row may be, which the tile it stands on picks.
                let mut seen = Vec::new();
                for shift in [0, 1, -1, 2, -2, 3, -3] {
                    let (plan, walk) = placed(&play, row, runs_up, high, shift);
                    let vehicles = plan.row().body().vehicles().to_vec();
                    if seen.contains(&vehicles) {
                        continue;
                    }
                    seen.push(vehicles);
                    let body = body_of(&mut play, &plan);
                    assert!(!body.is_empty(), "{} stands a body", row.id());
                    let past = line_past(&play, plan.placed_at(), &walk, &body);
                    let id = row.id();
                    let now = play.city().now();
                    // A person is narrower than a wide sidewalk and shuts it by his noise there, which `seals`
                    // holds; where his body itself leaves no lane, it has to stop her as any other does.
                    let by_his_noise = row.body().is_somebody()
                        && BodyStance::of_plan(&now, &plan)
                            .lanes_beside_it_she_cannot_pass(&now)
                            .is_empty();
                    if row.leaves_a_lane() {
                        open += 1;
                        if past.is_none() {
                            wrong.push(format!(
                                "{id} leaves a lane and stops her, up {runs_up}, high {high}"
                            ));
                        }
                    } else if !by_his_noise {
                        shut += 1;
                        if let Some(line) = past {
                            wrong.push(format!(
                                "{id} lets her past {line} px across, up {runs_up}, high {high}"
                            ));
                        }
                    }
                }
            }
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
    assert!(
        shut > 20 && open > 4,
        "there were bodies to walk at: {shut} shut, {open} open"
    );
}
