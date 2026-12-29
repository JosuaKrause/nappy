//! Which tiles a row is offered.

use crate::drawn::{FAR_OFF, Street, a_street, a_street_with, far_off, key};
use base::{BlockerRole, Cell, CellRect, TileType};
use facts::{CityDraft, HeldFor, PrecinctSpan, RoadClosure, WorldMap};
use ports::{GroundForRows, MakesTheRules};
use rows::{EventDef, event_def::Pavement, sidewalk_stance::HER_WIDTH};
use std::rc::Rc;

fn ground(street: &Street) -> Rc<dyn GroundForRows> {
    street.rules().ground(street.city(), None, false)
}

/// Whether both ways of asking offer `tile` to the row, which have to agree.
fn offered(ground: &dyn GroundForRows, row: &Rc<EventDef>, tile: Cell) -> bool {
    let listed = ground.offers_for(row, None);
    let is_listed = listed.iter().any(|(one, _)| *one == tile);
    let is_offered = ground.is_offered(row, BlockerRole::None, tile);
    assert_eq!(is_listed, is_offered, "{} {tile:?}", row.id());
    is_listed
}

fn first_row(street: &Street, answers: impl Fn(&EventDef) -> bool) -> Rc<EventDef> {
    let found = street.rows.all().iter().find(|row| answers(row));
    Rc::clone(found.expect("a row of the kind"))
}

/// Somebody who may stand anywhere on a sidewalk.
fn anywhere(street: &Street) -> Rc<EventDef> {
    first_row(street, |row| {
        row.sidewalk_lane() == Pavement::Any
            && row.ground_kinds().contains(&TileType::Sidewalk)
            && !row.takes_no_corner()
            && !row.burns_its_front()
            && row.body().half_along_its_street(false) < 20.0
    })
}

#[test]
fn nothing_is_offered_on_a_closed_street() {
    let mut street = a_street();
    let row = anywhere(&street);
    let tile = street.tile(far_off(), 5, 0);
    assert!(offered(&*ground(&street), &row, tile));
    let segments = street.map.street_network().segments();
    let shut = segments
        .iter()
        .find(|one| one.key() == far_off())
        .expect("it");
    let closure = RoadClosure::of_a_street(facts::ClosureKind::Crash, *shut);
    street.today.close_streets(&street.map, &[closure], &[]);
    assert!(!offered(&*ground(&street), &row, tile));
}

#[test]
fn nothing_is_offered_on_her_street_when_she_sets_off_from_her_door() {
    let street = a_street_with(|draft: &mut CityDraft| {
        let block = draft
            .so_far()
            .map
            .lattice()
            .block_rect(Cell::new(FAR_OFF.0, FAR_OFF.1 - 1));
        draft.lay_home(CellRect::new(block.position.x + 3, block.end().y - 3, 3, 3));
    });
    assert_eq!(street.map.home_street().key(), far_off(), "her street");
    let row = anywhere(&street);
    let tile = street.tile(far_off(), 7, 0);
    assert!(offered(&*ground(&street), &row, tile));
    let from_her_door = street.rules().ground(street.city(), None, true);
    assert!(!offered(&*from_her_door, &row, tile));
    assert!(offered(&*from_her_door, &row, street.tile(key(2, 2), 7, 0)));
}

#[test]
fn a_door_that_opens_onto_no_street_holds_none_for_her() {
    let street = a_street_with(|draft: &mut CityDraft| {
        let block = draft
            .so_far()
            .map
            .lattice()
            .block_rect(Cell::new(FAR_OFF.0, FAR_OFF.1 - 1));
        draft.lay_home(CellRect::new(block.position.x + 3, block.position.y, 3, 3));
    });
    let row = anywhere(&street);
    let tile = street.tile(far_off(), 7, 0);
    let from_her_door = street.rules().ground(street.city(), None, true);
    assert!(offered(&*from_her_door, &row, tile));
}

#[test]
fn nothing_is_offered_on_her_block() {
    const HERS: Cell = Cell::new(5, 5);
    let alley = |draft: &CityDraft, block: Cell| {
        let rect = draft.so_far().map.lattice().block_rect(block);
        CellRect::new(rect.position.x + 4, rect.position.y + 4, 3, 1)
    };
    let street = a_street_with(|draft| {
        draft.record_home_block(HERS);
        for block in [HERS, Cell::new(6, 5)] {
            let rect = alley(draft, block);
            draft.fill_rect(rect, TileType::Alley);
        }
    });
    let row = first_row(&street, |row| {
        row.ground_kinds().contains(&TileType::Alley) && row.sidewalk_lane() == Pavement::Any
    });
    let in_block = |block: Cell| street.map.lattice().block_rect(block).position + Cell::new(5, 4);
    let ground = ground(&street);
    assert!(offered(&*ground, &row, in_block(Cell::new(6, 5))));
    assert!(!offered(&*ground, &row, in_block(HERS)));
}

#[test]
fn nothing_is_offered_on_a_lamps_tile() {
    let lamp_at = |map_street: &facts::CityMap| {
        let run = map_street
            .street_network()
            .by_key(far_off())
            .expect("a street");
        run.tile_rect().position + Cell::new(5, 0)
    };
    let street = a_street_with(|draft| {
        let map = draft.so_far().map;
        let tile = lamp_at(map);
        let lamp = rows::fixture::Fixture::in_a_crossing(
            rows::fixture::Kind::StreetLamp,
            map.grid().middle_of(tile),
            tile,
            Cell::LEFT,
        );
        let grid = map.grid().clone();
        draft.lay_fixtures(facts::map::fixtures::CityFixtures::new(&[lamp], &grid));
    });
    let row = anywhere(&street);
    let ground = ground(&street);
    let lamp = lamp_at(&street.map);
    assert!(!offered(&*ground, &row, lamp));
    assert!(offered(&*ground, &row, lamp + Cell::new(3, 0)));
}

#[test]
fn what_burns_is_offered_no_front_whose_road_is_short() {
    let street = a_street_with(|draft| {
        for corridor in [i64::from(FAR_OFF.0), i64::from(FAR_OFF.0) + 1] {
            draft.add_precinct(PrecinctSpan {
                runs_up: true,
                corridor,
                from_block: i64::from(FAR_OFF.1) - 2,
                to_block: i64::from(FAR_OFF.1) + 1,
            });
        }
    });
    let row = first_row(&street, |row| {
        row.burns_its_front() && row.ground_kinds().contains(&TileType::Sidewalk)
    });
    let ground = ground(&street);
    let short = ground.fronts_short_of_road(&row);
    assert!(!short.is_empty());
    for tile in short {
        assert!(!offered(&*ground, &row, *tile), "{tile:?}");
    }
    let other = anywhere(&street);
    assert!(ground.fronts_short_of_road(&other).is_empty());
}

/// The fire of day 3 goes before what the day has put up, and only the city keeps it out.
#[test]
fn a_house_may_burn_whatever_the_day_stands_before_it_but_not_on_a_closed_street_or_hers() {
    const HERS: Cell = Cell::new(FAR_OFF.0, FAR_OFF.1 - 1);
    let burns = |street: &Street, tile: Cell| {
        let row = first_row(street, |row| row.burns_its_front());
        ground(street).fronts_to_burn(&row).contains(&tile)
    };
    let mut street = a_street();
    let row = first_row(&street, |row| row.burns_its_front());
    let all = ground(&street);
    let on_the_street = |street: &Street, tile: Cell| {
        let on = street.map.street_network().segment_containing(tile);
        on.is_some_and(|on| on.key() == far_off())
    };
    let mut fronts = all.fronts_to_burn(&row).iter().copied();
    let front = fronts.find(|tile| on_the_street(&street, *tile));
    let front = front.expect("a house on the street");

    let body = facts::BodyOwner::Plan(facts::PlanId(7));
    street.today.obstruct_tiles(body, &[front], false);
    assert!(burns(&street, front));
    let segments = street.map.street_network().segments();
    let shut = segments.iter().find(|one| one.key() == far_off());
    let shut = RoadClosure::of_a_street(facts::ClosureKind::Crash, *shut.expect("it"));
    street.today.close_streets(&street.map, &[shut], &[]);
    assert!(!burns(&street, front));

    let street = a_street_with(|draft| {
        let block = draft.so_far().map.lattice().block_rect(HERS);
        draft.lay_home(CellRect::new(block.position.x + 3, block.end().y - 3, 3, 3));
    });
    let from_her_door = street.rules().ground(street.city(), None, true);
    assert!(!from_her_door.fronts_to_burn(&row).contains(&front));
    let other = anywhere(&street);
    assert!(ground(&street).fronts_to_burn(&other).is_empty());
}

#[test]
fn what_takes_no_corner_is_offered_none() {
    let street = a_street();
    let row = first_row(&street, |row| {
        row.takes_no_corner()
            && row.ground_kinds().contains(&TileType::Sidewalk)
            && row.sidewalk_lane() == Pavement::Any
    });
    let ground = ground(&street);
    let offers = ground.offers_for(&row, None);
    assert!(!offers.is_empty());
    let both = |tile: &Cell| {
        let into = street.map.corridor_offsets(*tile);
        into.x >= 0 && into.y >= 0
    };
    assert!(offers.iter().all(|(tile, _)| !both(tile)));
    let corner = street.map.lattice().box_rect(Cell::new(7, 7)).position;
    assert_eq!(street.city().tile_at(corner), TileType::Sidewalk);
    assert!(!ground.is_offered(&row, BlockerRole::None, corner));
    assert!(offered(&*ground, &anywhere(&street), corner));
}

#[test]
fn what_is_long_along_its_street_leaves_the_crossing_streets_sidewalk_open() {
    let street = a_street();
    let row = street.row("moving_van");
    let ground = ground(&street);
    let width = street.map.lattice().across().width() as i32;
    let kerb = |along: i32| {
        [0, 1, width - 2, width - 1]
            .into_iter()
            .map(|across| street.tile(far_off(), along, across))
            .filter(|tile| offered(&*ground, &row, *tile))
            .count()
    };
    assert_eq!(kerb(0), 0, "beside the junction");
    assert!(kerb(4) > 0);
}

#[test]
fn what_backs_in_wants_a_building_beside_it_and_what_stands_at_the_curb_wants_the_road() {
    let grass = |draft: &CityDraft| {
        let run = draft
            .so_far()
            .map
            .street_network()
            .by_key(far_off())
            .expect("it");
        let rect = run.tile_rect();
        CellRect::new(rect.position.x, rect.position.y + 2, rect.size.x, 1)
    };
    let street = a_street_with(|draft| {
        let strip = grass(draft);
        draft.fill_rect(strip, TileType::Park);
    });
    let ground = ground(&street);
    let backs_in = street.row("reversing_lorry");
    let into = |tile: &Cell| street.map.sidewalk_inward(*tile);
    let offers = ground.offers_for(&backs_in, None);
    assert!(!offers.is_empty());
    for (tile, _) in offers {
        assert_eq!(
            into(tile).y,
            0,
            "{tile:?} its pictures are drawn from the side"
        );
        let behind = *tile + into(tile);
        assert_eq!(street.city().tile_at(behind), TileType::Building);
    }
    let at_the_curb = first_row(&street, |row| {
        row.sidewalk_lane() == Pavement::AtTheKerb
            && row.ground_kinds().contains(&TileType::Sidewalk)
            && !row.takes_no_corner()
    });
    let beside_grass = street.tile(far_off(), 5, 1);
    let beside_road = street.tile(
        far_off(),
        5,
        street.map.lattice().across().width() as i32 - 2,
    );
    assert!(
        !offered(&*ground, &at_the_curb, beside_grass),
        "no street beyond it"
    );
    assert!(offered(&*ground, &at_the_curb, beside_road));
}

#[test]
fn a_wall_that_costs_crowds_the_rim_and_one_that_ends_the_day_lies_past_it() {
    let street = a_street();
    let ground = street
        .rules()
        .ground(street.city(), Some(&street.corridor), false);
    let beside = street.tile(key(2, 3), 4, 1);
    let deep = street.tile(key(8, 2), 4, 1);
    let more = |row: &Rc<EventDef>, tile: Cell| {
        let at = |offers: &[(Cell, f64)]| {
            offers
                .iter()
                .find(|(one, _)| *one == tile)
                .map(|(_, times)| *times)
        };
        let base = at(ground.offers_for(row, None)).expect("its ground");
        at(ground.offers_for_role(row, BlockerRole::Wall)).expect("its wall's") / base
    };
    let costly = street.row("leaf_blower");
    let lethal = first_row(&street, |row| {
        row.ends_the_day()
            && ground
                .offers_for(&Rc::new(row.clone()), None)
                .iter()
                .any(|(one, _)| *one == deep)
    });
    assert!(!costly.ends_the_day() && ground.is_a_wall_by_cost(&costly));
    assert!(more(&costly, beside) > more(&costly, deep));
    assert_eq!(more(&costly, deep), 1.0);
    assert!(more(&lethal, deep) > more(&lethal, beside));
    assert_eq!(more(&lethal, beside), 1.0);
}

#[test]
fn nothing_is_offered_on_a_street_held_for_a_wall() {
    let mut street = a_street();
    let row = anywhere(&street);
    let tile = street.tile(far_off(), 5, 0);
    street.today.hold_segment(far_off(), HeldFor::Wall);
    assert!(!offered(&*ground(&street), &row, tile));
    assert!(offered(
        &*ground(&street),
        &row,
        street.tile(key(2, 2), 5, 0)
    ));
}

#[test]
fn what_burns_is_offered_no_front_of_the_power_station() {
    const STATION: Cell = Cell::new(6, 6);
    let street = a_street_with(|draft| {
        let lattice = draft.so_far().map.lattice().clone();
        let door = lattice.block_rect(STATION).position;
        let pair = CellRect::new(STATION.x, STATION.y, 2, 1);
        draft.record_power_station(pair, far_off(), CellRect::at(door, Cell::ONE));
    });
    let burns = first_row(&street, |row| row.burns_its_front());
    // The sidewalk before the south wall of a block, three tiles in from its west side.
    let before = |block: Cell| {
        let rect = street.map.lattice().block_rect(block);
        Cell::new(rect.position.x + 3, rect.end().y)
    };
    let ground = ground(&street);
    assert!(offered(&*ground, &burns, before(Cell::new(5, 6))));
    assert!(!offered(&*ground, &burns, before(STATION)));
    assert!(!offered(&*ground, &burns, before(Cell::new(7, 6))));
    assert!(offered(&*ground, &anywhere(&street), before(STATION)));
}

#[test]
fn what_burns_is_offered_the_front_that_is_seen_and_not_the_one_across() {
    let street = a_street();
    let burns = first_row(&street, |row| row.burns_its_front());
    let ground = ground(&street);
    let last = street.map.lattice().across().width() as i32 - 1;
    // Above the street the wall is seen; below it the house turns its back to the screen.
    assert!(offered(&*ground, &burns, street.tile(far_off(), 5, 0)));
    assert!(!offered(&*ground, &burns, street.tile(far_off(), 5, last)));
}

#[test]
fn what_fills_its_sidewalk_ends_before_its_houses_corner() {
    let street = a_street();
    let row = first_row(&street, |row| {
        row.body().keeps_to_its_house()
            && row.sidewalk_lane() == Pavement::Any
            && row.ground_kinds().contains(&TileType::Sidewalk)
    });
    let ground = ground(&street);
    assert!(!offered(&*ground, &row, street.tile(far_off(), 0, 0)));
    assert!(offered(&*ground, &row, street.tile(far_off(), 4, 0)));
}

#[test]
fn a_long_vehicle_leaves_her_width_of_the_crossing_streets_sidewalk() {
    let street = a_street();
    let ground = ground(&street);
    let width = street.map.lattice().across().width() as i32;
    let edge = street
        .city()
        .tile_to_world(street.tile(far_off(), 0, 0))
        .x()
        - 16.0;
    let sidewalk = street.map.lattice().up().sidewalk_px();
    // How much of the crossing street's sidewalk is left past the end of what stands on the tile.
    let left_free = |row: &Rc<EventDef>, tile: Cell| {
        let at = street.city().tile_to_world(tile);
        let fitted = row.on_the_street_at(at);
        at.x() - fitted.body().half_along_its_street(false) - (edge - sidewalk)
    };
    let mut narrow = 0;
    for row in street.rows.all() {
        if row.body().keeps_to_its_house() || row.sidewalk_lane() != Pavement::Parked {
            continue;
        }
        for along in 0..12 {
            let tile = street.tile(far_off(), along, width - 2);
            let free = left_free(row, tile);
            let is_offered = offered(&*ground, row, tile);
            assert!(!is_offered || free >= HER_WIDTH, "{} {along}", row.id());
            narrow += i32::from((0.0..HER_WIDTH).contains(&free));
        }
    }
    assert!(
        narrow > 0,
        "a tile where something is left, but not her width"
    );
}

#[test]
fn what_is_met_on_the_way_is_likelier_on_the_routes_street() {
    let street = a_street();
    let ground = street
        .rules()
        .ground(street.city(), Some(&street.corridor), false);
    let row = anywhere(&street);
    let times = |role, tile: Cell| {
        let offers = ground.offers_for_role(&row, role);
        offers
            .iter()
            .find(|(one, _)| *one == tile)
            .map_or(0.0, |(_, times)| *times)
    };
    let (on, off) = (street.tile(key(3, 3), 5, 0), street.tile(key(2, 2), 5, 0));
    assert!(times(BlockerRole::Friction, on) > times(BlockerRole::Friction, off));
    assert_eq!(times(BlockerRole::None, on), times(BlockerRole::None, off));
}

#[test]
fn a_ground_answers_with_the_masts_and_the_poster_walls_it_was_handed() {
    let street = a_street();
    let bare = ground(&street);
    assert!(bare.mast_sites().is_empty() && bare.posters_go_up_at().is_empty());
    let mast = street.row("loudspeaker");
    let foot = street.city().tile_to_world(street.tile(far_off(), 5, 0));
    let masts = [("north".to_string(), foot)];
    let walls = [street.tile(far_off(), 7, 0)];
    let rules = street
        .rules()
        .with_masts(&mast, &masts)
        .with_poster_walls(&walls);
    let handed = rules.ground(street.city(), None, false);
    assert_eq!(handed.mast_sites(), masts);
    assert_eq!(handed.posters_go_up_at(), walls);
}

#[test]
fn another_mast_may_stand_on_a_sidewalk_the_mast_rule_allows() {
    let street = a_street_with(|draft| {
        let map = draft.so_far().map;
        let run = map.street_network().by_key(far_off()).expect("a street");
        let tile = run.tile_rect().position + Cell::new(9, 0);
        let at = map.grid().middle_of(tile);
        let lamp = rows::fixture::Fixture::in_a_crossing(
            rows::fixture::Kind::StreetLamp,
            at,
            tile,
            Cell::LEFT,
        );
        let grid = map.grid().clone();
        draft.lay_fixtures(facts::map::fixtures::CityFixtures::new(&[lamp], &grid));
    });
    let width = street.map.lattice().across().width() as i32;
    let at = |along, across| {
        let tile = street.tile(far_off(), along, across);
        street.city().tile_to_world(tile)
    };
    let mast = street.row("loudspeaker");
    let handed = street
        .rules()
        .with_masts(&mast, &[])
        .ground(street.city(), None, false);
    assert!(handed.may_hold_a_mast(street.city(), at(5, 0)));
    assert!(
        !handed.may_hold_a_mast(street.city(), at(5, width / 2)),
        "on the road"
    );
    assert!(
        !handed.may_hold_a_mast(street.city(), at(9, 0)),
        "over a lamp's foot"
    );
    let bare = ground(&street);
    assert!(
        !bare.may_hold_a_mast(street.city(), at(5, 0)),
        "a day with no masts"
    );
}

/// The square's own poster crew stands on a square and on nothing else (PLAYTEST-107): a square is no sidewalk, so
/// the sidewalk crew, which pastes against a wall, never comes onto one.
#[test]
fn the_squares_poster_crew_is_offered_the_squares_tiles_and_no_other() {
    let lot = |map: &facts::CityMap| map.lattice().block_rect(Cell::new(3, 3));
    let street = a_street_with(|draft| {
        let square = lot(draft.so_far().map);
        draft.fill_rect(square, TileType::Square);
    });
    let row = street.row("poster_crew_square");
    let rows_ground = ground(&street);
    let offers = rows_ground.offers_for(&row, None);
    assert!(!offers.is_empty());
    let square = lot(&street.map);
    for (tile, _) in offers.iter() {
        assert!(square.has_cell(*tile), "{tile:?}");
    }
}
