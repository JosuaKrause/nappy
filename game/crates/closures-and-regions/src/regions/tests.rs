use super::*;
use base::{Cell, CitySizes, Json, OrderedMap, StreetId, StreetLattice};
use facts::CityMap;
use facts::map::city_draft::CityDraft;

/// The recorded old cities: their seed and the sizes they were made on. They are `facts`' own files.
fn recorded(seed: i64, uneven: bool) -> (CityMap, CityDraft) {
    let asked: OrderedMap<String, String> = [
        ("block", "10x10"),
        ("streets-up", "80,128"),
        ("streets-across", "72,96"),
    ]
    .iter()
    .filter(|_| uneven)
    .map(|(name, said)| (name.to_string(), said.to_string()))
    .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let file = format!(
        "{}/../facts/tests/old_game/answers/city-{seed}.json",
        env!("CARGO_MANIFEST_DIR")
    );
    let file = std::fs::read_to_string(file).expect("the recorded city");
    let file = Json::parse(&file).expect("the recorded city is JSON");
    let value = file.get("value").expect("a file holds a value");
    let rule = lattice.ground_rule();
    let map = CityMap::of_a_file(value, &lattice, &rule).expect("a finished city");
    let mut draft = CityDraft::of_a_file(value, &lattice, &rule).expect("a drafted city");
    draft.record_junction_regions(&[]);
    draft.record_calm_regions(&[]);
    draft.record_wall_ends(&OrderedMap::new());
    draft.repaint();
    (map, draft)
}

#[test]
fn a_recorded_city_is_partitioned_as_the_old_game_did_it() {
    // The third was made on streets and blocks of other sizes.
    for (seed, uneven) in [(4242, false), (4245, false), (4247, true)] {
        let (old, mut draft) = recorded(seed, uneven);
        let mut draws = Random::new(base::hash::hash_text(&format!("regions:{seed}")));
        assign_regions(&mut draft, &mut draws);
        let made = draft.laid();
        let nodes = StreetNetwork::node_total();
        for node in 0..nodes {
            assert_eq!(
                made.region_of_node(node),
                old.region_of_node(node),
                "city {seed}, junction {node}"
            );
        }
        assert_eq!(made.region_has_calm(), old.region_has_calm(), "city {seed}");
        for segment in old.street_network().segments() {
            for otherwise in [false, true] {
                assert_eq!(
                    made.wall_stands_at_a(segment.key(), otherwise),
                    old.wall_stands_at_a(segment.key(), otherwise),
                    "city {seed}, street {:?}",
                    segment.key()
                );
            }
        }
    }
}

/// A line of junctions, `count` long.
fn line(count: usize) -> Vec<Vec<usize>> {
    let mut neighbors = vec![Vec::new(); count];
    for at in 1..count {
        neighbors[at - 1].push(at);
        neighbors[at].push(at - 1);
    }
    neighbors
}

#[test]
fn a_junction_no_street_leads_to_is_in_no_region_and_is_never_a_seed() {
    let mut neighbors = line(3);
    neighbors.push(Vec::new());
    let mut atoms = Atoms::new(4);
    let real = [0, 1, 2];
    let mut draws = Random::new(1);
    let seeds = pick_seeds(&neighbors, &real, &mut atoms, &mut draws);
    assert_eq!(
        seeds.len(),
        3,
        "no more seeds than junctions that are joined"
    );
    assert!(!seeds.contains(&3));
    assert_eq!(grow_regions(4, &neighbors, &mut atoms, &seeds)[3], -1);
}

#[test]
fn the_seeds_after_the_first_are_the_farthest_and_only_the_first_is_drawn() {
    let neighbors = line(9);
    let mut atoms = Atoms::new(9);
    let real: Vec<usize> = (0..9).collect();
    let mut draws = Random::new(7);
    let mut same = Random::new(7);
    let first = same.randi_range(0, 8) as usize;
    let seeds = pick_seeds(&neighbors, &real, &mut atoms, &mut draws);
    assert_eq!(draws.state(), same.state(), "one draw and no more");
    assert_eq!(seeds.len(), REGION_COUNT as usize);
    assert_eq!(seeds[0], first);
    // The second is the end of the line farthest from the first; of two as far, the earlier junction.
    let second = if 8 - first > first { 8 } else { 0 };
    assert_eq!(seeds[1], second);
}

#[test]
fn an_atom_is_claimed_whole_and_holds_one_seed() {
    let neighbors = line(9);
    let mut atoms = Atoms::new(9);
    atoms.union(0, 8);
    let real: Vec<usize> = (0..9).collect();
    for seed in 0..12 {
        let mut draws = Random::new(seed);
        let seeds = pick_seeds(&neighbors, &real, &mut atoms, &mut draws);
        assert!(
            !(seeds.contains(&0) && seeds.contains(&8)),
            "two seeds in one atom: {seeds:?}"
        );
        let regions = grow_regions(9, &neighbors, &mut atoms, &seeds);
        assert_eq!(regions[0], regions[8], "the two ends are one atom");
        assert!(regions.iter().all(|&region| region >= 0));
    }
}

#[test]
fn a_recorded_city_keeps_what_the_atoms_promise() {
    let (_, mut draft) = recorded(4242, false);
    assign_regions(&mut draft, &mut Random::new(5));
    let city = draft.so_far();
    let regions: BTreeSet<i64> = (0..StreetNetwork::node_total())
        .map(|node| city.map.region_of_node(node))
        .filter(|&region| region >= 0)
        .collect();
    assert_eq!(regions, (0..REGION_COUNT).collect::<BTreeSet<i64>>());
    let home = city.map.home_street();
    assert_eq!(region_at(city, home.a()), region_at(city, home.b()));
    for area in city.calm_areas() {
        let ends: BTreeSet<i64> = area
            .access
            .iter()
            .filter(|street| city.map.has_street(street.key()))
            .flat_map(|street| [street.a(), street.b()])
            .map(|junction| region_at(city, junction))
            .collect();
        assert_eq!(
            ends.len(),
            1,
            "calm ground in two regions: {:?}",
            area.block
        );
    }
}

/// The car-free streets are walked whole: no wall or door of the split ever stands across one.
#[test]
fn a_precinct_street_is_never_on_the_border_of_the_regions() {
    let mut asked = 0;
    for seed in [4242, 4245] {
        let (_, mut draft) = recorded(seed, false);
        assign_regions(&mut draft, &mut Random::new(5));
        let city = draft.so_far();
        for span in city.map.precinct_stretches() {
            for along in span.from_block..=span.to_block {
                let (x, y) = if span.runs_up {
                    (span.corridor, along)
                } else {
                    (along, span.corridor)
                };
                let key = StreetId {
                    junction: Cell::new(x as i32, y as i32),
                    runs_up: span.runs_up,
                };
                let Some(street) = city.map.street_network().by_key(key) else {
                    continue;
                };
                if !city.map.has_street(key) {
                    continue;
                }
                asked += 1;
                assert_eq!(
                    region_at(city, street.a()),
                    region_at(city, street.b()),
                    "{seed}: {key:?}"
                );
            }
        }
    }
    assert!(asked > 0);
}
