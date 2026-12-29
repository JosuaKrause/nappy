//! What shuts a sidewalk shuts it and what leaves a lane leaves one, for every body a day stands on one: on streets
//! running up the screen and across it, on both sidewalks, on the game's streets and on the widths the player chose.
//! The rules of the old `tests/test_sidewalk_is_shut.gd`, measured as the widest strip the bodies leave her: the
//! rows say where they are placed, facts where a body stands, and the seals what they stand.
//!
//! How the dawn reads the same bodies is `street-judge`'s (`bands/tests.rs`).

use super::*;
use crate::drawn::{City, city_on, city_with_trees_on, key, lattice, rows_on};
use crate::pictures::{FALLEN_TREE_SEAL_ID, candidates};
use base::tuning::PLAYER_BODY_RADIUS;
use base::{
    BlockerRole, Cell, CellRect, CitySizes, Rect, StreetLattice, StreetSizes, TileType, Vec2,
};
use facts::{BodyStance, EventPlan, WorldMap};
use rows::event_def::Pavement;
use rows::event_rules::role_for;
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

/// She fits through a strip this wide, in px.
const HER_WIDTH: f64 = 2.0 * PLAYER_BODY_RADIUS;

/// Square blocks of ten tiles with two tiles of sidewalk, and the px of a sidewalk and a road of each direction.
fn of(road: (i64, i64), up: (i64, i64), across: (i64, i64)) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let sizes = CitySizes::new(
        Cell::ONE * 10,
        Cell::ONE * 32,
        &StreetSizes::new(up.0, up.1, 2, road.0),
        &StreetSizes::new(across.0, across.1, 2, road.1),
        game.house_rows(),
        game.archways(),
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

/// The widths the player chose by eye (inbox #2425 and #2434): sidewalks of 80 px and a road of 128 up the screen,
/// 72 and 96 across it.
fn the_players_streets() -> StreetLattice {
    of((3, 2), (80, 128), (72, 96))
}

struct Streets {
    city: City,
    rows: EventCatalogue,
}

fn streets(lattice: StreetLattice) -> Streets {
    Streets {
        rows: rows_on(&lattice),
        city: city_on(lattice, |_| {}),
    }
}

fn spanning() -> [Streets; 2] {
    [streets(lattice()), streets(the_players_streets())]
}

/// A street of a block away from her door and the main road, running up the screen or across it.
fn street(city: &City, runs_up: bool) -> Segment {
    city.street(3, 2, runs_up)
}

/// The low and the high edge of one sidewalk, in px from its street's low edge.
fn edges(city: &City, segment: &Segment, high: bool) -> (f64, f64) {
    let lattice = city.map().lattice();
    let section = if segment.is_horizontal() {
        lattice.across()
    } else {
        lattice.up()
    };
    let low = if high {
        section.px_of(section.road_end())
    } else {
        0.0
    };
    (low, low + section.sidewalk_px())
}

fn width_of(city: &City, segment: &Segment) -> f64 {
    let ground = city.now().tile_rect_to_world(segment.tile_rect());
    f64::from(if segment.is_horizontal() {
        ground.size.y
    } else {
        ground.size.x
    })
}

/// The widest strip between `from` and `to` across the street that no piece of the bodies covers, in px.
fn widest(city: &City, segment: &Segment, bodies: &[EventPlan], (from, to): (f64, f64)) -> f64 {
    let ground = city.now().tile_rect_to_world(segment.tile_rect());
    let across = if segment.is_horizontal() {
        Vec2::DOWN
    } else {
        Vec2::RIGHT
    };
    let mut taken: Vec<(f64, f64)> = bodies
        .iter()
        .flat_map(|body| BodyStance::of_plan(&city.now(), body).pieces())
        .map(|piece| {
            let shape = piece.ground_shape();
            let along = piece.axis().dot(across).abs();
            let half = if shape.is_rect() {
                let reach = shape.rect_half_extents();
                along * reach.x() + piece.axis().orthogonal().dot(across).abs() * reach.y()
            } else {
                along * shape.spine_half_length() + shape.rounding_radius()
            };
            let middle = (piece.center() - ground.position).dot(across);
            (middle - half, middle + half)
        })
        .collect();
    taken.sort_by(|a, b| a.0.total_cmp(&b.0));
    let (mut covered_to, mut widest) = (from, 0.0_f64);
    for (low, high) in taken {
        widest = widest.max(low.min(to) - covered_to);
        covered_to = covered_to.max(high);
    }
    widest.max(to - covered_to)
}

/// `row` stood by itself in the middle of the street's block, on the tile against the curb of one of its sidewalks,
/// or against the houses for a row that wants their side.
fn placed(city: &City, segment: &Segment, row: &Rc<EventDef>, high: bool, shift: i32) -> EventPlan {
    let lattice = city.map().lattice();
    let section = if segment.is_horizontal() {
        lattice.across()
    } else {
        lattice.up()
    };
    let mut across = section.curb_lanes()[usize::from(high)] as i32;
    if row.sidewalk_lane() == Pavement::AgainstTheBuilding {
        across = if high { section.width() as i32 - 1 } else { 0 };
    }
    let rect = segment.tile_rect();
    let tile = rect.position
        + if segment.is_horizontal() {
            Cell::new(rect.size.x / 2 + shift, across)
        } else {
            Cell::new(across, rect.size.y / 2 + shift)
        };
    let mut plan = EventPlan::new(row, city.map().grid().middle_of(tile), &[]);
    facts::park_along(&city.now(), &mut plan);
    plan
}

/// The row once in the middle of the block, and once as every other vehicle it may be.
fn one_of_each(city: &City, segment: &Segment, row: &Rc<EventDef>, high: bool) -> Vec<EventPlan> {
    let mut found = vec![placed(city, segment, row, high, 0)];
    let mut seen = vec![found[0].row().body().vehicles().to_vec()];
    for shift in [1, -1, 2, -2, 3, -3] {
        let plan = placed(city, segment, row, high, shift);
        let vehicles = plan.row().body().vehicles().to_vec();
        if !seen.contains(&vehicles) {
            seen.push(vehicles);
            found.push(plan);
        }
    }
    found
}

/// Every row a day stands still on a sidewalk as a body she cannot walk through.
fn standing_rows(rows: &EventCatalogue) -> impl Iterator<Item = &Rc<EventDef>> {
    rows.all()
        .iter()
        .filter(|row| row.has_a_body() && !row.moves() && row.stands_on(TileType::Sidewalk))
}

#[track_caller]
fn assert_shut(streets: &Streets, segment: &Segment, body: &EventPlan, high: bool) {
    let strip = widest(
        &streets.city,
        segment,
        std::slice::from_ref(body),
        edges(&streets.city, segment, high),
    );
    assert!(
        strip < HER_WIDTH,
        "{} leaves {strip} px of a sidewalk, high {high}, across {}",
        body.row_id(),
        segment.is_horizontal()
    );
}

/// Which rows are asked is the rules' own answer and never a list here: every row the scheduler keeps off her
/// routes' sidewalks that is an object or a vehicle, as every vehicle it may be.
#[test]
fn every_row_that_is_a_wall_by_its_body_shuts_its_sidewalk() {
    for streets in spanning() {
        let mut asked = 0;
        for row in standing_rows(&streets.rows) {
            if row.body().is_somebody() || role_for(row, row.own_first_day()) != BlockerRole::Wall {
                continue;
            }
            asked += 1;
            for runs_up in [true, false] {
                let segment = street(&streets.city, runs_up);
                // What backs into a wall is put against the east and west walls alone.
                if !runs_up && row.sidewalk_lane() == Pavement::AgainstTheBuilding {
                    continue;
                }
                for high in [false, true] {
                    for plan in one_of_each(&streets.city, &segment, row, high) {
                        assert_shut(&streets, &segment, &plan, high);
                    }
                }
            }
        }
        assert!(asked >= 5, "walls of objects and vehicles to ask: {asked}");
    }
}

#[test]
fn a_row_that_says_it_leaves_a_lane_leaves_one_and_is_friction() {
    for streets in spanning() {
        let mut asked = Vec::new();
        for row in standing_rows(&streets.rows).filter(|row| row.leaves_a_lane()) {
            asked.push(row.id());
            assert_eq!(
                role_for(row, row.own_first_day()),
                BlockerRole::Friction,
                "{}",
                row.id()
            );
            for runs_up in [true, false] {
                let segment = street(&streets.city, runs_up);
                for high in [false, true] {
                    let plan = placed(&streets.city, &segment, row, high, 0);
                    let strip = widest(
                        &streets.city,
                        &segment,
                        &[plan],
                        edges(&streets.city, &segment, high),
                    );
                    assert!(strip >= HER_WIDTH, "{} leaves {strip} px", row.id());
                }
            }
        }
        assert_eq!(
            asked.len(),
            2,
            "the food cart and the poster crew: {asked:?}"
        );
    }
}

/// The man with the leaf blower is narrow in the middle of his sidewalk, and what keeps her off it is what he
/// charges for.
#[test]
fn a_person_who_leaves_a_strip_shuts_his_sidewalk_by_his_noise() {
    for streets in spanning() {
        let people: Vec<&Rc<EventDef>> = standing_rows(&streets.rows)
            .filter(|row| row.body().is_somebody() && !row.leaves_a_lane())
            .collect();
        assert!(!people.is_empty());
        for row in people {
            assert!(row.reaches_the_far_lane(), "{}", row.id());
            assert_eq!(
                role_for(row, row.own_first_day()),
                BlockerRole::Wall,
                "{}",
                row.id()
            );
        }
    }
}

/// The soft and hard pictures of a day and the escape's craters, stood on a street of each direction.
fn stood(
    streets: &Streets,
    candidate: &Candidate,
    runs_up: bool,
) -> (City, Segment, Vec<EventPlan>) {
    let lattice = streets.city.map().lattice().clone();
    let city = if candidate.id == FALLEN_TREE_SEAL_ID {
        // A felled tree needs a tree to fall from.
        city_with_trees_on(lattice, &[key(3, 2, runs_up)])
    } else {
        city_on(lattice, |_| {})
    };
    let segment = street(&city, runs_up);
    let walk = city.walk(&[]);
    let ground = SealGround {
        rows: &streets.rows,
        city: city.now(),
        walk: &walk,
        trees: city.map().fixtures().refused_tiles(),
    };
    let (seal, _) = seal_street(ground, &segment, candidate, true, &[]);
    let bodies = seal.bodies().to_vec();
    (city, segment, bodies)
}

#[test]
fn every_soft_seal_shuts_both_sidewalks_and_every_hard_one_its_street_from_house_to_house() {
    let craters = Candidate {
        id: "the escape's craters",
        def_ids: &["impact_crater"],
        ..candidate_named("barricade_seal").expect("a picture")
    };
    let (mut soft, mut hard, mut in_pieces) = (0, 0, 0);
    for streets in spanning() {
        for candidate in candidates().iter().chain([&craters]) {
            for runs_up in [true, false] {
                let (city, segment, bodies) = stood(&streets, candidate, runs_up);
                if candidate.strength == Strength::Soft {
                    soft += 1;
                    assert_eq!(bodies.len(), 2, "{} stands one on each", candidate.id);
                    for (high, body) in [false, true].into_iter().zip(&bodies) {
                        let strip = widest(
                            &city,
                            &segment,
                            std::slice::from_ref(body),
                            edges(&city, &segment, high),
                        );
                        assert!(strip < HER_WIDTH, "{} leaves {strip} px", candidate.id);
                    }
                    continue;
                }
                let row = streets.rows.by_id(candidate.def_ids[0]).expect("a row");
                let whole = (0.0, width_of(&city, &segment));
                if row.body().declared_pieces().is_empty() {
                    hard += 1;
                    let strip = widest(&city, &segment, &bodies, whole);
                    assert!(strip < HER_WIDTH, "{} leaves {strip} px", candidate.id);
                    // And the day's flood goes through it nowhere along the line it stands on.
                    let line = city.map().grid().tile_at(bodies[0].placed_at());
                    let blocked = facts::blocked_by(city.now(), &bodies);
                    for tile in segment.tile_rect().cells() {
                        let is_on_it = if runs_up {
                            tile.y == line.y
                        } else {
                            tile.x == line.x
                        };
                        assert!(
                            !is_on_it || blocked.has(&tile),
                            "{}: the flood goes through at {tile:?}",
                            candidate.id
                        );
                    }
                    continue;
                }
                // The crash's cars stand on the road, and the gaps its picture shows are open.
                in_pieces += 1;
                for high in [false, true] {
                    let strip = widest(&city, &segment, &bodies, edges(&city, &segment, high));
                    assert!(
                        strip >= HER_WIDTH,
                        "the crash leaves her {strip} px of a sidewalk"
                    );
                }
            }
        }
    }
    assert!(
        soft >= 12 && hard >= 12 && in_pieces == 4,
        "{soft} {hard} {in_pieces}"
    );
}

/// The three bodies of a region's wall and the two huts of its door, one on the middle of each sidewalk.
#[test]
fn a_regions_wall_and_its_door_shut_both_sidewalks() {
    for streets in spanning() {
        let hut =
            facts::sealed_variant(&streets.rows.by_id("checkpoint_hut").expect("a row"), true);
        for runs_up in [true, false] {
            let segment = street(&streets.city, runs_up);
            let wall = facts::place_hard_on(
                &streets.rows,
                streets.city.now(),
                &segment,
                "roadblock",
                true,
                None,
            );
            assert_eq!(wall.len(), 3);
            for (high, body) in [(false, &wall[0]), (true, &wall[2])] {
                assert_shut(&streets, &segment, body, high);
                let door = EventPlan::new(&hut, body.placed_at(), &[]);
                assert_shut(&streets, &segment, &door, high);
            }
        }
    }
}

/// On tiles that fall between two of the wrecks' circles: a road of three tiles of 32 px between sidewalks of 72.
/// The day's flood goes through no row of wrecks there.
#[test]
fn the_days_flood_goes_through_no_row_of_wrecks() {
    let streets = streets(of((3, 3), (72, 96), (72, 96)));
    let candidate = candidate_named("burnt_out_car_seal").expect("a picture");
    let (city, segment, bodies) = stood(&streets, &candidate, false);
    let line = city.map().grid().tile_at(bodies[0].placed_at()).x;
    let across_it: Vec<Cell> = segment
        .tile_rect()
        .cells()
        .filter(|tile| tile.x == line)
        .collect();
    let between = across_it.iter().any(|&tile| {
        let at = city.map().grid().middle_of(tile);
        bodies
            .iter()
            .all(|body| body.body_at().distance_to(at) > body.blocking_radius())
    });
    assert!(between, "a tile's middle falls between the wrecks' circles");
    let blocked = facts::blocked_by(city.now(), &bodies);
    for tile in across_it {
        assert!(blocked.has(&tile), "the flood goes through at {tile:?}");
    }
}

/// The repair van's cones begin at the curb, stand on the road and leave their lane to the cars.
#[test]
fn the_cones_beside_the_repair_van_are_on_the_road() {
    for streets in spanning() {
        let row = streets.rows.by_id("repair_van").expect("a row");
        for runs_up in [true, false] {
            let segment = street(&streets.city, runs_up);
            for high in [false, true] {
                let plan = placed(&streets.city, &segment, &row, high, 0);
                let pieces = BodyStance::of_plan(&streets.city.now(), &plan).pieces();
                assert_eq!(pieces.len(), 2, "the van and its cones");
                let cones = &pieces[1];
                let toward = if runs_up { Vec2::RIGHT } else { Vec2::DOWN };
                let deep = toward * cones.ground_shape().rect_half_extents().y();
                let onto_the_road = if high { -deep } else { deep };
                let map = streets.city.now();
                let tile_at = |at: Vec2| map.tile_at(streets.city.map().grid().tile_at(at));
                assert_eq!(tile_at(cones.center() + onto_the_road), TileType::Road);
                assert_ne!(
                    tile_at(cones.center() - onto_the_road * 1.2_f64),
                    TileType::Road
                );
                assert!(cones.tiles(streets.city.map().grid()).is_empty());
                let mut lanes = base::ShutLanes::new(streets.city.map().lattice());
                cones.shut_lanes(&mut lanes);
                assert!(lanes.up().is_empty() && lanes.across().is_empty());
            }
        }
    }
}

/// The truck backed into a house is solid from the houses to the curb, its nose no further, and she is inside the
/// radius that ends the day before she touches its side.
#[test]
fn the_truck_backed_into_a_house_reaches_the_curb() {
    for streets in spanning() {
        let row = streets.rows.by_id("reversing_lorry").expect("a row");
        let segment = street(&streets.city, true);
        for high in [false, true] {
            let plan = placed(&streets.city, &segment, &row, high, 0);
            let stance = BodyStance::of_plan(&streets.city.now(), &plan);
            let piece = &stance.pieces()[0];
            let half = piece.ground_shape().rect_half_extents();
            let (low, edge) = edges(&streets.city, &segment, high);
            let left = f64::from(
                streets
                    .city
                    .now()
                    .tile_rect_to_world(segment.tile_rect())
                    .position
                    .x,
            );
            let reach = piece.axis().x().abs() * half.x() + piece.axis().y().abs() * half.y();
            let (from, to) = (
                piece.center().x() - reach - left,
                piece.center().x() + reach - left,
            );
            assert!((from - low).abs() < 1.0, "{from} {low}");
            assert!((to - edge).abs() < 1.0, "{to} {edge}");
            let side = piece.axis().x().abs() * half.y() + piece.axis().y().abs() * half.x();
            assert!(row.lethal_reach() > side + PLAYER_BODY_RADIUS, "{side}");
        }
    }
}

/// A market stall in an alley's mouth shuts the alley: at both ends of an alley running up the screen and of one
/// running across it, it is as wide as the alley and leaves her no way past.
#[test]
fn a_stall_in_an_alleys_mouth_shuts_the_alley() {
    let streets = streets(lattice());
    let stall = facts::sealed_variant(&streets.rows.by_id("market_stall").expect("a row"), false);
    let map = streets.city.map();
    let block = map.lattice().block_rect(Cell::new(5, 5));
    for vertical in [true, false] {
        let alley = if vertical {
            CellRect::new(block.position.x + 3, block.position.y, 2, block.size.y)
        } else {
            CellRect::new(block.position.x, block.position.y + 3, block.size.x, 2)
        };
        let ground: Rect = map.grid().rect_of(alley);
        let width = f64::from(if vertical {
            ground.size.x
        } else {
            ground.size.y
        });
        for at_start in [true, false] {
            let wall = facts::alley_mouth_wall(map, alley, vertical, at_start, &stall, &[]);
            let covered = wall.shut_ground().bounds(0.0);
            let wide = f64::from(if vertical {
                covered.size.x
            } else {
                covered.size.y
            });
            assert!(
                wide > width - HER_WIDTH,
                "a stall of {wide} px in an alley of {width} px, vertical {vertical}"
            );
            let across = if vertical { Vec2::RIGHT } else { Vec2::DOWN };
            let left = wall.shut_ground().widest_way_through(ground, across);
            assert!(left < HER_WIDTH, "{left} px past the stall");
        }
    }
}

/// The scaffold has no picture for the lower sidewalk of a street running across, where no front shows for it to
/// stand against (inbox #2752 in calm-gecko): a seal stands nothing on a sidewalk it has no picture for.
#[test]
fn a_soft_seal_stands_nothing_where_it_has_no_picture() {
    let mut filled = 0;
    for streets in spanning() {
        for candidate in candidates()
            .iter()
            .filter(|candidate| candidate.strength == Strength::Soft)
        {
            for runs_up in [true, false] {
                // Every street of the direction, since which sidewalk takes which row varies with the street.
                for block in 1..6 {
                    let segment = streets.city.street(block, 2, runs_up);
                    let walk = streets.city.walk(&[]);
                    let ground = SealGround {
                        rows: &streets.rows,
                        city: streets.city.now(),
                        walk: &walk,
                        trees: streets.city.map().fixtures().refused_tiles(),
                    };
                    let (seal, _) = seal_street(ground, &segment, candidate, true, &[]);
                    for body in seal.bodies() {
                        let thing = body.row().body().fills_as();
                        if thing.is_empty() {
                            continue;
                        }
                        filled += 1;
                        let place = BodyStance::of_plan(&streets.city.now(), body).sidewalk_place();
                        assert!(
                            rows::sidewalk_filling::SidewalkFilling::of(thing).stands_at(place),
                            "{} stands on a sidewalk it has no picture for",
                            body.row_id()
                        );
                    }
                }
            }
        }
    }
    assert!(filled > 0);
}
