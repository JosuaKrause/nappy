//! How a body that shuts a street or an alley is made and stood: what the regions' walls and the day's seals both ask.
//!
//! Replaces the functions of `src/routes/seal_planner.gd` that `region_planner.gd` calls. They keep nothing and read only
//! the map and the catalogue, so they stand here, and the part `closures-and-regions` makes the walls' and the doors'
//! bodies without naming `seals`.
//!
//! **The order of a day's walls and doors**, which the bodies depend on: first every door's bodies, street by street in
//! the order of `CityMap::boundary_segments()`; then each wall's on its street, with the lights it takes down; then the
//! walls in the alleys, one body at the start and one at the end of each, clear of the *street doors'* bodies already
//! standing.

use rows::{Aftermath, body_spec::Span, event_def::Pavement};

use crate::below::*;

/// How many tiles in from its mouth a region's wall may stand at the most, to keep clear of a way in, a light or a tree.
/// The old `SealPlanner.WALL_MOST_TILES_IN`.
pub const WALL_MOST_TILES_IN: i32 = 3;

/// The bodies of a hard barrier of the row `row_id` one tile deep at one end of `segment`: at its first junction where
/// `at_a`, else at the other. The front doors in `house_doors` are kept free. The old `SealPlanner.place_hard_on()`.
pub fn place_hard_on(
    rows: &EventCatalogue,
    map: CityNow<'_>,
    segment: &Segment,
    row_id: &str,
    at_a: bool,
    house_doors: Option<&FrontPlaces>,
) -> Vec<EventPlan> {
    let candidate = rows
        .by_id(row_id)
        .expect("a barrier is asked for by the id of a row of the catalogue");
    let mut sealed = sealed_draft(&candidate, true);
    // Whatever shape the row has in the catalogue, a barrier this narrow is a point of one tile.
    sealed.body = candidate
        .body()
        .reshaped(GroundShape::point(tuning::TILE_SIZE as f64));
    let side_row = sealed.build();
    let road_row = the_walls_road_body(&side_row);
    let mouths = mouths_onto(map, segment);
    let mut best: Vec<EventPlan> = Vec::new();
    let mut best_spoils = 0;
    for tiles_in in 0..=farthest_in_of_a_wall(segment, at_a, &mouths) {
        let planned =
            a_wall_in_from_its_mouth(map.map, segment, at_a, tiles_in, &side_row, &road_row);
        let spoils = what_a_wall_spoils(map, segment, &planned, house_doors, &mouths);
        if best.is_empty() || spoils < best_spoils {
            best = planned;
            best_spoils = spoils;
        }
        if spoils == 0 {
            break;
        }
    }
    best
}

/// Where the traffic lights of `segment` stand that a body of `wall` stands over: what a wall takes down for the day
/// (`RegionPlan::take_down_lights()`). The signals keep their times. The old `SealPlanner.lights_in_a_wall()`.
pub fn lights_in_a_wall(map: CityNow<'_>, segment: &Segment, wall: &[EventPlan]) -> Vec<Vec2> {
    let street = segment.tile_rect();
    let mut found: Vec<Vec2> = Vec::new();
    for body in wall {
        let pieces = BodyStance::of_plan(&map, body).pieces();
        for light in map.fixtures().under(FixtureKind::TrafficLight, &pieces) {
            if street.has_cell(light.tile()) && !found.contains(&light.place()) {
                found.push(light.place());
            }
        }
    }
    found
}

/// The body of the sealed row `row` in one mouth of the alley `alley`, clear of the bodies of `doors`. The old
/// `SealPlanner.alley_mouth_wall()`.
pub fn alley_mouth_wall(
    map: &CityMap,
    alley: CellRect,
    vertical: bool,
    at_start: bool,
    row: &Rc<EventDef>,
    doors: &[EventPlan],
) -> EventPlan {
    if row.body().fills_as().is_empty() {
        let stands_in = alley_mouth_body_rect(map, alley, vertical, at_start, doors);
        return EventPlan::new(row, map.grid().rect_of(stands_in).center(), &[]);
    }
    let mut mouth = alley_mouth_rect(alley, vertical, at_start);
    let plan = filling_from(map, mouth, vertical, at_start, row);
    if doors.iter().any(|door| plan.shares_ground_with(door)) {
        mouth.position += into_the_alley(vertical, at_start);
        return filling_from(map, mouth, vertical, at_start, row);
    }
    plan
}

/// The draft of `row` made fit to stand as a barrier: it leaves nothing behind, and where `at_the_curb` one that may
/// stand in any lane or is parked stands at the curb. For who changes a part of it too and builds it once. The old
/// `SealPlanner.sealed_draft()`.
pub fn sealed_draft(row: &EventDef, at_the_curb: bool) -> EventDraft {
    let mut draft = row.redraft();
    draft.aftermath = Aftermath::none();
    let lane = row.sidewalk_lane();
    if at_the_curb && (lane == Pavement::Any || lane == Pavement::Parked) {
        draft.pavement_side = Pavement::AtTheKerb;
    }
    draft
}

/// The row that draft builds. The old `SealPlanner.sealed_variant()`.
pub fn sealed_variant(row: &EventDef, at_the_curb: bool) -> Rc<EventDef> {
    sealed_draft(row, at_the_curb).build()
}

/// The widest body the mouth of an alley takes that runs up the screen where `vertical`, and across it where not: half the
/// alley's width, in px. The old `SealPlanner.alley_mouth_body_reach()`.
pub fn alley_mouth_body_reach(lattice: &StreetLattice, vertical: bool) -> f64 {
    let tile = lattice.sizes().tile();
    let across = i64::from(if vertical { tile.x } else { tile.y });
    (tuning::ALLEY_WIDTH_TILES * across) as f64 / 2.0
}

/// One step into the alley from its mouth at `at_start`'s end.
fn into_the_alley(vertical: bool, at_start: bool) -> Cell {
    let inward = if vertical { Cell::DOWN } else { Cell::RIGHT };
    if at_start { inward } else { -inward }
}

/// The one-tile-deep rect a round body at one end of an alley stands in: the end row, or the one a tile deeper where a body
/// at the end row would overlap one of `doors`. A door of the main road stands two tiles in from the junction, and where
/// houses are two rows deep an alley opens right beside it.
fn alley_mouth_body_rect(
    map: &CityMap,
    alley: CellRect,
    vertical: bool,
    at_start: bool,
    doors: &[EventPlan],
) -> CellRect {
    let mut mouth = alley_mouth_rect(alley, vertical, at_start);
    let at = map.grid().rect_of(mouth).center();
    let reach = alley_mouth_body_reach(map.lattice(), vertical);
    let is_in_the_way = |door: &EventPlan| {
        if door.stands_on_its_ground() {
            door.body_ground().overlaps(&ShutGround::disc(at, reach))
        } else {
            door.obstructs_within() > 0.0
                && at.distance_to(door.placed_at()) < door.obstructs_within() + reach
        }
    };
    if doors.iter().any(is_in_the_way) {
        mouth.position += into_the_alley(vertical, at_start);
    }
    mouth
}

/// The body of `row`, which fills an alley from wall to wall, begun at the outer edge of `mouth`: what is longer than the
/// mouth goes on into the alley and not out of it. Its front looks out of the alley, at whoever comes along the street.
fn filling_from(
    map: &CityMap,
    mouth: CellRect,
    vertical: bool,
    at_start: bool,
    row: &Rc<EventDef>,
) -> EventPlan {
    let out = if vertical { Vec2::UP } else { Vec2::LEFT };
    let ground_of_the_mouth = map.grid().rect_of(mouth);
    let size = ground_of_the_mouth.size;
    let mut draft = row.redraft();
    draft.body = row
        .body()
        .as_wide_as(if vertical { size.x() } else { size.y() });
    let as_wide = draft.build();
    let mut centered = EventPlan::new(&as_wide, ground_of_the_mouth.center(), &[]);
    centered.face(if at_start { out } else { -out });
    let ground = centered.shut_ground().bounds(0.0);
    let before = if at_start {
        ground_of_the_mouth.position - ground.position
    } else {
        ground_of_the_mouth.end() - ground.end()
    };
    let by = if vertical {
        Vec2 {
            x: 0.0,
            y: before.y,
        }
    } else {
        Vec2 {
            x: before.x,
            y: 0.0,
        }
    };
    let mut plan = EventPlan::new(&as_wide, centered.placed_at() + by, &[]);
    plan.face(centered.faces());
    plan
}

/// The three bodies of a wall across `segment`, `tiles_in` tiles in from the mouth at `at_a`'s end: a body on each sidewalk
/// and one on the road between them.
fn a_wall_in_from_its_mouth(
    map: &CityMap,
    segment: &Segment,
    at_a: bool,
    tiles_in: i32,
    side_row: &Rc<EventDef>,
    road_row: &Rc<EventDef>,
) -> Vec<EventPlan> {
    let across = segment.is_horizontal();
    let mut mouth = segment.mouth_rect(at_a);
    let inward = if across { Cell::RIGHT } else { Cell::DOWN };
    mouth.position += inward * (if at_a { tiles_in } else { -tiles_in });
    StreetSpread::by_bands(
        map.grid().rect_of(mouth),
        across,
        segment.section(map.lattice()),
    )
    .into_iter()
    .zip(0i64..)
    .map(|(at, index)| {
        let row = if index == StreetSpread::ROAD {
            road_row
        } else {
            side_row
        };
        EventPlan::new(row, at, &[])
    })
    .collect()
}

/// The most tiles in from its mouth a wall on `segment` may stand: short of the street's other end by two tiles, and short
/// of the first alley or archway from that end by one more, since an opening before the wall would let her round it.
fn farthest_in_of_a_wall(segment: &Segment, at_a: bool, mouths: &[Vec<Cell>]) -> i32 {
    let rect = segment.tile_rect();
    let along = |of: Cell| if segment.is_horizontal() { of.x } else { of.y };
    let long = along(rect.size);
    mouths
        .iter()
        .flatten()
        .map(|tile| along(*tile) - along(rect.position))
        .map(|from_a| (if at_a { from_a } else { long - 1 - from_a }) - 2)
        .fold((long - 3).min(WALL_MOST_TILES_IN), i32::min)
        .max(0)
}

/// The wall's body on the road: `row` with no guards at its sides and as long as the road is wide. The bodies on the
/// sidewalks keep `row` as it is, guards included.
fn the_walls_road_body(row: &EventDef) -> Rc<EventDef> {
    let mut draft = row.redraft();
    draft.look = row.look().guarded_on(&[]);
    draft.body = row.body().spanning(Span::Road);
    draft.build()
}

/// What `wall` is in the way of, as one number that is greater for what matters more: 4 for a way in, 2 more for a
/// fixture's foot, 1 more for a tree's pit.
fn what_a_wall_spoils(
    map: CityNow<'_>,
    segment: &Segment,
    wall: &[EventPlan],
    house_doors: Option<&FrontPlaces>,
    mouths: &[Vec<Cell>],
) -> i64 {
    let at_a_way_in = wall
        .iter()
        .any(|body| shuts_a_way_in(map, segment, body, house_doors, mouths));
    let over_a_foot = wall.iter().any(|body| {
        map.fixtures()
            .has_a_foot_under(&BodyStance::of_plan(&map, body).pieces())
    });
    let in_a_pit = wall.iter().any(|body| stands_in_a_pit(map, body));
    4 * i64::from(at_a_way_in) + 2 * i64::from(over_a_foot) + i64::from(in_a_pit)
}

/// Whether the ground of `body` lies over a street tree's pit, for a row that keeps off them. The old
/// `FixtureGroundRule.stands_in_a_pit()`.
fn stands_in_a_pit(map: CityNow<'_>, body: &EventPlan) -> bool {
    let row = body.row();
    if !row.has_a_body() || row.stands_in_ranks() || !row.body().keeps_off_tree_pits() {
        return false;
    }
    let stance = BodyStance::of(&map, row, body.placed_at(), body.faces());
    let ground = if row.body().stands_on_its_ground() {
        stance.parked_ground()
    } else {
        stance.ground_it_covers().bounds(0.0)
    };
    map.fixtures().has_a_pit_under(ground)
}

/// Whether `body`, on `segment`, leaves her no place before a way in: a house's door, or the mouth of an alley or an
/// archway.
pub fn shuts_a_way_in(
    map: CityNow<'_>,
    segment: &Segment,
    body: &EventPlan,
    house_doors: Option<&FrontPlaces>,
    mouths: &[Vec<Cell>],
) -> bool {
    let radius = tuning::PLAYER_BODY_RADIUS;
    let ground = body.body_ground();
    if let Some(doors) = house_doors.filter(|_| segment.is_horizontal()) {
        let around = ground.bounds(radius);
        let front = map.grid().rect_of(segment.tile_rect()).position.y();
        let at = Vec2::new(around.center().x(), front);
        if doors
            .near(at, around.size.x() * 0.5)
            .into_iter()
            .any(|x| ground.is_within(Vec2::new(x, front + radius), radius))
        {
            return true;
        }
    }
    mouths.iter().any(|mouth| {
        mouth
            .iter()
            .all(|tile| ground.is_within(map.tile_to_world(*tile), radius))
    })
}

/// The mouths of the alleys and archways that open onto `segment`, each as the tiles of the street before it.
pub fn mouths_onto(map: CityNow<'_>, segment: &Segment) -> Vec<Vec<Cell>> {
    let rect = segment.tile_rect();
    let (along, across, long) = if segment.is_horizontal() {
        (Cell::RIGHT, Cell::DOWN, rect.size.x)
    } else {
        (Cell::DOWN, Cell::RIGHT, rect.size.y)
    };
    let far_side = rect.position + across * (rect.size - Cell::ONE);
    let mut found = Vec::new();
    for (first, to_the_house) in [(rect.position, -across), (far_side, across)] {
        let mut mouth = Vec::new();
        for n in 0..=long {
            let before_it = first + along * n;
            if n < long && Tile::is_alley(map.tile_at(before_it + to_the_house)) {
                mouth.push(before_it);
            } else if !mouth.is_empty() {
                found.push(std::mem::take(&mut mouth));
            }
        }
    }
    found
}

#[cfg(test)]
mod tests;
