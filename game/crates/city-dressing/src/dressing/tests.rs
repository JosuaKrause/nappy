use super::*;
use crate::fixtures::tests::recorded;
use base::tuning::RUN_LENGTH_DAYS;
use ports::Dressing as _;

#[test]
fn a_late_day_lays_more_than_an_early_one_and_its_solid_heaps_are_on_the_ground() {
    let (map, draft) = recorded(4242, false);
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let mut dressing = Dressing::new(Rc::clone(&map));
    dressing.lay_the_day(&mut today, 1, &[], &[], &[]);
    assert!(
        dressing.laid().is_empty(),
        "nothing lies before the fifth day"
    );
    dressing.lay_the_day(&mut today, 6, &[], &[], &[]);
    let early = dressing.laid().len();
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    assert!(dressing.laid().len() > early && early > 0);
    let sacks = dressing.sacks.as_ref().expect("the day has its sacks");
    let heaps: Vec<_> = sacks.placed().filter(|(_, one)| one.stops_her()).collect();
    assert!(!heaps.is_empty(), "large heaps stand on the last day");
    let now = CityNow {
        map: &map,
        today: &today,
    };
    for (_, heap) in &heaps {
        for tile in heap.tiles_under(map.grid()) {
            assert!(now.is_obstructed(tile), "{tile:?}");
        }
    }
    dressing.lay_the_day(&mut today, 1, &[], &[], &[]);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(
        now.obstructed_tiles().is_empty(),
        "the ground is given back"
    );
}

#[test]
fn a_city_on_its_last_day_keeps_every_thing_clear_of_the_next() {
    let (map, draft) = recorded(4245, false);
    let today = draft.so_far().today.clone();
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let sites = sacks::sites_on(city, RUN_LENGTH_DAYS);
    assert_eq!(
        sacks::alley_pile_tiles(city, RUN_LENGTH_DAYS),
        sites
            .iter()
            .filter(|site| site.pile && site.in_an_alley)
            .map(|site| site.tile)
            .collect::<Vec<_>>()
    );
    let ground: std::collections::BTreeSet<i64> = (0..map.size_in_tiles().x)
        .flat_map(|x| (0..map.size_in_tiles().y).map(move |y| Cell::new(x, y)))
        .map(|tile| ground::ground_of(city, tile, i64::from(RUN_LENGTH_DAYS as u32)))
        .collect();
    assert!(ground.contains(&rows::ground_tiles::SIDEWALK_KERB_MAIN_E));
    assert!(ground.contains(&rows::ground_tiles::ROAD_CRACKED_BROKEN_A));
}
