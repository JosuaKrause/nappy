use super::mast_sites_of;
use crate::hand::{Day, city};
use base::{BlockPurpose, Cell, TileType, Vec2, tuning};
use facts::{BlockLayout, BlockPlan, MastSite, WorldMap};

fn sites(day: &Day) -> Vec<MastSite> {
    mast_sites_of(&day.rows, day.now())
}

#[test]
fn the_run_has_its_masts_on_sidewalk_each_under_a_name_of_its_own() {
    let day = Day::new(5);
    let found = sites(&day);
    assert_eq!(found.len() as i64, tuning::MAST_COUNT);
    for (line, site) in found.iter().enumerate() {
        assert_eq!(site.id, format!("mast_{line}"));
        let ground = day.now().tile_at(day.now().world_to_tile(site.foot));
        assert!(matches!(ground, TileType::Sidewalk | TileType::Square));
    }
    assert_eq!(found, sites(&day));
}

/// The masts are spread: each stands where the city lies farthest from those chosen before it.
#[test]
fn the_first_stands_farthest_from_her_door_and_each_next_farthest_from_the_rest() {
    let day = Day::new(5);
    let found = sites(&day);
    let nearest = |at: Vec2, chosen: &[MastSite]| {
        let far = chosen.iter().map(|site| at.distance_to(site.foot));
        far.fold(f64::INFINITY, f64::min)
    };
    let doorstep = day.map.doorstep_world_position();
    for site in &found[1..] {
        assert!(found[0].foot.distance_to(doorstep) >= site.foot.distance_to(doorstep));
    }
    for line in 1..found.len() {
        let own = nearest(found[line].foot, &found[..line]);
        for later in &found[line..] {
            assert!(own >= nearest(later.foot, &found[..line]), "mast {line}");
        }
    }
}

#[test]
fn a_mast_may_stand_on_the_main_road_between_two_junctions_and_on_a_square() {
    let map = city(|draft, lattice| {
        draft.lay_main_road(5);
        for x in 0..11 {
            let lot = lattice.block_rect(Cell::new(x, 0));
            if x == 9 {
                draft.plan_block(Cell::new(9, 0), BlockPlan::of(BlockPurpose::Commercial));
                let mut layout = BlockLayout::new();
                layout.carve_square(lot);
                draft.carve_block(Cell::new(9, 0), layout);
                draft.add_square(lot);
            }
        }
    });
    let day = Day::on(5, map);
    let found = super::candidates(&day.rows, day.now());
    let on_a_road = |at: &Vec2| day.now().tile_at(day.now().world_to_tile(*at)) == TileType::Road;
    assert!(
        !found.iter().any(on_a_road),
        "a foot never stands on the road"
    );
    let up = day.map.lattice().up();
    let middle = up.start_of(5) + up.width() / 2;
    let beside_the_road = found.iter().filter(|at| {
        let tile = day.now().world_to_tile(**at);
        let block_middle = day.map.lattice().across().block_middle(3);
        (i64::from(tile.x) - middle).abs() <= up.width() / 2
            && (i64::from(tile.y) - block_middle).abs() <= up.width() / 2
    });
    assert_eq!(beside_the_road.count(), 1);
    let square = day.map.lattice().block_rect(Cell::new(9, 0));
    let middle_of_it = day.now().tile_rect_to_world(square).center();
    let tile = day.now().world_to_tile(middle_of_it);
    assert!(
        found.contains(&day.middle_of(tile)),
        "the square's own middle"
    );
}

/// A mast never stands on a tree's or a lamp's ground: where one stands at a site, the run has its mast elsewhere.
#[test]
fn no_mast_stands_on_a_fixtures_ground() {
    let taken = sites(&Day::new(5))[0].foot;
    let map = city(|draft, lattice| {
        let tree = rows::Fixture::new(
            rows::fixture::Kind::StreetTree,
            taken,
            lattice.grid().tile_at(taken),
            crate::hand::her_street().key(),
            Vec2::ZERO,
        );
        draft.lay_fixtures(facts::CityFixtures::new(&[tree], lattice.grid()));
    });
    let day = Day::on(5, map);
    let found = sites(&day);
    assert!(
        found
            .iter()
            .all(|site| day.now().world_to_tile(site.foot) != day.now().world_to_tile(taken)),
        "{found:?}"
    );
    assert_eq!(found.len() as i64, tuning::MAST_COUNT);
}
