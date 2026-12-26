//! The rules of placing that need no city. What a body shuts and how much room it has are held to the old game's answers
//! in `tests/old_game/plans.rs`.

use super::*;

#[test]
fn a_barrier_stands_in_the_last_tile_at_either_end_of_an_alley() {
    let up = CellRect::new(10, 20, 2, 8);
    assert_eq!(
        alley_mouth_rect(up, true, true),
        CellRect::new(10, 20, 2, 1)
    );
    assert_eq!(
        alley_mouth_rect(up, true, false),
        CellRect::new(10, 27, 2, 1)
    );
    let across = CellRect::new(10, 20, 8, 2);
    assert_eq!(
        alley_mouth_rect(across, false, true),
        CellRect::new(10, 20, 1, 2)
    );
    assert_eq!(
        alley_mouth_rect(across, false, false),
        CellRect::new(17, 20, 1, 2)
    );
}

#[test]
fn a_car_comes_level_with_her_or_further_up_its_road_and_never_nearer_than_a_tile() {
    assert_eq!(place_on_its_road(100.0, 400.0, &mut |_| true), Some(100.0));
    assert_eq!(place_on_its_road(-50.0, 400.0, &mut |_| true), Some(32.0));
}

#[test]
fn a_car_comes_from_the_first_place_that_allows_it_and_from_none_past_its_road() {
    let mut asked = Vec::new();
    let from = place_on_its_road(100.0, 400.0, &mut |up| {
        asked.push(up);
        up > 110.0
    });
    assert_eq!(from, Some(116.0));
    assert_eq!(asked, [100.0, 108.0, 116.0]);
    assert_eq!(place_on_its_road(100.0, 400.0, &mut |_| false), None);
    assert_eq!(place_on_its_road(401.0, 400.0, &mut |_| true), None);
}

// The old `tests/test_mark_reach.gd`: how far round a read mark its task is looked for, in blocks and streets, where the
// wider street counts.

fn a_lattice(asked: &[(&str, &str)]) -> StreetLattice {
    let asked: OrderedMap<String, String> = asked
        .iter()
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    StreetLattice::new(&CitySizes::read(&asked), None)
}

#[test]
fn the_rings_round_a_mark_are_set_in_blocks_and_the_wider_street() {
    let game = a_lattice(&[]);
    assert_eq!(mark_rings(&game), [784.0, 1232.0, 1408.0]);
    for (block, tiles) in [("8x8", [19.0, 30.0, 34.0]), ("12x12", [25.0, 38.0, 44.0])] {
        // Streets of seven tiles up the screen and six across it, sidewalks of two.
        let lattice = a_lattice(&[
            ("block", block),
            ("streets-up", "64,96"),
            ("streets-across", "64,64"),
        ]);
        let rings = mark_rings(&lattice);
        assert_eq!(rings, tiles.map(|tiles| tiles * tuning::TILE_SIZE as f64));
        assert_eq!(mark_reach(&lattice), rings[0]);
    }
}

// The old `tests/test_narrow_target_pool.gd`, and what else a day asks of its narrow target.

const HOME_BLOCK: Cell = Cell::new(2, 2);

fn a_city_with_a_home() -> (CityMap, Today) {
    let lattice = a_lattice(&[]);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    draft.record_home_block(HOME_BLOCK);
    let map = draft.finish();
    let today = Today::new(&map);
    (map, today)
}

fn a_street(map: &CityMap, junction: Cell) -> Segment {
    let key = StreetId {
        junction,
        runs_up: false,
    };
    *map.street_network().by_key(key).expect("a street")
}

#[test]
fn a_door_beside_the_home_block_is_no_place_to_send_her() {
    let (map, today) = a_city_with_a_home();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let far = a_street(&map, Cell::new(6, 6));
    let mut region = RegionPlan::new();
    region.add_door(a_street(&map, HOME_BLOCK));
    region.add_door(far);
    let day = (1..=14)
        .find(|&day| {
            narrow_target_on(day).is_some_and(|step| step.target_kind() == TargetKind::Door)
        })
        .expect("a day of the door");
    let step = narrow_target_on(day).expect("its step");
    let middle = far.tile_rect().position + far.tile_rect().size / 2;
    assert_eq!(narrow_target_tiles(&step, now, Some(&region)), [middle]);
    assert_eq!(
        places_to_reach_today(now, day, Some(&region)),
        [vec![middle]]
    );
    assert!(narrow_target_tiles(&step, now, None).is_empty());
    assert!(places_to_reach_today(now, day, None).is_empty());
    assert!(target_ground(now, day, None).is_empty());
}

#[test]
fn a_day_with_no_narrow_target_asks_for_no_place() {
    let (map, today) = a_city_with_a_home();
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(places_to_reach_today(now, 1, Some(&RegionPlan::new())).is_empty());
    assert!(target_ground(now, 1, Some(&RegionPlan::new())).is_empty());
}

// The five reasons to refuse a tile of what is put down for her (`is_legal_ground()`), each alone, on sidewalk.

#[test]
fn ground_put_down_for_her_is_on_the_map_walked_open_unheld_and_off_her_block() {
    let lattice = a_lattice(&[]);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    let size = lattice.map_tiles();
    let street = draft.laid().street_network().segments()[0];
    let tile = street.tile_rect().position;
    let wall = tile + Cell::new(1, 0);
    let alley = tile + Cell::new(0, 1);
    let walled = CellRect::at(alley, Cell::new(1, 1));
    for at in [tile, alley] {
        draft.fill_rect(CellRect::at(at, Cell::new(1, 1)), TileType::Sidewalk);
    }
    let home = lattice.block_rect(HOME_BLOCK).position;
    draft.fill_rect(CellRect::at(home, Cell::new(1, 1)), TileType::Sidewalk);
    draft.record_home_block(HOME_BLOCK);
    let map = draft.finish();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(is_legal_ground(now, tile, &[walled], false));
    assert!(!is_legal_ground(now, Cell::new(-1, 0), &[], false));
    assert!(!is_legal_ground(now, Cell::new(size.x, 0), &[], false));
    assert!(!is_legal_ground(now, wall, &[], false));
    assert!(!is_legal_ground(now, home, &[], false));
    assert!(is_legal_ground(now, alley, &[], false));
    assert!(!is_legal_ground(now, alley, &[walled], false));

    let mut held = Today::new(&map);
    held.hold_segment(street.key(), HeldFor::Home);
    let now = CityNow {
        map: &map,
        today: &held,
    };
    assert!(!is_legal_ground(now, tile, &[], false));
    assert!(is_legal_ground(now, tile, &[], true));
}

#[test]
fn a_hard_seal_or_a_wall_is_dearer_than_a_third_of_the_meter() {
    assert_eq!(WALL_WORTH_OF_COST, 36.0);
}

// Where a mast may stand (`a_mast_may_stand()`), each refusal alone on a city with one park, far from her home.

fn the_mast() -> Rc<EventDef> {
    let lattice = Rc::new(a_lattice(&[]));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    rows.mast().expect("a mast")
}

#[test]
fn a_mast_keeps_its_field_out_of_a_calm_inside_and_away_from_home_and_a_door() {
    let lattice = a_lattice(&[]);
    let park = Cell::new(5, 5);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    draft.plan_block(park, BlockPlan::of(BlockPurpose::Park));
    let map = draft.finish();
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &CityState::new());
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let mast = the_mast();
    let lot = now.tile_rect_to_world(map.lot_rect(park));
    let west_of_it = |px: f64| Vec2::new(lot.position.x() - px, lot.position.y() + 100.0);
    // The inside begins 32 px into the lot, and the field may not reach it.
    let edge = mast.heard_within() - 32.0;
    let far_door = [Vec2::new(1.0e6, 1.0e6)];
    assert!(a_mast_may_stand(
        &mast,
        west_of_it(edge + 1.0),
        now,
        &far_door
    ));
    assert!(!a_mast_may_stand(&mast, west_of_it(edge), now, &far_door));

    let at = west_of_it(edge + 1.0);
    let limit = tuning::CHECKPOINT_EVENT_GAP + mast.field_reach();
    let a_door = |px: f64| [Vec2::new(at.x() - px, at.y())];
    assert!(a_mast_may_stand(&mast, at, now, &a_door(limit)));
    assert!(!a_mast_may_stand(&mast, at, now, &a_door(limit - 1.0)));

    let margin = lattice.longest_period_px();
    let home = map.doorstep_world_position();
    let from_home = |px: f64| Vec2::new(home.x() + px, home.y());
    assert!(!a_mast_may_stand(
        &mast,
        from_home(margin - 1.0),
        now,
        &far_door
    ));
}

// Whether what fills a sidewalk ends at its house's corners (`ends_at_its_corners()`), at both ends to the px.

#[test]
fn what_fills_a_sidewalk_stands_as_far_from_each_corner_as_it_reaches() {
    let lattice = Rc::new(a_lattice(&[]));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let map = CityDraft::new(&lattice, lattice.ground_rule()).finish();
    let row = rows
        .all()
        .iter()
        .find(|row| !row.body().fills_as().is_empty())
        .expect("a row that fills its sidewalk");
    let body = row.body();
    let crossing = lattice.cross_streets(true);
    let reach = body.reach_from_a_corner(true);
    let block = crossing.period_px() * 3.0;
    let at = |into: f64| Vec2::new(16.0, block + into);
    let top = crossing.width_px() + reach.x();
    let bottom = crossing.period_px() - reach.y();
    assert!(ends_at_its_corners(&map, body, at(top + 0.25)));
    assert!(!ends_at_its_corners(&map, body, at(top - 0.75)));
    assert!(ends_at_its_corners(&map, body, at(bottom - 0.25)));
    assert!(!ends_at_its_corners(&map, body, at(bottom + 0.75)));
}

// Which way what faces along its street is turned on a junction box, where no lane is beside it: the old
// `PlanBuilder.parked_heading()`.

fn a_row(lattice: &StreetLattice, id: &str) -> Rc<EventDef> {
    let lattice = Rc::new(lattice.clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    rows.by_id(id).expect("a row")
}

/// The way a leaf blower, which faces along its street, faces on each tile across the first whole junction box of
/// `lattice`, on a drawn map with nothing on it.
fn across_a_junction_box(lattice: &StreetLattice) -> Vec<Vec2> {
    let map = CityDraft::new(lattice, lattice.ground_rule()).finish();
    let today = Today::new(&map);
    let map = CityNow {
        map: &map,
        today: &today,
    };
    let row = a_row(lattice, "leaf_blower");
    let first = Cell::new(
        lattice.up().start_of(1) as i32,
        lattice.across().start_of(1) as i32 + 1,
    );
    (0..lattice.up().width() as i32)
        .map(|east| {
            let at = lattice.grid().middle_of(first + Cell::new(east, 0));
            unplanned_heading(&map, &row, at)
        })
        .collect()
}

#[test]
fn what_faces_along_its_street_looks_west_on_the_western_half_of_a_junction_alone() {
    let (west, east) = (Vec2::LEFT, Vec2::RIGHT);
    // A street of six tiles is halved between two tiles; of seven the middle tile is still on the western half.
    let six = a_lattice(&[("streets-up", "64,64")]);
    assert_eq!(
        across_a_junction_box(&six),
        [west, west, west, east, east, east]
    );
    assert_eq!(
        across_a_junction_box(&a_lattice(&[])),
        [west, west, west, west, east, east, east]
    );
}

#[test]
fn a_plan_is_turned_as_its_row_stands_on_its_street() {
    let lattice = a_lattice(&[]);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    // The sidewalk at each side of a street running up the screen, a block along from its first junction.
    let (west, down) = (
        lattice.up().start_of(1) as i32,
        lattice.across().width() as i32 + 3,
    );
    let east = west + lattice.up().width() as i32 - 1;
    let [west, east] = [west, east].map(|across| Cell::new(across, down));
    for tile in [west, east] {
        draft.fill_rect(CellRect::at(tile, Cell::new(1, 1)), TileType::Sidewalk);
    }
    let map = draft.finish();
    let today = Today::new(&map);
    let map = CityNow {
        map: &map,
        today: &today,
    };
    let turned = |id: &str, tile: Cell| {
        let at = lattice.grid().middle_of(tile);
        let mut plan = EventPlan::new(&a_row(&lattice, id), at, &[]);
        park_along(&map, &mut plan);
        plan.faces()
    };
    // A parked vehicle faces the way of the lane beside it, and so does what faces along its street.
    for id in ["delivery_van", "leaf_blower"] {
        assert_eq!(turned(id, west), Vec2::DOWN, "{id}");
        assert_eq!(turned(id, east), Vec2::UP, "{id}");
    }
    // Any other row keeps the way it faced, and so does a parked vehicle where no lane is beside it.
    assert_eq!(turned("busker", east), Vec2::RIGHT);
    let in_the_road = west + Cell::new(2, 0);
    assert_eq!(turned("delivery_van", in_the_road), Vec2::RIGHT);
}

#[test]
fn a_row_owed_to_her_walk_keeps_its_row_and_its_role_and_no_place() {
    let lattice = a_lattice(&[]);
    let crew = a_row(&lattice, "poster_crew");
    let beat = [Vec2::new(640.0, 96.0), Vec2::new(704.0, 96.0)];
    let mut drawn = EventPlan::new(&crew, beat[0], &beat);
    drawn.give_role(BlockerRole::Wall);
    drawn.face(Vec2::UP);
    let owed = owed_to_her_walk(&drawn);
    assert!(!owed.is_placed());
    assert!(owed.walks().is_empty());
    assert_eq!(owed.role(), BlockerRole::Wall);
    assert!(owed.is_the_same_row_as(&drawn));
}
