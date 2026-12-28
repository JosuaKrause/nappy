//! Where a row stands: its body on the ground it takes, the sidewalk and the street it shares with her, and how long
//! it is on each street.

use super::{
    EventCatalogue, Street, at_another_speed, catalogue, catalogue_on, every, every_lattice, game,
    keeps_its_contracts, row, streets, the_players_streets,
};
use crate::body_spec::Lie;
use crate::event_def::{HEAT_HUNTS_LEVEL, Look};
use crate::placement_ground::Kind as Ground;
use crate::sidewalk_stance::SidewalkStance;
use crate::{EventDef, EventDraft, HuntSpec, LookSpec};
use base::floats::{is_equal_approx, maxf};
use base::{Cell, GroundShape, StreetLattice, StreetSection, TileGrid, TileType, Vec2, tuning};
use std::rc::Rc;

/// The rows whose picture is a spread across a street; the protest and the firefight stand along theirs instead.
const SPREAD_LOOKS: [Look; 8] = [
    Look::Roadblock,
    Look::ClosingRoadblock,
    Look::Barricade,
    Look::BurntShell,
    Look::Protest,
    Look::Firefight,
    Look::FallenTree,
    Look::CarAccident,
];

/// The middle of a tile on the road of a street of `lattice` running up the screen where `up`, between two crossings.
pub(super) fn on_a_road(lattice: &StreetLattice, up: bool) -> Vec2 {
    let street = lattice.streets(up);
    let road = street.start_of(1) + street.road_start();
    let block = lattice.streets(!up).end_of(1) + 2;
    let (x, y) = if up { (road, block) } else { (block, road) };
    lattice.grid().middle_of(Cell::new(x as i32, y as i32))
}

#[test]
fn a_row_says_it_is_a_spread_exactly_when_its_picture_is_one() {
    for row in every(&catalogue()) {
        let expected = SPREAD_LOOKS.contains(&row.picture())
            && row.picture() != Look::Protest
            && row.picture() != Look::Firefight;
        assert_eq!(row.body().lies() == Lie::Spread, expected, "{}", row.id());
    }
}

/// Being a spread is the row's own data: a spread's picture does not make a row one, and a new body or field leaves a
/// barricade one.
#[test]
fn a_spread_is_the_bodys_own_and_no_picture_makes_it() {
    let lattice = game();
    let nothing = EventDraft::new("", &lattice).build();
    assert_ne!(nothing.body().lies(), Lie::Spread);
    let mut pictured = EventDraft::new("", &lattice);
    pictured.look = LookSpec::of(Look::Barricade);
    assert_ne!(pictured.build().body().lies(), Lie::Spread);
    let barricade = row(&catalogue(), "barricade");
    let mut reshaped = barricade.redraft();
    reshaped.body = barricade.body().reshaped(GroundShape::band(22.0));
    reshaped.field = barricade.field().holding_to(15.0).reaching(90.0);
    assert_eq!(reshaped.build().body().lies(), Lie::Spread);
}

/// Every copy the game makes of a row has its row's body: redrafted, sent ahead, for a day and heated.
#[test]
fn a_copy_of_a_row_keeps_its_body() {
    let rows = catalogue();
    for row in every(&rows) {
        let copies = [
            row.redraft().build(),
            row.as_sent_ahead(),
            row.for_day(1),
            row.for_day(tuning::RUN_LENGTH_DAYS),
            rows.heated(&row, tuning::RESISTANCE_GOAL),
        ];
        for copy in copies {
            assert_eq!(
                format!("{:?}", copy.body()),
                format!("{:?}", row.body()),
                "{}",
                row.id()
            );
        }
    }
}

/// A spread is drawn as wide as `obstructs_within()` says and is centered on its band, so its width is a promise
/// about where she can walk on the sidewalk, or on the road, that it is put down on. A body that takes its length
/// from its street is as long as the street says, which the cases about spanning rows hold.
#[test]
fn a_spread_body_fits_the_ground_it_stands_on() {
    let lattice = game();
    let sidewalk = lattice.narrowest_sidewalk_px() * 0.5;
    let road = [lattice.up(), lattice.across()]
        .iter()
        .filter_map(|street| street.lane(street.road_start()))
        .fold(f64::INFINITY, |nearest, lane| nearest.min(lane.line()));
    let mut checked = 0;
    for row in every(&catalogue()) {
        if !SPREAD_LOOKS.contains(&row.picture()) || row.body().spans_a_street() {
            continue;
        }
        let half = maxf(11.0, row.obstructs_within());
        for tile in row.ground_kinds() {
            let clearance = match tile {
                TileType::Sidewalk => sidewalk,
                TileType::Road | TileType::Crossing => road,
                _ => continue,
            };
            checked += 1;
            assert!(
                half <= clearance,
                "{} draws {:.0}px wide where {tile:?} clears {:.0}px",
                row.id(),
                half * 2.0,
                clearance * 2.0
            );
        }
    }
    assert!(checked > 0);
}

/// The dug-up sidewalk is in the way on both its lanes.
#[test]
fn a_centered_fence_reaches_past_both_edges_of_its_sidewalk() {
    let lattice = game();
    let fence = row(&catalogue(), "construction");
    let half_band = (lattice.sidewalk() * tuning::TILE_SIZE) as f64 * 0.5;
    assert!(
        fence.obstructs_within() + tuning::PLAYER_BODY_RADIUS > half_band,
        "construction leaves a lane"
    );
}

/// The row that closes its street says so and stands mid-street, not at its kerb.
#[test]
fn the_closing_roadblock_stands_mid_street() {
    let closing = row(&catalogue(), "closing_roadblock");
    assert!(closing.stands_mid_street() && !closing.stands_at_its_kerb());
}

/// How far a row that spans its street reaches either way on `street`: the roadblock half the street less a
/// sidewalk's from its kerb, the closing one half the street from its middle, and the boom half the road.
fn spanning_reach(id: &str, street: &StreetSection) -> f64 {
    match id {
        "roadblock" => (street.width_px() - street.sidewalk_px()) * 0.5,
        "closing_roadblock" => street.width_px() * 0.5,
        _ => street.road_px() * 0.5,
    }
}

/// A row that spans its street is as long as the street it stands on, whichever direction runs; the row the catalogue
/// holds is the one for the widest, and a junction box keeps it.
#[test]
fn what_spans_a_street_is_as_long_as_its_street_is_wide() {
    for lattice in every_lattice() {
        let rows = catalogue_on(&lattice);
        for id in ["roadblock", "closing_roadblock", "checkpoint_gate"] {
            let catalogue_row = row(&rows, id);
            let widest = lattice.streets(lattice.up().width_px() >= lattice.across().width_px());
            for up in [true, false] {
                let street = lattice.streets(up);
                let standing = catalogue_row.on_the_street_at(on_a_road(&lattice, up));
                let expected = spanning_reach(id, street);
                assert!(
                    is_equal_approx(standing.obstructs_within(), expected),
                    "{id} on {} tiles reaches {:.0}px, not {expected:.0}px",
                    street.width(),
                    standing.obstructs_within()
                );
                assert_eq!(
                    is_equal_approx(
                        catalogue_row.obstructs_within(),
                        standing.obstructs_within()
                    ),
                    is_equal_approx(expected, spanning_reach(id, widest)),
                    "{id}: the catalogue's row is not the widest street's"
                );
            }
            let middle = lattice
                .grid()
                .middle_of(lattice.box_rect(Cell::ONE).center());
            let junction = catalogue_row.on_the_street_at(middle);
            assert!(
                is_equal_approx(
                    junction.obstructs_within(),
                    catalogue_row.obstructs_within()
                ),
                "{id} in a junction box"
            );
        }
    }
}

/// A row written for the widest street is written for the one widest in px, not the one of most tiles.
#[test]
fn the_widest_street_is_the_one_widest_in_px() {
    for lattice in [
        streets(10, 2, Street::in_px(3, 80, 104), Street::in_px(2, 72, 96)),
        streets(10, 2, Street::in_px(2, 72, 96), Street::in_px(3, 80, 104)),
    ] {
        let closing = row(&catalogue_on(&lattice), "closing_roadblock");
        assert_eq!(closing.obstructs_within(), 132.0, "closing_roadblock");
    }
}

/// Every row keeps its contract on both kinds of street, cold and at the heats that turn it into a hunter, since its
/// length there moves how near she comes to it.
#[test]
fn every_row_is_fair_on_both_kinds_of_street() {
    let lattice = game();
    let timing = EventCatalogue::shipped_charger_timing();
    let mut refitted = 0;
    for row in every(&catalogue()) {
        for level in [0, HEAT_HUNTS_LEVEL, tuning::RESISTANCE_GOAL] {
            let hot = row.at_heat(level, &timing);
            for up in [true, false] {
                let standing = hot.on_the_street_at(on_a_road(&lattice, up));
                refitted += i64::from(!Rc::ptr_eq(&standing, &hot));
                keeps_its_contracts(&standing);
            }
        }
    }
    assert!(refitted > 0, "some rows are another length on one of them");
}

#[test]
fn a_crash_is_two_cars_solid_inside_the_street_it_closes() {
    let crash = row(&catalogue(), "car_accident");
    assert_eq!(crash.body().declared_pieces().len(), 2, "car_accident");
    assert!(
        crash.solid_reach() < crash.obstructs_within(),
        "car_accident"
    );
    // Every planner clears the disc the crash closes and knows nothing of who stands in it, so on either kind of
    // street nobody looking on may stand outside it.
    let lattice = game();
    for runs_up in [false, true] {
        let closed = crash.body().on_a_street_of(lattice.streets(runs_up));
        for one in crate::car_crash::people() {
            let reach = one.middle_on(runs_up).length() + one.shape_on(runs_up).reach();
            assert!(reach <= closed.obstructs_within(), "{reach}");
        }
    }
}

#[test]
fn every_other_row_is_one_body_solid_as_far_as_it_closes_ground() {
    for row in every(&catalogue()) {
        if row.body().declared_pieces().len() > 1 {
            continue;
        }
        let expected = usize::from(row.ground_shape().is_some());
        assert_eq!(row.body().pieces().len(), expected, "{}", row.id());
        if row.obstructs_within() > 0.0 {
            assert!(
                is_equal_approx(row.solid_reach(), row.obstructs_within()),
                "{} is solid to {:.1}px and closes {:.1}px",
                row.id(),
                row.solid_reach(),
                row.obstructs_within()
            );
        }
    }
}

/// The hole a burst leaves stops a car on its own lane's tile and no other, so the other lane stays open.
#[test]
fn the_explosions_crater_leaves_the_other_lane() {
    let rows = catalogue();
    let left = row(&rows, "finale_explosion").leaves_behind();
    let crater = row(&rows, left);
    let at = Vec2::new(
        10.5 * tuning::TILE_SIZE as f64,
        7.5 * tuning::TILE_SIZE as f64,
    );
    let tiles = crater
        .ground_shape()
        .map(|shape| shape.tiles_under(&TileGrid::even(), at, Vec2::new(1.0, 0.0)))
        .unwrap_or_default();
    assert!(crater.has_a_body(), "{left}");
    assert_eq!(tiles, [Cell::new(10, 7)], "{left}");
}

/// A row whose picture is on the building behind it puts no body and no shadow on the sidewalk, or the invisible body
/// in front of it would lie about where she can walk.
#[test]
fn a_row_drawn_on_a_building_stands_nothing_on_the_sidewalk() {
    let rows = catalogue();
    for id in ["burning_building", "burnt_shell"] {
        let row = row(&rows, id);
        assert!(
            row.obstructs_within() <= 0.0 && row.solid_reach() <= 0.0,
            "{id} has a body"
        );
        assert!(!row.look().casts_a_shadow(), "{id} casts a shadow");
    }
}

/// What is drawn in the world carries a shape, and what closes ground closes exactly as far as that shape reaches,
/// in every row and every heated copy.
#[test]
fn every_row_agrees_with_its_shape() {
    let rows = catalogue();
    let mut obstructing = 0;
    for row in every(&rows) {
        for level in 0..EventCatalogue::heat_levels() {
            let hot = rows.heated(&row, level);
            let named = hot.id();
            if hot.look().is_drawn_in_the_world() {
                assert!(hot.ground_shape().is_some(), "{named} at heat {level}");
            }
            if hot.obstructs_within() <= 0.0 {
                continue;
            }
            obstructing += 1;
            let reach = if hot.body().loops_as().is_empty() {
                hot.ground_shape().map(|shape| shape.reach())
            } else {
                let on = |up| hot.body().shape_on(up).map_or(0.0, |shape| shape.reach());
                Some(maxf(on(false), on(true)))
            };
            assert!(
                reach.is_some_and(|reach| is_equal_approx(reach, hot.obstructs_within())),
                "{named} at heat {level}: closes {:.1}px, shaped {reach:?}",
                hot.obstructs_within()
            );
        }
    }
    assert!(obstructing > 0);
}

/// A spread that closed the whole sidewalk as a disc still closes it as a capsule.
#[test]
fn every_spread_row_that_shuts_a_sidewalk_still_fills_it() {
    let half_band = game().narrowest_sidewalk_px() * 0.5;
    let mut checked = 0;
    for row in every(&catalogue()) {
        if !SPREAD_LOOKS.contains(&row.picture())
            || row.obstructs_within() + tuning::PLAYER_BODY_RADIUS <= half_band
        {
            continue;
        }
        checked += 1;
        let across = row
            .ground_shape()
            .map_or(0.0, |shape| shape.rounding_radius());
        assert!(
            across + tuning::PLAYER_BODY_RADIUS > half_band,
            "{} no longer fills its sidewalk",
            row.id()
        );
    }
    assert!(checked > 0);
}

/// Whatever moves and emits is a point to its field: a moving segment lies inside its own core.
#[test]
fn a_moving_segment_lies_inside_its_core() {
    let mut checked = 0;
    for row in every(&catalogue()) {
        let Some(shape) = row.ground_shape().filter(|shape| shape.is_segment()) else {
            continue;
        };
        if row.peak() <= 0.0 {
            continue;
        }
        checked += 1;
        if row.moves() || row.pursues() {
            assert!(shape.reach() <= row.core_within(), "{}", row.id());
        }
    }
    assert!(checked >= 1);
}

#[test]
fn every_row_may_stand_on_a_sidewalk_of_the_players_streets() {
    for row in every(&catalogue_on(&the_players_streets())) {
        assert_eq!(SidewalkStance::refusal_of(&row), "", "{}", row.id());
    }
}

/// `row` with its field reaching `outer` px.
fn widened(row: &EventDef, outer: f64) -> Rc<EventDef> {
    let mut draft = row.redraft();
    draft.field = row.field().reaching(outer);
    draft.build()
}

/// A walker slower than she, coming down her sidewalk, is not heard at the far column of her line, so she can cross
/// to it and meet nothing: at every heat. A car on the carriageway is not held, however far it is heard.
#[test]
fn a_slow_row_down_her_sidewalk_is_not_heard_at_the_far_column() {
    let rows = catalogue();
    let lattice = game();
    let walker = row(&rows, "dog_walker");
    let far_column =
        [lattice.up(), lattice.across()]
            .iter()
            .fold(f64::INFINITY, |nearest, street| {
                let column = street.width_px()
                    - street.frontage_tile_px() * 0.5
                    - street.px_of(street.road_start());
                nearest.min(column)
            });
    for level in 0..EventCatalogue::heat_levels() {
        let hot = rows.heated(&walker, level);
        assert!(
            !hot.is_heard_at_the_far_column(),
            "dog_walker at heat {level} reaches {:.1}px of {far_column:.1}px",
            hot.line_reach()
        );
    }
    let mut low = walker.field().heard_within();
    let mut high = far_column * 4.0;
    for _ in 0..40 {
        let middle = (low + high) * 0.5;
        if widened(&walker, middle).is_heard_at_the_far_column() {
            high = middle;
        } else {
            low = middle;
        }
    }
    let (held, free) = (widened(&walker, high), widened(&walker, low));
    assert!(held.is_heard_at_the_far_column() && !free.is_heard_at_the_far_column());
    assert!(high - low < 0.01);
    assert!(free.line_reach() < far_column && held.line_reach() >= far_column);
    let mut at_her_pace = held.redraft();
    at_her_pace.route = at_another_speed(walker.route(), tuning::WALK_SPEED);
    assert!(!at_her_pace.build().is_heard_at_the_far_column());
    let car = widened(&row(&rows, "police_patrol"), far_column * 4.0);
    assert!(car.keeps_to_the_carriageway() && car.line_reach() >= far_column);
    assert!(!car.is_heard_at_the_far_column(), "police_patrol");
}

/// The far column is 150 px from the curb on a street across and 188 on one up, so a row on foot down her sidewalk is
/// held from 150; a reach that far takes the far lane of her sidewalk; what fills a sidewalk is as wide as it; and
/// the leaf blower's loud core covers the wider one.
#[test]
fn a_reach_is_held_to_the_street_that_binds() {
    let rows = catalogue_on(&the_players_streets());
    let walker = row(&rows, "dog_walker");
    for (reach, held) in [(149.0, false), (150.5, true), (187.0, true)] {
        let (mut low, mut high) = (1.0, reach * 8.0);
        for _ in 0..40 {
            let middle = (low + high) * 0.5;
            if widened(&walker, middle).line_reach() < reach {
                low = middle;
            } else {
                high = middle;
            }
        }
        let wide = widened(&walker, high);
        assert_eq!(wide.is_heard_at_the_far_column(), held, "{reach}px");
        assert!(wide.reaches_the_far_lane(), "{reach}px");
    }
    let site = row(&rows, "construction");
    assert_eq!(site.body().half_across_its_street(false), 36.0);
    assert_eq!(site.body().half_across_its_street(true), 40.0);
    assert_eq!(row(&rows, "leaf_blower").field().core_reach(), 80.0);
}

#[test]
fn every_row_is_weighed_only_on_ground_it_stands_on() {
    for row in every(&catalogue()) {
        assert!(
            !row.is_weighed_on_ground_it_cannot_stand_on(),
            "{}",
            row.id()
        );
    }
    let mut stray = EventDraft::new("bad", &game());
    stray.ground(&[TileType::Sidewalk]);
    stray.weighed_on(Ground::Alley, 0.5);
    assert!(stray.build().is_weighed_on_ground_it_cannot_stand_on());
}

#[test]
fn a_copy_of_a_row_keeps_its_weights_on_the_grounds() {
    let rows = catalogue();
    let grounds = [
        Ground::Street,
        Ground::Junction,
        Ground::Alley,
        Ground::Open,
    ];
    let mut pressing = EventDraft::new("pressing", &game());
    pressing.ground(&[TileType::Sidewalk]);
    pressing.hunts = Some(HuntSpec::pressing());
    pressing.weighed_on(Ground::Street, 0.25);
    let pressing = pressing.build();
    let dog = row(&rows, "charging_dog");
    let copies = [
        (Rc::clone(&dog), dog.for_day(4)),
        (
            Rc::clone(&pressing),
            pressing.at_heat(tuning::RESISTANCE_GOAL, &rows.charger_timing()),
        ),
    ];
    for (row, copy) in copies {
        assert!(!Rc::ptr_eq(&row, &copy), "{}", row.id());
        assert!(
            grounds
                .iter()
                .any(|ground| row.weight_on(*ground) > 0.0 && row.weight_on(*ground) < 1.0),
            "{}",
            row.id()
        );
        for ground in grounds {
            assert_eq!(
                copy.weight_on(ground),
                row.weight_on(ground),
                "{}",
                row.id()
            );
        }
    }
}

/// What shuts a street from house to house is as wide as the street it stands on, one running across and one running up,
/// so that nobody walks round it and it stands in no house.
#[test]
fn a_row_that_fills_its_street_is_as_wide_as_that_street() {
    for lattice in every_lattice() {
        let mut found = 0;
        for row in every(&catalogue_on(&lattice)) {
            if row.body().loops_as().is_empty() {
                continue;
            }
            found += 1;
            for runs_up in [false, true] {
                let shape = row.body().shape_on(runs_up).expect("it is solid");
                let wide = lattice.streets(runs_up).width_px();
                let across = shape.rect_half_extents().y() * 2.0;
                assert!(is_equal_approx(across, wide), "{}: {across}", row.id());
            }
        }
        assert_eq!(found, 3, "the water main, the fence and the fallen front");
    }
}
