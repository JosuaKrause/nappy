//! The boxes a placement asks about, on a hand-drawn street with the sizes the bake writes.

use super::*;
use base::{Cell, CitySizes, Json, StreetLattice};
use facts::map::city_draft::CityDraft;
use ports::FakeCity;
use rows::{EventCatalogue, EventDef};

/// A street running up the screen: a sidewalk, the road and a sidewalk, between houses.
fn a_street() -> FakeCity {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let rows = vec!["..====..########"; 48];
    let draft = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    FakeCity::new(draft.finish())
}

fn baked() -> Rc<PictureSizes> {
    let file = format!(
        "{}/../rows/data/picture_sizes.json",
        env!("CARGO_MANIFEST_DIR")
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    let read = PictureSizes::read(&Json::parse(&text).expect("JSON"));
    Rc::new(read.expect("a whole table"))
}

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn row(id: &str) -> Rc<EventDef> {
    catalogue().by_id(id).expect("a row of the catalogue")
}

/// A plan of `row` standing on the curb lane of the western sidewalk, `down` tiles down the street.
fn standing(map: &FakeCity, id: &str, down: i32) -> EventPlan {
    let mut plan = EventPlan::new(&row(id), map.tile_to_world(Cell::new(1, down)), &[]);
    plan.face(Vec2::DOWN);
    plan
}

#[test]
fn a_van_parked_below_a_man_covers_him_and_one_above_him_does_not() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let blower = standing(&map, "leaf_blower", 20);
    let man = pictures.people_of(&map, &blower);
    let below = pictures
        .vehicle_of(&map, &standing(&map, "delivery_van", 22))
        .expect("a van has a picture");
    let above = pictures
        .vehicle_of(&map, &standing(&map, "delivery_van", 15))
        .expect("a van has a picture");
    assert_eq!(man.len(), 1);
    assert!(man[0].is_hidden_by(&below));
    assert!(!man[0].is_hidden_by(&above));
    assert!(pictures.vehicle_of(&map, &blower).is_none());
    let van = standing(&map, "delivery_van", 22);
    assert!(pictures.people_of(&map, &van).is_empty());
    let burnt = standing(&map, "burnt_out_car", 20);
    assert!(pictures.vehicle_of(&map, &burnt).is_some());
}

#[test]
fn somebody_at_a_filled_sidewalk_is_only_part_of_the_place() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let guests = pictures.people_of(&map, &standing(&map, "cafe_tables", 20));
    assert!(!guests.is_empty());
    assert!(guests.iter().all(|one| one.may_be_covered() == 0.5));
    let alone = pictures.people_of(&map, &standing(&map, "leaf_blower", 20));
    assert!(alone.iter().all(|one| one.may_be_covered() == 0.0));
}

#[test]
fn a_persons_box_is_what_his_pictures_show_about_the_middle_of_the_place() {
    let map = a_street();
    let plan = standing(&map, "cafe_tables", 20);
    let stance = BodyStance::of_plan(&map, &plan);
    let filling = stance.filling_picture().expect("a filled sidewalk");
    let person = &filling.people()[0];
    // Each of his pictures holds another corner of one canvas; the box is round all of them.
    let pictures: base::OrderedMap<String, rows::picture_sizes::PictureSize> = person
        .pictures()
        .iter()
        .enumerate()
        .map(|(at, name)| {
            let size = rows::picture_sizes::PictureSize {
                native: Cell::new(60, 60),
                drawn: base::CellRect::new(10 + at as i32 * 3, 20 - at as i32 * 2, 8, 12),
            };
            (name.clone(), size)
        })
        .collect();
    let last = person.pictures().len() as i32 - 1;
    assert!(last > 0, "a person of one picture holds no union");
    let sizes = Rc::new(PictureSizes::new(pictures, Default::default()));
    let found = PlacementPictures::new(sizes).people_of(&map, &plan);
    let corner = stance.center() - person.middle() + Vec2::new(10.0, f64::from(20 - last * 2));
    let size = Vec2::new(f64::from(8 + last * 3), f64::from(12 + last * 2));
    assert_eq!(found[0].bounds(), Rect::at(corner, size));
    assert_eq!(found[0].sorts_at(), stance.center().y());
}

#[test]
fn a_guard_stands_at_each_post_and_sorts_at_his_own_feet() {
    let map = a_street();
    let plan = standing(&map, "roadblock", 20);
    let pictures = PlacementPictures::new(Rc::new(PictureSizes::default()));
    let guards = pictures.people_of(&map, &plan);
    let stance = BodyStance::of_plan(&map, &plan);
    let sides = plan.row().look().guard_sides().to_vec();
    assert_eq!(guards.len(), sides.len());
    for (guard, side) in guards.iter().zip(sides) {
        let feet = stance.center() + event_boxes::guard_post_offset(stance.lies_vertically(), side);
        assert_eq!(
            guard.bounds(),
            Rect::new(feet.x() - 17.0, feet.y() - 44.0, 34.0, 44.0)
        );
        assert_eq!(guard.sorts_at(), feet.y());
        assert_eq!(guard.may_be_covered(), 0.0);
    }
}

#[test]
fn a_standing_vehicle_is_covered_by_what_its_sheet_holds_of_its_picture() {
    let map = a_street();
    let plan = standing(&map, "delivery_van", 20);
    let stance = BodyStance::of_plan(&map, &plan);
    // Three vehicles may stand for the row; each is given a picture of its own width, the sheet holding it from
    // (2, 3), and the box holds all of them.
    let mut pictures = base::OrderedMap::new();
    let mut expected: Option<Rect> = None;
    for (at, vehicle) in plan.row().body().vehicles().iter().enumerate() {
        let kit = VehicleKit::of(vehicle).expect("a vehicle of the kit");
        let way = kit.standing_way(plan.row().body(), 2);
        let wide = 40 + 10 * at as i32;
        let size = rows::picture_sizes::PictureSize {
            native: Cell::new(wide, 90),
            drawn: base::CellRect::new(2, 3, 30 + at as i32, 80),
        };
        pictures.insert(kit.body(way), size);
        let line = VehicleFootprint::of(kit.name()).southern_reach(Vec2::DOWN);
        let margin = kit.canvas_margins().get(&"front").copied().unwrap_or(0.0);
        let shown = Rect::new(
            -f64::from(wide) * 0.5 + 2.0,
            line + margin - 90.0 + 3.0,
            f64::from(30 + at as i32),
            80.0,
        );
        expected = Some(expected.map_or(shown, |so_far| so_far.merge(shown)));
    }
    let sizes = Rc::new(PictureSizes::new(pictures, Default::default()));
    let found = PlacementPictures::new(sizes)
        .vehicle_of(&map, &plan)
        .expect("a van has a picture");
    let expected = expected.expect("the row has vehicles");
    assert_eq!(
        found.bounds(),
        Rect::at(stance.center() + expected.position, expected.size)
    );
    assert_eq!(found.sorts_at(), stance.center().y());
    assert_eq!(found.may_be_covered(), 0.0);
}

#[test]
fn a_crash_covers_the_run_it_shuts_and_sorts_at_its_lower_end() {
    let map = a_street();
    let plan = standing(&map, "car_accident", 20);
    let sizes = baked();
    let stance = BodyStance::of_plan(&map, &plan);
    let run = event_boxes::drawn_box_of(&sizes, plan.row(), stance.lies_vertically());
    let found = PlacementPictures::new(sizes)
        .vehicle_of(&map, &plan)
        .expect("a crash covers");
    assert_eq!(
        found.bounds(),
        Rect::at(stance.center() + run.position, run.size)
    );
    assert_eq!(found.sorts_at(), found.bounds().end().y());
}

#[test]
fn whoever_walks_is_not_meant() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let from = map.tile_to_world(Cell::new(1, 20));
    let walker = EventPlan::new(
        &row("homeless_yeller"),
        from,
        &[from, from + Vec2::new(0.0, 200.0)],
    );
    assert!(!walker.stands_still());
    assert!(pictures.people_of(&map, &walker).is_empty());
    assert_eq!(pictures.people_reach(&map, &walker), Rect::default());
    // A van on its way somewhere covers nothing that a placement can ask about.
    let driving = EventPlan::new(
        &row("delivery_van"),
        from,
        &[from, from + Vec2::new(0.0, 200.0)],
    );
    assert!(pictures.vehicle_of(&map, &driving).is_none());
    let walking_guard = EventPlan::new(
        &row("roadblock"),
        from,
        &[from, from + Vec2::new(0.0, 200.0)],
    );
    assert!(pictures.people_of(&map, &walking_guard).is_empty());
}

#[test]
fn every_person_is_inside_the_box_his_plan_says_its_people_are_in() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let mut with_people = 0;
    for def in catalogue().all() {
        let mut plan = EventPlan::new(def, map.tile_to_world(Cell::new(1, 20)), &[]);
        plan.face(Vec2::DOWN);
        let reach = pictures.people_reach(&map, &plan);
        let people = pictures.people_of(&map, &plan);
        with_people += i32::from(!people.is_empty());
        if people.is_empty() {
            continue;
        }
        assert_eq!(reach, plan.bounds().grow(64.0), "{}", def.id());
        for person in people {
            let inner = person.bounds();
            assert_eq!(reach.merge(inner), reach, "{}", def.id());
        }
    }
    assert!(with_people > 8, "the rows with somebody were not asked");
}
