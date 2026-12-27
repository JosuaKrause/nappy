//! The rules about the ground and the candidate alone, each asked by itself.

use super::{FixtureGround, KeptRoad, ParkGround, QuietGround};
use crate::drawn::{Street, a_street_with, allows, far_off};
use base::{Cell, CellRect, Rect, TileType, Vec2};
use facts::{BlockLayout, BlockPlan, CityDraft, EventPlan, FireStreets, WorldMap};
use ports::StreetRule;
use rows::EventDef;
use std::rc::Rc;

const PARK: Cell = Cell::new(6, 6);

/// A park with its benches and trees on a block no route comes near.
fn a_park() -> Street {
    a_street_with(|draft: &mut CityDraft| {
        let rect = draft.so_far().map.lattice().block_rect(PARK);
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(rect);
        draft.plan_block(PARK, BlockPlan::of(base::BlockPurpose::Park));
        draft.carve_block(PARK, layout);
        draft.fill_rect(rect, TileType::Park);
    })
}

fn park_tiles(park: &Street) -> Vec<Cell> {
    park.map.lattice().block_rect(PARK).cells().collect()
}

#[test]
fn what_stands_in_a_park_is_passed_and_seen() {
    let park = a_park();
    let furniture = park
        .map
        .park_furniture(PARK)
        .expect("a park with its things");
    let row = park.row("busker");
    let hidden = |tile: &Cell| {
        furniture.share_hidden(park.city().tile_to_world(*tile), Vec2::new(16.0, 46.0))
    };
    let allowed: Vec<Cell> = park_tiles(&park)
        .into_iter()
        .filter(|tile| {
            allows(
                &mut ParkGround,
                park.city(),
                &park.plan("busker", *tile),
                &[],
            )
        })
        .collect();
    assert!(!allowed.is_empty() && allowed.len() < park_tiles(&park).len());
    for tile in &allowed {
        let at = park.city().tile_to_world(*tile);
        assert!(
            furniture.leaves_her_way(at, row.obstructs_within()),
            "{tile:?}"
        );
        assert_eq!(hidden(tile), 0.0, "{tile:?} no tree hides him");
    }
}

#[test]
fn a_park_with_no_better_place_offers_more_and_more_hidden_ground() {
    let park = a_park();
    let furniture = park
        .map
        .park_furniture(PARK)
        .expect("a park with its things");
    let row = park.row("busker");
    let tiles = park_tiles(&park);
    let rule: &dyn StreetRule = &ParkGround;
    let lists = rule.lists_best_first(park.city(), &row, &tiles);
    let first: Vec<Cell> = tiles
        .iter()
        .copied()
        .filter(|tile| {
            allows(
                &mut ParkGround,
                park.city(),
                &park.plan("busker", *tile),
                &[],
            )
        })
        .collect();
    assert_eq!(lists[0], first, "first the tiles the rule allows");
    // A flock has no body, so no bench narrows its way and the trees alone tell the lists apart.
    let flocks = rule.lists_best_first(park.city(), &park.row("pigeon_flock"), &tiles);
    for pair in flocks.windows(2) {
        assert!(pair[0].iter().all(|tile| pair[1].contains(tile)));
        assert!(
            pair[1].len() > pair[0].len(),
            "each offers ground the one before did not"
        );
    }
    let past_the_benches: Vec<Cell> = tiles
        .iter()
        .copied()
        .filter(|tile| {
            furniture.leaves_her_way(park.city().tile_to_world(*tile), row.obstructs_within())
        })
        .collect();
    assert_eq!(
        lists.last(),
        Some(&past_the_benches),
        "the last leaves out only the ground beside a bench"
    );
    let street: Vec<Cell> = vec![park.tile(far_off(), 2, 1)];
    assert_eq!(
        rule.lists_best_first(park.city(), &row, &street),
        std::slice::from_ref(&street)
    );
}

#[test]
fn a_body_on_its_way_past_may_cross_a_lamps_foot() {
    let street = a_street_with(|draft| {
        let map = draft.so_far().map;
        let run = map.street_network().by_key(far_off()).expect("a street");
        let tile = run.tile_rect().position + Cell::new(5, 0);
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
    let at = street.city().tile_to_world(street.tile(far_off(), 5, 0));
    let row = street.row("night_raid");
    let stands = EventPlan::new(&row, at, &[]);
    let passes = EventPlan::new(&row, at, &[at, at + Vec2::new(320.0, 0.0)]);
    assert!(!allows(&mut FixtureGround, street.city(), &stands, &[]));
    assert!(allows(&mut FixtureGround, street.city(), &passes, &[]));
}

#[test]
fn a_zebra_of_the_engines_road_is_kept_like_the_rest_of_it() {
    let street = a_street_with(|draft| {
        let run = draft
            .so_far()
            .map
            .street_network()
            .by_key(far_off())
            .expect("a street");
        let rect = run.tile_rect();
        let zebra = CellRect::new(rect.position.x + 4, rect.position.y + 2, 3, rect.size.y - 4);
        draft.fill_rect(zebra, TileType::Crossing);
    });
    let fires = FireStreets {
        kept_open: [far_off()].into_iter().collect(),
        ..FireStreets::default()
    };
    let middle = street.map.lattice().across().width() as i32 / 2;
    let tile = street.tile(far_off(), 5, middle);
    assert_eq!(street.city().tile_at(tile), TileType::Crossing);
    let cart = street.plan("food_cart", tile);
    assert!(!allows(&mut KeptRoad(fires), street.city(), &cart, &[]));
}

#[test]
fn what_stands_keeps_off_a_lamps_foot_but_a_crowd_in_ranks_and_a_row_with_no_body_need_not() {
    let street = a_street_with(|draft| {
        let map = draft.so_far().map;
        let run = map.street_network().by_key(far_off()).expect("a street");
        let tile = run.tile_rect().position + Cell::new(5, 0);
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
    for (id, along, allowed) in [
        ("night_raid", 6, false),
        ("night_raid", 8, true),
        ("protest", 5, true),
        ("firefight", 5, true),
        ("pigeon_flock", 5, true),
    ] {
        let plan = street.plan(id, street.tile(far_off(), along, 0));
        let said = allows(&mut FixtureGround, street.city(), &plan, &[]);
        assert_eq!(said, allowed, "{id} {along}");
    }
}

#[test]
fn what_is_only_heard_on_quiet_ground_may_stand_and_what_is_loud_on_it_may_not() {
    let street = a_street_with(|_| {});
    let leaf = street.row("leaf_blower");
    let cafe = street.row("cafe_tables");
    let (loud, heard) = (leaf.loud_within(), leaf.heard_within());
    assert!(cafe.loud_within() < loud && loud < heard);
    let ground = Rect::new(1000.0, 1000.0, 256.0, 256.0);
    let beside =
        |row: &Rc<EventDef>, gap: f64| EventPlan::new(row, Vec2::new(1000.0 - gap, 1128.0), &[]);
    let mut rule = QuietGround(vec![ground]);
    let mut said = |plan: &EventPlan| allows(&mut rule, street.city(), plan, &[]);
    assert!(!said(&beside(&leaf, loud * 0.5)));
    assert!(said(&beside(&leaf, (loud + heard) * 0.5)));
    let between = (cafe.loud_within() + loud) * 0.5;
    assert!(
        said(&beside(&cafe, between)),
        "each row by its own loudness"
    );
    assert!(!said(&beside(&leaf, between)));
    assert!(said(&beside(&street.row("pigeon_flock"), 0.0)));
}

#[test]
fn somebody_a_tenth_hidden_behind_a_tree_is_not_offered_first() {
    let park = a_park();
    let furniture = park
        .map
        .park_furniture(PARK)
        .expect("a park with its things");
    let slightly = park_tiles(&park).into_iter().find(|tile| {
        let at = park.city().tile_to_world(*tile);
        let hidden = furniture.share_hidden(at, Vec2::new(16.0, 46.0));
        hidden > 0.0 && hidden <= 0.1
    });
    let tile = slightly.expect("a tile where a crown takes a little of somebody");
    let flock = park.plan("pigeon_flock", tile);
    assert!(!allows(&mut ParkGround, park.city(), &flock, &[]));
}
