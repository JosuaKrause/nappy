use super::{EventNow, EventSeen, FakeCity, FakeGround};
use base::{Cell, CellRect, CitySizes, StreetLattice, Vec2};
use facts::{CityDraft, CityNow, Mover, WorldMap};
use rows::EventCatalogue;
use std::rc::Rc;

/// A street across, a crosswalk's end on it, with a lot and an alley below.
fn a_street() -> FakeCity {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let rows: Vec<String> = (0..ACROSS)
        .map(|y| match y {
            1 | 3 => ".".repeat(ACROSS),
            2 => format!("==x{}", "=".repeat(ACROSS - 3)),
            _ => "#".repeat(ACROSS),
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    draft.add_building_lot(CellRect::new(0, 4, 6, 6));
    draft.add_alley(CellRect::new(8, 4, 2, 6));
    FakeCity::new(draft.finish())
}
const ACROSS: usize = 24;

#[test]
fn a_fake_that_is_a_world_answers_every_question_as_the_world_it_holds() {
    let city = a_street();
    let now = CityNow {
        map: &city.map,
        today: &city.today,
    };
    let ground = FakeGround {
        world: city.clone(),
        held: Vec::new(),
        made_way: Vec::new(),
        cars_leave: Vec::new(),
        calm_again: 0,
    };
    let (mut streets, mut roads, mut crossings, mut lots, mut alleys) = (0, 0, 0, 0, 0);
    let fakes: [&dyn WorldMap; 2] = [&city, &ground];
    for fake in fakes {
        assert_eq!(fake.walk_tiles(), now.walk_tiles());
        assert_eq!(fake.walkable_lut(), now.walkable_lut());
        assert_eq!(fake.has_ground(), now.has_ground());
        assert!(fake.lattice().is_some());
        assert_eq!(
            fake.ground_for(Mover::lattice()),
            now.ground_for(Mover::lattice())
        );
        for tile in CellRect::at(Cell::ZERO, now.size_in_tiles()).cells() {
            assert_eq!(fake.is_street(tile), now.is_street(tile));
            assert_eq!(fake.is_carriageway(tile), now.is_carriageway(tile));
            assert_eq!(fake.is_crossing(tile), now.is_crossing(tile));
            assert_eq!(fake.sidewalk_inward(tile), now.sidewalk_inward(tile));
            assert_eq!(fake.corridor_offsets(tile), now.corridor_offsets(tile));
            assert_eq!(fake.junction_box_at(tile), now.junction_box_at(tile));
            assert_eq!(fake.alley_at(tile), now.alley_at(tile));
            assert_eq!(fake.lot_at(tile), now.lot_at(tile));
            let (x, y) = (i64::from(tile.x), i64::from(tile.y));
            assert_eq!(fake.is_open_to_sight(x, y), now.is_open_to_sight(x, y));
            for layers in [Mover::GROUND, Mover::STREETS, Mover::POSTS] {
                assert_eq!(
                    fake.ground_lets(tile, layers),
                    now.ground_lets(tile, layers)
                );
            }
            for vertical in [false, true] {
                let kind = now.street_kind_at(vertical, tile);
                assert_eq!(fake.street_kind_at(vertical, tile), kind);
            }
            streets += u32::from(fake.is_street(tile));
            roads += u32::from(fake.is_carriageway(tile));
            crossings += u32::from(fake.is_crossing(tile));
            lots += u32::from(fake.lot_at(tile).has_area());
            alleys += u32::from(fake.alley_at(tile).has_area());
        }
    }
    // The street has each of them, so none of the answers above is the one a world gives that knows no street.
    for found in [streets, roads, crossings, lots, alleys] {
        assert!(found > 0);
    }
}

#[test]
fn a_look_sees_whether_it_waits_telegraphs_and_stands_for_its_notice_and_whether_it_has_a_way() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("alley_robbery").expect("a row");
    let mut now = EventNow::standing(&row, Vec2::ZERO);
    let of = |now: &EventNow| {
        let seen = EventSeen::of(now);
        [
            seen.is_waiting,
            seen.is_telegraphing,
            seen.is_standing_for_its_notice,
            seen.has_a_way,
        ]
    };
    now.is = super::EventIs::default();
    now.ways = vec![Vec2::ZERO];
    assert_eq!(of(&now), [false; 4], "one place is no way");
    now.is.waiting = true;
    assert_eq!(of(&now), [true, false, false, false]);
    now.is.waiting = false;
    now.is.telegraphing = true;
    assert_eq!(of(&now), [false, true, false, false]);
    now.is.standing_for_its_notice = true;
    now.ways.push(Vec2::new(32.0, 0.0));
    assert_eq!(of(&now), [false, true, true, true]);
}

#[test]
fn a_place_back_along_a_trail_is_on_it_and_past_its_oldest_on_in_the_same_line() {
    // Oldest first: 30 px to the east, then 40 px to the south, where it stands.
    let trail = [
        Vec2::new(0.0, 0.0),
        Vec2::new(30.0, 0.0),
        Vec2::new(30.0, 40.0),
    ];
    assert_eq!(super::place_back(&trail, 0.0), Vec2::new(30.0, 40.0));
    assert_eq!(super::place_back(&trail, -5.0), Vec2::new(30.0, 40.0));
    assert_eq!(super::place_back(&trail, 10.0), Vec2::new(30.0, 30.0));
    assert_eq!(super::place_back(&trail, 40.0), Vec2::new(30.0, 0.0));
    assert_eq!(super::place_back(&trail, 55.0), Vec2::new(15.0, 0.0));
    assert_eq!(super::place_back(&trail, 100.0), Vec2::new(-30.0, 0.0));
    assert_eq!(
        super::place_back(&trail[..1], 10.0),
        Vec2::new(0.0, 0.0),
        "one place has no line"
    );
    assert_eq!(super::place_back(&[], 10.0), Vec2::ZERO);
}
