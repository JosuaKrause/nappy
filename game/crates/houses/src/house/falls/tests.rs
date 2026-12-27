//! Which walls of a house can fall into a street, and what is left of it while one lies there. The houses here are made by
//! hand: sixteen tiles wide (eight bays) and ten deep, the lot from (320, 320) to (832, 640) of the world.

use crate::a_city::{DAY_LIGHT, DealtWindows, a_house, baked_sizes, settled};
use crate::house::{Condition, House, Light, Station, Whose};
use crate::roof_units::{Furniture, Unit};
use crate::stone::window_at;
use base::{BlockPurpose, Cell, CellRect, Color, Rect, StreetId, Vec2, palette};
use facts::FallPlaces;
use rows::WallFall;
use rows::city_kit::{Ground, WindowLook};
use rows::wall_fall::Wall;

/// Eight bays of front under so many floors, with nothing on the roof.
fn a_wide_house(floors: i64, district: BlockPurpose) -> House {
    let mut house = settled(
        a_house((16, 10), floors, district, 3),
        &mut DealtWindows::default(),
    );
    house.units.clear();
    house
}

fn flats() -> House {
    a_wide_house(3, BlockPurpose::Residential)
}

/// The same, dealt so that its front can fall about the pier west of this bay.
fn dealt_at(bay: i64) -> House {
    let mut house = a_house((16, 10), 3, BlockPurpose::Residential, 3);
    house.deal_for_a_fall(bay);
    let mut house = settled(house, &mut DealtWindows::default());
    house.units.clear();
    house
}

/// A wall of the house that lies in the street, its heap's middle at this place.
fn fallen(house: &House, side: Wall, middle: Vec2) -> WallFall {
    let bricks = palette::color_of_brick(5);
    WallFall::new(house.lot, side, middle, house.floors(), bricks)
}

/// A front that lies in the street about the pier of bay 4.
fn open_front(floors: i64) -> House {
    let mut house = a_house((16, 10), floors, BlockPurpose::Residential, 3);
    house.deal_for_a_fall(4);
    let mut house = settled(house, &mut DealtWindows::default());
    let pier = house.pier_at(4);
    house.today.fall = Some(fallen(&house, Wall::South, Vec2::new(pier, 700.0)));
    house
}

/// One thing on the roof whose foot lies in this column, so many rows north of the wall's head.
fn unit(column: i32, row: i32) -> Unit {
    let cell = Cell::new(column, row);
    Unit {
        kind: Furniture::Vent,
        cell,
        cells: vec![cell],
        links: None,
    }
}

#[test]
fn a_front_dealt_to_fall_keeps_its_door_and_escapes_out_of_the_four_bays_at_its_pier() {
    let mut moved = 0;
    for variant in 0..200 {
        let wide = || a_house((16, 10), 3, BlockPurpose::Residential, variant);
        let plain = settled(wide(), &mut DealtWindows::default());
        for pier in [2, 4, 6] {
            let mut house = wide();
            house.deal_for_a_fall(pier);
            let house = settled(house, &mut DealtWindows::default());
            let bare = pier - 2..pier + 2;
            let door = house.drawn_door_bay().expect("a door beside the four bays");
            assert!(!bare.contains(&door), "{variant} {pier}: door {door}");
            for escape in &house.escapes {
                let mut over = escape.bay..escape.bay + 2;
                assert!(over.all(|bay| !bare.contains(&bay)), "{variant} {pier}");
            }
            let was = plain.drawn_door_bay();
            moved += usize::from(was.is_some_and(|bay| bare.contains(&bay)));
        }
    }
    assert!(moved > 0, "some would have had their door there");
}

#[test]
fn a_front_is_offered_a_pier_only_where_four_bays_are_open_and_another_for_the_door() {
    assert_eq!(flats().piers_to_fall_at(), vec![2, 3, 4, 5, 6]);
    let narrow = |columns| {
        settled(
            a_house((columns, 10), 3, BlockPurpose::Residential, 3),
            &mut DealtWindows::default(),
        )
    };
    // Four bays leave none for the door; five leave one, at one of the two piers.
    assert!(narrow(8).piers_to_fall_at().is_empty());
    assert_eq!(narrow(10).piers_to_fall_at(), vec![2, 3]);
    // A covered bay is in the way of every pier within two bays of it.
    let at_an_alley = |alley: i64| {
        let mut house = flats();
        house.covers.alley = (0..16).map(|column| column == alley * 2 + 1).collect();
        house.piers_to_fall_at()
    };
    assert_eq!(at_an_alley(4), vec![2]);
    assert_eq!(at_an_alley(3), vec![6]);
    assert_eq!(at_an_alley(0), vec![3, 4, 5, 6]);
    let shops = a_wide_house(3, BlockPurpose::Commercial);
    assert!(shops.piers_to_fall_at().is_empty());
}

#[test]
fn a_house_that_is_hers_public_burnt_a_yard_or_the_station_loses_no_wall() {
    let may = |house: &House| Wall::ALL.map(|side| house.may_lose(side));
    assert_eq!(may(&flats()), [true; 4]);
    for district in [BlockPurpose::Commercial, BlockPurpose::Industrial] {
        assert_eq!(may(&a_wide_house(3, district)), [true; 4]);
    }
    assert_eq!(may(&a_wide_house(3, BlockPurpose::Civic)), [false; 4]);
    let hers = flats().belonging_to(Whose::Hers(Vec2::new(400.0, 440.0)));
    assert_eq!(may(&hers), [false; 4]);
    let neighbor = flats().belonging_to(Whose::OnHerBlock);
    assert_eq!(may(&neighbor), [true; 4]);
    let yard = flats().belonging_to(Whose::HerYard { is_east: true });
    assert_eq!(may(&yard), [false; 4]);
    let mut station = flats();
    station.dress_as_the_power_station(Station {
        door: 2,
        yard: (0, 4),
    });
    assert_eq!(may(&station), [false; 4]);
    let mut burnt = flats();
    burnt.today.condition = Condition::Burnt;
    assert_eq!(may(&burnt), [false; 4]);
    burnt.today.condition = Condition::Boarded;
    assert_eq!(may(&burnt), [true; 4]);
}

/// The back wall's gap says nothing of how high the house is; of the others there are pictures for three floors.
#[test]
fn a_house_of_more_than_three_floors_loses_its_back_wall_alone() {
    for floors in 1..=6 {
        let house = settled(
            a_house((16, 16), floors, BlockPurpose::Residential, 3),
            &mut DealtWindows::default(),
        );
        assert_eq!(house.floors(), floors);
        let low = floors <= 3;
        let may = Wall::ALL.map(|side| house.may_lose(side));
        assert_eq!(may, [true, low, low, low], "{floors}");
    }
}

#[test]
fn the_front_falls_about_its_pier_only_where_both_bays_at_it_show_a_window_on_every_floor() {
    assert_eq!(dealt_at(4).where_its_front_may_fall(), Some(576.0));
    assert_eq!(flats().where_its_front_may_fall(), None, "nobody dealt it");
    // A column covered up to the first floor takes that floor's window, so its bay shows none there.
    let covered = |columns: &[i64]| {
        let mut house = dealt_at(4);
        house.covers.covered = (0..16).map(|column| columns.contains(&column)).collect();
        house.covers.rows = (0..16).map(|_| (3, 3)).collect();
        house.where_its_front_may_fall()
    };
    assert_eq!(covered(&[6]), None);
    assert_eq!(covered(&[8]), None);
    // An alley takes the ground floor's window alone, which is enough.
    let mut at_an_alley = dealt_at(4);
    at_an_alley.covers.alley = (0..16).map(|column| column == 6).collect();
    assert_eq!(at_an_alley.where_its_front_may_fall(), None);
    // The bays beside the two count for nothing here.
    assert_eq!(covered(&[4, 10]), Some(576.0));
    let mut burnt = dealt_at(4);
    burnt.today.condition = Condition::Burnt;
    assert_eq!(burnt.where_its_front_may_fall(), None);
}

#[test]
fn a_side_wall_falls_only_where_its_heap_and_the_gap_a_house_higher_are_both_on_the_house() {
    let house = flats();
    for side in [Wall::West, Wall::East] {
        // The lot reaches from y 320 to 640, the wall is 192 px high and half a gap 58 px. The gap may begin 16 px over
        // the lot, where the roof reaches over the sidewalk.
        let can = |y| house.can_lose(side, Vec2::new(0.0, y));
        assert!(!can(553.9) && can(554.0), "{side:?}");
        assert!(can(582.0) && !can(582.1), "{side:?}");
    }
}

#[test]
fn nothing_on_the_roof_stands_in_a_side_walls_gap_or_right_before_it() {
    // The heap at y 560, so the gap's middle at 368: the clear ground runs from y 310 to 496, 72 px wide from the edge. A
    // foot in row `r` over the wall's head lies at y 448 - 32 r, one in column `c` at x 336 + 32 c.
    let heap = Vec2::new(0.0, 560.0);
    let with = |column, row| {
        let mut house = flats();
        house.units = vec![unit(column, row)];
        (
            house.can_lose(Wall::West, heap),
            house.can_lose(Wall::East, heap),
        )
    };
    // Columns 0 and 1 lie within 72 px of the west edge, 14 and 15 within 72 px of the east one.
    assert_eq!(with(0, 1), (false, true));
    assert_eq!(with(1, 1), (false, true));
    assert_eq!(with(2, 1), (true, true));
    assert_eq!(with(13, 1), (true, true));
    assert_eq!(with(14, 1), (true, false));
    assert_eq!(with(15, 1), (true, false));
    // Rows: of those over the wall's head, 448 - 32 r is in the ground up to row 4.
    assert_eq!(with(0, 4), (false, true));
    assert_eq!(with(0, 5), (true, true));
}

#[test]
fn a_back_walls_gap_keeps_from_the_sides_and_from_what_stands_on_the_roof() {
    let house = flats();
    let can = |x| house.can_lose(Wall::North, Vec2::new(x, 0.0));
    assert!(!can(394.0) && can(394.1));
    assert!(can(757.9) && !can(758.0));
    // The clear ground is 176 px wide about the gap and reaches from 96 px north of the lot 192 px down, to y 416. A foot
    // in row r lies at y 448 - 32 r, in column c at x 336 + 32 c.
    let with = |column, row, x| {
        let mut house = flats();
        house.units = vec![unit(column, row)];
        house.can_lose(Wall::North, Vec2::new(x, 0.0))
    };
    // Column 5's foot is at x 496: within 88 px of a gap's middle from just over 408 to 584.
    assert!(with(5, 3, 408.0) && !with(5, 3, 409.0));
    assert!(!with(5, 3, 584.0) && with(5, 3, 585.0));
    // Row 1 is at y 416, the first out of the ground; row 2, at 384, is in it.
    assert!(with(5, 1, 500.0) && !with(5, 2, 500.0));
    // Row 7, at y 224, is on the ground's north edge, row 8, at 192, north of it.
    assert!(!with(5, 7, 500.0) && with(5, 8, 500.0));
}

/// The walls the house is offered on this side toward a street whose ground for a heap is `inner`.
fn added(house: &House, side: Wall, inner: Rect) -> Vec<WallFall> {
    let lot = Rect::at(Vec2::new(320.0, 320.0), house.footprint);
    let key = StreetId {
        junction: Cell::new(1, 2),
        runs_up: false,
    };
    let mut found = FallPlaces::default();
    house.add_the_falls(side, lot, inner, key, &mut found);
    found.on(key, 0)
}

fn middles(falls: &[WallFall]) -> Vec<(f64, f64)> {
    falls
        .iter()
        .map(|fall| (fall.middle().x(), fall.middle().y()))
        .collect()
}

#[test]
fn a_back_wall_is_offered_every_sixteen_px_along_the_street_behind_it() {
    let house = flats();
    // The street north of the house: its ground for a heap ends where the lot begins.
    let street = Rect::new(400.0, 192.0, 100.0, 128.0);
    let found = added(&house, Wall::North, street);
    // From the ground's west end, since it lies east of the lot's own, and short of its east end.
    assert_eq!(
        middles(&found),
        [400.0, 416.0, 432.0, 448.0, 464.0, 480.0, 496.0].map(|x| (x, 256.0))
    );
    assert!(found.iter().all(|fall| {
        fall.side() == Wall::North
            && fall.floors() == 3
            && fall.lot_of_the_house() == CellRect::new(10, 10, 16, 10)
            && fall.bricks() == palette::color_of_brick(3)
    }));
    // From the lot's own west end where the street begins west of it, and only where a gap keeps from the sides.
    let long = Rect::new(3.0, 192.0, 2000.0, 128.0);
    let found = added(&house, Wall::North, long);
    let xs: Vec<f64> = found.iter().map(|fall| fall.middle().x()).collect();
    assert_eq!((xs.first(), xs.last()), (Some(&400.0), Some(&752.0)));
    // A street that does not border the wall is offered none.
    let apart = Rect::new(400.0, 191.0, 100.0, 128.0);
    assert!(added(&house, Wall::North, apart).is_empty());
}

/// A courtyard's piece has the colors of the first piece of it.
#[test]
fn the_bricks_of_a_heap_are_the_color_the_house_is_drawn_in() {
    let mut house = flats();
    house.tint = Some(4);
    let street = Rect::new(400.0, 192.0, 100.0, 128.0);
    let found = added(&house, Wall::North, street);
    assert_eq!(found[0].bricks(), palette::color_of_brick(4));
}

#[test]
fn a_side_wall_is_offered_every_sixteen_px_up_from_half_a_gap_over_the_lots_foot() {
    let house = flats();
    let west = Rect::new(192.0, 0.0, 128.0, 1000.0);
    let found = added(&house, Wall::West, west);
    assert_eq!(middles(&found), [(256.0, 582.0), (256.0, 566.0)]);
    assert_eq!(found[0].side(), Wall::West);
    let east = Rect::new(832.0, 0.0, 128.0, 1000.0);
    let found = added(&house, Wall::East, east);
    assert_eq!(middles(&found), [(896.0, 582.0), (896.0, 566.0)]);
    assert_eq!(found[0].side(), Wall::East);
    // The ground may end above the lot's foot, and the places begin there.
    let short = Rect::new(832.0, 0.0, 128.0, 576.0);
    let found = added(&house, Wall::East, short);
    assert_eq!(middles(&found), [(896.0, 560.0)]);
    // A place on the ground's north end is not among them.
    let low = Rect::new(832.0, 566.0, 128.0, 400.0);
    assert_eq!(middles(&added(&house, Wall::East, low)), [(896.0, 582.0)]);
    // Each wall only toward its own side.
    assert!(added(&house, Wall::West, east).is_empty());
    assert!(added(&house, Wall::East, west).is_empty());
}

#[test]
fn a_front_is_offered_at_its_pier_alone_and_only_on_the_streets_ground() {
    let house = dealt_at(4);
    let street = Rect::new(0.0, 640.0, 2000.0, 128.0);
    let found = added(&house, Wall::South, street);
    assert_eq!(middles(&found), [(576.0, 704.0)]);
    assert_eq!(found[0].side(), Wall::South);
    // Ground that ends at the pier does not hold it.
    let west = Rect::new(0.0, 640.0, 576.0, 128.0);
    assert!(added(&house, Wall::South, west).is_empty());
    let apart = Rect::new(0.0, 641.0, 2000.0, 128.0);
    assert!(added(&house, Wall::South, apart).is_empty());
}

/// A light changes nothing at the break: its panes are broken or boarded, lit or not, and no room behind them goes on
/// moving.
#[test]
fn the_lowest_windows_beside_an_open_front_are_boarded_and_the_others_of_the_four_bays_broken() {
    let house = open_front(3);
    for (is_lit, room) in [
        (false, WindowLook::DarkLivingDoorway),
        (true, WindowLook::LitLivingDoorway),
    ] {
        let look = |bay, level| house.window_look(bay, level, is_lit);
        for bay in [2, 5] {
            assert_eq!(look(bay, 0), WindowLook::Boarded);
            assert_eq!(look(bay, 1), WindowLook::Broken);
        }
        for bay in [3, 4] {
            assert_eq!(look(bay, 0), WindowLook::Broken);
            assert_eq!(look(bay, 2), WindowLook::Broken);
        }
        for bay in [0, 1, 6, 7] {
            assert_eq!(look(bay, 1), room);
        }
    }
    let windows = DealtWindows {
        is_seen_moving: true,
        ..DealtWindows::default()
    };
    for share in [0.0, 1.0] {
        let light = Light {
            has_power: true,
            share,
        };
        let moves = |bay, level| {
            let window = window_at(bay, level);
            let seen = house.seen_moving_in(0, window, light, 0.0, &windows);
            seen.is_some()
        };
        for (bay, level) in (2..6).flat_map(|bay| (0..3).map(move |level| (bay, level))) {
            assert!(!moves(bay, level), "{share}: {bay}, {level}");
        }
        for bay in [0, 1, 6, 7] {
            assert!(moves(bay, 1), "{share}: {bay}");
        }
    }
    // Whole again without the fall, and a wall at its side breaks no window.
    let mut whole = house.clone();
    whole.today.fall = None;
    assert_eq!(
        whole.window_look(3, 1, false),
        WindowLook::DarkLivingDoorway
    );
    whole.today.fall = Some(fallen(&whole, Wall::West, Vec2::new(256.0, 560.0)));
    assert_eq!(
        whole.window_look(3, 1, false),
        WindowLook::DarkLivingDoorway
    );
}

#[test]
fn the_neighbors_boards_stay_at_the_break_and_a_fire_does_not_hide_it() {
    let mut house = open_front(3);
    house.today.neighbor_window = Some(3);
    assert_eq!(house.window_look(3, 2, false), WindowLook::Sealed);
    house.today.condition = Condition::Burnt;
    assert_eq!(house.window_look(3, 1, false), WindowLook::Broken);
    assert_eq!(house.window_look(0, 1, false), WindowLook::Burnt);
}

/// The names of what is left of the house's fallen wall, in their folder.
fn left_of(house: &House) -> Vec<String> {
    let fall = house.today.fall.expect("a wall fell");
    house
        .what_is_left_of(fall)
        .iter()
        .map(|one| {
            let name = one.picture.strip_prefix("illustrated/house-falls/");
            name.expect("in the folder").to_owned()
        })
        .collect()
}

#[test]
fn what_is_left_of_an_open_front_is_its_picture_about_the_pier_and_the_empty_windows_beside_it() {
    let house = open_front(3);
    assert_eq!(
        left_of(&house),
        [
            "open_front_3_bricks",
            "open_front_3_rest",
            "window_a",
            "window_b",
            "window_c",
            "window_a",
        ]
    );
    let left = house.what_is_left_of(house.today.fall.expect("it fell"));
    // The pier is at x 576, the house's middle too; the wall is 3 floors of 64 px and the roof is torn 40 px over it.
    assert_eq!(left[0].at, Vec2::new(-100.0, -232.0));
    assert_eq!(left[1].at, left[0].at);
    assert_eq!(left[0].tint, palette::building_wall(5));
    assert!(left[1..].iter().all(|one| one.tint == Color::WHITE));
    // The windows beside, west then east on each floor over the ground: bay 2 begins at x 128 of the front, bay 5 at 320,
    // the front at -256 from the house's origin, and a window's picture reaches from the floor above its own.
    let at: Vec<Vec2> = left[2..].iter().map(|one| one.at).collect();
    let beside = [-128.0, 64.0];
    let floors = [-128.0, -192.0];
    let windows: Vec<Vec2> = floors
        .iter()
        .flat_map(|y| beside.map(|x| Vec2::new(x, *y)))
        .collect();
    assert_eq!(at, windows);
}

#[test]
fn a_covered_window_beside_the_break_is_not_drawn_empty_and_a_low_front_has_none() {
    let mut house = open_front(3);
    // The column of bay 2 covered up to the first floor.
    house.covers.covered = (0..16).map(|column| column == 4).collect();
    house.covers.rows = (0..16).map(|_| (3, 3)).collect();
    assert_eq!(
        left_of(&house)[2..],
        ["window_a", "window_b", "window_c"],
        "one on the first floor and two on the second"
    );
    let low = open_front(1);
    assert_eq!(left_of(&low), ["open_front_1_bricks", "open_front_1_rest"]);
}

#[test]
fn a_gap_is_drawn_where_the_roof_has_it_and_torn_down_to_the_heap_on_a_house_of_three_floors() {
    let at = |floors, side| {
        let mut house = a_wide_house(floors, BlockPurpose::Residential);
        house.today.fall = Some(fallen(&house, side, Vec2::new(400.0, 560.0)));
        let names = left_of(&house);
        let left = house.what_is_left_of(house.today.fall.expect("it fell"));
        assert_eq!(names.len(), 2, "{names:?}");
        assert_eq!(left[1].at, left[0].at);
        assert_eq!(left[0].tint, palette::building_wall(5));
        assert_eq!(left[1].tint, Color::WHITE);
        (names[0].clone(), left[0].at.x(), left[0].at.y())
    };
    let named = |name: &str, x, y| (name.to_owned(), x, y);
    // The lot is 512 px wide and 320 deep, its foot's middle at (576, 640).
    // North: the gap's middle 74 px from the picture's west end and 8 from its top, 16 px past the lot's north edge.
    assert_eq!(
        at(3, Wall::North),
        named("gap_front_north_bricks", -250.0, -344.0)
    );
    assert_eq!(at(2, Wall::North).0, "gap_front_north_bricks");
    // West and east: on the house's edge, the house's height above the heap.
    assert_eq!(
        at(2, Wall::West),
        named("gap_front_west_bricks", -260.0, -278.0)
    );
    assert_eq!(
        at(2, Wall::East),
        named("gap_front_east_bricks", 198.0, -278.0)
    );
    assert_eq!(at(1, Wall::West).0, "gap_front_west_bricks");
    assert_eq!(
        at(3, Wall::West),
        named("gap_front_west_torn_bricks", -260.0, -342.0)
    );
    assert_eq!(at(3, Wall::East).0, "gap_front_east_torn_bricks");
}

#[test]
fn an_open_front_is_drawn_over_the_roof_things_and_a_gap_under_them() {
    let sizes = baked_sizes();
    let size_of = |name: &str| rows::event_pictures::native_size(&sizes, name);
    let drawn = |side| {
        let mut house = dealt_at(4);
        house.units = vec![unit(8, 1)];
        house.today.fall = Some(fallen(&house, side, Vec2::new(576.0, 560.0)));
        let dressed = house.dressed(DAY_LIGHT, &size_of);
        // The bricks of what is left are drawn in the house's color, all else of it as it is painted.
        let mut in_bricks = 0;
        for piece in dressed.front.iter().chain(&dressed.units) {
            if !piece.picture.contains("house-falls") {
                continue;
            }
            let is_bricks = piece.picture.ends_with("_bricks");
            let tint = if is_bricks {
                palette::building_wall(5)
            } else {
                Color::WHITE
            };
            assert_eq!(piece.tint, tint, "{side:?}: {}", piece.picture);
            in_bricks += usize::from(is_bricks);
        }
        assert_eq!(in_bricks, 1, "{side:?}");
        assert_ne!(palette::building_wall(5), Color::WHITE);
        let ends_in_the_wall = |pieces: &[crate::house::Piece]| {
            pieces
                .last()
                .is_some_and(|piece| piece.picture.contains("house-falls"))
        };
        (
            ends_in_the_wall(&dressed.front),
            ends_in_the_wall(&dressed.units),
        )
    };
    assert_eq!(drawn(Wall::South), (false, true));
    for side in [Wall::North, Wall::West, Wall::East] {
        assert_eq!(drawn(side), (true, false), "{side:?}");
    }
}

/// What lies on the ground floor follows its windows: the boards beside an open front take sheets.
#[test]
fn a_sheet_may_hang_on_the_boards_beside_an_open_front() {
    let house = open_front(3);
    let mut whole = house.clone();
    whole.today.fall = None;
    let boards = |house: &House| {
        let places = house.sheet_places();
        places
            .iter()
            .filter(|place| place.ground == Ground::Boards)
            .count()
    };
    assert!(boards(&house) > boards(&whole));
}

/// Whatever wall a house may lose, over every number of floors a city builds, every picture of what is left of it is on
/// the sheets.
#[test]
fn a_house_loses_no_wall_there_is_no_picture_for() {
    let sizes = baked_sizes();
    let mut asked = 0;
    for floors in 1..=6 {
        let mut house = a_house((16, 16), floors, BlockPurpose::Residential, 3);
        house.deal_for_a_fall(4);
        let mut house = settled(house, &mut DealtWindows::default());
        for side in Wall::ALL {
            if !house.may_lose(side) {
                continue;
            }
            house.today.fall = Some(fallen(&house, side, Vec2::new(576.0, 700.0)));
            for one in house.what_is_left_of(house.today.fall.expect("it fell")) {
                let size = rows::event_pictures::native_size(&sizes, &one.picture);
                assert!(
                    size.x() > 0.0 && size.y() > 0.0,
                    "{floors}: {}",
                    one.picture
                );
                asked += 1;
            }
        }
    }
    assert!(asked > 20, "{asked}");
}
