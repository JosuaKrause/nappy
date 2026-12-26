use super::*;
use crate::generate;
use crate::tests::stand_ins::{NothingRefused, a_tree_on, a_walk, sizes_named};
use base::{Random, RunTrace, TileType};
use facts::{CityDraft, PrecinctSpan, RouteTree, TutorialRoute};

fn a_good_city() -> CityDraft {
    let lattice = sizes_named("even");
    generate(1000, &lattice, &NothingRefused, &mut RunTrace::new())
}

/// The problems of the good city once `spoil` has been at it.
fn after(spoil: impl FnOnce(&mut CityDraft)) -> Vec<String> {
    let mut city = a_good_city();
    spoil(&mut city);
    validation_problems(city.so_far(), &NothingRefused)
}

/// Whether some problem has `words` in it, and says what there is instead.
fn assert_told(problems: &[String], words: &str) {
    let is_told = problems.iter().any(|problem| problem.contains(words));
    assert!(is_told, "{words:?} is not in {problems:?}");
}

fn calm_blocks(city: &CityDraft) -> Vec<Cell> {
    city.so_far().today.calm_blocks_now().to_vec()
}

#[test]
fn the_good_city_has_no_problem_and_one_with_no_home_only_that() {
    assert_eq!(after(|_| ()), Vec::<String>::new());
    let homeless = after(|city| city.lay_home(CellRect::default()));
    assert_eq!(homeless, ["no home was placed"]);
}

#[test]
fn a_shallow_building_and_a_yard_that_is_no_yard_are_told() {
    let shallow = after(|city| city.add_building_lot(CellRect::new(0, 0, 3, 1)));
    let words = "building lot [P: (0, 0), S: (3, 1)] is 1 row deep, a building here needs 4: a wall and a roof";
    assert_eq!(shallow, [words]);
    let on_a_street = after(|city| city.add_front_yard(CellRect::new(0, 0, 2, 2)));
    assert_eq!(
        on_a_street,
        ["front yard [P: (0, 0), S: (2, 2)] is walkable ground"]
    );
    let on_a_house = after(|city| {
        let lot = city.laid().building_lots()[0];
        city.add_front_yard(lot);
    });
    assert_told(&on_a_house, "is built over");
}

#[test]
fn too_little_calm_and_calm_beside_calm_are_told() {
    let little = after(|city| {
        for block in calm_blocks(city).into_iter().skip(4) {
            city.plan_block(block, BlockPlan::of(BlockPurpose::Residential));
        }
        city.repaint();
    });
    assert_told(&little, "only 4 calm blocks, need 5");
    for step in [
        Cell::RIGHT,
        Cell::DOWN,
        Cell::new(1, 1),
        Cell::new(1, -1),
        Cell::LEFT,
    ] {
        let beside = after(|city| {
            let park = city.laid().tutorial_ground().unwrap().park_blocks()[0];
            city.plan_block(park + step, BlockPlan::of(BlockPurpose::Courtyard));
            city.repaint();
        });
        assert_told(&beside, "are in each other's ring");
    }
}

#[test]
fn a_city_with_no_zone_to_walk_through_is_told() {
    let built = |purpose: BlockPurpose| {
        after(move |city| {
            for anchor in city.laid().zone_anchors() {
                city.plan_block(anchor, BlockPlan::of(purpose));
            }
        })
    };
    let complexes = built(BlockPurpose::Courtyard);
    assert_told(&complexes, "only 0 open multi-block calm zones, need 1");
    assert_told(&complexes, "no open calm zone is 2 blocks square");
    let narrow = after(|city| {
        for anchor in city.laid().zone_anchors() {
            city.record_zone(anchor, CellRect::at(anchor, Cell::new(2, 1)));
        }
    });
    assert_told(&narrow, "no open calm zone is 2 blocks square");
}

#[test]
fn calm_that_does_not_last_and_a_missing_swing_are_told() {
    let taken = after(|city| {
        for block in calm_blocks(city).into_iter().skip(1) {
            let plan = city.laid().plan_of(block).unwrap();
            let plan = plan.then(BlockPurpose::Requisitioned, 9, base::BlockCause::Scheduled);
            city.plan_block(block, plan);
        }
    });
    assert_told(&taken, "blocks stay calm for the whole run, need 2");
    let no_swing = after(|city| {
        let park = city.laid().swing_park().unwrap();
        city.plan_block(park, BlockPlan::of(BlockPurpose::Park));
    });
    assert_told(&no_swing, "no park with a playground for day 12's swing");
}

#[test]
fn ground_that_is_cut_off_and_calm_that_is_near_are_told() {
    let island = after(|city| {
        let mass = city
            .laid()
            .lattice()
            .blocks_rect(city.laid().power_station_blocks());
        city.set_tile(mass.center(), TileType::Sidewalk);
    });
    assert_told(&island, "1 of ");
    assert_told(&island, " walkable tiles are cut off from the home");
    let near = after(|city| {
        let step = city.laid().home_tile_rect().position + Cell::DOWN * 2;
        city.set_tile(step, TileType::Park);
    });
    assert_told(&near, "home is only 1 tiles from calm ground, need 38");
}

/// With every other street gone at both ends of the one outside her door.
#[test]
fn calm_no_street_leads_to_is_told() {
    let cut = after(|city| {
        let map = city.laid();
        let home = *map.home_street();
        let at_the_ends = [home.a(), home.b()].map(|end| map.street_network().at_junction(end));
        for street in at_the_ends.concat() {
            if street.key() != home.key() {
                city.mark_street_absent(street.key());
            }
        }
    });
    assert_told(&cut, "cannot be reached from the home street");
}

/// Each clause of the station's, broken alone.
#[test]
fn a_station_that_breaks_a_clause_is_told() {
    let moved = |blocks: CellRect, door: Option<Cell>| {
        after(|city| {
            let map = city.laid();
            let station = (
                map.power_station_blocks(),
                map.power_station_door_street().unwrap().key(),
            );
            let mut street = station.1;
            if let Some(block) = door {
                street.junction = block;
            }
            let blocks = if blocks.has_area() { blocks } else { station.0 };
            let door = map.power_station_door_tiles();
            city.record_power_station(blocks, street, door);
        })
    };
    let nowhere = CellRect::default();
    assert_told(
        &moved(CellRect::new(1, 1, 2, 1), None),
        "is not a two-block-wide landmark",
    );
    assert_told(
        &moved(nowhere, Some(Cell::new(4, 5))),
        "door is 2 blocks from the home, need 4",
    );
    let gone = after(|city| {
        let street = city.laid().power_station_door_street().unwrap().key();
        city.mark_street_absent(street);
    });
    assert_told(
        &gone,
        "the power station's door does not open onto a street",
    );
    let in_hers = after(|city| city.record_junction_regions(&[0; 144]));
    assert_eq!(
        in_hers,
        ["the power station's door is in the home's region"]
    );
}

#[test]
fn ground_the_tutorial_no_longer_has_is_told() {
    let ground = |city: &CityDraft| city.laid().tutorial_ground().unwrap().clone();
    let gone = after(|city| city.mark_street_absent(ground(city).marked_streets()[0]));
    assert_told(&gone, "is not a street of the city");
    let paved = after(|city| {
        let street = ground(city).marked_streets()[0];
        let (at, runs_up) = (street.junction, street.runs_up);
        let (corridor, from) = if runs_up { (at.x, at.y) } else { (at.y, at.x) };
        city.add_precinct(PrecinctSpan {
            runs_up,
            corridor: corridor.into(),
            from_block: from.into(),
            to_block: from.into(),
        });
    });
    assert_told(&paved, "is not an ordinary street at");
    let built = after(|city| {
        let block = ground(city).plain_blocks()[0];
        city.plan_block(block, BlockPlan::of(BlockPurpose::Civic));
    });
    assert_told(&built, "is not plain residential");
    let no_park = after(|city| {
        let park = ground(city).park_blocks()[1];
        city.carve_block(park, facts::BlockLayout::new());
    });
    assert_told(&no_park, "the tutorial's second walk: its park");
    assert_told(&no_park, "is not a one-block park with a playground");
    let beside_the_main_road = after(|city| {
        let park = ground(city).park_blocks()[0];
        city.lay_main_road(park.x.into());
    });
    assert_told(&beside_the_main_road, "tutorial");
}

/// Walks that do not hold as the routes lay them.
struct Walks(Option<bool>);

impl CityChecks for Walks {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        a_tree_on(city, &[])
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        self.0.map(|reaches| a_walk(city, walk, reaches))
    }
    fn assign_regions(&self, _: &mut CityDraft, _: &mut Random) {}
}

#[test]
fn a_walk_with_no_route_and_one_with_no_way_on_are_told() {
    let city = a_good_city();
    let of = |walks: Walks| validation_problems(city.so_far(), &walks);
    let none = "the tutorial's first walk: its route has a street or a park missing, or no doorstep to start from";
    assert_eq!(of(Walks(None)), [none]);
    let stuck = "the tutorial's first walk: no other calm area is reached from the doorstep with its ground out";
    assert_eq!(of(Walks(Some(false))), [stuck]);
    assert_eq!(
        first_problem(city.so_far(), &Walks(None)).as_deref(),
        Some(none)
    );
}
