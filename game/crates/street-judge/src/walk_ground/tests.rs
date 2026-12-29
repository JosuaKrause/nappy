//! The escape's walk stays joined past what stands.

use super::WalkGround;
use crate::drawn::{Street, a_street_with, an_escape};
use base::{Cell, CellRect, GroundShape, TileType, Vec2, tuning};
use facts::{BodyStance, CityDraft, EventPlan, WorldMap};

/// The block south of the street the walk goes along, with an alley one tile wide down into it.
const BLOCK: Cell = Cell::new(7, 7);

fn alley(draft: &CityDraft) -> CellRect {
    let block = draft.so_far().map.lattice().block_rect(BLOCK);
    CellRect::new(block.position.x + 4, block.position.y, 1, block.size.y)
}

fn down_the_alley(street: &Street, along: i32) -> Cell {
    let block = street.map.lattice().block_rect(BLOCK);
    Cell::new(block.position.x + 4, block.position.y + along)
}

fn accepts(street: &Street, walk: &facts::DayWalk, along: i32) -> bool {
    let candidate = street.plan("skip", down_the_alley(street, along));
    let standing: [EventPlan; 0] = [];
    WalkGround::new(street.city(), &standing, walk).accepts(street.city(), &candidate)
}

#[test]
fn nothing_cuts_a_way_that_was_there_though_every_sidewalk_stays_open() {
    let through = a_street_with(|draft| {
        let way = alley(draft);
        draft.fill_rect(way, TileType::Alley);
    });
    let walk = an_escape(&through);
    assert!(
        !accepts(&through, &walk, 5),
        "the alley is the only way past"
    );
    let shut = a_street_with(|_| {});
    assert!(shut.city().tile_at(down_the_alley(&shut, 5)) != TileType::Alley);
}

#[test]
fn an_end_of_the_walk_is_not_shut_into_a_pocket() {
    let street = a_street_with(|draft| {
        let way = alley(draft);
        let pocket = CellRect::new(way.position.x, way.position.y, 1, 8);
        draft.fill_rect(pocket, TileType::Alley);
    });
    let mut walk = an_escape(&street);
    assert!(accepts(&street, &walk, 5), "a dead end nobody has to reach");
    let at = street.city().tile_to_world(down_the_alley(&street, 7));
    if let facts::DayWalk::Escape(escape) = &mut walk {
        escape.ends.push(at);
    }
    assert!(!accepts(&street, &walk, 5));
}

#[test]
fn what_moves_is_traffic_and_closes_nothing() {
    let street = a_street_with(|draft| {
        let way = alley(draft);
        draft.fill_rect(way, TileType::Alley);
    });
    let walk = an_escape(&street);
    let at = street.city().tile_to_world(down_the_alley(&street, 5));
    // A cart, and the same cart under way.
    let cart = street.row("food_cart");
    let mut draft = cart.redraft();
    draft.route = street.row("chatting_mother").route().clone();
    let pushed = draft.build();
    assert!(pushed.moves() && pushed.obstructs_within() > 0.0);
    let none: [EventPlan; 0] = [];
    let mut ground = WalkGround::new(street.city(), &none, &walk);
    assert!(!ground.accepts(street.city(), &EventPlan::new(&cart, at, &[])));
    assert!(ground.accepts(street.city(), &EventPlan::new(&pushed, at, &[])));
}

#[test]
fn the_ground_a_catch_shuts_and_what_is_left_behind_count_as_standing() {
    let street = a_street_with(|draft| {
        let way = alley(draft);
        draft.fill_rect(way, TileType::Alley);
    });
    let walk = an_escape(&street);
    // Neither has a body of its own that fills the alley.
    assert!(!accepts_row(&street, &walk, "alley_robbery"));
    assert!(!accepts_row(&street, &walk, "finale_explosion"));
    // A gap narrower than she is beside it, on either side.
    for off in [-1.0, 0.0, 1.0] {
        let at = street.city().tile_to_world(down_the_alley(&street, 5));
        let plan = EventPlan::new(
            &street.row("loudspeaker"),
            at + base::Vec2::new(off, 0.0),
            &[],
        );
        let none: [EventPlan; 0] = [];
        let mut ground = WalkGround::new(street.city(), &none, &walk);
        assert!(!ground.accepts(street.city(), &plan), "{off}");
    }
}

fn accepts_row(street: &Street, walk: &facts::DayWalk, id: &str) -> bool {
    let at = street.city().tile_to_world(down_the_alley(street, 5));
    let plan = EventPlan::new(&street.row(id), at, &[]);
    let none: [EventPlan; 0] = [];
    WalkGround::new(street.city(), &none, walk).accepts(street.city(), &plan)
}

#[test]
fn her_middle_stands_no_nearer_a_wall_than_she_is_wide() {
    let street = a_street_with(|draft| {
        let way = alley(draft);
        draft.fill_rect(way, TileType::Alley);
    });
    let walk = an_escape(&street);
    let none: [EventPlan; 0] = [];
    let mut ground = WalkGround::new(street.city(), &none, &walk);
    let tile = down_the_alley(&street, 5);
    let middle = street.city().tile_to_world(tile);
    let place = |x: f64| {
        Cell::new(
            (x / super::STEP).round() as i32,
            (middle.y() / super::STEP).round() as i32,
        )
    };
    assert!(ground.she_fits(street.city(), place(middle.x())));
    // The alley's own edges: its tile is open there, and the building beside it is not.
    for off in -20..=20 {
        let at = place(middle.x() + f64::from(off));
        let x = at.to_vec2().x() * super::STEP;
        let clear = base::tuning::PLAYER_BODY_RADIUS - 1.0;
        let is_the_alleys = |x: f64| {
            street
                .city()
                .world_to_tile(base::Vec2::new(x, middle.y()))
                .x
                == tile.x
        };
        let fits = is_the_alleys(x - clear) && is_the_alleys(x + clear);
        assert_eq!(ground.she_fits(street.city(), at), fits, "{x}");
    }
}

#[test]
fn the_discs_over_a_long_piece_leave_none_of_it_bare_and_reach_little_past_it() {
    let shapes = [
        GroundShape::segment(40.0, 10.0),
        GroundShape::rect(Vec2::new(60.0, 8.0)),
        GroundShape::rect(Vec2::new(8.0, 60.0)),
    ];
    for shape in shapes {
        let half = if shape.is_rect() {
            shape.rect_half_extents()
        } else {
            Vec2::new(
                shape.spine_half_length() + shape.rounding_radius(),
                shape.rounding_radius(),
            )
        };
        let discs = super::Held::new(Vec2::ZERO, shape, Vec2::RIGHT).discs();
        for (x, y) in (-20..=20).flat_map(|x| (-20..=20).map(move |y| (x, y))) {
            let at = Vec2::new(
                half.x() * f64::from(x) / 20.0,
                half.y() * f64::from(y) / 20.0,
            );
            let is_on_it =
                shape.is_rect() || shape.distance_to_spine(at) <= shape.rounding_radius();
            let is_under = |disc: &base::Disc| disc.middle.distance_to(at) <= disc.radius() + 0.001;
            assert!(!is_on_it || discs.iter().any(is_under), "{at:?}");
        }
        let narrow = base::floats::minf(half.x(), half.y());
        let close = narrow + super::STEP * 0.5;
        assert!(discs.iter().all(|disc| disc.radius() <= close));
    }
}

#[test]
fn what_leaves_a_way_round_it_in_the_open_is_taken() {
    let street = a_street_with(|_| {});
    let walk = an_escape(&street);
    let none: [EventPlan; 0] = [];
    let mut ground = WalkGround::new(street.city(), &none, &walk);
    let width = street.map.lattice().across().width() as i32;
    let tile = street.tile(crate::drawn::far_off(), 9, width / 2);
    assert!(ground.accepts(street.city(), &street.plan("food_cart", tile)));
}

#[test]
fn a_way_round_is_looked_for_a_step_past_what_the_candidate_takes() {
    let at = a_street_with(|_| {}).tile(crate::drawn::far_off(), 8, 0);
    let street = a_street_with(|draft| {
        draft.set_tile(at + Cell::new(0, 4), TileType::Building);
    });
    let walk = an_escape(&street);
    let none: [EventPlan; 0] = [];
    let mut ground = WalkGround::new(street.city(), &none, &walk);
    // A stall south of a lone wall: the step west of the wall that leads round it lies just outside what the stall takes.
    let beside = street.city().tile_to_world(at) + Vec2::new(57.0, 157.0);
    let stall = EventPlan::new(&street.row("market_stall"), beside, &[]);
    assert!(ground.accepts(street.city(), &stall));
}

/// A roadblock keeps her off more than its band: the reach of its guard's catch stands with it, round where the band does,
/// so that a sidewalk left open past the concrete and not past the man is no sidewalk left open.
#[test]
fn a_roadblock_holds_its_guards_catch_with_its_band() {
    let street = a_street_with(|_| {});
    let row = street.rows.escape_roadblock();
    let at = street
        .city()
        .tile_to_world(street.tile(crate::drawn::far_off(), 9, 0));
    let plan = EventPlan::new(&row, at, &[]);
    let band = BodyStance::of_plan(&street.city(), &plan);
    let held = super::held_by(street.city(), &plan);
    let (catch, pieces) = held.split_last().expect("it holds ground");
    assert_eq!(pieces.len(), band.pieces().len());
    assert_eq!(catch.center, band.center());
    let reach = plan.catch_shuts_within();
    assert!(reach > tuning::PLAYER_BODY_RADIUS);
    for step in 0..16 {
        let way = Vec2::new(1.0, 0.0).rotated(f64::from(step) / 16.0 * std::f64::consts::TAU);
        assert!(
            catch.stops_her_at(band.center() + way * (reach - 1.0)),
            "{step}"
        );
        assert!(
            !catch.stops_her_at(band.center() + way * (reach + 1.0)),
            "{step}"
        );
    }
}
