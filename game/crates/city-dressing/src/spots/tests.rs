//! What stands in the spots, on a recorded city. Carries `test_street_spots.gd`; the places themselves are held to
//! the old game's in `fixtures/tests.rs`.

use super::*;
use crate::fixtures::tests::recorded;

#[test]
fn a_side_has_one_spot_clear_of_openings_and_none_where_trees_stand() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let mut sides = Vec::new();
    for segment in map.street_segments() {
        for &lane in segment.section(map.lattice()).curb_lanes() {
            sides.push(StreetSide::new(map.lattice(), segment.key(), lane));
        }
    }
    let planted: BTreeSet<SideId> = sides.iter().step_by(3).map(StreetSide::identity).collect();
    let found = laid_on(city, &sides, &planted);
    let opened = openings(city);
    let mut mailboxes = 0;
    for thing in &found {
        let side = thing.side().expect("on a side");
        assert!(!planted.contains(&side.identity()));
        let ends = [false, true].map(|far| side.stretch(far, FIRST_TILE, TILES));
        let end = ends.iter().find(|end| end.encloses(thing.foot()));
        let end = *end.expect("within the third and fourth tile from an end");
        assert!(is_clear(side, end, 0.0, &opened), "{:?}", thing.place());
        mailboxes += i64::from(thing.kind() == Kind::Mailbox);
    }
    assert!(mailboxes > 0 && mailboxes <= row_of(Kind::Mailbox).how_many().max(16));
}

/// Both sides of every street of a recorded city, and what stands in their spots, by side.
fn spotted(map: &facts::CityMap, city: CityNow<'_>) -> (usize, BTreeMap<SideId, Vec<Fixture>>) {
    let mut sides = Vec::new();
    for segment in map.street_segments() {
        for &lane in segment.section(map.lattice()).curb_lanes() {
            sides.push(StreetSide::new(map.lattice(), segment.key(), lane));
        }
    }
    let mut found: BTreeMap<SideId, Vec<Fixture>> = BTreeMap::new();
    for thing in laid_on(city, &sides, &BTreeSet::new()) {
        let side = thing.side().expect("on a side").identity();
        found.entry(side).or_default().push(thing);
    }
    (sides.len(), found)
}

/// Two sides in five have a spot, each with one thing or two that go together, 8 px apart and within 6 px of the spot's
/// near end; a hydrant and a bin stand by themselves, and newspapers before shops and offices alone.
#[test]
fn a_spot_holds_what_may_stand_together() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let (sides, found) = spotted(&map, city);
    let share = found.len() as f64 / sides as f64;
    assert!((share - 0.4).abs() < 0.06, "{share}");
    let mut seen = BTreeSet::new();
    let mut farthest = 0.0_f64;
    for things in found.values() {
        let kinds: Vec<Kind> = things.iter().map(Fixture::kind).collect();
        seen.insert(kinds.iter().map(|&kind| kind as i32).collect::<Vec<_>>());
        let side = things[0].side().expect("on a side");
        let along = |of: Vec2| if side.runs_up() { of.y() } else { of.x() };
        match kinds[..] {
            [Kind::Hydrant | Kind::Bin | Kind::Bicycle] | [Kind::BikeStand, Kind::BikeStand] => {}
            [Kind::Mailbox | Kind::RelayBox | Kind::NewsBoxes] => {}
            [
                Kind::Mailbox | Kind::RelayBox | Kind::NewsBoxes | Kind::BikeStand,
                Kind::Bin,
            ] => {}
            _ => panic!("{kinds:?} in one spot"),
        }
        let toward = side.toward_the_road();
        for thing in things {
            let faces = thing.faces();
            match thing.kind() {
                Kind::Hydrant => assert_eq!(faces, toward),
                Kind::Bin | Kind::BikeStand => assert_eq!(faces, Cell::ZERO),
                Kind::Bicycle => {
                    assert_eq!(faces.x * toward.x + faces.y * toward.y, 0);
                }
                _ => assert_eq!(faces, -toward),
            }
        }
        let block = map.starting_purpose(map.anchor_of(side.block()));
        let before_shops = matches!(block, BlockPurpose::Commercial | BlockPurpose::Civic);
        let has = |kind: Kind| kinds.contains(&kind);
        assert!(!has(Kind::NewsBoxes) || before_shops);
        assert!(!before_shops || !(has(Kind::Hydrant) || has(Kind::BikeStand)));
        let ends = [false, true].map(|far| side.stretch(far, 3, 2));
        let end = ends.iter().position(|end| end.encloses(things[0].foot()));
        let end = end.expect("in the third and fourth tile");
        let inset = if end == 0 {
            along(things[0].foot().position) - along(ends[0].position)
        } else {
            along(ends[1].end()) - along(things[0].foot().end())
        };
        assert!((-0.01..=6.01).contains(&inset), "{inset}");
        farthest = farthest.max(inset);
        if let [first, second] = things[..].iter().collect::<Vec<_>>()[..] {
            let gap = if end == 0 {
                along(second.foot().position) - along(first.foot().end())
            } else {
                along(first.foot().position) - along(second.foot().end())
            };
            assert!((gap - 8.0).abs() < 0.01, "{gap}");
        }
    }
    assert!(seen.len() >= 8, "{seen:?}");
    assert!((farthest - 6.0).abs() < 0.01, "{farthest}");
}

/// Every four by four blocks that have a spot have a mailbox, and what more there are stand a block from any other; the
/// relay boxes stand two blocks from every mailbox and from each other.
#[test]
fn a_mailbox_is_near_everywhere_and_a_relay_box_near_none() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let (_, found) = spotted(&map, city);
    let field = |side: &SideId| (side.street.junction.x / 4, side.street.junction.y / 4);
    let of_kind = |kind: Kind| {
        let of_it = found
            .iter()
            .filter(move |(_, things)| things[0].kind() == kind);
        of_it.map(|(side, things)| (*side, things[0].place()))
    };
    let with_a_spot: BTreeSet<(i32, i32)> = found.keys().map(field).collect();
    let boxes: Vec<(SideId, Vec2)> = of_kind(Kind::Mailbox).collect();
    let with_a_box: BTreeSet<(i32, i32)> = boxes.iter().map(|(side, _)| field(side)).collect();
    assert_eq!(with_a_box, with_a_spot);
    let many = row_of(Kind::Mailbox).how_many() as usize;
    assert_eq!(boxes.len(), many.max(with_a_spot.len()));
    let relays: Vec<(SideId, Vec2)> = of_kind(Kind::RelayBox).collect();
    assert_eq!(relays.len() as i64, row_of(Kind::RelayBox).how_many());
    let period = Vec2::new(
        map.lattice().up().period_px(),
        map.lattice().across().period_px(),
    );
    let blocks = |a: Vec2, b: Vec2| {
        let apart = ((a - b) / period).abs();
        apart.x() + apart.y()
    };
    // One for each field first, wherever it falls; the others are the ones that keep away.
    let near = |(i, &(_, at)): (usize, &(SideId, Vec2))| {
        let others = boxes[..i].iter().chain(&boxes[i + 1..]);
        others
            .map(|&(_, other)| blocks(at, other))
            .any(|apart| apart < 0.7)
    };
    let crowded = boxes.iter().enumerate().filter(|&one| near(one)).count();
    assert!(
        crowded <= 2 * with_a_spot.len() / 3,
        "{crowded} of {}",
        boxes.len()
    );
    for (i, &(_, at)) in relays.iter().enumerate() {
        let others = relays[i + 1..].iter().chain(&boxes);
        // The spots' middles are what is measured, and a thing is up to 28 px off its spot's.
        assert!(
            others
                .map(|&(_, other)| blocks(at, other))
                .all(|apart| apart > 1.7)
        );
    }
}

/// An alley and an archway onto a court are ways in, and the ground before each stays clear; on a side that runs up the
/// screen so does the ground above it that a tall thing would hide.
#[test]
fn an_archway_opens_onto_its_side_as_an_alley_does() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let opened = openings(city);
    let archways: Vec<CellRect> = map
        .blocks_with_layouts()
        .into_iter()
        .flat_map(|block| map.layout_of(block).expect("it has one").passage_rects())
        .collect();
    assert!(!archways.is_empty() && !map.alley_lots().is_empty());
    assert!(
        archways
            .iter()
            .chain(map.alley_lots())
            .all(|way| opened.contains(way))
    );
    let mut hidden = 0;
    for thing in spotted(&map, city).1.values().flatten() {
        let side = thing.side().expect("on a side");
        let row = row_of(thing.kind());
        let above = thing
            .foot()
            .grow_side(Edge::Top, if side.runs_up() { row.hides() } else { 0.0 });
        hidden += i32::from(side.runs_up() && row.hides() > 0.0);
        for &opening in &opened {
            assert!(
                !above.intersects(side.ground_before(opening, 1)),
                "{:?}",
                thing.place()
            );
        }
    }
    assert!(hidden > 0);
}

#[test]
fn a_bicycle_points_either_way_along_its_street() {
    let (_, draft) = recorded(4242, false);
    let mut ways = BTreeSet::new();
    for number in 1..12 {
        let mut other = draft.clone();
        other.generated_from(number);
        let city = other.so_far();
        for thing in spotted(city.map, city).1.values().flatten() {
            if thing.kind() == Kind::Bicycle {
                ways.insert((thing.faces().x, thing.faces().y));
            }
        }
    }
    assert_eq!(ways.len(), 4, "{ways:?}");
}

/// Where only one field has spots its first mailbox stands wherever it falls, and each one more a block from all others.
#[test]
fn further_mailboxes_stand_a_block_apart() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let mut sides = Vec::new();
    for segment in map.street_segments() {
        let junction = segment.key().junction;
        if junction.x < 4 && junction.y < 4 {
            for &lane in segment.section(map.lattice()).curb_lanes() {
                sides.push(StreetSide::new(map.lattice(), segment.key(), lane));
            }
        }
    }
    let period = Vec2::new(
        map.lattice().up().period_px(),
        map.lattice().across().period_px(),
    );
    let boxes: Vec<Vec2> = sites(city, &sides, &BTreeSet::new())
        .iter()
        .zip(0..)
        .filter_map(|(site, at)| {
            let mut kinds = BTreeMap::new();
            give_out_the_mailboxes(city, &sites(city, &sides, &BTreeSet::new()), &mut kinds);
            kinds.contains_key(&at).then(|| site.ground().center())
        })
        .collect();
    assert!(boxes.len() > 2, "{}", boxes.len());
    for (i, a) in boxes.iter().enumerate() {
        for b in &boxes[i + 1..] {
            let apart = ((*a - *b) / period).abs();
            assert!(apart.x() + apart.y() >= 1.0, "{apart:?}");
        }
    }
}

/// A thing on a side that runs up the screen hides what is right above it, so a way in there closes the spot below it; on
/// a side across the screen it hides the wall alone.
#[test]
fn a_tall_thing_keeps_off_the_ground_below_a_way_in() {
    let (map, _) = recorded(4242, false);
    let mut seen = [0; 2];
    for segment in map.street_segments() {
        for &lane in segment.section(map.lattice()).curb_lanes() {
            let side = StreetSide::new(map.lattice(), segment.key(), lane);
            for &opening in map.alley_lots() {
                let before = side.ground_before(opening, 1);
                if !before.has_area() {
                    continue;
                }
                let size = Vec2::new(before.size.x(), 10.0);
                let below = Rect::at(Vec2::new(before.position.x(), before.end().y() + 5.0), size);
                assert!(is_clear(&side, below, 0.0, &[opening]));
                assert_eq!(is_clear(&side, below, 20.0, &[opening]), !side.runs_up());
                seen[usize::from(side.runs_up())] += 1;
            }
        }
    }
    assert!(seen[0] > 0 && seen[1] > 0, "{seen:?}");
}
